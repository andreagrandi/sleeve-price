---
name: "Sleeve Price"
description: "Tactile, dark-first iOS utility design system for vinyl crate digging, pairing neutral greys with a warm vinyl-label orange accent."
---

## Overview

Sleeve Price is a focused, one-handed iOS utility built for dim record shops, flea markets, and basement crates. The interface stays out of the way so album artwork and real Discogs pricing take center stage.

The aesthetic blends **iOS Native Utility** (clean SwiftUI grouped lists, generous 44pt+ touch targets, crisp SF-style hierarchy) with **Tactile Crate-Digging Warmth**—deep charcoal-grey surfaces that never halate in low light, punctuated by a warm vinyl-label orange/amber accent for primary actions and key price callouts.

## Colors

Neutral greys form the entire canvas so colourful album sleeves never clash with the UI. A single warm orange/amber accent—evoking classic 45rpm center labels—guides the eye to the shutter, search trigger, and lowest price.

- **Primary / Accent:** Warm vinyl-label orange (`#EA6B19` on dark/light accents, `#FF8D4D` for high-contrast dark-mode text/icons, `#B84B00` for light-mode text/buttons).
- **Neutrals:** Pure iOS-inspired neutral greys—deep `#121214` and `#1C1C1E` in dark mode (never pure `#000000` for text-bearing surfaces) and crisp `#F2F2F7` / `#FFFFFF` in light mode.
- **Semantic Status:** Emerald green for "Barcode found" and "for sale" indicators; warm amber for rate-limit warnings; crimson red for errors and offline states.

```yaml
colors:
  accent: "#EA6B19"
  accent-bright: "#FF8D4D"
  success: "#30D158"
  warning: "#FFD60A"
  light:
    primary: "#C25300"
    on-primary: "#FFFFFF"
    primary-container: "#FFDBCB"
    on-primary-container: "#341100"
    secondary: "#5E5E66"
    on-secondary: "#FFFFFF"
    background: "#F2F2F7"
    on-background: "#1C1C1E"
    surface: "#F2F2F7"
    surface-container-low: "#FFFFFF"
    surface-container: "#FFFFFF"
    surface-container-high: "#E5E5EA"
    surface-container-highest: "#D1D1D6"
    on-surface: "#1C1C1E"
    on-surface-variant: "#636366"
    outline: "#8E8E93"
    outline-variant: "#D1D1D6"
    error: "#D70015"
    on-error: "#FFFFFF"
  dark:
    primary: "#EA6B19"
    on-primary: "#2A2A2A"
    primary-container: "#552000"
    on-primary-container: "#FFDBCB"
    secondary: "#98989F"
    on-secondary: "#121214"
    background: "#121214"
    on-background: "#F5F5F7"
    surface: "#121214"
    surface-container-low: "#1C1C1E"
    surface-container: "#242426"
    surface-container-high: "#2C2C2E"
    surface-container-highest: "#3A3A3C"
    on-surface: "#F5F5F7"
    on-surface-variant: "#A1A1A6"
    outline: "#636366"
    outline-variant: "#38383A"
    error: "#FF453A"
    on-error: "#242424"
```

## Typography

Designed to mirror Apple's SF Pro and SF Pro Rounded hierarchy using Google Fonts: **Instrument Sans** serves as the crisp neo-grotesque body and UI font, **Mulish** delivers bold, slightly rounded geometric numerals for prices (`from €25`), and **Spline Sans Mono** handles vinyl catalogue numbers and matrix codes.

All numeric prices, pressing counts, and years use `tabular-nums` so columns align cleanly.

