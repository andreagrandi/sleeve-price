#!/usr/bin/env bash
# Copies the committed screenshots into the App Store folder, in listing order and without an alpha channel.
# Usage: scripts/export-app-store-screenshots.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SOURCE="$ROOT/screenshots"
OUTPUT="$ROOT/docs/app-store/screenshots/6.9-inch"
WIDTH=1320
HEIGHT=2868

# Each entry is the listing name, then the source file in screenshots/.
LISTING=(
    "01-camera:edited/01-camera-low-tide-radio.png"
    "02-reading-cover:edited/02-reading-cover-low-tide-radio.png"
    "03-confirm-search:03-confirm-search.png"
    "04-pick-the-album:04-pick-the-album.png"
    "05-result:05-result.png"
    "06-result-filtered:05-result-filtered.png"
    "07-search-by-text:08-search-by-text.png"
    "08-settings:06-settings.png"
)

rm -rf "$OUTPUT"
mkdir -p "$OUTPUT"

for entry in "${LISTING[@]}"; do
    name="${entry%%:*}"
    source="$SOURCE/${entry#*:}"
    target="$OUTPUT/$name.png"

    # App Store Connect rejects PNGs with an alpha channel, and Simulator captures have one.
    ffmpeg -loglevel error -y -i "$source" -pix_fmt rgb24 "$target"

    size="$(sips -g pixelWidth -g pixelHeight "$target" | awk '/pixel/ {printf "%s ", $2}')"
    if [ "$size" != "$WIDTH $HEIGHT " ]; then
        echo "$target is ${size}, expected $WIDTH $HEIGHT" >&2
        exit 1
    fi
    echo "Saved $target"
done
