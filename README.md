# sleeve-price
Vinyl prices from a photo

## Requirements

- Xcode 26.6
- iOS 18.0 or later, iPhone only, portrait only

## Project layout

- `SleevePrice.xcodeproj` holds the app target, the unit test target and the UI test target. Folders are synchronised, so new files appear in Xcode without editing the project file.
- `SleevePrice/` is the app code, split into `App`, `DesignSystem`, `Components` and `Features`.
- `SleevePriceTests/` and `SleevePriceUITests/` hold the unit and UI tests.
- `SleevePriceKit/` is a local Swift package with the shared logic: `Discogs`, `Recognition`, `Query`, `Links` and `Pricing`.
- `Config/` holds the Debug and Release xcconfig files, the partial `Info.plist` that carries the Discogs credentials, and `Secrets.example.xcconfig`.
- `website/` is the static site for sleeveprice.app, built with Astro, Tailwind and daisyUI.

## Discogs credentials

The app reads prices from the Discogs API. It needs a consumer key and secret.

1. Open https://www.discogs.com/settings/developers and choose "Create an application".
2. Copy `Config/Secrets.example.xcconfig` to `Config/Secrets.xcconfig`.
3. Paste the consumer key and secret into `Config/Secrets.xcconfig`.

`Config/Secrets.xcconfig` is git-ignored, so your keys stay on your machine. Debug builds work without it, but every Discogs request then fails with the missing credentials error. Release builds stop with an error naming the missing key, so an archive never ships without credentials.

## Build

```sh
xcodebuild build -project SleevePrice.xcodeproj -scheme SleevePrice -destination 'platform=iOS Simulator,name=iPhone 17'
```

## Test

App unit tests and UI tests:

```sh
xcodebuild test -project SleevePrice.xcodeproj -scheme SleevePrice -destination 'platform=iOS Simulator,name=iPhone 17'
```

Package tests:

```sh
cd SleevePriceKit && swift test
```

### Run without the network

Debug builds replay recorded Discogs responses, so you need no credentials or network. Pass these launch arguments in the scheme or to `XCUIApplication`:

- `-UseDiscogsFixtures` sends every Discogs request to the files in `SleevePriceKit/Tests/SleevePriceKitTests/Fixtures/Discogs/`.
- `-discogsCheck` opens a debug screen that runs the Let It Be master search and lists the results.

See the README in the fixture folder for how to record them again.

## Italian translations

The app follows the language you choose in iOS. To preview Italian in Xcode, edit the SleevePrice scheme and set App Language to Italian under Run, Options.

Use SwiftUI text literals or `LocalizedStringKey` for labels and `String(localized:)` for text a model builds. Keep Discogs identifiers and stored values in their original form. The two fixed English notices are listed in [the Discogs notes](docs/discogs-terms.md).

When you change copy, build the app in Xcode and translate the new or changed entries in `SleevePrice/Localizable.xcstrings`. Update `SleevePrice/InfoPlist.xcstrings` alongside permission prompts in `Config/Info.plist`. Include the translations in the same change.

CI checks the strings the compiler extracts, including keys missing from the catalog. It also checks translation status, placeholders and permission prompts. To run the check locally, use the same Derived Data directory for both commands.

```sh
xcodebuild build-for-testing -project SleevePrice.xcodeproj -scheme SleevePrice -destination 'platform=iOS Simulator,name=iPhone 17' -derivedDataPath build/DerivedData
bash scripts/check-italian.sh build/DerivedData
```

## Screenshots

The App Store and website screenshots come from the Simulator, in fixture mode, with a fictional record journey: "The Velvet Hours - Low Tide Radio" and three other invented albums. Marketing images must never show real records, because real artists, albums and covers are protected material.

```sh
scripts/capture-screenshots.sh screenshots
```

The current set is committed in `screenshots/`. Run the script again after UI changes and commit the new files. The website uses them, and `scripts/export-app-store-screenshots.sh` turns them into the App Store set described in `docs/app-store/README.md`.

The Simulator has no camera, so `01-camera` and `02-reading-cover` are edited by hand to show a real scan, and the edits live in `screenshots/edited/`. The script never writes there, so a new run does not overwrite them. Where an edited version exists, use it in place of the raw capture. App Store Connect needs the exact size, 1320x2868, so scale any edited image to that before committing it.

The script builds the Debug app once, uses one iPhone 17 Pro Max simulator (the 6.9-inch App Store size, created when missing), sets the 9:41 status bar and saves one PNG per screen: confirm search, pick the album, result, result filtered by country, settings and search by text. The camera screen needs a real device, so it is not captured. The run takes about two minutes and needs `jq`.

The covers are AI-generated, fictional artwork. They live in `SleevePriceKit/Tests/SleevePriceKitTests/Fixtures/Covers/`. The fixtures point every cover at `https://covers.fixtures.invalid/<file>.jpg`, and Debug builds answer those requests from the bundled files, so no request leaves the device. Release builds contain neither the fixtures nor the covers.

The script opens each screen with Debug-only launch arguments: `-openConfirmSearch`, `-openPickAlbum`, `-openResult <masterID>`, `-resultCountry <country>`, `-openSettings`, `-openSearchByText` and `-SeedRecentSearches`. `-FakeRecognizer screenshots` makes the fake reader return the fictional cover text.

## Website

The site at https://sleeveprice.app lives in `website/`. Run it locally:

```sh
cd website
npm install
npm run dev
```

`npm run build` writes the static site to `website/dist`. CI builds it on every pull request. Cloudflare Workers Builds deploys it from `master` with `npx wrangler deploy`, which serves `dist` on `sleeveprice.app` and `www.sleeveprice.app` as set in `website/wrangler.jsonc`.
