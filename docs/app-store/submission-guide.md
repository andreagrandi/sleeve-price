# App Store submission guide

Steps from an empty App Store Connect to "Submit to App Review", for Sleeve Price on iPhone. Checked on 2026-12-20, when version 1.0 build 1 went through every step and was submitted.

App Store Connect changes its labels and requirements several times a year. Read each linked Apple page again before every new version, and update this guide when a step no longer matches.

Values to paste come from [listing.md](listing.md). Screenshots come from [screenshots/](screenshots/). The App Review audit is in [review-audit.md](review-audit.md).

## Before you start

Do not submit until every box is ticked.

- [ ] No High finding is open in [review-audit.md](review-audit.md). The upload blockers were fixed in #127 and checked in #128.
- [ ] The privacy page is live at https://sleeveprice.app/privacy/ and matches the App Privacy answers in `listing.md`. Published in #120, kept current in #128.
- [ ] `PrivacyInfo.xcprivacy` is in the Release `.app` bundle. Added in #121, checked in finding 8 of the audit.
- [ ] The marketing screenshots and the website show only the fictional album from #134, never real covers.
- [ ] The app icon and splash are final. The audit, finding 10, checked the icon. Replace both before the first release if the maintainer has new artwork.
- [ ] The listing and review notes in `listing.md` describe the build you upload. Signed off in #130.

## 1. Requirements

