# Discogs API terms that apply to Sleeve Price

Read on 2026-12-19 from the [API Terms of Use](https://support.discogs.com/hc/en-us/articles/360009334593-API-Terms-of-Use), last updated 27 May 2025, and the [Application Name and Description Policy](https://support.discogs.com/hc/en-us/articles/360009207054-Application-Name-and-Description-Policy), effective 11 December 2019.

Read both pages again before each release. Discogs can change the terms without notice.

## Attribution next to the data

> In addition, You must display the following notice directly next to any data You use from the Discogs API: "Data provided by Discogs." The notice must include a hyperlink to the discogs.com page that includes the data. The link back must not use any mechanism that prevents passing along search engine ranking credit to that page, such as 'nofollow'.

What the app does: the result screen shows "Data provided by Discogs" under the album, and the line opens the master's page on discogs.com, or the release's page when there is no master. The app opens links in a Safari view, so there is no `nofollow`.

## Non-affiliation and trademark notice

> We require You to display the following notice prominently on Your application and any other public-facing use of Our API and the Content that You create: "This application uses Discogs' API but is not affiliated with, sponsored or endorsed by Discogs. 'Discogs' is a trademark of Zink Media, LLC." This notice may be included in Your terms and conditions or usage documentation.

What the app does: the Discogs attribution page in Settings shows this notice word for word. The App Store description must carry it too.

## App name and description

The policy allows describing how an app works with Discogs, and app names in the form "<unique name> for Discogs". It does not allow names that combine "Discogs" with other words, names or logos that imitate Discogs marks, or making the Discogs marks the most prominent part of the app.

What the app does: the name "Sleeve Price" does not use the Discogs mark. Screenshots and the description may say the app shows Discogs data, but must not use the Discogs logo or suggest a partnership.

## Logo

The terms do not require a Discogs logo next to the data. The naming policy counts the logo as a Discogs mark, so the app does not show it.

## Data freshness and caching

> You may not display in any format or to any audience the Content if it is more than six (6) hours older than the information on Our online properties or applications and applications. You may not cache or store the Content longer than is necessary to provide a service to Your application's users.

What the app does: it fetches prices and pressings when the user opens a result and keeps them in memory only. Recent searches store the search text, not Discogs data.

Cover images are the one exception. The app keeps them in memory and in the Caches folder so they do not download again on every screen. An entry older than six hours is deleted and downloaded again, and the system can clear the Caches folder at any time.

## Marketplace data and commercial use

Prices and listings are "Marketplace Data", which the terms class as Restricted Data. Restricted Data may not be transferred to third parties or used for any commercial purpose. Commercial use of the API is otherwise generally allowed, but the terms prohibit charging for features that use Discogs data Discogs gives away free, and using the data to drive traffic to non-Discogs sites.

What the app does: it shows Discogs prices to the user and links only to discogs.com. It sends no Discogs data anywhere else. Charging for the app, or adding ads, needs a fresh read of these clauses first.

## Recent sales and median price

Checked on 2026-12-20 for #62, against the [API documentation](https://www.discogs.com/developers) and the [API Terms of Use](https://support.discogs.com/hc/en-us/articles/360009334593-API-Terms-of-Use), last updated 27 May 2025.

Answer: there is no permitted source. No documented endpoint returns sales history, sold counts or a median sale price for a release, and the terms class sales history as restricted Marketplace Data.

What the documented endpoints return:

- `GET /marketplace/stats/{release_id}` returns `lowest_price`, `num_for_sale` and `blocked_from_sale`. The documentation says these values reflect "the state of the release in the marketplace currently". They describe current listings, not past sales.
- `GET /marketplace/price_suggestions/{release_id}` returns one suggested price per condition grade. It needs an authenticated user who has filled in seller settings, and it does not say the values come from past sales.
- `GET /releases/{release_id}` returns `lowest_price` and `num_for_sale` for current listings, and community data such as `have`, `want` and the rating. It has no sales fields.
- `GET /marketplace/orders` returns only "the authenticated user's orders", so it cannot show what other people paid.
- The only median in the documentation is `GET /users/{username}/collection/value`, which returns the minimum, median and maximum value of a user's own collection and needs the collection owner's authentication. It is not a sale price for a release.

What the terms say:

- The terms list "sales history" among the examples of Marketplace Data, which is Restricted Data.
- The terms forbid accessing "undocumented functionality" of the API.
- The terms forbid automated systems that "access, analyze, or scrape" Discogs properties in a way the terms do not allow, unless Discogs authorises it in writing.

The sales statistics on discogs.com release pages are not part of the API, so reading them from the app would be scraping. A median of recent sales therefore stays out of the app unless Discogs documents an endpoint for it or gives written permission.

## Consumer key and secret

Checked on 2026-12-20 for #128, against the API Terms of Use last updated 27 May 2025.

The terms do not require the consumer key or secret to stay confidential, and do not forbid shipping them in a client app. They do require developers to "comply with Our security requirements", and they forbid circumventing the API's security features or rate limits, for example by creating extra keys.

What the app does: it ships the key and secret in its `Info.plist`, as `prd.md` decided. If someone abuses the key, register a new one and ship an update.
