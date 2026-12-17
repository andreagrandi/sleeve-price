# Sleeve Price issue reference

## GitHub metadata

Repository: `andreagrandi/sleeve-price`

Project: `https://github.com/users/andreagrandi/projects/10`

Project ID: `PVT_kwHOAAm1584BwQYn`

| Field | Field ID | Options |
|---|---|---|
| Priority | `PVTSSF_lAHOAAm1584BwQYnzhuNawQ` | High `9253744f`; Medium `9664f46f`; Low `46883d66` |
| Status | `PVTSSF_lAHOAAm1584BwQYnzhuNavg` | Todo `f75ad846`; In Progress `47fc9ee4`; Done `98236657` |
| Size | `PVTSSF_lAHOAAm1584BwQYnzhuNawY` | S `592a51b4`; M `d58e4a9f`; L `8f1c31eb`; XL `62663f98` |
| Area | `PVTSSF_lAHOAAm1584BwQYnzhuNawU` | App `ccfc7dd5`; Capture `1099544a`; Recognition `17fba065`; Search `7805bd19`; Results `0122ebae`; Discogs `9ee63bda`; Operations `7650eb5f`; Testing `32059adc` |

The target issue labels are:

- MVP epics and implementation tickets: `MVP`
- Post-MVP roadmap epics: `enhancement`
- Other issue types, when applicable: `bug` or `documentation`

Use exactly one appropriate label. Never apply `sleeve-price` or a `size: ...`
label. The repository is implicit, and sizing belongs only in the project's
dedicated Size field. Confirm live metadata before a later mutation if project
configuration may have changed.

## Classification

Priority has no default. Ask when it is not stated or inferable.

- High: crashes, a wrong price or wrong pressing shown as correct, a broken
  path from capture or typed search to a price, credentials or photos leaving
  the device in a way the PRD does not allow, a breach of the Discogs API
  terms, or red `master` CI.
- Medium: important user-facing work with a workaround, degraded behavior in
  one flow such as filters or the photo library, or release-blocking polish
  that does not stop the price check.
- Low: cosmetic polish, docs, refactor/tech debt, minor developer experience,
  or a nice-to-have enhancement.

Area:

- App: SwiftUI app shell, navigation, design system, shared components, and Settings.
- Capture: camera session, permissions, framing, torch, and the photo library picker.
- Recognition: on-device Vision text and barcode reading, text cleanup, and the recognition screens.
- Search: the confirm search screen, search by text, recent searches, and query building.
- Results: the album picker, result screen, pressings, filters, prices, and opening listings.
- Discogs: the API client, authentication, endpoints, rate limiting, caching, and marketplace URLs.
- Operations: Xcode project, CI, signing, releases, privacy manifest, and Discogs terms.
- Testing: recorded Discogs fixtures, UI test infrastructure, performance checks, and cross-cutting validation.

Assign Testing for shared test infrastructure or fixture work; otherwise
classify tests with the production area whose behavior they protect.

Size is approximate; never estimate exact LOC in issue content.

- S: isolated, low-integration change.
- M: one main subsystem or several related files.
- L: multiple components, meaningful integration, several acceptance criteria,
  or non-trivial lifecycle/state behavior.
- XL: broad cross-cutting work across many subsystems, several screens and
  their data flow, or many independent requirements.

