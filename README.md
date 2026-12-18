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
- `Config/` holds the Debug and Release xcconfig files.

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
