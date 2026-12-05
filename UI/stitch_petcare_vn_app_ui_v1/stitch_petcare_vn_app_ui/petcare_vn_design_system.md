---
name: "PetCare VN — Warm Medical Pet Passport"
description: "A warm, trustworthy, and approachable light-mode mobile design system for Vietnamese dog and cat owners managing pet health passports and care reminders."
---

## Overview

PetCare VN bridges clinical veterinary trust with the everyday warmth of caring for a beloved dog or cat. Inspired by the clarity of Apple Health and the encouraging friendliness of Duolingo, the interface avoids sterile hospital coldness in favor of crisp white cards resting on a soft off-white canvas, generous breathing room, and calming teal and warm amber accents.

The system is designed mobile-first for pet parents in Vietnam, with full Vietnamese diacritic legibility across all headings, labels, and tabular health metrics.

## Colors

The palette pairs **Calming Teal** (`#0D9488`, with accessible action tone `#00685F` for white-text buttons) with **Warm Amber** (`#F59E0B`) on a clean `#F8FAFC` background and `#FFFFFF` card surfaces. Semantic status colors—**Safe Green** (`#10B981`), **Warning Amber** (`#F59E0B`), and **Urgent Red** (`#EF4444`)—are reserved strictly for vaccination status, deworming reminders, and health alerts.

- **Primary & Calming Teal:** Used for primary actions, active navigation states, and healthy status indicators.
- **Warm Amber:** Used for upcoming care reminders, streak/check-in highlights, and gentle nudges.
- **Surfaces:** Pure white (`#FFFFFF`) cards float over a soft `#F8FAFC` canvas with subtle ambient shadows rather than heavy borders.

```yaml
colors:
  calming-teal: "#0D9488"
  warm-amber: "#F59E0B"
  safe-green: "#10B981"
  warning-amber: "#F59E0B"
  urgent-red: "#EF4444"
  teal-tint: "#F0FDFA"
  safe-surface: "#ECFDF5"
  warning-surface: "#FFFBEB"
  urgent-surface: "#FEF2F2"
  light:
    primary: "#00685F"
    on-primary: "#FFFFFF"
    primary-container: "#CCFBF1"
    on-primary-container: "#134E4A"
    secondary: "#B45309"
    on-secondary: "#FFFFFF"
    secondary-container: "#FEF3C7"
    on-secondary-container: "#78350F"
    background: "#F8FAFC"
    on-background: "#0F172A"
    surface: "#FFFFFF"
    on-surface: "#0F172A"
    surface-container-low: "#F8FAFC"
    surface-container: "#F1F5F9"
    surface-container-high: "#E2E8F0"
    on-surface-variant: "#475569"
    outline: "#64748B"
    outline-variant: "#E2E8F0"
    error: "#DC2626"
    on-error: "#FFFFFF"
    error-container: "#FEE2E2"
    on-error-container: "#991B1B"
  dark:
    primary: "#6BD8CB"
    on-primary: "#003732"
    primary-container: "#29A195"
    on-primary-container: "#00211D"
    secondary: "#FFB95F"
    on-secondary: "#472A00"
    secondary-container: "#EE9800"
    on-secondary-container: "#5B3800"
    background: "#101415"
    on-background: "#E0E3E5"
    surface: "#191C1E"
    on-surface: "#E0E3E5"
    surface-container-low: "#191C1E"
    surface-container: "#1D2022"
    surface-container-high: "#272A2C"
    on-surface-variant: "#BCC9C6"
    outline: "#879391"
    outline-variant: "#3D4947"
    error: "#FFB4AB"
    on-error: "#690005"
    error-container: "#93000A"
    on-error-container: "#FFDAD6"
```

## Typography

**Be Vietnam Pro** leads all headlines, pet names, and card titles with crisp geometric proportions and balanced Vietnamese diacritics. **Plus Jakarta Sans** handles body copy, metadata, and UI labels for effortless scanning on mobile screens. **JetBrains Mono** renders microchip IDs, passport numbers, and tabular dates.

