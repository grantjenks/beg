use sha2::{Digest, Sha256};
use std::env;
use std::fs::{self, DirBuilder, File, OpenOptions};
use std::io;
use std::os::unix::fs::{DirBuilderExt, MetadataExt, OpenOptionsExt};
use std::os::unix::process::CommandExt;
use std::path::{Path, PathBuf};
use std::process::{Command, ExitCode, Stdio};

fn main() -> ExitCode {
    let error = match release_binary() {
        Ok(binary) => {
            let mut args = env::args_os();
            Command::new(binary)
                .arg0(args.next().unwrap_or_else(|| "beg".into()))
                .args(args)
                .exec()
        }
        Err(error) => error,
    };
    eprintln!("beg: {error}");
    ExitCode::from(70)
}

fn release_binary() -> io::Result<PathBuf> {
    let (target, checksum) = release_asset()?;
    let cache = env::var_os("XDG_CACHE_HOME")
        .map(PathBuf::from)
        .filter(|path| path.is_absolute())
        .or_else(dirs::cache_dir)
        .ok_or_else(|| io::Error::other("no user cache directory"))?
        .join("beg");
    let releases = cache.join("releases");
    private_directory(&cache)?;
    private_directory(&releases)?;

    let version = env!("CARGO_PKG_VERSION");
    let name = format!("beg-{version}-{target}");
    let bundle = releases.join(&name);
    if !installed(&bundle) {
        let lock = OpenOptions::new()
            .create(true)
            .truncate(false)
            .write(true)
            .mode(0o600)
            .open(releases.join(format!("{name}.lock")))?;
        lock.lock()?;
        if !installed(&bundle) {
            let url = format!(
                "https://github.com/grantjenks/beg/releases/download/v{version}/{name}.tar.gz"
            );
            install_release(&releases, &bundle, &name, &url, checksum)?;
        }
    }
    Ok(bundle.join("beg"))
}

fn install_release(
    releases: &Path,
    bundle: &Path,
    name: &str,
    url: &str,
    checksum: &str,
) -> io::Result<()> {
    let staged = tempfile::tempdir_in(releases)?;
    let archive = staged.path().join("release.tar.gz");
    run(Command::new("curl")
        .args([
            "--disable",
            "--fail",
            "--silent",
            "--show-error",
            "--location",
            "--proto",
            "=https",
            "--retry",
            "3",
            "--connect-timeout",
            "20",
            "--output",
        ])
        .arg(&archive)
        .arg(url))?;
    let mut digest = Sha256::new();
    io::copy(&mut File::open(&archive)?, &mut digest)?;
    if format!("{:x}", digest.finalize()) != checksum {
        return Err(io::Error::other(format!(
            "checksum mismatch for {name}.tar.gz"
        )));
    }

    run(Command::new("tar")
        .arg("-xzf")
        .arg(&archive)
        .arg("-C")
        .arg(staged.path()))?;
    let extracted = staged.path().join(name);
    if !installed(&extracted) {
        return Err(io::Error::other(format!(
            "missing executables in {name}.tar.gz"
        )));
    }

    // Keep a failed or interrupted install from exposing a partial bundle.
    match fs::rename(bundle, staged.path().join("previous")) {
        Ok(()) => {}
        Err(error) if error.kind() == io::ErrorKind::NotFound => {}
        Err(error) => return Err(error),
    }
    fs::rename(extracted, bundle)
}

fn run(command: &mut Command) -> io::Result<()> {
    let program = command.get_program().to_string_lossy().into_owned();
    let status = command
        .env("LC_ALL", "C")
        .stdin(Stdio::null())
        .stdout(Stdio::null())
        .status()
        .map_err(|error| io::Error::other(format!("cannot run {program}: {error}")))?;
    if !status.success() {
        return Err(io::Error::other(format!("{program} exited with {status}")));
    }
    Ok(())
}

fn installed(bundle: &Path) -> bool {
    fs::symlink_metadata(bundle).is_ok_and(|metadata| metadata.is_dir())
        && ["beg", "codex-code-mode-host"].iter().all(|name| {
            fs::symlink_metadata(bundle.join(name))
                .is_ok_and(|metadata| metadata.is_file() && metadata.mode() & 0o100 != 0)
        })
}

fn private_directory(path: &Path) -> io::Result<()> {
    DirBuilder::new().recursive(true).mode(0o700).create(path)?;
    let metadata = fs::symlink_metadata(path)?;
    if !metadata.is_dir()
        || metadata.uid() != unsafe { libc::geteuid() }
        || metadata.mode() & 0o077 != 0
    {
        return Err(io::Error::other(format!(
            "cache directory is not private: {}",
            path.display()
        )));
    }
    Ok(())
}

fn release_asset() -> io::Result<(&'static str, &'static str)> {
    // These digests come from the published release's SHA256SUMS.
    match (env::consts::OS, env::consts::ARCH) {
        ("macos", "aarch64") => Ok((
            "aarch64-apple-darwin",
            "88c3eb76dbd5f50bc42304373f953be8b420ae286c6fa9cb17eb9c894cbf8839",
        )),
        ("macos", "x86_64") => Ok((
            "x86_64-apple-darwin",
            "72873e9f80926d61f4d3d38c31dd55a841f5044e04aa73908de68b509e8dfdf4",
        )),
        ("linux", "aarch64") if cfg!(target_env = "gnu") => Ok((
            "aarch64-unknown-linux-gnu",
            "ba4f2378c6458190457311a3457f212d8299fde2e58c0106981ddcac1b3dc78b",
        )),
        ("linux", "x86_64") if cfg!(target_env = "gnu") => Ok((
            "x86_64-unknown-linux-gnu",
            "ba028b077b7d307c4b1975718f284e4262e619da5e264e59785347939de9b985",
        )),
        (os, arch) => Err(io::Error::new(
            io::ErrorKind::Unsupported,
            format!("no release archive for this {os} {arch} target"),
        )),
    }
}
