---
name: gh-issue
description: >-
  Create, classify, split, and organize GitHub issues for andreagrandi/sleeve-price.
  Use when filing issues, reviewing ticket metadata, creating epics or native
  sub-issues, linking dependencies, or updating the Sleeve Price project.
---

# Manage Sleeve Price issues

Repository: `andreagrandi/sleeve-price` · Project: `https://github.com/users/andreagrandi/projects/10`

See [REFERENCE.md](REFERENCE.md) for classifications, templates, IDs, setup
requirements, and API patterns. The product requirements live in `prd.md` and
the approved UI lives in `ui-mockups/`.

## Non-negotiable rules

- Draft outward-facing issue content first. Show title, body, labels, Priority,
  Area, Size, and risk; mutate GitHub only after explicit approval.
- One agent owns all authenticated GitHub I/O. Every `gh`, `issue://`, `pr://`,
  and GitHub-backed read in every subagent shares the user's API budget.
- Delegated repository research receives already-fetched issue data through a
  `local://` artifact and MUST NOT call GitHub.
- Never parallelize GitHub mutations. Batch independent ProjectV2 mutations
  into one GraphQL request.
- Never run GraphQL schema introspection during routine work. Use the stable
  IDs and patterns in [REFERENCE.md](REFERENCE.md).
- Never repeat a project or issue query merely to apply a different `jq`
  projection. Retain the first response and parse it locally.
- Never loop over `gh project item-edit --url ... --field ... --value ...`.
  Friendly-name resolution can issue extra lookups; use node and field IDs.

## Confirm project setup

Before the first issue mutation, verify once that the required labels and the
ProjectV2 fields/options match [REFERENCE.md](REFERENCE.md). Do not create or
classify an issue while required metadata is absent or stale.

Treat label creation and Area-option changes as separate GitHub mutations:
show the proposed taxonomy and wait for explicit approval. After configuration,
refresh the affected IDs in [REFERENCE.md](REFERENCE.md) before using them.

## Call budget

- Budgets count tool invocations; prefer explicit one-request APIs because high-level `gh` may fan out.
- Single issue: at most 6 calls after approval: create, add to the project, and set four fields by ID.
- Multi-issue or epic: write the API call graph before execution. Target no
  more than `2N + D + 8` calls for `N` issues and `D` dependency links.
- A duplicate search, native parent link, or dependency link may add a call.
  Any other budget increase requires a concrete reason before execution.
- Above 10 calls, include `rateLimit { cost remaining resetAt }` in an existing
  query; never poll or use REST `/rate_limit` as a GraphQL authority.
- If quota is low, stop nonessential reads and switch to targeted node-ID
  queries plus batched mutations. Do not retry before `resetAt`.

## Gather once

1. Single issue: fetch its body, labels, project fields, native parent/children,
   and requested dependencies once.
2. Project batch: fetch the project JSON once with the narrowest useful limit.
   Preserve the response in memory or `/tmp/agents`; derive every view locally.
3. Existing issue split: perform the required `pr-scope-guidance` assessment.
   Fetch GitHub metadata centrally; delegate only genuinely independent
   repository/code boundaries.
4. Ask only for Priority or Area when neither is stated nor safely inferable.
   Do not query GitHub for information already present in the issue or project
   response.

## Draft and classify

- Labels are minimal and do not duplicate the repository name or project
  fields.
- MVP epics and their implementation tickets get exactly the `MVP` label.
- Post-MVP roadmap epics and their tickets get exactly the `enhancement`
  label. Use `bug` or `documentation` instead when that is the actual issue
  type.
- Split every epic, MVP or not, into native sub-issues when it is created.
  When a decision is still open, the first child is the investigation and the
  others are blocked by it.
- Never apply `sleeve-price` or `size: <S|M|L|XL>` labels. Size belongs only in
  the project's dedicated Size field.
- Project fields are required: Priority, Area, Status `Todo`, and Size.
- Use the body and epic templates in [REFERENCE.md](REFERENCE.md).
- Write every issue so an implementer with no other context can start work.
  Every issue has a `## Context` section linking the exact `prd.md` sections
  and mockups it implements. Every implementation issue also has
  `## Implementation notes` naming files, shared types, API details, edge
  cases and test helpers, using the same names as the issues it builds on.
  An epic's Context also gives the order to work through its children.
- For an epic or split, prefer one independently reviewable outcome per child,
  make dependencies explicit, classify every child independently, and preserve
  the native parent-child relationship.
- Keep epics as top-level project items. Do not create a release wrapper or
  make epics sub-issues of an umbrella MVP issue; only implementation tickets
  belong under their respective epics.
- Never recommend a model in issue content.

## UI comes from the mockups

- Every issue that adds or changes a screen names its mockup under
  `ui-mockups/` in a `## Mockup` section. Copy, layout, controls and states
  follow that mockup and `ui-mockups/design-system.md`.
- A screen or state with no mockup of its own is specified by mimicking the
  closest existing mockup and its components, such as the
  `07-couldnt-read-cover` layout for error states. Name the mockup it mimics.
- When `prd.md` and a mockup disagree, follow the PRD and note in the issue
  which part of the mockup it overrides.

## Size and implementation readiness

Size reflects expected implementation scope, including tests, fixtures, and
documentation:

- `S`: one focused change; roughly 3 files and 100 meaningful lines or less.
- `M`: one subsystem outcome; roughly 10 files and 500 meaningful lines or less.
- `L`: more than one subsystem, or up to roughly 20 files / 1,000 meaningful
  lines.
- `XL`: epic-scale; several independently reviewable outcomes.

Only `S` and `M` issues are implementation-ready. Treat `L` and `XL` issues as
epic-shaped: decompose them into native `S`/`M` sub-issues using the
`pr-scope-guidance` assessment before implementation is scheduled. Do not
leave decomposition to be discovered during an implementation run.

Every implementation-ready issue must contain numbered acceptance criteria,
each stating one observable outcome verifiable by a named test or check.
Implementation workflows consume these criteria verbatim as their checklist,
so write them to be checked off individually. Prefer roughly 8 criteria or
fewer per issue; more is a sign the issue should be split.

## Execute after approval

### One issue

1. Create it with `gh issue create`, passing label names.
2. Add it with `gh project item-add` and capture the returned project item ID.
3. Set all four project fields with ID-based `gh project item-edit` commands.
4. Add explicitly requested native parent or dependency links.

### Two or more issues

1. Create each approved issue; retain every URL and number.
2. Resolve all issue node/database IDs in one targeted GraphQL query.
3. Add every issue to the project in one aliased
   `addProjectV2ItemById` mutation; retain returned item IDs.
4. Set Priority, Area, Status, and Size for every item in one aliased
   `updateProjectV2ItemFieldValue` mutation.
5. Attach native sub-issues and dependency links with the REST patterns in
   [REFERENCE.md](REFERENCE.md). Do not add redundant transitive dependencies.

## Verify once

- One targeted GraphQL query must return all affected project items and their
  Priority, Area, Status, and Size; compare locally with the approved values.
- One parent sub-issues query verifies all native children.
- Query blocked-by endpoints only for children that should have direct
  dependencies.
- Verify labels from the same issue/sub-issue response when present.
- Do not re-run successful mutations as verification.
- Report URLs, type, Priority, Area, Size, risk, parent links, dependencies,
  verification result, and actual authenticated-call count.