1. An active [Apple Developer Program](https://developer.apple.com/programs/) membership. Check it in the [developer account](https://developer.apple.com/account) under Membership details.
2. The Xcode version from [Upcoming requirements](https://developer.apple.com/news/upcoming-requirements/). On 2026-12-20 that was Xcode 26 or later with the iOS 26 SDK. From April 2027 uploads need Xcode 27 or later with the iOS 27 SDK. Xcode 27.3 needs macOS 26.6 or later, so update macOS first if the Mac App Store does not offer the Xcode update.
3. `Config/Secrets.xcconfig` with `DISCOGS_CONSUMER_KEY` and `DISCOGS_CONSUMER_SECRET`, copied from `Config/Secrets.example.xcconfig`. Release builds stop if the keys are empty.

Check: `xcodebuild -version` prints the expected Xcode, and a Release build runs the "Check Discogs credentials (Release only)" phase without error.

## 2. Bundle ID and app record

Apple: [Register an App ID](https://developer.apple.com/help/account/identifiers/register-an-app-id/), [Add a new app](https://developer.apple.com/help/app-store-connect/create-an-app-record/add-a-new-app).

The record exists. Its values are:

| Field | Value |
|---|---|
| Platform | iOS |
| Name | Sleeve Price |
| Primary language | English (U.K.) |
| Bundle ID | `it.andreagrandi.sleeveprice` |
| SKU | `sleeveprice-ios` |
| Apple ID | 6848826272 |

The bundle ID is all lowercase. `PRODUCT_BUNDLE_IDENTIFIER` in `SleevePrice.xcodeproj` must match it exactly, as it does since #131. The bundle ID of a record cannot change after a build is uploaded.

To create a record for another app: Apps, the "+" button, New App, then fill in the fields above.

Check: Apps shows Sleeve Price, and App Information shows the bundle ID above.

## 3. Agreements, tax and banking

Apple: [Sign and update agreements](https://developer.apple.com/help/app-store-connect/manage-agreements/sign-and-update-agreements).

A free app needs only the Free Apps agreement, which every member accepts when joining the program. The Paid Apps agreement, tax forms and bank details are needed only to charge for the app or sell in-app purchases. Sleeve Price is free, so skip them.

Check: Business shows the Free Apps agreement as Active.

## 4. Archive, validate and upload

Apple: [Upload builds](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds).

1. Set the version and build number in the SleevePrice target, General tab: Version (`MARKETING_VERSION`) and Build (`CURRENT_PROJECT_VERSION`). Version 1.0 used build 1. Every upload needs a new build number.
2. In Xcode, choose "Any iOS Device (arm64)" as the run destination.
3. Product, Archive. The archive uses the Release configuration.
4. In the Organizer, select the archive and click Validate App. Keep the defaults.
5. Click Distribute App, choose App Store Connect, then Upload. Keep the defaults.

Result on 2026-12-20: validation and upload passed with one warning, "SDK version issue", saying that from April 2027 apps must be built with the iOS 27 SDK. The warning does not block an upload before that date.

Common upload errors:

| Error | Fix |
|---|---|
| No suitable application records were found | The bundle ID in the project does not match the record. Compare it with step 2, including case. |
| The bundle version must be higher than the previously uploaded version | Raise the build number. |
| Missing purpose string in Info.plist | Add the usage description for the API named in the error. The app needs only `NSCameraUsageDescription`. |
| ITMS-90683 about photo library APIs | Something references `PHPhotoLibrary`. The audit, finding 7, shows how to check with `nm -u`. |
| Invalid Swift support, or an SDK error | Build with the Xcode version from step 1. |
| Missing export compliance | `ITSAppUsesNonExemptEncryption` must be `false` in `Config/Info.plist`. |

Check: TestFlight, Build Uploads shows the build as Processing, then the build shows "Ready to Submit" after about 10 to 30 minutes. Apple also sends an email.

## 5. Test on a device through TestFlight

Apple: [Invite internal testers](https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers).

1. TestFlight, Internal Testing. The group "Internal" exists, with the account holder as tester and automatic distribution on. To create it again: the "+" next to Internal Testing, name it, keep "Enable automatic distribution", then Invite Testers and pick the account.
2. Install the build from the TestFlight app on the iPhone.
3. Run the path from finding 13 of the audit: capture a cover, typed search, the result, the Discogs link, Settings and About.

Check: the build shows an install in the Internal group, and the path above works.

## 6. App information, privacy and compliance

Use the answers in [listing.md](listing.md).

1. App Information. Apple: [App information](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information).
   - Subtitle from `listing.md`.
   - Category: Utilities, then Music.
   - Content Rights, Edit: "Yes, it contains, shows, or accesses third-party content, and I have the necessary rights".
   - Age Ratings, Set Up Age Ratings: seven steps. Answer No or None to every question, as `listing.md` lists them, then keep "Not Applicable" in step 7. The calculated rating must be 4+.
   - Save.
2. App Privacy. Apple: [Manage app privacy](https://developer.apple.com/help/app-store-connect/manage-app-information/manage-app-privacy).
   - Privacy Policy, Edit: `https://sleeveprice.app/privacy/`.
   - Get Started: "No, we do not collect data from this app".
   - Publish, then confirm.
3. Pricing and Availability. Apple: [Set a price](https://developer.apple.com/help/app-store-connect/manage-app-pricing/set-a-price-for-an-app).
   - Add Pricing: base country United States, price $0.00, Next, Confirm.
   - Set Up Availability: All Countries or Regions, Next, Confirm.
   - Save.
4. App Compliance. Apple: [EU trader requirements](https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements).
   - Digital Services Act: the account is a non-trader, as `listing.md` explains.
   - Security Assessment, China mainland: Add Info, "No". The app has no end-to-end encrypted messaging and no AI-generated content.
   - AI Generated or Synthetic Content, China mainland: Add Info, "No".
   - Regulated Medical Devices: nothing to declare. It applies only to medical or health apps.
5. Export compliance needs no action. `ITSAppUsesNonExemptEncryption` is `false`, so App Store Connect asks no encryption question for the build.

Check: App Privacy shows "Data Not Collected" with a published date. App Compliance shows both China items as Active. App Information shows the age rating as 4+.

## 7. Screenshots

Apple: [Screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications).

App Store Connect requires the "iPhone with Dynamic Island (medium display)" size, which is the 6.1-inch and 6.3-inch iPhone at 1206x2622, and uses that set for every other iPhone size. The 6.9-inch size is optional.

1. Scale the 6.9-inch set in `screenshots/6.9-inch/` down to 1206x2622, as the README describes.
2. On the version page, App Previews and Screenshots, then View All Sizes in Media Manager.
3. Upload the 8 files in name order to "iPhone with Dynamic Island (medium display)".

Check: the slot shows 8 of 10 screenshots, in the order listed in [README.md](README.md).

## 8. Version page

On Distribution, iOS App, the version in "Prepare for Submission":

| Field | Value from `listing.md` |
|---|---|
| Promotional Text | Promotional text |
| Description | Description |
| Keywords | Keywords |
| Support URL | `https://sleeveprice.app/about/` |
| Marketing URL | `https://sleeveprice.app` |
| Copyright | `2026 Andrea Grandi` |
| Build | Add Build, pick the build from step 4 |
| Sign-in required | Unticked. It is ticked by default. |
| Contact Information | First name, last name, email from `listing.md`. Type the phone number in App Store Connect only, with a leading "+". The field is required and only App Review sees it. |
| Notes | Review notes |

Click Save. The page refuses to save while a required field is empty and marks it in red.

Check: the Save button changes to Saved, and "Add for Review" is enabled.

## 9. Release method

Under App Store Version Release, choose "Manually release this version" for the first release. The app then waits after approval until you click "Release This Version", so the website link and any announcement can go out together.

Versions 1.1 and 1.2.0 use automatic release. Apple publishes the update as soon as it approves the version. Phased release spreads an update over 7 days for users with automatic updates on. It does not apply to a first release.

## 10. Submit for review

Apple: [Submit an app](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-app).

1. Click "Add for Review" on the version page. Choose a draft or create one. The version stays in "Ready for Review" until you submit the draft.
2. Check the version and build in the draft. Click "Submit for Review" to send it to Apple.

Check: the version status changes to "Waiting for Review".

What happens next:

- The status moves to "In Review", then to "Pending Developer Release" with manual release, or to "Rejected". Apple sends an email for each change. Most reviews finish within one or two days.
- While waiting, text fields can still change. To change the build, remove the version from review first.
- A rejection appears under General, App Review, with the guideline and a message. Reply there if the reviewer misunderstood, for example by pointing to the review notes. If the build must change, fix it, upload a new build number, attach it and submit again.

## 11. After approval

1. Click "Release This Version" on the version page.
2. Copy the App Store link from App Information, "View on App Store". It has the form `https://apps.apple.com/app/id6848826272`.
3. Set `APP_STORE_URL` in `website/src/config.ts` to that link.
4. Open a pull request. Cloudflare Workers Builds deploys the website from `master` after merge.

Check: https://sleeveprice.app shows the App Store badge and the link opens the app.

## Each new version

1. Read every Apple page linked here again, and update this guide.
2. Raise the version or the build number.
3. Repeat steps 4 to 10. App information, privacy, pricing and compliance carry over, but check them against the new build.
4. Fill in "What's New in This Version", which App Store Connect shows from the second version on. The text is in `listing.md`.
