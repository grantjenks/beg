"""Sphinx configuration for the beg documentation."""

import re
from pathlib import Path

project = "beg"
author = "Grant Jenks"
manifest = Path(__file__).resolve().parents[1] / "Cargo.toml"
release = re.search(r'^version = "([^"]+)"$', manifest.read_text(), re.MULTILINE)[1]
version = release

extensions = ["myst_parser"]
exclude_patterns = ["_build", ".DS_Store"]
myst_heading_anchors = 3

html_theme = "gjtheme"
html_theme_options = {"project_docs": True}
html_baseurl = "https://grantjenks.com/docs/beg/"
