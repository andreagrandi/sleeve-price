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

`Config/Secrets.xcconfig` is git-ignored, so your keys stay on your machine. The app builds without it, but every Discogs request then fails with the missing credentials error.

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

## Website

The site at https://sleeveprice.app lives in `website/`. Run it locally:

```sh
cd website
npm install
npm run dev
```

`npm run build` writes the static site to `website/dist`. CI builds it on every pull request. Cloudflare Workers Builds deploys it from `master` with `npx wrangler deploy`, which serves `dist` on `sleeveprice.app` and `www.sleeveprice.app` as set in `website/wrangler.jsonc`.
