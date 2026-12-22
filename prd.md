# PRD — Vinyl price checker (MVP)

Working name: **Sleeve Price**
Platform: iOS (iPhone), SwiftUI
Document version: 0.2 — 17 December 2026

---

## 1. Problem

At a flea market or second-hand shop I see a record and want to know right away what it costs on Discogs. Today that means opening Discogs, typing artist and title, picking the pressing and opening the marketplace. Existing apps are built for cataloguing a collection, not for a quick price check.

## 2. MVP goal

Go from a photo of the cover to the **real "from" price** on Discogs in a few seconds, with one tap to open the listings on Discogs.

Out of scope for the MVP:
- adding records to the collection or wantlist;
- showing individual listings inside the app (only the lowest price from the API);
- scraping Discogs pages (prohibited by the Discogs Terms of Service).

## 3. User and use case

A collector at a flea market, phone in one hand and record in the other. Little time, sometimes poor connectivity, doesn't want to type.

Scenario: they spot *The Beatles – Let It Be*. They open the app, frame the cover, take the photo. The app reads "The Beatles" and "Let It Be" and shows "14 vinyl copies for sale, from €25". They pick the pressing they are holding and tap "See listings on Discogs".

## 4. Flow

1. **Launch → camera.** The app opens straight into the camera. Camera permission is requested on first launch.
2. **Framing.** Framing guide for the cover, tap to focus, large shutter button, flash/torch, "pick from library", and a keyboard button "Type instead" (see 4.1).
3. **Capture.** The user takes the photo deliberately: no continuous recognition, so the record next to it is never read by mistake.
4. **Recognition (on-device).**
   - Vision `VNRecognizeTextRequest` (accurate level) reads the text on the cover.
   - In parallel, on the same photo, Vision `VNDetectBarcodesRequest` (symbologies: EAN-13, EAN-8, UPC-A, UPC-E) looks for a barcode. The user can photograph either the front cover or the back with the barcode: same shutter, no mode switch. The framing hint says "Cover or barcode".
   - **Barcode takes priority.** If a valid barcode is found, it is used for the search instead of the text. If the barcode search returns exactly one release, the Confirm query step is skipped and the app goes straight to the result for that release (its pressing is already known). If it returns several releases or none, the app falls back to the text chips, with a badge showing the barcode that was read.
   - Text lines are cleaned up: very short lines and noise (e.g. "STEREO", "LP", isolated catalogue numbers) are dropped.
