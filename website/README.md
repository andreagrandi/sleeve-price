# Website

The site at https://sleeveprice.app. See the main README for how to run, build and deploy it.

## Preview and approve an English guide

Edit a [guide draft](src/guides/articles/) in Markdown. The fields at the top supply the opening answer, app tip and search preview. Compare the result with the [dated search briefs](guide-search.md).

Run these commands from `website/` and open `/guides/` on the local server. To review a single draft alongside approved articles, replace `all` in both commands with its filename without `.md`. Rebuild after edits.

```sh
GUIDE_PREVIEW=all npm run build
GUIDE_PREVIEW=all npm run preview -- --host 127.0.0.1
```

The preview writes to `.guide-preview/`. Its guide pages carry `noindex` and stay out of the sitemap. Keep this directory local. Cloudflare serves `dist/`.

Add each approved article's filename without `.md` to `approvedGuideSlugs` in [astro.config.mjs](astro.config.mjs). Run `node --test` and `npm run build` without `GUIDE_PREVIEW`. The public build includes only approved articles. The first approval adds the index and menu links in both languages. The Italian link says "Guide in inglese". Check each article, its artwork and the sitemap in `dist/` before release.

## English and Italian pages

The [homepage search notes](homepage-search.md) record the search results, Search Console checks and preview copy for `/` and `/it/`. After `npm run build`, check that each homepage in `dist/` links to itself as canonical and lists both languages as alternates.

