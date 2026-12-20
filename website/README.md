# Website

The site at https://sleeveprice.app. See the main README for how to run, build and deploy it.

## App screenshots

The landing page uses app screens from `public/images/screens/` and close-up crops for the feature callouts from `public/images/details/`. All of them are WebP files made from the PNGs in `screenshots/` at the root of the repository. They show only the fictional album "The Velvet Hours - Low Tide Radio", never real records.

To take them again after a UI change:

1. Capture the Simulator screens. From the repository root:

   ```sh
   scripts/capture-screenshots.sh screenshots
   ```

   The script uses one iPhone 17 Pro Max simulator, sets the status bar with `xcrun simctl status_bar <device> override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3` and saves each screen with `xcrun simctl io <device> screenshot`. Every launch of the Debug app passes `-UseDiscogsFixtures -ResetSettings -ResetRecentSearches`. Each screen then adds its own arguments: `-openConfirmSearch`, `-openPickAlbum`, `-openResult 900000001`, `-openResult 900000001 -resultCountry UK`, `-openSettings`, or `-openSearchByText -SeedRecentSearches`. The main README explains each one.

2. The Simulator has no camera. The camera and reading cover screens are edited by hand from real device captures and live in `screenshots/edited/`. Replace them there if those screens change.

3. Build the WebP files:

   ```sh
   scripts/website-images.sh
   ```

   It needs `cwebp` (`brew install webp`). Screens are scaled to 660 pixels wide. Crops are cut from the full 1320x2868 PNGs, so the magnified callouts stay sharp.

4. If a screen's layout moved, check each crop in `public/images/details/` and fix its box in `scripts/website-images.sh`. Each `detail` line gives the source screen, the output name, then x, y, width and height in source pixels.

| Crop | Source screen | Shows |
| --- | --- | --- |
| `cover-frame.webp` | camera | The scan frame around the sleeve and the "Cover or barcode" hint |
| `reading-cover.webp` | reading cover | The "Reading the cover..." status |
| `confirm-chips.webp` | confirm search | The words read from the cover, as chips |
| `result-price.webp` | result | The "from €13" price card and the Discogs button |
| `pressing-row.webp` | result | One pressing row with country, year, label, catalogue number and price |
| `filter-chips.webp` | result filtered | The country, year and "for sale only" filters, with UK picked |
| `discogs-settings.webp` | settings | Currency, minimum condition and ships-from settings |
| `search-fields.webp` | search by text | The artist, title and barcode or catalogue number fields |

