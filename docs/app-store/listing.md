# App Store listing

Every App Store Connect field for Sleeve Price, ready to paste. Written on 2026-12-20 for 1.0 in #130, and updated for 1.1.

Limits come from Apple's [App information](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information) and [Platform version information](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information) pages, read on 2026-12-20. Counts are Unicode characters, and bytes where Apple counts bytes. Every text below is plain ASCII, so characters and bytes are equal. Check the limits again before each submission.

The optional Discogs sign-in (#57 and #58) is new in 1.1. The description, App Privacy and App Review texts below cover it.

The listing claims only what the app does. It names no feature from `prd.md` section 9: no artwork matching, no scan history, no wantlist and no sales history.

## Maintainer decisions

The maintainer decided these on 2026-12-20:

- Support URL: the About page, `https://sleeveprice.app/about/`, which links to info@sleeveprice.app.
- App Privacy: Data Not Collected. The reasoning is under [App Privacy](#app-privacy).
- EU Digital Services Act: not a trader. The reasoning is under [EU Digital Services Act](#eu-digital-services-act-trader-status).
- Pricing and availability: free, in every territory.

## Product page

### App name

Limit 30 characters, minimum 2. Count: 12.

```text
Sleeve Price
```

### Subtitle

Limit 30 characters. Count: 27.

```text
Vinyl prices from the cover
```

### Promotional text

Limit 170 characters. Count: 147. It can change at any time without a new version.

```text
Photograph a record cover or its barcode and see the lowest price on Discogs in seconds. Made for flea markets, record fairs and second-hand shops.
```

### Keywords

Limit 100 bytes. Count: 95. Comma separated, no spaces after the commas.

```text
vinyl,records,LPs,crate digging,pressing,barcode,collector,flea market,record store,album,value
```

Why these:

- They are the words collectors use: vinyl, records, LPs, crate digging, pressing, barcode, collector, flea market, record store, album and value.
- "Sleeve" and "price" are left out. They are in the app name, and the App Store already indexes the name, so repeating them wastes bytes. Apple also asks not to repeat the app name.
- "Discogs" is left out. Guideline 2.3.7 asks developers not to pack metadata with trademarked terms. The Discogs [Application Name and Description Policy](https://support.discogs.com/hc/en-us/articles/360009207054-Application-Name-and-Description-Policy) allows describing how an app works with Discogs, which the description does, but a keyword gives no context and reads as using the mark to rank. The description and subtitle already tell users the data comes from Discogs.
- "LP" alone is left out because Apple asks for keywords longer than two characters. "LPs" covers it.

### Description

Limit 4000 characters. Count: 1703. Plain text, no HTML.

```text
Sleeve Price tells you what a record costs on Discogs before you reach the till.

Take a photo of the cover or of the barcode on the back. The app reads the text and the barcode on your iPhone, finds the album on Discogs and shows how many vinyl copies are for sale and the lowest listed price.

HOW IT WORKS
- Photograph the front cover or the barcode. One shutter does both.
- Check the words read from the cover. Edit or remove them, then search.
- Pick the album when more than one matches.
- See the lowest price across all vinyl pressings, then each pressing with its country, year, label, catalogue number and its own lowest price.
- Filter the pressings by country of pressing and year, or show only those for sale.
- Open the listings on Discogs to compare condition, sellers and shipping.

A barcode finds the exact pressing, so the app goes straight to its price.

TYPE INSTEAD
No readable cover? Type the artist and title, a barcode or a catalogue number. Your last 10 searches stay one tap away.

SETTINGS
- Show prices in one of 12 currencies.
- Set a minimum media condition and a ships-from country for the listings you open on Discogs.
- Choose a preferred country of pressing to filter the pressings straight away.

PRIVATE
Photos are read on your iPhone and never uploaded. Sleeve Price needs no account and has no ads, no analytics and no tracking. Searches go straight from your iPhone to Discogs.

The price shown is the lowest listed price. Shipping is not included and condition is not guaranteed.

Sleeve Price is free and open source.

This application uses Discogs' API but is not affiliated with, sponsored or endorsed by Discogs. 'Discogs' is a trademark of Zink Media, LLC.
```

Where each claim comes from:

| Claim | Code |
|---|---|
| Cover and barcode from one shutter | `SleevePrice/Features/Camera/CameraView.swift`, hint "Cover or barcode" |
| Words read from the cover can be edited | `SleevePrice/Features/ConfirmSearch/ConfirmSearchView.swift` |
| A barcode with one release goes straight to the result | `SearchRouting.route` in `SleevePrice/App/` |
| Pressing details and per-pressing price | `SleevePrice/Features/Result/PressingListView.swift`, `ResultModel.swift` |
| Filters: country of pressing, year, "For sale only" | `PressingListView.swift` |
| 12 currencies | `SleevePriceKit/Sources/SleevePriceKit/Pricing/Currency.swift` |
| Condition and ships-from apply on Discogs | `SleevePrice/Features/Settings/SettingsView.swift`, group "When opening Discogs" |
| Preferred country presets the country filter | `ResultModel.swift`, when the master has pressings from that country |
| Last 10 searches | `SleevePrice/Features/SearchByText/RecentSearchesStore.swift` |
| Price note | `ResultHeaderView.swift`: "Lowest listed price. Shipping not included. Condition not guaranteed." While some pressings have no price yet: "Lowest price found so far. Shipping not included. Condition not guaranteed." |
| Non-affiliation notice | Required by the Discogs API terms, see `docs/discogs-terms.md` |

## Categories

- Primary: Utilities. The app is a quick tool for one task, checking a price, and it does not play or manage music.
- Secondary: Music. People who browse Music are the record collectors the app is for.

Shopping was considered for the primary category. The app sells nothing and has no checkout, and it hands off to Discogs for buying, so Utilities describes it better.

## URLs

| Field | Value | Required |
|---|---|---|
| Support URL | `https://sleeveprice.app/about/` | Yes |
| Marketing URL | `https://sleeveprice.app` | No |
| Privacy Policy URL | `https://sleeveprice.app/privacy/` | Yes |

Apple asks that the support URL lead to contact information. The About page links to info@sleeveprice.app and to Mastodon.

## Version information

| Field | Value |
|---|---|
| Version | 1.1 |
| Build | 3 |
| Copyright | `2026 Andrea Grandi` |

App Store Connect adds the copyright symbol. The name matches `LICENSE`.

What's New is limit 4000 characters. The text is the version's section of `CHANGELOG.md`. Count: 560.

```text
- Sign in to your Discogs account from Settings. It is optional, and it means other people's searches no longer slow yours down.
- When Discogs is busy, you can sign in from the message and your search continues at once.
- Searches ask Discogs for less, so you are less likely to have to wait when many people use the app at once.
- With "For sale only" on, the app no longer repeats a failed request over and over. It shows what went wrong and lets you try again.
- While prices are still loading, the app says that the price shown is the lowest found so far.
```

## Pricing and availability

- Price: free. No in-app purchases and no subscriptions.
- Availability: every territory.
- The Discogs terms forbid charging for features that use data Discogs gives away free. Read `docs/discogs-terms.md` again before adding a price.

## App Privacy

Answer in App Store Connect: "No, we do not collect data from this app." The product page then shows "Data Not Collected".

### Apple's definition

From [App privacy details](https://developer.apple.com/app-store/app-privacy-details/), read on 2026-12-20:

- Collect means transmitting data off the device in a way that lets the developer or its third-party partners access it for longer than needed to service the request in real time.
- Third-party partners are analytics tools, advertising networks, third-party SDKs and other external vendors whose code the developer added to the app.
- Data processed only on the device is not collected.
- Developers are not responsible for disclosing data collected by Apple.

### Search text sent to Discogs

When the user confirms a search, the app sends the artist and title, the cleaned words read from the cover, a barcode or a catalogue number to `https://api.discogs.com`. `DiscogsClient` in `SleevePriceKit/Sources/SleevePriceKit/Discogs/DiscogsClient.swift` sends the request straight from the iPhone. The request carries the app's Discogs consumer key and a `User-Agent` of `SleevePrice/<version> +https://github.com/andreagrandi/sleeve-price`. A guest's request carries no user ID, device ID or account.

A user who chooses to sign in to Discogs does so on discogs.com, in the system sign-in sheet. The app then holds an access token and the username in the Keychain, on this device only. It signs that user's requests with the token, so Discogs knows which account sent them. The token goes to `api.discogs.com` only, and the developer never receives the token or the username.

This is not collection under Apple's definition, for these reasons:

1. The developer never receives the text. The app has no backend, and nothing in the code sends data anywhere except the Discogs API and Discogs image hosts.
2. Discogs is not a third-party partner in Apple's sense. The app contains no Discogs code or SDK. Discogs is the service the user asks for prices, as a weather app asks a weather service for a forecast.
3. The text is used only to answer the request in real time. The app does not ask Discogs to store it, and the developer has no access to anything Discogs logs.

The privacy page says the same and points users to the Discogs privacy policy for those requests.

### Each data type

| Data type | Answer | Reason in the code |
|---|---|---|
| Photos or Videos | Not collected | Vision reads covers and barcodes on the device. Photos are never uploaded or saved. `CameraView.swift`, `SleevePriceKit/Sources/SleevePriceKit/Recognition/`. The picker uses `PhotosPicker`, which gives the app only the chosen photo. |
| Search History | Not collected | Search text goes to Discogs only, as explained above. The last 10 searches stay in `UserDefaults` on the device, in `RecentSearchesStore.swift`. Data stored only on the device is not collected. |
| Other User Content | Not collected | No free text leaves the device except search text. |
| Contact Info, Contacts, Location, Health and Fitness, Financial Info, Sensitive Info | Not collected | The app has no account of its own and asks for no permission except the camera. |
| Identifiers | Not collected | The app creates no user or device ID and uses no advertising identifier. The Discogs username and token of a signed-in user stay in the Keychain, in `AccountStorage.swift`, and the token goes only to Discogs. |
| Purchases | Not collected | No in-app purchases. |
| Usage Data | Not collected | No analytics code. |
| Diagnostics | Not collected | No crash reporting SDK. Crash reports and App Store metrics that users share with developers come from Apple, and Apple says developers need not disclose data Apple collects. |
| Browsing History | Not collected | Discogs pages open in `SFSafariViewController`, which shares nothing with the app. |
| Surroundings, Body | Not collected | The camera photographs a cover. The app does no environment, hand or head tracking. |
| Other Data Types | Not collected | Nothing else leaves the device. |

Tracking: no. The app links no data with third-party data and has no tracking domains.

### Agreement with the app and the site

- `SleevePrice/PrivacyInfo.xcprivacy` declares `NSPrivacyTracking` false, no tracking domains and no collected data types.
- `website/src/pages/privacy.astro`, last updated December 21, 2026, says photos stay on the iPhone, searches go straight to Discogs, settings and recent searches stay on the device, the Discogs sign-in is optional and stays in the Keychain, and the app has no account of its own, analytics, ads or tracking.

If a later version adds scan history sync, analytics or crash reporting, change all three in the same pull request: this answer, the privacy manifest and the privacy page.

## Age rating

Expected result: 4+. Every answer below is None or No.

The descriptors come from Apple's [Age ratings values and definitions](https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions), read on 2026-12-20, which uses the OS 26 rating scale of 4+, 9+, 13+, 16+ and 18+. The page carries no date and does not mark any descriptor as added in 2026. Answer the questionnaire in App Store Connect from the facts here. If it asks a question that is not in this list, add the question and its answer to this section before submitting.

### In-app controls

| Question | Answer | Reason |
|---|---|---|
| Parental Controls | No | The app has no parental controls. |
| Age Assurance | No | The app does not check the user's age. |

### Capabilities

| Question | Answer | Reason |
|---|---|---|
| Unrestricted Web Access | No | The app has no browser. It opens only discogs.com master, release and marketplace pages built in `SleevePriceKit/Sources/SleevePriceKit/Links/`, plus the site, source code, privacy and author links in About, each in `SFSafariViewController`. The user cannot type an address. |
| User-Generated Content | No | Users cannot post or share content in the app. |
| Social Media | No | No profiles, feeds or following. |
| Social Media Disabled for Users Under 13 | No | No social media. |
| Messaging and Chat | No | No messaging. |
| Shared Location | No | The app does not read or share location. |
| Advertising | No | No ads. |

### Mature themes

| Question | Answer |
|---|---|
| Profanity or Crude Humor | None |
| Horror/Fear Themes | None |
| Alcohol, Tobacco, or Drug Use or References | None |
| Dating and Relationships | None |

Album titles and cover art come from Discogs. The app shows them only after the user searches for that record, as a store or catalogue would, so they are not app content to rate.

### Medical or wellness

| Question | Answer |
|---|---|
| Medical or Treatment Information | None |
| Health or Wellness Topics | None |

### Sexuality or nudity

| Question | Answer |
|---|---|
| Mature or Suggestive Themes | None |
| Sexual Content or Nudity | None |
| Graphic Sexual Content and Nudity | None |

### Violence

| Question | Answer |
|---|---|
| Cartoon or Fantasy Violence | None |
| Realistic Violence | None |
| Prolonged Graphic or Sadistic Realistic Violence | None |
| Guns or Other Weapons | None |

### Chance-based activities

| Question | Answer | Reason |
|---|---|---|
| Gambling | No | No real-money gambling. |
| Simulated Gambling | None | |
| Contests | None | |
| Loot Boxes | No | No purchases of any kind. |

### Age category

- Made for Kids: Not Applicable. The app is for adult collectors and opens Discogs marketplace pages.
- Override to Higher Age Rating: no.
- Age Suitability URL: leave empty.

## Content rights

Question: does the app contain, show or access third-party content? Answer: Yes.

Question: do you have all the rights needed to use it? Answer: Yes.

Reason: the app shows Discogs data, meaning album titles, artists, pressing details, prices and cover images, through the Discogs API under the [API Terms of Use](https://support.discogs.com/hc/en-us/articles/360009334593-API-Terms-of-Use), last updated 27 May 2025. The app meets the terms as `docs/discogs-terms.md` describes:

- "Data provided by Discogs" next to the data, linked to the discogs.com page, in `ResultHeaderView.swift`.
- The non-affiliation notice in Settings, in `DiscogsAttributionView.swift`, and at the end of the description above.
- Prices kept in memory only, and cover images cached for at most 6 hours.
- No Discogs logo, and no Discogs data sent to anyone else.

The marketing screenshots show only the fictional album from #134, never real covers.

## Export compliance

The app uses only encryption that is exempt from export documentation: HTTPS through `URLSession`, which uses the encryption built into iOS. It contains no encryption code of its own.

`Config/Info.plist` sets `ITSAppUsesNonExemptEncryption` to false, added in #127, so App Store Connect does not ask the encryption questions for each build. No documentation upload is needed. The French encryption declaration does not apply because the app does not use encryption beyond what iOS provides.

## EU Digital Services Act trader status

Answer: "This is not a trader account" for the account, and not a trader for this app.

Apple's [trader requirements](https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements), read on 2026-12-20, leave the choice to the developer. A trader acts for purposes of a trade, business, craft or profession. Apple lists revenue from the app, commercial promotion, VAT registration and business purpose as signs of a trader, and says a hobbyist with no intent to commercialise may not be one.

Why not a trader:

- The app is free, with no in-app purchases, subscriptions or ads.
- The source is public under the MIT licence.
- It is published under an individual account, not a company.

What a trader would have to do: give a phone number, an email and an address or P.O. box, verify them with Apple, and certify that the app follows EU law. Apple then shows the address, phone and email on the product page in all 27 EU countries.

What declaring non-trader means: no contact details are shown, and Apple tells EU users that EU consumer rights do not apply to contracts between them and the developer. The app stays available in the EU.

Revisit this choice before charging for the app, adding ads or in-app purchases, or moving it to a company account.

## App Review information

- Sign-in required: no. Guideline 2.1(a) asks for demo account details when an app includes a login, so create a Discogs account only for App Review and enter it in App Store Connect. Never put its password in this repository.
- Guideline 4.8 asks apps that use a third-party login for the user's primary account to offer another login too. The app has no account of its own, and the Discogs login only connects the user to Discogs, as a client of that service.
- Contact: Andrea Grandi, info@sleeveprice.app. Enter the phone number in App Store Connect only, in international format with a leading "+". It does not go in this repository.

### Review notes

Limit 4000 bytes. Count: 1998.

```text
No account or sign-in is needed. Every feature is available from the first launch.

Optional sign-in: Settings > Sign in to Discogs opens discogs.com in the system sign-in sheet and connects the user's existing Discogs account. It only gives them their own Discogs request limit. The app offers the same sign-in when the shared request limit is reached. The app has no accounts of its own. Settings > Sign out deletes the token from the device.

What the app does: it reads a record cover or barcode on the device with the Vision framework, turns the text into a Discogs search, and shows the lowest listed price across the vinyl pressings of the album, with a link to the listings on discogs.com.

Testing without a record:
1. Launch the app. Allow or deny camera access, both work.
2. Tap "Type instead" under the camera.
3. Enter Artist "The Beatles" and Title "Let It Be", then tap "Search on Discogs".
4. Pick "The Beatles - Let It Be" from 1970 in the list of albums. Two albums have that name, and either one works.
5. The result screen shows the number of copies for sale, the lowest price and the list of pressings. Tap a pressing or "See listings on Discogs" to open the Discogs listings in Safari.

Sample barcode: type 602438310364 in the "Barcode or catalogue no." field and tap "Search on Discogs". Discogs returns one release, The Beatles - Let It Be (2021, US), so the app opens its result screen directly.

Camera: used only to photograph a cover or barcode when the user taps the shutter. Text and barcode recognition run on the device. Photos are never uploaded or saved. The photo library button opens the system photo picker, so the app never asks for library access.

Data: prices and pressings come from the public Discogs API, called straight from the device. The app has no backend, analytics or ads. It shows "Data provided by Discogs" next to the data and the Discogs non-affiliation notice in Settings > Discogs attribution.

Contact: Andrea Grandi, info@sleeveprice.app
```

### Checks behind the notes

Run on 2026-12-20 against the live Discogs API with the app's credentials:

- `GET /database/search?barcode=602438310364&type=release&format=Vinyl` returned exactly 1 release: 20801179, The Beatles - Let It Be, 2021, US, master 24212. `GET /marketplace/stats/20801179?curr_abbr=EUR` returned 5 copies for sale from 33.61 EUR. The barcode is the one in `SleevePriceKit/Tests/SleevePriceKitTests/Fixtures/Discogs/`.
- `888837168618`, the barcode #128 found, returned 10 releases, so it would show a list instead of one result.
- `GET /database/search?artist=The Beatles&release_title=Let It Be&type=master&format=Vinyl` returned 10 masters. Two are titled "The Beatles - Let It Be" from 1970, ids 24212 and 54533. Either one leads to a result with prices.

Run the barcode search again before submitting. Discogs data changes, and a second release with the same barcode would turn the direct result into a list.