The [navigation paths](src/navigation.ts) pair each English page with its Italian version. Open each route directly on a phone and a desktop. Check that the header and footer keep the current language and that switching languages takes you to the same page. On the homepages, follow the link to the steps. Italian pages use [Apple's Italian badge](https://tools.applemediaservices.com/api/badges/download-on-the-app-store/black/it-it).

## App Store campaigns

The badges and footer link use the campaign for the current page in [src/config.ts](src/config.ts). The homepages use `web_home_en` and `web_home_it`. Each guide and the index have their own campaign. The site passes no visitor identifiers to Apple.

When adding a guide, map its path to a unique campaign name in `appStoreCampaigns`. All [campaign links](https://developer.apple.com/help/app-store-connect-analytics/acquisition/campaign-links/) share the provider token `pt=128697439` and `mt=8`. Only the campaign name in `ct` changes. Pages without a campaign use the plain `APP_STORE_URL`.

The two 1200 by 630 pixel previews in `public/images/home-en.png` and `public/images/home-it.png` use the fictional Low Tide Radio sleeve from `public/images/screens/camera.webp`. The example price comes from `public/images/screens/result.webp`.

## Search and crawler access

On 30 December 2026, before the redirect, a public GET returned 200 for `/`, `/about/`, `/privacy/` and `/resources/` on `https://sleeveprice.app`. The same check returned 200 for `https://www.sleeveprice.app/resources/?ref=check`. Both `/sitemap.xml` and `/sitemap-index.xml` returned 404.

Both hosts returned 200 for `/robots.txt`. Cloudflare confirmed that it served the Content Signals Policy as comments only. We saw no `User-agent`, `Disallow`, `Content-Signal` or `Sitemap` directives. The [Cloudflare policy](https://developers.cloudflare.com/bots/additional-configurations/managed-robots-txt/) by itself sets no preferences. When Cloudflare generates managed rules, it prepends them to an existing file that returns 200. Our file adds only the sitemap location. Leave training preferences and edge blocks in place.

Cloudflare classified the following requests as search engine crawlers from 2 through 29 December 2026, in UTC. These are HTTP status codes. Unknown means the report showed no matching evidence.

| Crawler | sleeveprice.app | www.sleeveprice.app |
| --- | --- | --- |
| Googlebot | 200 on `/` and `/robots.txt` | 200 on `/`, `/privacy/` and `/robots.txt` |
| Bingbot | 200 on `/` and `/robots.txt` | Unknown |
| OAI-SearchBot | 200 on `/robots.txt`. Page access unknown. | 200 on `/robots.txt`. Page access unknown. |

Separate tests on 30 December sent the user-agent strings `Googlebot`, `bingbot` and `OAI-SearchBot` from a local machine. All three got 200 for `/robots.txt`, `/` and `/resources/` on the main host. These simulations do not prove that the crawlers fetched or indexed those pages.

[Google's search guidance](https://developers.google.com/search/docs/fundamentals/ai-optimization-guide) calls for crawlable links, indexable pages and content eligible for snippets. [OpenAI distinguishes three uses](https://developers.openai.com/api/docs/bots). OAI-SearchBot serves search, ChatGPT-User fetches pages on a user's request and GPTBot collects training data. A fetch alone tells us nothing about a visit or a download.

### Redirect www

Keep both custom domains in `wrangler.jsonc`. Cloudflare's [static asset redirects](https://developers.cloudflare.com/workers/static-assets/redirects/) cannot match a hostname. A [Single Redirect](https://developers.cloudflare.com/rules/url-forwarding/single-redirects/create-api/) on the `sleeveprice.app` zone handles www before the request reaches the site. The site build does not install or update this rule.

On 30 December 2026 we installed [the www rule](cloudflare/www-redirect.json) in the `http_request_dynamic_redirect` phase. A GET for `https://www.sleeveprice.app/resources/?ref=check` returned a single 301 to `https://sleeveprice.app/resources/?ref=check`, then 200. The same check preserved encoded spaces and repeated query parameters. Compare the live rule with the file from this directory using the Cloudflare CLI.

```sh
cf rulesets entrypoint get http_request_dynamic_redirect --zone sleeveprice.app
cf bot-management get --zone sleeveprice.app
```

If you need to restore the rule, first check whether the phase already has a ruleset. Update an existing rule in place or append the rule to that ruleset. Only create a ruleset if the phase has none. Use `--validate-only` to check the request before applying it.

```sh
cf rulesets create --zone sleeveprice.app --kind zone --phase http_request_dynamic_redirect \
  --name "Single Redirects" --rules "$(jq -cs '.' cloudflare/www-redirect.json)" --validate-only
```

### Check a deployment

Run `npm ci`, `node --test` and `npm run build` here. Compare the entries in `dist/sitemap.xml` with the absolute canonical links in the published HTML. Each public, indexable page should appear once. Keep drafts out of the published routes. Mark any public preview with `<meta name="robots" content="noindex">`.

The homepage describes the iOS app and links to the App Store. Its [SoftwareApplication markup](https://developers.google.com/search/docs/appearance/structured-data/software-app) omits ratings, reviews and offers because the page shows none. The price on the result screen belongs to a record.

Before we added the Italian homepage on 30 December 2026, the local build had four sitemap entries. Home, About, Privacy and Resources each had one title, one H1, an English language tag, ordered headings, a distinct description and one absolute canonical URL. Open Graph and Twitter previews used the app icon and matching text. Only the homepage had JSON-LD. Its name, operating system, description and download link matched the page.

To repeat the browser check, run `npm run preview` and open each page in a clean browser profile. Check the Network and Storage panels for third-party requests, scripts, cookies and stored data. The local check found none. With JavaScript off, open `/resources/` directly at 375 and 1440 pixels wide. Follow the logo to the homepage. On both pages, check the badges and footer link against [the campaign settings](#app-store-campaigns).

After deployment, check the responses with GET.

```sh
curl -sS https://sleeveprice.app/robots.txt
curl -fsS https://sleeveprice.app/sitemap.xml
curl -sS -L --max-redirs 1 -D - -o /dev/null 'https://www.sleeveprice.app/resources/?ref=check'
```

Check that any existing restrictions remain and that the sitemap directive points to the XML that returned 200. Expect one permanent redirect to `https://sleeveprice.app/resources/?ref=check`, then 200.

On 30 December 2026, `https://sleeveprice.app/sitemap.xml` returned 200 with four pages. The live robots file advertised the same URL. Google fetched and processed the submitted sitemap that day. It reported four URLs, no errors and no warnings. Check the latest fetch in [Search Console Sitemaps](https://search.google.com/search-console/sitemaps?resource_id=sc-domain%3Asleeveprice.app).

### Authorize Search Console access

Sign in to Search Console and confirm ownership of the Domain property `sleeveprice.app`. Keep the desktop client and saved credentials outside the repositories. The report needs only `webmasters.readonly`.

On macOS, install `gcloud`, `jq` and `uvx`. Open Google's [Personal mode setup](https://console.cloud.google.com/auth/overview/personal) with the account that owns the domain. Select a Personal project, choose `Desktop app` and tick `Use this client for an AI-powered agent`. Enable the Search Console API in that project. Only the account that created the [Personal app](https://support.google.com/cloud/answer/15544987?hl=en) can authorize it. The seven-day limit for test users does not apply.

Before downloading, run `mkdir -m 700 -p "$HOME/.config/sleeve-price/search-console"` and `chmod 700 "$HOME/.config/sleeve-price/search-console"`. Download the Desktop client JSON to `$HOME/.config/sleeve-price/search-console/client.json`, then run this block once in a Mac shell. It saves the read-only credentials. Do not repeat this block for routine reports.

```sh
(
  set -e
  set -o pipefail
  export CLOUDSDK_CONFIG="$HOME/.config/sleeve-price/search-console"
  umask 077
  chmod 600 "$CLOUDSDK_CONFIG/client.json"
  unset GOOGLE_APPLICATION_CREDENTIALS

  uvx --with click --from google-auth-oauthlib google-oauthlib-tool \
    --client-secrets "$CLOUDSDK_CONFIG/client.json" \
    --scope "https://www.googleapis.com/auth/webmasters.readonly" \
    --save \
    --credentials "$CLOUDSDK_CONFIG/readonly.json"
)
```

### Run a Search Console report

On 30 December 2026, Google listed `sc-domain:sleeveprice.app` with `siteOwner` access. The query for 30 November through 27 December 2026 in Pacific time succeeded. Google returned no page and query rows. Search traffic for this period remains unknown.

Run this block on demand. The dates cover 28 days and exclude the last three days to allow for reporting delays.

```sh
(
  set -e
  set -o pipefail
  export CLOUDSDK_CONFIG="$HOME/.config/sleeve-price/search-console"
  unset GOOGLE_APPLICATION_CREDENTIALS

  token="$(
    jq -e '. + {type: "authorized_user"}' "$CLOUDSDK_CONFIG/readonly.json" |
      GOOGLE_APPLICATION_CREDENTIALS=/dev/stdin \
        gcloud auth application-default print-access-token
  )"
  sites="$(
    printf 'Authorization: Bearer %s\n' "$token" |
      curl -qfsS --header @- \
        "https://searchconsole.googleapis.com/webmasters/v3/sites"
  )"
  printf '%s\n' "$sites" | jq -e 'has("error") | not' >/dev/null
  property="$(printf '%s\n' "$sites" | jq -er '
    [.siteEntry[]?
      | select(
          .siteUrl == "sc-domain:sleeveprice.app" and
          (.permissionLevel == "siteOwner" or
           .permissionLevel == "siteFullUser" or
           .permissionLevel == "siteRestrictedUser")
        )
      | [.siteUrl, .permissionLevel]]
    | if length == 1 then .[0] | @tsv
      else error("Search Console property was not found")
      end
  ')"
  printf 'Search Console property: %s\n' "$property"

  start_date="$(TZ=America/Los_Angeles date -v-30d +%F)"
  end_date="$(TZ=America/Los_Angeles date -v-3d +%F)"
  request="$(jq -cn \
    --arg startDate "$start_date" \
    --arg endDate "$end_date" \
    '{startDate: $startDate, endDate: $endDate,
      dimensions: ["page", "query"], dataState: "final"}')"
  response="$(
    printf 'Authorization: Bearer %s\n' "$token" |
      curl -qfsS --header @- \
        --header "Content-Type: application/json" \
        --data "$request" \
        --request POST \
        "https://searchconsole.googleapis.com/webmasters/v3/sites/sc-domain%3Asleeveprice.app/searchAnalytics/query"
  )"
  printf '%s\n' "$response" | jq -e 'has("error") | not' >/dev/null
  row_count="$(printf '%s\n' "$response" | jq -er '(.rows // []) | length')"
  printf 'Pacific date range: %s through %s, rows: %s\n' \
    "$start_date" "$end_date" "$row_count"
  printf '%s\n' "$response" | jq -r '
    (["page", "query", "clicks", "impressions", "ctr", "position"] | @tsv),
    ((.rows // [])[]? |
      [(.keys[0] // ""), (.keys[1] // ""), .clicks, .impressions, .ctr, .position] |
      @tsv)
  '
  if [ "$row_count" -eq 0 ]; then
    printf '%s\n' "Google returned no page and query rows for this range."
  fi
)
```

An omitted `rows` field or `rows: []` in a successful response means Google returned no page and query rows for this range. Record the printed dates, row count and named columns. A zero row count is not a zero visit count. Final results can lag beyond three days. The printed interval is the requested period.

## Measure visits and downloads

The [privacy policy](https://sleeveprice.app/privacy/) rules out site analytics scripts, cookies and tracking pixels. Use the existing provider reports on demand. They cannot tell us whether someone scanned a record, found a price or opened Discogs in the app.

Use the 28 complete days from 2 through 29 December 2026 as the baseline. Repeat on 27 January 2027 for 30 December 2026 through 26 January 2027. Record each provider's time zone, reporting delays and the actual deployment date. If the change ships mid-period, also compare the first 28 complete days after deployment. Keep unavailable or suppressed values distinct from zero.

| Sample measure | 2 to 29 December | 30 December to 26 January |
| --- | --- | --- |
| Crawler requests by bot, path and status | See access table above. Counts omitted. | Unavailable |
| Google search impressions, clicks and click-through rate by landing page and query | Unavailable | Unavailable |
| Google generative AI impressions, clicks and click-through rate | Unavailable | Unavailable |
| AI referrals by referring site and landing page | Unavailable | Unavailable |
| Community referrals by referring site and landing page | Unavailable | Unavailable |
| First-time downloads attributed to the site campaign | Unavailable | Unavailable |

1. In Search Console, open Performance for the website. Filter by one landing page at a time, then group its Queries by topic. For example, check record price searches on `/` and vinyl podcast searches on `/resources/`. Record impressions, clicks and click-through rate for each group. Divide total clicks by total impressions when impressions are positive. Some queries stay private, so keep the page totals too. Check the [generative AI report](https://developers.google.com/search/blog/2026/12/search-generative-ai-insights) separately when available. Its results overlap with search totals.
2. In [Cloudflare AI Crawl Control](https://developers.cloudflare.com/ai-crawl-control/features/analyze-ai-traffic/), filter by host, crawler and path. Check Metrics for response codes and look for blocks or challenges. For the table above, use Cloudflare's GraphQL `httpRequestsAdaptiveGroups` with `requestSource: eyeball` and `verifiedBotCategory: Search Engine Crawler`. Group by user agent, hostname, path and edge response status. Keep verified requests separate from user-agent tests. Cloudflare may sample requests.
3. Check Top referrers for AI referrals if the plan includes it. For community referrals, use available HTTP reports and filter by referring domain and landing page. Exclude bots and asset requests. Referrers can be missing, and several requests can come from one person. Keep these figures separate from search clicks.
4. In App Store Connect Analytics, filter by [campaign](#app-store-campaigns) and record First-Time Downloads. Apple credits the most recent eligible link within 24 hours. Allow at least 24 hours for reporting. A campaign needs at least five first-time downloads from distinct users to appear.

Do not add rows together or divide downloads by crawler requests. These sources count different events and can overlap.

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