Only `S` and `M` issues are implementation-ready. `L` and `XL` issues are
epic-shaped and must be decomposed into native `S`/`M` sub-issues before
implementation is scheduled (see SKILL.md, "Size and implementation
readiness").

Use High orchestration risk for credentials or hostile input, concurrency,
rate limiting and retries, cache consistency, the camera session lifecycle,
undocumented external formats such as Discogs marketplace URLs, flows with
several branches across screens, or failures likely to survive ordinary tests
such as OCR quality on real covers. Otherwise use Normal. Size and risk are
independent.

## Normal issue body

```markdown
## Problem

<What is wrong or missing and where>

## Proposed change

<What should happen instead>

## Mockup

<Only for UI work: the ui-mockups/ screen to follow, or the mockup a new screen mimics>

## Context

- Product: <links to the prd.md sections this issue implements, as https://github.com/andreagrandi/sleeve-price/blob/master/prd.md#<anchor>>
- Mockup: <links to the ui-mockups/<screen>/code.html files, for UI work>
- Parent epic: <#number>

## Implementation notes

- <Files and folders to create or change>
- <Types, functions and their signatures that other issues rely on>
- <External API endpoints, parameters, response fields and their quirks>
- <Edge cases and how to handle them>
- <Launch arguments, fixtures or test helpers the tests need>

## Acceptance Criteria

- [ ] AC1: <Observable done condition>
- [ ] AC2: <Observable done condition>

## Implementation classification

- **Estimated size:** <S|M|L|XL>
- **Orchestration risk:** <Normal|High>
- **Reason:** <One concise sentence>
```

Title: short, imperative or problem-focused, with no component prefix.

For a child issue, add:

```markdown
## Dependencies

<Direct prerequisite issue(s), follow-up issue(s), or None>
```

## Epic body

```markdown
## Problem

<Overall problem>

## Goal

<Completed outcome>

## Scope

<Major covered areas>

## Out of scope

<Important exclusions>

## Child issues

- [ ] <Child outcome>
- [ ] <Child outcome>

## Acceptance Criteria

- [ ] <Epic-level completion condition>
- [ ] <Epic-level completion condition>

## Epic classification

- **Overall size:** <S|M|L|XL>
- **Overall orchestration risk:** <Normal|High>
- **Reason:** <One concise sentence>
```

## Efficient single-issue execution

Run this only after the complete outward-facing issue draft is approved:

```sh
URL=$(gh issue create --repo andreagrandi/sleeve-price \
  --title "<title>" --body "<body>" \
  --label "<MVP|enhancement|bug|documentation>")

ITEM_ID=$(gh project item-add 10 --owner andreagrandi \
  --url "$URL" --format json --jq .id)
```

Set each field with node IDs; never resolve by URL/name in the edit loop:

```sh
gh project item-edit --id "$ITEM_ID" \
  --project-id PVT_kwHOAAm1584BwQYn \
  --field-id <field-id> --single-select-option-id <option-id>
```

## Efficient multi-issue execution

After creation, resolve every issue node ID and REST database ID in one query:

```graphql
query {
  repository(owner: "andreagrandi", name: "sleeve-price") {
    i123: issue(number: 123) { id databaseId url }
    i124: issue(number: 124) { id databaseId url }
  }
  rateLimit { cost remaining resetAt }
}
```

Add every issue to the project in one request:

```graphql
mutation {
  i123: addProjectV2ItemById(input: {
    projectId: "PVT_kwHOAAm1584BwQYn"
    contentId: "<issue-node-id>"
  }) { item { id } }
  i124: addProjectV2ItemById(input: {
    projectId: "PVT_kwHOAAm1584BwQYn"
    contentId: "<issue-node-id>"
  }) { item { id } }
}
```

Set every field in one request. Add one alias per item and field:

```graphql
mutation {
  i123Priority: updateProjectV2ItemFieldValue(input: {
    projectId: "PVT_kwHOAAm1584BwQYn"
    itemId: "<project-item-id>"
    fieldId: "PVTSSF_lAHOAAm1584BwQYnzhuNawQ"
    value: { singleSelectOptionId: "<priority-option-id>" }
  }) { projectV2Item { id } }
  i123Area: updateProjectV2ItemFieldValue(input: {
    projectId: "PVT_kwHOAAm1584BwQYn"
    itemId: "<project-item-id>"
    fieldId: "PVTSSF_lAHOAAm1584BwQYnzhuNawU"
    value: { singleSelectOptionId: "<area-option-id>" }
  }) { projectV2Item { id } }
}
```

Include Status and Size aliases in that same mutation. Execute through one
`gh api graphql -f query='<mutation>'` process. Do not issue one mutation per
alias.

## Native relationships

The relationship endpoints require REST database IDs, which the batched issue
query already returned.

Attach a native child:

```sh
gh api --method POST -H "X-GitHub-Api-Version: 2026-03-10" \
  repos/andreagrandi/sleeve-price/issues/<parent>/sub_issues \
  -F sub_issue_id=<child-database-id>
```

Add a direct blocked-by relationship:

```sh
gh api --method POST -H "X-GitHub-Api-Version: 2026-03-10" \
  repos/andreagrandi/sleeve-price/issues/<issue>/dependencies/blocked_by \
  -F issue_id=<blocker-database-id>
```

Do not query an issue again just to recover a database ID. Do not add transitive
blocked-by links.

## Verification query

Verify all project items in one targeted query using the item IDs returned by
the add mutation:

```graphql
query {
  nodes(ids: ["<item-id>", "<item-id>"]) {
    ... on ProjectV2Item {
      content { ... on Issue { number title labels(first: 10) { nodes { name } } } }
      fieldValues(first: 20) {
        nodes {
          ... on ProjectV2ItemFieldSingleSelectValue {
            name
            field { ... on ProjectV2SingleSelectField { name } }
          }
        }
      }
    }
  }
  rateLimit { cost remaining resetAt }
}
```

Compare the response locally with the approved specification. One parent
`sub_issues` request and only the necessary direct `blocked_by` requests finish
relationship verification.
