---
name: "Sleeve Price"
description: "Flat, warm 1970s retro sunset design system for the Sleeve Price vinyl pricing iPhone app marketing site."
---

## Overview

Sleeve Price is an iPhone app for vinyl collectors digging through record crates at shops and flea markets. Point the camera at a record sleeve or barcode to see the lowest current Discogs listing price and every vinyl pressing with its own price.

The visual language is inspired by a flat, retro 1970s sunset illustration: warm mint paper (`#BCE8DD`), deep teal ink (`#023D3E`), red-orange (`#E73D0A`) and sun yellow (`#FEB203`) accents, cream (`#FEE1A3`) highlights on dark teal, and near-black (`#222723`) reserved for the vinyl disc motif. Surfaces are flat, warm, and slightly paper-textured, with crisp edges, wavy horizontal 1970s stripe dividers, and zero gradients, glassmorphism, or stock photos.

## Colors

Light theme only. Body text maintains at least 4.5:1 contrast: deep teal (`#023D3E`) on mint (`#BCE8DD` / `#DDF3EC`), or cream (`#FEE1A3`) on deep teal (`#023D3E`). Never place orange text on mint backgrounds.

- **Mint Surface (`surface` / `mint-surface`):** `#BCE8DD` for the main page canvas; `#DDF3EC` (`surface-container` / `mint-card`) for elevated cards.
- **Deep Teal (`on-surface` / `surface-dark` / `deep-teal`):** `#023D3E` for headings, body copy, dark feature panels, and the footer.
- **Cream (`on-surface-dark` / `cream`):** `#FEE1A3` for text on deep teal panels and soft warm accents.
- **Red-Orange (`primary` / `red-orange`):** `#E73D0A` for primary buttons and highlights; `#EA6B19` (`orange-hover`) for hover states and small accents.
- **Sun Yellow (`tertiary` / `sun-yellow`):** `#FEB203` for highlights, badges, and price callouts.
- **Vinyl Black (`vinyl-black`):** `#222723` used strictly for the vinyl disc motif.
- **App UI (`app-bg` / `app-card`):** `#121214` and `#1C1C1E` for the embedded iPhone app screenshots.

```yaml
colors:
  mint-surface: "#BCE8DD"
  mint-card: "#DDF3EC"
  deep-teal: "#023D3E"
  red-orange: "#E73D0A"
  orange-hover: "#EA6B19"
  sun-yellow: "#FEB203"
  cream: "#FEE1A3"
  vinyl-black: "#222723"
  app-bg: "#121214"
  app-card: "#1C1C1E"
  barcode-green: "#22C55E"
  outline: "#023D3E"
  surface: "#BCE8DD"
  on-surface: "#023D3E"
  surface-container: "#DDF3EC"
  on-surface-container: "#023D3E"
  surface-dark: "#023D3E"
  on-surface-dark: "#FEE1A3"
  primary: "#E73D0A"
  on-primary: "#121214"
  secondary: "#023D3E"
  on-secondary: "#FEE1A3"
  tertiary: "#FEB203"
  on-tertiary: "#023D3E"
```

## Typography

**Mulish** ExtraBold (800) gives headlines and price callouts a rounded, heavy 1970s display presence matching the app splash screen. **Instrument Sans** handles all body copy and UI labels with clean legibility. **Spline Sans Mono** renders technical details such as Discogs catalogue numbers, barcodes, and pressing codes.

