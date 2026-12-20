#!/usr/bin/env bash
# Builds the website's WebP screens and detail crops from the PNGs in screenshots/.
# Usage: scripts/website-images.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SOURCE="$ROOT/screenshots"
SCREENS="$ROOT/website/public/images/screens"
DETAILS="$ROOT/website/public/images/details"
# The phone frames on the landing page are at most 256 CSS pixels wide, so 660 pixels covers a 2.5x display.
SCREEN_WIDTH=660
QUALITY=85

mkdir -p "$SCREENS" "$DETAILS"

# The Simulator has no camera, so the first two screens come from the hand-edited versions.
source_for() {
    case "$1" in
        01-camera) echo "$SOURCE/edited/01-camera-low-tide-radio.png" ;;
        02-reading-cover) echo "$SOURCE/edited/02-reading-cover-low-tide-radio.png" ;;
        *) echo "$SOURCE/$1.png" ;;
    esac
}

screen() {
    local name="$1" output="$2"
    cwebp -quiet -q "$QUALITY" -resize "$SCREEN_WIDTH" 0 "$(source_for "$name")" -o "$SCREENS/$output.webp"
}

# Crops keep the native 1320x2868 pixels, so the magnified callouts stay sharp.
detail() {
    local name="$1" output="$2" x="$3" y="$4" width="$5" height="$6"
    cwebp -quiet -q "$QUALITY" -crop "$x" "$y" "$width" "$height" "$(source_for "$name")" -o "$DETAILS/$output.webp"
}

screen 01-camera camera
screen 02-reading-cover reading-cover
screen 03-confirm-search confirm-search
screen 04-pick-the-album pick-the-album
screen 05-result result
screen 05-result-filtered result-filtered
screen 06-settings settings
screen 08-search-by-text search-by-text

detail 01-camera cover-frame 100 690 1120 1270
detail 02-reading-cover reading-cover 280 1810 760 190
detail 03-confirm-search confirm-chips 30 760 1260 400
detail 05-result result-price 20 805 1280 650
detail 05-result pressing-row 45 1905 1230 270
detail 05-result-filtered filter-chips 30 1725 1260 150
detail 06-settings discogs-settings 30 400 1260 660
detail 08-search-by-text search-fields 30 410 1260 720

echo "Wrote $(ls "$SCREENS" | wc -l | tr -d ' ') screens and $(ls "$DETAILS" | wc -l | tr -d ' ') details"
