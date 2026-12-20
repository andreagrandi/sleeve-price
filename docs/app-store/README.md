# App Store

- [listing.md](listing.md): every App Store Connect field, with the App Privacy, age rating, content rights, export compliance, trader status and review notes answers.
- [review-audit.md](review-audit.md): the App Review Guidelines audit.
- [submission-guide.md](submission-guide.md): the steps from an empty App Store Connect to "Submit to App Review". Check it again against Apple's pages for each new version.

## Screenshots

`screenshots/6.9-inch/` holds the iPhone screenshots for App Store Connect, in listing order:

1. Camera, with a cover in the frame
2. Reading the cover
3. Confirm the text read from the cover
4. Pick the album from the Discogs matches
5. Result with the lowest price and the pressings
6. Pressings filtered by country
7. Search by typed artist, title or catalogue number
8. Settings

The first two come from the hand-edited device captures in `screenshots/edited/`, never from the raw Simulator captures in `screenshots/`.

All of them are 1320x2868 PNGs without an alpha channel, with a 9:41 status bar. They show only the fictional album "The Velvet Hours - Low Tide Radio" and other invented records, never real artists or covers. Guideline 5.2.1 and the Discogs terms rule out third-party artwork in marketing images.

### Display sizes

On 2026-12-20 App Store Connect required only the "iPhone with Dynamic Island (medium display)" size, the 6.1-inch and 6.3-inch iPhone, and used that set for every other iPhone size. It accepts 1206x2622 or 1179x2556 in portrait. The 6.9-inch size at 1320x2868 is optional. Each size takes between 1 and 10 screenshots, as PNG or JPEG, with no transparency.

The 6.9-inch set has nearly the same proportions as 1206x2622, so scale it down for the upload:

```sh
mkdir -p /tmp/screenshots-6.3
for f in docs/app-store/screenshots/6.9-inch/*.png; do
  ffmpeg -loglevel error -y -i "$f" -vf "scale=1206:2622:flags=lanczos,format=rgb24" "/tmp/screenshots-6.3/$(basename "$f")"
done
```

The app runs on iPhone only, so no iPad set is needed.

### Take them again

1. Capture the Simulator screens, as the main `README.md` describes:

   ```sh
   scripts/capture-screenshots.sh screenshots
   ```

   The script uses an iPhone 17 Pro Max simulator, sets the status bar with `xcrun simctl status_bar <device> override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3`, and opens each screen in fixture mode with its launch arguments.

2. The Simulator has no camera. If the camera or reading cover screen changes, replace the matching file in `screenshots/edited/` with a new device capture scaled to 1320x2868.

3. Build the App Store set:

   ```sh
   scripts/export-app-store-screenshots.sh
   ```

   The script copies the screens into `screenshots/6.9-inch/` in listing order, removes the alpha channel with `ffmpeg`, and stops if any image is not 1320x2868. Change the order or the set in its `LISTING` array.

4. Check the result:

   ```sh
   sips -g pixelWidth -g pixelHeight -g hasAlpha docs/app-store/screenshots/6.9-inch/*.png
   ```

5. Scale them to 1206x2622 as shown under Display sizes, and upload the files in name order to the "iPhone with Dynamic Island (medium display)" slot in App Store Connect.