```yaml
typography:
  display-lg:
    fontFamily: "Mulish"
    fontSize: 56px
    fontWeight: 800
    lineHeight: 62px
    letterSpacing: -1px
  display-lg-mobile:
    fontFamily: "Mulish"
    fontSize: 32px
    fontWeight: 800
    lineHeight: 38px
    letterSpacing: -0.5px
  headline-lg:
    fontFamily: "Mulish"
    fontSize: 40px
    fontWeight: 800
    lineHeight: 46px
    letterSpacing: -0.5px
  headline-lg-mobile:
    fontFamily: "Mulish"
    fontSize: 28px
    fontWeight: 800
    lineHeight: 34px
    letterSpacing: -0.25px
  headline-md:
    fontFamily: "Mulish"
    fontSize: 28px
    fontWeight: 800
    lineHeight: 34px
    letterSpacing: -0.25px
  headline-sm:
    fontFamily: "Mulish"
    fontSize: 20px
    fontWeight: 800
    lineHeight: 26px
    letterSpacing: 0px
  body-lg:
    fontFamily: "Instrument Sans"
    fontSize: 18px
    fontWeight: 400
    lineHeight: 28px
    letterSpacing: 0px
  body-md:
    fontFamily: "Instrument Sans"
    fontSize: 16px
    fontWeight: 400
    lineHeight: 24px
    letterSpacing: 0px
  label-lg:
    fontFamily: "Instrument Sans"
    fontSize: 15px
    fontWeight: 600
    lineHeight: 20px
    letterSpacing: 0px
  label-sm:
    fontFamily: "Instrument Sans"
    fontSize: 13px
    fontWeight: 600
    lineHeight: 18px
    letterSpacing: 0.25px
  mono-md:
    fontFamily: "Spline Sans Mono"
    fontSize: 14px
    fontWeight: 500
    lineHeight: 20px
    letterSpacing: 0px
  mono-sm:
    fontFamily: "Spline Sans Mono"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
    letterSpacing: 0px
```

## Layout & Spacing

Desktop layouts target `1440px` with a `1200px` centered content container (`page-margin: 32px`). Mobile layouts target `390px` with `20px` horizontal padding. Long-form legal text (Privacy Policy) is constrained to `680px` max width for calm reading. A strict `8px` spacing scale governs all gaps and section rhythms.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 16px
  gutter-lg: 24px
  gutter-xl: 32px
  section: 64px
  page-margin: 32px
```

## Elevation & Depth

Strictly flat, tactile, and paper-textured. Hierarchy is achieved through tonal surface shifts (`#BCE8DD` mint ground → `#DDF3EC` mint cards → `#023D3E` deep teal showcase panels) and crisp `2px` `#023D3E` borders. No drop shadows, no backdrop blur, no glassmorphism, and no gradients.

## Shapes

Friendly, rounded 1970s geometry: `16px` (`lg`) for cards and deep teal panels, `12px` (`md`) for buttons and badges, `24px` (`xl`) for iPhone mockups, and `9999px` (`full`) for circular magnifier callouts and filter chips.

```yaml
rounded:
  sm: 6px
  DEFAULT: 12px
  md: 12px
  lg: 16px
  xl: 24px
  full: 9999px
```

## Motion & Micro-interaction

Crisp, tactile state transitions (`120ms` ease-out) for button and link hover color shifts (`#E73D0A` to `#EA6B19`). No looping animations or decorative motion.

```yaml
motion:
  state-change:
    duration: 120ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 200ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
```

## Voice & Content Strategy

Direct, warm, and collector-to-collector. Plain-spoken sentences without marketing hype, fake testimonials, download counts, or star ratings. Use European euro formatting (`€25`) and authentic vinyl pressing terminology (country, year, label, catalogue number, condition). Sentence case for headings and buttons.

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Badge** → `@components/badge.html` — `badge-numeric`, `badge-dot`
- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Typography** → `@components/typography.html` — `typography-display`, `typography-body`, `typography-label`

## Do's and Don'ts

- **Do** use flat colors, crisp borders, and wavy 5-stripe retro dividers (`#FEB203`, `#EA6B19`, `#E73D0A`, `#FEE1A3`, `#023D3E`).
- **Do** place dark-grey iPhone screenshots (`#121214` / `#1C1C1E`) inside deep teal (`#023D3E`) panels so they sit naturally on the mint page.
- **Don't** use gradients, glassmorphism (`backdrop-blur`), drop shadows, or stock photos.
- **Don't** place orange text on mint backgrounds (`#BCE8DD` / `#DDF3EC`).
- **Don't** include pricing tables, testimonials, user counts, ratings, or the Discogs logo.