```yaml
typography:
  display-md:
    fontFamily: "Be Vietnam Pro"
    fontSize: 36px
    fontWeight: 700
    lineHeight: 44px
    letterSpacing: -0.5px
  display-md-mobile:
    fontFamily: "Be Vietnam Pro"
    fontSize: 28px
    fontWeight: 700
    lineHeight: 36px
    letterSpacing: -0.25px
  headline-lg:
    fontFamily: "Be Vietnam Pro"
    fontSize: 24px
    fontWeight: 700
    lineHeight: 32px
    letterSpacing: -0.2px
  headline-md:
    fontFamily: "Be Vietnam Pro"
    fontSize: 20px
    fontWeight: 600
    lineHeight: 28px
    letterSpacing: -0.1px
  title-md:
    fontFamily: "Be Vietnam Pro"
    fontSize: 16px
    fontWeight: 600
    lineHeight: 24px
    letterSpacing: 0px
  body-md:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 15px
    fontWeight: 400
    lineHeight: 22px
    letterSpacing: 0px
  body-sm:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 13px
    fontWeight: 400
    lineHeight: 18px
    letterSpacing: 0px
  label-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 14px
    fontWeight: 600
    lineHeight: 20px
    letterSpacing: 0.1px
  label-sm:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 12px
    fontWeight: 600
    lineHeight: 16px
    letterSpacing: 0.2px
  mono-sm:
    fontFamily: "JetBrains Mono"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
    letterSpacing: 0px
```

## Layout & Spacing

The mobile layout uses a **Fluid Single-Column Grid** (`390px` viewport baseline) with `16px` horizontal page margins and a strict `4px` / `8px` spacing scale. Cards sit cleanly with `16px` internal padding and `12px`–`16px` vertical rhythm between sections. A fixed 4-tab bottom navigation bar (`Trang chủ`, `Hồ sơ`, `Lịch tiêm`, `Cài đặt`) with a central floating OCR scan button requires `96px` bottom clearance on scrollable content.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 12px
  gutter-lg: 16px
  gutter-xl: 24px
  section: 24px
  page-margin: 16px
```

## Elevation & Depth

Hierarchy relies on **Ambient Shadows** and gentle tonal contrast between `#FFFFFF` cards and the `#F8FAFC` background. Cards use subtle, diffused shadows (`0 2px 12px rgba(15, 23, 42, 0.04)`) and `1px` low-contrast outlines (`#E2E8F0`) only where separation is needed. The floating center OCR scan button uses a slightly lifted teal-tinted shadow (`0 6px 16px rgba(13, 148, 136, 0.28)`).

## Shapes

Friendly, tactile geometry defines the app: primary cards and reminder tiles use generous `16px` (`lg`) to `20px` (`xl`) corner radii, while action buttons, badges, and pet switcher pills use `9999px` (`full`) or `12px` (`md`) radii. Nested inner containers step down by `4px`–`8px` relative to their parent padding.

```yaml
rounded:
  sm: 8px
  DEFAULT: 12px
  md: 12px
  lg: 16px
  xl: 20px
  full: 9999px
```

## Motion & Micro-interaction

Motion feels responsive and gentle. Tap feedback and tab switches complete in `120ms`, while sheets and modal overlays ease in smoothly over `240ms`. Only `transform`, `opacity`, and color properties animate; no decorative looping animations are used.

```yaml
motion:
  state-change:
    duration: 120ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 240ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  surface-exit:
    duration: 160ms
    delay: 0ms
    timingFunction: cubic-bezier(0.3, 0, 1, 1)
```

## Voice & Content Strategy

- **Tone of voice:** Warm, reassuring, and clear—like a friendly neighborhood vet. Avoid stiff bureaucratic phrasing ("Hồ sơ hành chính") and overly cutesy slang.
- **Capitalisation:** Sentence case across all Vietnamese headings, buttons, and labels (e.g., "Lịch tiêm sắp tới", "Quét sổ tiêm").
- **Terminology:** Use consistent Vietnamese terms: "bé cưng" or pet's name for the pet, "sổ tiêm" for vaccine booklet, "tẩy giun" for deworming, "nhắc lịch" for reminders.
- **Button and action labels:** Action-oriented Vietnamese verb phrases ("Quét sổ tiêm", "Đánh dấu đã tiêm", "Thêm cân nặng").
- **Numbers, dates, and units:** Vietnamese date format `DD/MM/YYYY` (or `DD thg MM`), weight in `kg` with one decimal (`4,8 kg` or `4.8 kg`), and relative time ("Còn 3 ngày", "Hôm nay").

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Badge** → `@components/badge.html` — `badge-numeric`, `badge-dot`
- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Tabs** → `@components/tabs.html` — `tabs-horizontal`, `tabs-with-icon`
