#!/bin/bash
set -euo pipefail

# Read the app target's compiler output so new keys are checked even before
# anyone opens the string catalog in Xcode.
derived_data=$1
objects="$derived_data/Build/Intermediates.noindex/SleevePrice.build/Debug-iphonesimulator/SleevePrice.build/Objects-normal"
info=$(plutil -convert json -o - Config/Info.plist)

jq -se --slurpfile app SleevePrice/Localizable.xcstrings \
    --slurpfile prompts SleevePrice/InfoPlist.xcstrings --argjson info "$info" '
    def placeholders: [scan("%(?:[0-9]+\\$)?(?:ll|l)?[@diuf]")];
    def checkItalian($entry; $source):
        $entry.localizations.it.stringUnit as $it
        | if $entry.extractionState == "stale" then "Stale translation: \($source)"
          elif $it.state != "translated" or (($it.value // "") | test("\\S") | not)
          then "Missing or unfinished Italian translation: \($source)"
          elif ($source | placeholders) != ($it.value | placeholders)
          then "Italian placeholders differ: \($source)"
          else empty end;

    [.[] | .tables.Localizable[]? | .key | select(. != "")] | unique as $keys
    | $app[0].strings as $strings
    | [
        if ($keys | length) == 0 then "No app strings extracted" else empty end,
        ($keys[] | select($strings[.] == null) | "Missing from Localizable.xcstrings: \(.)"),
        ($strings | to_entries[] | select(.value.shouldTranslate != false)
            | checkItalian(.value; .key)),
        ($info | to_entries[] | select(.key | endswith("UsageDescription"))
            | $prompts[0].strings[.key] as $entry
            | if $entry.localizations.en.stringUnit.value != .value
              then "Update the English permission prompt: \(.key)" else empty end,
              checkItalian($entry; .value))
    ]
    | if length > 0 then error(join("\n")) else "Italian translations are up to date." end
' "$objects"/*/*.stringsdata
