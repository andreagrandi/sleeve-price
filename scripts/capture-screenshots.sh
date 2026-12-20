#!/usr/bin/env bash
# Captures the App Store screenshots from the Simulator, using the fictional fixture records.
# Usage: scripts/capture-screenshots.sh <output-folder>
set -euo pipefail

if [ $# -ne 1 ]; then
    echo "Usage: $0 <output-folder>" >&2
    exit 64
fi

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUTPUT="$1"
DEVICE_NAME="iPhone 17 Pro Max"
DEVICE_TYPE="com.apple.CoreSimulator.SimDeviceType.iPhone-17-Pro-Max"
BUNDLE_ID="it.andreagrandi.SleevePrice"
SETTLE_SECONDS=5
DERIVED_DATA="$(mktemp -d)"
trap 'rm -rf "$DERIVED_DATA"' EXIT

mkdir -p "$OUTPUT"

# Reuse the newest existing simulator of this model, and create one only when there is none.
UDID="$(xcrun simctl list devices available -j | jq -r --arg name "$DEVICE_NAME" \
    '[.devices | to_entries | sort_by(.key)[] | .value[] | select(.name == $name)] | last | .udid // empty')"
if [ -z "$UDID" ]; then
    UDID="$(xcrun simctl create "$DEVICE_NAME" "$DEVICE_TYPE")"
fi
echo "Using $DEVICE_NAME ($UDID)"

xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" -b >/dev/null

echo "Building the Debug app"
xcodebuild build \
    -project "$ROOT/SleevePrice.xcodeproj" \
    -scheme SleevePrice \
    -configuration Debug \
    -destination "id=$UDID" \
    -derivedDataPath "$DERIVED_DATA" \
    -quiet
APP="$DERIVED_DATA/Build/Products/Debug-iphonesimulator/SleevePrice.app"

xcrun simctl status_bar "$UDID" override \
    --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
xcrun simctl install "$UDID" "$APP"

# Without this, the first keyboard shown covers the search screen with the slide-to-type tip.
xcrun simctl spawn "$UDID" defaults write com.apple.keyboard.preferences DidShowContinuousPathIntroduction -bool true
xcrun simctl spawn "$UDID" defaults write com.apple.keyboard.preferences KeyboardDidShowProductivityTutorial -bool true

# Each screen is a name, then the launch arguments that open it.
capture() {
    local name="$1"
    shift
    xcrun simctl terminate "$UDID" "$BUNDLE_ID" 2>/dev/null || true
    xcrun simctl launch "$UDID" "$BUNDLE_ID" \
        -UseDiscogsFixtures -ResetSettings -ResetRecentSearches \
        -AppleLanguages "(en)" -AppleLocale en_US "$@" >/dev/null
    sleep "$SETTLE_SECONDS"
    xcrun simctl io "$UDID" screenshot "$OUTPUT/$name.png" >/dev/null 2>&1
    echo "Saved $OUTPUT/$name.png"
}

capture 01-camera
capture 02-reading-cover -openReadingCover -FakeRecognizer slow
capture 03-confirm-search -openConfirmSearch
capture 04-pick-the-album -openPickAlbum
capture 05-result -openResult 900000001
capture 05-result-filtered -openResult 900000001 -resultCountry UK
capture 06-settings -openSettings
capture 08-search-by-text -openSearchByText -SeedRecentSearches

xcrun simctl terminate "$UDID" "$BUNDLE_ID" 2>/dev/null || true
xcrun simctl status_bar "$UDID" clear
