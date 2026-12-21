# App Review audit

Checked on 2026-12-20 for #128 against:

- [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/), last updated October 16, 2026.
- [Upcoming requirements](https://developer.apple.com/news/upcoming-requirements/), newest entry September 9, 2026.
- The Discogs terms summarised in [docs/discogs-terms.md](../discogs-terms.md).

The build checked is `master` at `3a41885` plus the fixes on this branch, version 1.0 (1), built in Release for `generic/platform=iOS` with Xcode 26.6.

Read both Apple pages again before each submission. Apple changes them several times a year.

## Summary

| # | Point | Guideline | Risk | Status |
|---|---|---|---|---|
| 1 | Toolchain and SDK | Upcoming requirements | Low | Passes |
| 2 | Reviewer can use the app without a record | 2.1 | Medium | Review notes go in #130 |
| 3 | Offline and rate-limited states | 2.1 | Low | Passes |
| 4 | Listing and screenshots match the build | 2.3 | Medium | Listing in #130, screenshots in #129 |
| 5 | Minimum functionality | 4.2 | Low | Passes |
| 6 | Camera purpose string and permissions | 5.1.1 | Low | Passes |
| 7 | `PHPhotoLibrary` still linked through the picker | 5.1.1 | Medium | Fixed on this branch |
| 8 | Privacy manifest | 5.1.1, required reason APIs | Low | Passes |
| 9 | Privacy policy describes a removed feature | 5.1.1(i), 2.3 | Medium | Fixed on this branch |
| 10 | Discogs name, icon and attribution | 5.2.1, 5.2.2 | Low | Passes |
| 11 | Test data and debug screens in the bundle | 2.1, 2.3 | Low | Fixed on this branch |
| 12 | Discogs key and secret in `Info.plist` | 5.2.2 | Low | Accepted |
| 13 | Crashes and the manual pass on a device | 2.1 | Medium | Device pass before submission |
| 14 | Dynamic Type and VoiceOver | 4.0 | Low | Accepted |
| 15 | Blockers from #127 | 2.1, 5.1.1 | High | Fixed in #127 |

No High finding is open.

## Findings

### 1. Toolchain and SDK

- Guideline: Upcoming requirements, April 28, 2026: apps uploaded to App Store Connect must be built with Xcode 26 or later and the iOS 26 SDK. September 9, 2026: apps must target iOS 13 or later.
- Evidence: `xcodebuild -version` reports Xcode 26.6 (17F113). The built `Info.plist` has `DTSDKName = iphoneos26.5`, `DTXcode = 2660` and `MinimumOSVersion = 18.0`.
- Later requirements: none announced. The page lists nothing for Xcode 27 or for 2027.
- Risk: Low.
- Fix: none needed.

### 2. A reviewer with no record and no account

- Guideline: 2.1(a). Submissions must be complete, and the review notes must explain anything the reviewer cannot reach alone. 2.3.1(a) asks for specific review notes.
- Evidence: the app has no login in 1.0. The optional Discogs sign-in from #57 is covered in `listing.md`, under App Review information. Typed search on the camera screen ("Type instead") takes artist, title, and "Barcode or catalogue no." in `SleevePrice/Features/SearchByText/SearchByTextView.swift`. The reviewer has no record to photograph, so without notes they may judge the app by the camera screen alone.
- Risk: Medium.
- Fix: #130 writes the review notes. They must explain typed search and give a sample barcode. A live lookup on 2026-12-20 found that `888837168618`, Daft Punk "Random Access Memories" on vinyl, returns 5 Discogs releases. #130 asks for a barcode that returns exactly one release, so it still has to pick one.

### 3. Offline and rate-limited states

- Guideline: 2.1. A reviewer on a poor connection must never see a blank screen.
- Evidence: `DiscogsClient` maps `URLError.notConnectedToInternet` and related codes to `DiscogsError.offline`, and a 429 after retries to `DiscogsError.rateLimited`, in `SleevePriceKit/Sources/SleevePriceKit/Discogs/DiscogsClient.swift`. `StatusContent` turns each error into a message with a retry, and `SleevePriceTests/StatusContentTests.swift`, `ResultModelTests.swift`, `ConfirmSearchModelTests.swift` and `SleevePriceUITests/ConfirmSearchJourneyUITests.swift` cover the offline and rate-limited cases through the `-DiscogsOffline` and `-DiscogsRateLimited` fixture modes.
- Risk: Low.
- Fix: none needed.

### 4. Listing and screenshots

- Guideline: 2.3 and 2.3.3. Screenshots must show the app in use and only features in the build. 2.3.7 limits the name to 30 characters.
- Evidence: no listing text exists yet. The marketing screenshots in `screenshots/` show the fictional album from #134, not a real record. The name "Sleeve Price" has 12 characters.
- Risk: Medium, because nothing is written yet.
- Fix: #130 writes the listing and #129 captures the screenshots. Both must show only shipped features: no price history, no wantlist, no artwork matching. The App Store description must carry the Discogs non-affiliation notice, as `docs/discogs-terms.md` says.

### 5. Minimum functionality

- Guideline: 4.2 and 4.2.2. Apps must not be web clippings, content aggregators or collections of links.
- Evidence: the app reads covers and barcodes on the device with the Vision framework, cleans the text into a search, compares the pressings of a master, and filters the listings by minimum condition, ships-from country, preferred pressing country and currency from Settings. None of this exists on discogs.com as a single flow. Discogs pages open only from explicit links on the result screen.
- Risk: Low.
- Fix: none needed. The review notes in #130 should describe this flow in one or two sentences, so the reviewer does not see the app as a Discogs wrapper.

### 6. Camera purpose string and permissions

- Guideline: 5.1.1(ii) asks for purpose strings that describe the use clearly and completely. 5.1.1(iii) asks apps to request only what they need and to prefer the system picker. 5.1.1(iv) asks for an alternative when the user declines.
- Evidence: `Config/Info.plist` has `NSCameraUsageDescription` = "Sleeve Price reads the record cover to find its price. Photos stay on your iPhone." The only permission request in the code is `AVCaptureDevice.requestAccess(for: .video)` in `SleevePrice/Features/Camera/CameraAccess.swift`. Photo selection uses `PhotosPicker`, which needs no permission. When the camera is denied, typed search and the photo picker still work.
- Risk: Low.
- Fix: none needed.

### 7. `PHPhotoLibrary` still linked through the picker

- Guideline: 5.1.1, and the ITMS-90683 upload check that #127 addressed.
- Evidence: after #127, `CameraView` still built the picker with `PhotosPicker(selection:matching:photoLibrary: .shared())`. `nm -u` on the Release binary listed `_OBJC_CLASS_$_PHPhotoLibrary`. The app never reads `itemIdentifier`, so the `photoLibrary` argument did nothing for the app. App Store Connect can flag a binary that references Photos library APIs without `NSPhotoLibraryUsageDescription`.
- Risk: Medium.
- Fix: done on this branch. `SleevePrice/Features/Camera/CameraView.swift` now calls `PhotosPicker(selection:matching:)`. After a Release rebuild, `nm -u` shows no `PHPhotoLibrary` or `PHAsset` symbol. The binary still links `Photos.framework` because `PhotosUI` needs it, which is expected for any app that uses the picker.

### 8. Privacy manifest

- Guideline: 5.1.1, and the required reason API rule in force since May 1, 2024.
- Evidence: `SleevePrice/PrivacyInfo.xcprivacy` ships in the bundle. It declares no tracking, no tracking domains and no collected data types. It declares `NSPrivacyAccessedAPICategoryUserDefaults` with `CA92.1` for `SettingsStore` and `RecentSearchesStore`, and `NSPrivacyAccessedAPICategoryFileTimestamp` with `C617.1` for the cover cache in `SleevePrice/Components/ImageCache.swift`, which reads and sets modification dates of files in its own Caches folder. A search of `SleevePrice` and `SleevePriceKit/Sources` found no system boot time, disk space or active keyboard APIs. The app has no third-party SDKs.
- Risk: Low.
- Fix: none needed. #130 must answer App Privacy so that it agrees with this manifest and with the privacy page.

### 9. Privacy policy describes a removed feature

- Guideline: 5.1.1(i). The app and the listing must link a privacy policy that says what the app does. 2.3 asks that privacy information be accurate.
- Evidence: the About screen links `https://sleeveprice.app/privacy/` from `SleevePrice/Features/Settings/AboutView.swift`. The live page, read on 2026-12-20, said that the app shows the newest photo as a thumbnail when photo access was already granted. #127 removed that thumbnail.
- Risk: Medium.
- Fix: done on this branch. `website/src/pages/privacy.astro` now says the library button opens the system picker, which gives the app only the chosen photo, and that the app never asks for library access. The date is December 20, 2026. The page goes live when the website workflow deploys after merge.

### 10. Discogs name, icon and attribution

- Guideline: 5.2.1 forbids third-party marks without permission. 5.2.2 requires that third-party content be used as the service's terms allow.
- Evidence:
  - The name "Sleeve Price" and the icon in `SleevePrice/Assets.xcassets/AppIcon.appiconset/AppIcon.png` use no Discogs mark. The icon shows an original sleeve, a record and a euro badge.
  - `SleevePrice/Features/Result/ResultHeaderView.swift` shows "Data provided by Discogs" under the album, linked to the master or release page on discogs.com.
  - `SleevePrice/Features/Settings/DiscogsAttributionView.swift` shows the non-affiliation notice word for word.
  - Cover images are cached for at most 6 hours, as `docs/discogs-terms.md` describes, and prices stay in memory.
- Risk: Low.
- Fix: none needed in the app. The listing in #130 must carry the non-affiliation notice and must not use the Discogs logo.

### 11. Test data and debug screens in the Release bundle

- Guideline: 2.1 and 2.3. Debug screens and test content must not reach reviewers or users.
- Evidence: the Release `.app` contains these files and nothing else:

  ```text
  AppIcon60x60@2x.png
  AppIcon76x76@2x~ipad.png
  Assets.car
  Info.plist
  PkgInfo
  PrivacyInfo.xcprivacy
  SleevePrice
  ```

  `Assets.car` holds `AboutIcon`, `AppIcon`, `Splash` and the named colours, with no cover images. `DiscogsFixtures.bundle` is copied only in Debug. `-UseDiscogsFixtures`, `-discogsCheck`, `-UITesting`, the seeded searches and the "Debug: paste raw OCR text" field all sit inside `#if DEBUG`, and `strings` on the Release binary finds none of them.

  `ComponentGallery` and `DesignSystemPreview` were not inside `#if DEBUG`. Nothing in Release could open them, but their code shipped in the binary.
- Risk: Low.
- Fix: done on this branch. Both files are now wrapped in `#if DEBUG`. The `DiscogsFixture` type from `SleevePriceKit` still appears in the binary. It is a loader with no data, and Release code never calls it, so this is accepted.

### 12. Discogs key and secret in `Info.plist`

- Guideline: 5.2.2. The app must use Discogs as its terms allow.
- Evidence: `Config/Info.plist` reads `DiscogsConsumerKey` and `DiscogsConsumerSecret` from `Config/Secrets.xcconfig`, so both values are readable in the shipped `Info.plist`. `prd.md`, section 7, accepts this: "Discogs credentials (consumer key/secret) are shipped in the app and called directly. No backend." Anyone who extracts them can make API calls under the app's rate limit.
- Discogs terms: the [API Terms of Use](https://support.discogs.com/hc/en-us/articles/360009334593-API-Terms-of-Use), last updated May 27, 2025 and read on 2026-12-20, have no clause that requires the consumer key or secret to stay confidential, or that forbids shipping them in a client app. The related clauses are these. The developer must "comply with Our security requirements" and must not "circumvent any security features or technical limitations" of the API or its rate limits. Discogs may revoke access if the terms are broken. A leaked key could be used by someone else and count against the app's rate limit, and Discogs could revoke it, but shipping it does not break the terms.
- Risk: Low.
- Fix: accepted. If the key is abused, register a new one in the Discogs developer settings and ship an update.

### 13. Crashes and the manual pass on a device

- Guideline: 2.1. Apps that crash during review are rejected.
- Evidence, 2026-12-20, iPhone 17 simulator on iOS 26.5:
  - `SleevePriceTests`: passed.
  - `SleevePriceUITests/ComponentTouchTargetTests` and `SleevePriceUITests/CameraJourneyUITests`: passed.
  - `swift test` in `SleevePriceKit`: 125 tests passed, with 1 known issue.
  - The full UI suite runs in CI on the pull request.
- On a device: the maintainer tested an earlier build on an iPhone, and it worked well. The Release build of this version has not been tested on a device yet.
- Risk: Medium until the device pass is done.
- Fix: the maintainer installs the final build on an iPhone before submission and runs it through capture, typed search, result, the Discogs link, Settings and About. #131 should list this step in the submission guide.

### 14. Dynamic Type and VoiceOver

- Guideline: 4.0 sets the design bar. Accessibility is not a listed rejection reason, but App Review notices it.
- Evidence:
  - `SleevePrice/App/RootView.swift` caps text at `DynamicTypeSize.xxxLarge`. At the five accessibility sizes, text stops growing.
  - VoiceOver: the main controls have labels, such as "Take photo" and "Choose photo from library" in `CameraView.swift`. `ComponentTouchTargetTests` checks touch target sizes.
  - Not checked: a VoiceOver walk through the full path on a device.
- Risk: Low.
- Fix: accepted for 1.0. The VoiceOver walk can join the device pass in finding 13.

### 15. Blockers from #127

- Guideline: 2.1 and 5.1.1.
- Evidence: #127, merged in #148, removed the PhotoKit thumbnail, added `ITSAppUsesNonExemptEncryption = false`, and made Release builds fail when the Discogs keys are empty. The built `Info.plist` has `ITSAppUsesNonExemptEncryption => false`, and the Release build ran the "Check Discogs credentials (Release only)" phase.
- Risk: High before #127.
- Fix: fixed in #127. Finding 7 removes the last `PHPhotoLibrary` reference.

## Maintainer decisions

The maintainer reviewed the findings on 2026-12-20.

- Finding 12, Discogs credentials in the app: accepted. The PRD chose a client-only app with no backend, and the Discogs terms do not forbid shipping the key and secret.
- Finding 13, device pass in Release: an earlier build worked well on the maintainer's iPhone. The maintainer will install and test the final build on the device before submission.
- Finding 14, Dynamic Type cap at `xxxLarge`: accepted for 1.0.
