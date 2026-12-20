# Discogs fixtures

Recorded Discogs API responses for one journey: The Beatles, Let It Be. Unit tests and the app's fixture mode replay them, so neither needs the network or credentials.

## Files

| Request | What it covers |
| --- | --- |
| `database-search` with `q`, `type=master` | Master search for "the beatles let it be". The first result is master 24212. |
| `database-search` with `artist`, `release_title` | Artist and title search. |
| `database-search` with `barcode=602438310364` | Barcode search with one result, release 20801179. |
| `database-search` with `q=zzqx no such record xq` | Empty search, zero results. |
| `masters/24212` | Master details. |
| `masters/24212/versions`, pages 1 and 2 | Vinyl versions. Page 1 links to page 2 in `pagination.urls.next`. |
| `masters/24212/versions` with `country=UK`, page 1 | UK pressings only, as the country filter requests them. The stats of its first ten pressings are recorded too. |
| `marketplace/stats/{id}` for 377554, 461415, 4126379, 3708038, 6485686, 7973434, 20801179 and the first ten pressings on page 1 of the versions (also 4541526, 6547102, 1088126, 4786344, 4477040, 1125105, 1398043) | Stats in EUR. 6485686 is blocked from sale and has nulls. 7973434 has `num_for_sale` 0 and no lowest price. |
| `marketplace/stats/4790817` | An HTTP 429 with `{"message": "You are making requests too quickly."}`. |

## Fictional fixtures

A second, invented journey feeds the App Store and website screenshots, so no real artist, album, cover or code appears. These files are written by hand, not recorded, and `scripts/record-discogs-fixtures.sh` does not touch them. Every `thumb`, `cover_image` and `thumbnail_url` is `https://covers.fixtures.invalid/<file>.jpg`, which the app answers with the JPEG in `../Covers/`.

| Request | What it covers |
| --- | --- |
| `database-search` with `q=THE VELVET HOURS LOW TIDE RADIO`, `type=master` | Four masters: 900000001 "The Velvet Hours - Low Tide Radio", 900000002 "The Marlow Quintet - Blue Hour Sessions", 900000003 "Kessler Ensemble - Signal / Noise" and 900000004 "Moth Parade - Kaleidoscope Garden". |
| `database-search` with `artist=The Velvet Hours`, `release_title=Low Tide Radio` | One result, master 900000001. |
| `database-search` with `barcode=2000000123455` | One release, 900100015. The barcode has a valid EAN-13 check digit and an in-store prefix, so no product uses it. |
| `masters/900000001` | Master details. |
| `masters/900000001/versions`, page 1, and with `country=UK` | 15 pressings, 900100001 to 900100015, from 1974 to 2021 in the UK, US, Germany, Japan, the Netherlands, Australia, France and Europe. The UK list has four of them. |
| `marketplace/stats/900100001` to `900100015` | Stats in EUR. 900100006 has nothing for sale. |

The other three masters have no details or versions fixtures, so the screenshots do not open them.

## File format

Each file holds one request and its response:

```json
{
  "request": {"path": "/database/search", "query": {"q": "the beatles let it be"}},
  "status": 200,
  "headers": {"content-type": "application/json", "x-discogs-ratelimit": "60"},
  "body": {}
}
```

Only the content type, retry and rate limit headers are kept. `body` is `null` when the response is not JSON. Files hold no credentials.

## Naming rule

The file name comes from the request URL:

1. Take the path without the leading slash and replace each `/` with `-`.
2. Sort the query items as `name=value` strings in byte order.
3. For each item, append `_`, the slug of the name, `-`, and the slug of the value.
4. Append `.json`.

A slug is lowercase, with every run of characters outside `a-z0-9` replaced by one `-` and leading and trailing `-` trimmed. For example, `/database/search?q=the beatles let it be&type=master&format=Vinyl&per_page=25` becomes `database-search_format-vinyl_per-page-25_q-the-beatles-let-it-be_type-master.json`.

`DiscogsFixture.fileName(for:)` in SleevePriceKit implements the rule, and `scripts/record-discogs-fixtures.sh` must give the same names. A test checks that every file here maps back to its own name.

## Record again

```sh
scripts/record-discogs-fixtures.sh
```

The script needs `Config/Secrets.xcconfig` with your Discogs key and secret, plus `curl` and `jq`. It takes about a minute. The 429 fixture comes from requests sent without credentials, so the script makes enough of them to trigger the limit. At the end the script searches the folder for your key and secret and fails if it finds either.

To record only the stats fixtures in `STATS_IDS` that are missing, without deleting or changing any existing file:

```sh
scripts/record-discogs-fixtures.sh --add-missing
```

## Add a request

1. Add a `fetch` call for the new path and query in `scripts/record-discogs-fixtures.sh`.
2. Run the script. It writes the new file next to the others.
3. Use the same path and query in the test or screen. A request without a matching file fails with `No Discogs fixture for <url>, expected <file name>`.

## Where the files are used

- `DiscogsFixtureTests` reads them through `StubURLProtocol.installFixtures()`.
- Debug builds of the app copy them into `DiscogsFixtures.bundle`. Release builds do not.
- Launch the app with `-UseDiscogsFixtures` to send every Discogs request to `FixtureURLProtocol`. Add `-discogsCheck` to open a debug screen that runs the master search and lists the titles.
- Add `-DiscogsOffline` to fail each distinct URL once with a "not connected to the internet" error. The same request succeeds from the fixtures when the app repeats it, so "Try again" can be checked.
- Add `-DiscogsRateLimited` to answer every request with an HTTP 429 and an empty JSON body. The client retries after 1, 2 and 4 seconds, then reports a rate limit.
