#!/usr/bin/env bash
# Records the Discogs responses that tests and the -UseDiscogsFixtures launch mode replay.
# Usage: scripts/record-discogs-fixtures.sh [--add-missing]. Reads credentials from Config/Secrets.xcconfig.
# With --add-missing nothing is deleted and only the fixtures that do not exist yet are recorded:
# the stats in STATS_IDS and the UK pressings page with its stats.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/SleevePriceKit/Tests/SleevePriceKitTests/Fixtures/Discogs"
SECRETS="$ROOT/Config/Secrets.xcconfig"
API="https://api.discogs.com"
USER_AGENT="User-Agent: SleevePrice/0.1 +https://github.com/andreagrandi/sleeve-price"

# The Beatles, Let It Be. The stats list covers cheap and rare pressings, one with
# num_for_sale 0 (7973434), one blocked from sale (6485686) and the barcode release.
MASTER_ID=24212
BARCODE=602438310364
# The first ten pressings on page 1 of the versions list are also here, for the pressings list.
STATS_IDS=(377554 461415 4126379 3708038 6485686 7973434 20801179
    4541526 6547102 1088126 4786344 4477040 1125105 1398043)
RATE_LIMITED_ID=4790817

ADD_MISSING=false
case "${1:-}" in
    "") ;;
    --add-missing) ADD_MISSING=true ;;
    *) echo "Usage: $0 [--add-missing]" >&2; exit 2 ;;
esac

setting() {
    sed -nE "s/^$1[[:space:]]*=[[:space:]]*(.*)$/\1/p" "$SECRETS" | tr -d '[:space:]'
}

[[ -f "$SECRETS" ]] || { echo "Missing $SECRETS, copy Secrets.example.xcconfig first." >&2; exit 1; }
KEY="$(setting DISCOGS_CONSUMER_KEY)"
SECRET="$(setting DISCOGS_CONSUMER_SECRET)"
[[ -n "$KEY" && -n "$SECRET" ]] || { echo "Discogs key or secret is empty in $SECRETS." >&2; exit 1; }

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
# curl reads the header from a file so the secret never shows in the process list.
AUTH_HEADER="$WORK/auth-header"
(umask 077 && printf "Authorization: Discogs key=%s, secret=%s\n" "$KEY" "$SECRET" > "$AUTH_HEADER")

# Must match DiscogsFixture.fileName(for:) in SleevePriceKit.
slug() {
    tr '[:upper:]' '[:lower:]' <<< "$1" | sed -E 's/[^a-z0-9]+/-/g; s/^-+//; s/-+$//'
}