```yaml
typography:
  display-lg:
    fontFamily: "Mulish"
    fontSize: 44px
    fontWeight: 800
    lineHeight: 48px
    letterSpacing: -0.5px
  display-lg-mobile:
    fontFamily: "Mulish"
    fontSize: 36px
    fontWeight: 800
    lineHeight: 40px
    letterSpacing: -0.5px
  headline-lg:
    fontFamily: "Mulish"
    fontSize: 28px
    fontWeight: 700
    lineHeight: 34px
    letterSpacing: -0.3px
  headline-lg-mobile:
    fontFamily: "Mulish"
    fontSize: 24px
    fontWeight: 700
    lineHeight: 30px
    letterSpacing: -0.3px
  headline-md:
    fontFamily: "Mulish"
    fontSize: 20px
    fontWeight: 700
    lineHeight: 26px
    letterSpacing: -0.2px
  title-lg:
    fontFamily: "Instrument Sans"
    fontSize: 18px
    fontWeight: 600
    lineHeight: 24px
  title-md:
    fontFamily: "Instrument Sans"
    fontSize: 16px
    fontWeight: 600
    lineHeight: 22px
  body-lg:
    fontFamily: "Instrument Sans"
    fontSize: 16px
    fontWeight: 400
    lineHeight: 24px
  body-md:
    fontFamily: "Instrument Sans"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 20px
  label-lg:
    fontFamily: "Instrument Sans"
    fontSize: 15px
    fontWeight: 600
    lineHeight: 20px
  label-md:
    fontFamily: "Instrument Sans"
    fontSize: 13px
    fontWeight: 500
    lineHeight: 18px
  label-sm:
    fontFamily: "Instrument Sans"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
  mono-sm:
    fontFamily: "Spline Sans Mono"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
```

## Layout & Spacing

Portrait-only iPhone layout (`390px` base width) built on an 8px grid with 4px half-steps. Generous 16px horizontal page margins and minimum 44px touch targets ensure comfortable one-handed operation while holding a vinyl sleeve in the other hand.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 12px
  gutter-lg: 16px
  gutter-xl: 24px
  section: 32px
  page-margin: 16px
```

## Elevation & Depth

Depth is communicated through **tonal surface stepping** (`surface` → `surface-container-low` → `surface-container` → `surface-container-high`) paired with subtle `1px` hairline dividers (`outline-variant`), matching iOS grouped tables and cards. Floating controls (such as the bottom "Scan another" pill and camera HUD) use a dark translucent scrim with a subtle shadow so they separate cleanly from scrolling pressings or live camera feeds.

## Shapes

iOS-native continuous-feeling corner radii: `16px` (`lg`) for primary cards and grouped list sections, `12px` (`md`) for album cover thumbnails and buttons, and `9999px` (`full`) for filter chips, editable word chips, and the floating scan pill.

```yaml
rounded:
  sm: 8px
  DEFAULT: 12px
  md: 12px
  lg: 16px
  xl: 24px
  full: 9999px
```

## Motion & Micro-interaction

Fast, tactile, and purposeful. Tap feedback on shutter buttons, chips, and list rows responds immediately (`100ms`), while overlays and sheets enter with a smooth iOS deceleration curve (`250ms`). No decorative looping animations; only the scanning shimmer during cover recognition moves continuously while active.

```yaml
motion:
  state-change:
    duration: 100ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 250ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  surface-exit:
    duration: 150ms
    delay: 0ms
    timingFunction: cubic-bezier(0.3, 0, 1, 1)
```

## Voice & Content Strategy

- **Tone:** Direct, knowledgeable, and unhurried—like a sharp record-shop clerk. No marketing fluff or hype.
- **Capitalisation:** Sentence case for headings, buttons, and settings labels ("See listings on Discogs", "Edit search", "For sale only").
- **Terminology:** Always use "cover" (not "jacket" or "artwork" in UI copy), "pressing" (not "edition" or "release"), and "for sale" (not "available").
- **Numbers & Currency:** Prefix prices with `from ` in lowercase (`from €25`), use integer euros/dollars for headline prices, and keep counts concise (`14 vinyl copies for sale across 8 pressings`).
- **Errors & Empty States:** Plain-spoken statement of what happened paired with one immediate recovery action ("Couldn't read this cover" → "Type it instead" / "Retake").

## Components

There are no separate component sheets. Each component is defined by the
screen mockups in this folder that use it. A screen without its own mockup
is built from these components and mimics the closest mocked screen.

- **Buttons:** primary and secondary in `03-confirm-search` and `07-couldnt-read-cover`; icon buttons in `01-camera` and `05-result`.
- **Cards:** the result header card in `05-result`.
- **Chips:** removable word chips and the barcode badge in `03-confirm-search`; filter and toggle chips in `05-result`.
- **Lists:** two-line rows with thumbnail and chevron in `04-pick-the-album` and `05-result`; grouped settings rows in `06-settings`; recent searches in `08-search-by-text`.
- **Status view:** the centred icon, title, message and actions in `07-couldnt-read-cover`.
- **Floating pill:** "Scan another" in `05-result`.
- **Typography:** the type scale above, as used across all screens.
