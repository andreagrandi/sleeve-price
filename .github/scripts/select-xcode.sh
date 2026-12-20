#!/bin/bash
# Selects the Xcode version named in README.md and exports it as XCODE_VERSION.
# README.md is the single source for the Xcode version, so CI reads it from there instead of repeating it.
set -euo pipefail

version=$(sed -n 's/^- Xcode \([0-9][0-9.]*\)$/\1/p' README.md | head -n 1)
if [ -z "$version" ]; then
  echo "::error file=README.md::No '- Xcode <version>' line found in README.md"
  exit 1
fi
app="/Applications/Xcode_${version}.app"
if [ ! -d "$app" ]; then
  echo "::error::Xcode $version from README.md is not installed on this runner. Installed versions:"
  ls -d /Applications/Xcode_*.app
  exit 1
fi
sudo xcode-select -s "$app/Contents/Developer"
xcodebuild -version
echo "XCODE_VERSION=$version" >> "$GITHUB_ENV"