fixture_name() {
    local path="$1"; shift
    local name
    name="$(sed -E 's#^/##; s#/#-#g' <<< "$path")"
    if (( $# > 0 )); then
        local pair
        while IFS= read -r pair; do
            name+="_$(slug "${pair%%=*}")-$(slug "${pair#*=}")"
        done < <(printf "%s\n" "$@" | LC_ALL=C sort)
    fi
    printf "%s.json" "$name"
}

# Writes one fixture: the request, the status, the rate limit headers and the JSON body.
save() {
    local status="$1" headers="$2" body="$3" path="$4"; shift 4
    local file
    file="$OUT/$(fixture_name "$path" "$@")"
    local query
    query="$(printf "%s\n" "$@" | jq -R 'select(length > 0) | {(split("=")[0]): (split("=")[1:] | join("="))}' | jq -s 'add // {}')"
    local body_json="null"
    if [[ -s "$body" ]] && jq empty "$body" 2> /dev/null; then
        body_json="$(cat "$body")"
    fi
    jq -n \
        --arg path "$path" \
        --argjson query "$query" \
        --argjson status "$status" \
        --argjson headers "$(tr -d '\r' < "$headers" | awk -F': ' 'tolower($1) ~ /^(content-type|retry-after|x-discogs-ratelimit.*)$/ {print tolower($1) "\t" $2}' | jq -R 'split("\t") | {(.[0]): .[1]}' | jq -s 'add // {}')" \
        --argjson body "$body_json" \
        '{request: {path: $path, query: $query}, status: $status, headers: $headers, body: $body}' \
        > "$file"
    echo "$status $(basename "$file")"
}

# Fetches with credentials. Arguments: path, then name=value query pairs.
fetch() {
    local path="$1"; shift
    local args=() pair
    for pair in "$@"; do args+=(--data-urlencode "$pair"); done
    local status
    status="$(curl -sS --get -H "@$AUTH_HEADER" -H "$USER_AGENT" \
        -D "$WORK/headers" -o "$WORK/body" -w "%{http_code}" \
        ${args[@]+"${args[@]}"} "$API$path")"
    if [[ "$status" != 200 ]]; then
        echo "Unexpected HTTP $status for $path" >&2
        exit 1
    fi
    save "$status" "$WORK/headers" "$WORK/body" "$path" "$@"
    # Stay under the 60 requests a minute limit.
    sleep 1.1
}

# Sends requests without credentials, where the limit is lower, until Discogs answers 429.
record_rate_limit() {
    local path="/marketplace/stats/$RATE_LIMITED_ID" status attempt
    for attempt in $(seq 1 80); do
        status="$(curl -sS --get -H "$USER_AGENT" -D "$WORK/headers" -o "$WORK/body" \
            -w "%{http_code}" --data-urlencode "curr_abbr=EUR" "$API$path")"
        if [[ "$status" == 429 ]]; then
            save "$status" "$WORK/headers" "$WORK/body" "$path" "curr_abbr=EUR"
            return
        fi
    done
    echo "Discogs never answered 429 for $path" >&2
    exit 1
}

# Page 1 of the UK pressings, as the pressing filters ask for it, plus stats for its first ten pressings.
record_uk_pressings() {
    local args=(format=Vinyl sort=released sort_order=asc per_page=50 page=1 country=UK)
    local file="$OUT/$(fixture_name "/masters/$MASTER_ID/versions" "${args[@]}")"
    [[ -f "$file" ]] || fetch "/masters/$MASTER_ID/versions" "${args[@]}"
    local id
    for id in $(jq -r '.body.versions[:10][].id' "$file"); do
        if [[ ! -f "$OUT/$(fixture_name "/marketplace/stats/$id" curr_abbr=EUR)" ]]; then
            fetch "/marketplace/stats/$id" curr_abbr=EUR
        fi
    done
}

mkdir -p "$OUT"

if $ADD_MISSING; then
    for id in "${STATS_IDS[@]}"; do
        if [[ ! -f "$OUT/$(fixture_name "/marketplace/stats/$id" curr_abbr=EUR)" ]]; then
            fetch "/marketplace/stats/$id" curr_abbr=EUR
        fi
    done
    record_uk_pressings
else
    rm -f "$OUT"/*.json

    fetch /database/search "q=the beatles let it be" type=master format=Vinyl per_page=25
    fetch /database/search "artist=The Beatles" "release_title=Let It Be" type=master format=Vinyl per_page=25
    fetch /database/search "barcode=$BARCODE" type=release format=Vinyl per_page=25
    fetch /database/search "q=zzqx no such record xq" type=master format=Vinyl per_page=25
    fetch "/masters/$MASTER_ID"
    for page in 1 2; do
        fetch "/masters/$MASTER_ID/versions" format=Vinyl sort=released sort_order=asc per_page=50 "page=$page"
    done
    for id in "${STATS_IDS[@]}"; do
        fetch "/marketplace/stats/$id" curr_abbr=EUR
    done
    record_uk_pressings
    record_rate_limit
fi

if rg -q -F -e "$KEY" -e "$SECRET" "$OUT"; then
    echo "A credential ended up in $OUT. Delete the fixtures and check the script." >&2
    exit 1
fi
echo "Recorded $(ls "$OUT"/*.json | wc -l | tr -d ' ') fixtures in $OUT"