5. **Confirm query.** Recognised words appear as editable chips (e.g. `The Beatles` `Let It Be`). The user can remove a chip, edit it, or type manually, then tap "Search". This is the safety net for covers with no text or stylised lettering.
6. **Search.**
   - With a barcode: `GET /database/search?barcode=...&type=release&format=Vinyl` (a barcode identifies a specific pressing, so the result screen highlights that pressing and still shows the master's other vinyl pressings below it).
   - Otherwise: `GET /database/search?q=<query>&type=master&format=Vinyl`.
   - If several masters match, the user picks from a short list (cover, title, artist, year).
7. **Result (master).**
   - Cover, artist, title, year.
   - **"N copies for sale, from €X"**: the minimum across the vinyl pressings loaded so far. While some are not loaded, the count line ends in "so far".
   - List of vinyl pressings (`GET /masters/{id}/versions?format=Vinyl`), each with country of pressing, year, label, catalogue number and its own "from €X" (`GET /marketplace/stats/{release_id}?curr_abbr=EUR`).
   - Pressing filters (via API): country of pressing, year, "for sale only".
   - Persistent note: "Lowest listed price. Shipping not included. Condition not guaranteed." While some pressings are not loaded it starts "Lowest price found so far."
8. **Open on Discogs.** Tapping a pressing or "See all listings" opens the Discogs marketplace page in `SFSafariViewController`, with seller-side filters already in the URL (minimum condition, ships from, currency) taken from Settings. There the user sees listings and shipping costs.
9. **Scan again.** A button returns to the camera.

### 4.1 Manual text search (secondary mode)

The camera stays the default, but the user can always skip it and type.

- **Entry points:** the keyboard button on the camera screen; "Type it instead" in the "couldn't read this cover" error state; the free-text field on the Confirm query screen.
- **Screen:** two optional fields, **Artist** and **Title**, plus an optional **Barcode / catalogue number** field (numeric keyboard for barcode). At least one field must be filled. Return key on the last field runs the search.
- **Search:** artist and title go to `GET /database/search` as `artist=` and `release_title=` (more precise than a single `q`), with `type=master&format=Vinyl`; a barcode uses `barcode=`, a catalogue number uses `catno=`. From there the flow is identical to steps 6–9.
- **Recent searches:** the last 10 typed searches are shown under the fields (stored locally, clearable) for quick repeat.
- **Remember the mode:** if the user last searched by typing, the app still opens on the camera (no hidden mode switch); the keyboard button is always one tap away.

**Why it matters for testing:** the iOS Simulator has no camera, so manual search is the main way to exercise the whole Discogs pipeline (search → master → pressings → stats → deep link) in the Simulator and in UI tests, independently of OCR quality. In debug builds, the manual search screen also accepts a pasted block of raw text and runs it through the same cleanup as the OCR output, to test the text-cleaning logic without a photo.

## 5. Settings

- Currency (default EUR) → `curr_abbr`
- Minimum media condition (default: any) → Discogs link only
- Ships from (default: any; e.g. Italy) → Discogs link only
- Preferred country of pressing (optional) → pressing filter via API
- Discogs account (optional): sign in with OAuth on discogs.com, see the username, sign out. The token stays in the Keychain. Every feature works without it.

Important: condition and seller country **cannot be filtered through the API**. They only apply on the Discogs page opened from the link.

## 6. What the Discogs API provides (checked on discogs.com/developers)

| Data | Endpoint | Notes |
|---|---|---|
| Search | `GET /database/search` | Filters: `q`, `type`, `format`, `year`, `country`, `barcode`… Requires authentication |
| Pressings of a master | `GET /masters/{id}/versions` | Filters: `format`, `label`, `released`, `country`; sorting |
| Real lowest price | `GET /marketplace/stats/{release_id}?curr_abbr=EUR` | `lowest_price`, `num_for_sale`, `blocked_from_sale`. The cheapest current listing, excluding shipping, no condition filter |
| Price suggestions | `GET /marketplace/price_suggestions/{id}` | Estimates; require an account with seller settings → **not in MVP** |
| List of listings for a release | — | **Does not exist** |

## 7. Technical notes

- Discogs credentials (consumer key/secret) are shipped in the app and called directly. No backend.
- Rate limit (60 requests/minute, shared by all guests; a signed-in user has their own 60): the result header comes from the search result, and the master is requested only for a scanned release or when the search result lacks the artist or cover. Call `stats` for the first 4 pressings (sorted by year), then for rows as they come on screen. Cache in memory per session. Retry once on HTTP 429.
- OCR is on-device only: photos never leave the phone.
- Error states: no text recognised, no results, no copies for sale, offline, rate limited. A guest who reaches the rate limit can sign in to Discogs from the message, and the failed request then runs again.
- Discogs attribution visible and compliant with the API Terms of Use (check the exact requirement).

## 8. Non-functional requirements

- From capture to price in under 5 s on a good connection.
- Usable one-handed; large touch targets.
- Light and dark mode.

## 9. Later (not in MVP)

- Image recognition of the cover artwork (not just text).
- Scan history.
- Wantlist and price alerts, built on the Discogs sign-in.
- Median of recent sales, if available in a permitted way.

## 10. Success metrics

- % of scans that reach a result without typing.
- Median time from capture to price.
- % of sessions that open the Discogs link.

## 11. Open risks

- Covers with no readable text → mitigated by editable chips, manual search and barcode.
- `lowest_price` may refer to a poor-condition or far-away copy → clear note plus link to filtered listings.
- Discogs marketplace URL parameters are not a documented API and may change → build them in a single place in the code, easy to update.
