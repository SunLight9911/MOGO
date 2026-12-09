---
name: Kinfolk Culinary Editorial
colors:
  surface: '#fcf9f2'
  surface-dim: '#dcdad3'
  surface-bright: '#fcf9f2'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#f6f3ec'
  surface-container: '#f0eee7'
  surface-container-high: '#ebe8e1'
  surface-container-highest: '#e5e2db'
  on-surface: '#1c1c18'
  on-surface-variant: '#56423e'
  inverse-surface: '#31312c'
  inverse-on-surface: '#f3f0ea'
  outline: '#89726d'
  outline-variant: '#dcc0bb'
  surface-tint: '#9e412e'
  primary: '#9e412e'
  on-primary: '#ffffff'
  primary-container: '#e77961'
  on-primary-container: '#601405'
  inverse-primary: '#ffb4a4'
  secondary: '#546348'
  on-secondary: '#ffffff'
  secondary-container: '#d4e5c4'
  on-secondary-container: '#58674c'
  tertiary: '#695d47'
  on-tertiary: '#ffffff'
  tertiary-container: '#a5977e'
  on-tertiary-container: '#39301d'
  error: '#ba1a1a'
  on-error: '#ffffff'
  error-container: '#ffdad6'
  on-error-container: '#93000a'
  primary-fixed: '#ffdad3'
  primary-fixed-dim: '#ffb4a4'
  on-primary-fixed: '#3e0500'
  on-primary-fixed-variant: '#7f2b19'
  secondary-fixed: '#d7e8c6'
  secondary-fixed-dim: '#bbccab'
  on-secondary-fixed: '#121f0a'
  on-secondary-fixed-variant: '#3c4b32'
  tertiary-fixed: '#f2e0c5'
  tertiary-fixed-dim: '#d5c4aa'
  on-tertiary-fixed: '#231a0a'
  on-tertiary-fixed-variant: '#504531'
  background: '#fcf9f2'
  on-background: '#1c1c18'
  surface-variant: '#e5e2db'
typography:
  display:
    fontFamily: Plus Jakarta Sans
    fontSize: 44px
    fontWeight: '700'
    lineHeight: 52px
    letterSpacing: -0.03em
  display-mobile:
    fontFamily: Plus Jakarta Sans
    fontSize: 34px
    fontWeight: '700'
    lineHeight: 42px
    letterSpacing: -0.025em
  headline-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 32px
    fontWeight: '600'
    lineHeight: 40px
    letterSpacing: -0.02em
  headline-lg-mobile:
    fontFamily: Plus Jakarta Sans
    fontSize: 26px
    fontWeight: '600'
    lineHeight: 34px
    letterSpacing: -0.015em
  headline-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 22px
    fontWeight: '600'
    lineHeight: 30px
    letterSpacing: -0.01em
  headline-sm:
    fontFamily: Plus Jakarta Sans
    fontSize: 18px
    fontWeight: '600'
    lineHeight: 26px
  body-lg:
    fontFamily: Nunito Sans
    fontSize: 17px
    fontWeight: '400'
    lineHeight: 27px
  body-md:
    fontFamily: Nunito Sans
    fontSize: 15px
    fontWeight: '400'
    lineHeight: 24px
  body-sm:
    fontFamily: Nunito Sans
    fontSize: 13px
    fontWeight: 20px
  label-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 14px
    fontWeight: '600'
    lineHeight: 18px
    letterSpacing: 0.01em
  label-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 12px
    fontWeight: '600'
    lineHeight: 16px
    letterSpacing: 0.02em
  label-sm:
    fontFamily: Plus Jakarta Sans
    fontSize: 11px
    fontWeight: '600'
    lineHeight: 14px
    letterSpacing: 0.03em
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  gutter: 1rem
  gutter-mobile: 0.75rem
  margin: 1.5rem
  margin-mobile: 1.25rem
  space-xs: 0.25rem
  space-sm: 0.5rem
  space-md: 1rem
  space-lg: 1.5rem
  space-xl: 2.5rem
---

## Brand & Style

This design system expresses a warm, mindful, and refined culinary experience tailored for modern Mongolian food culture. The aesthetic bridges Scandinavian editorial purity with Japanese functional minimalism—characterized by unhurried layouts, thoughtful whitespace, organic textural warmth, and intimate food imagery. 

The interface avoids technical sterility or clinical recipe-app conventions. Instead, it reads like an archival food journal: quiet, tactile, hospitable, and deliberate. High typography contrast pairs with warm earthy tones, grounding digital interactions in organic cooking sensations—clay, cast iron, raw linen, dried herbs, and steamed dough.

## Colors

The palette draws directly from tactile kitchen staples and earthy natural pigments:

- **Canvas & Surfaces**: The primary background is `Warm Ivory` (`#FAF7F0`), establishing a calm, paper-like foundation. Card elements and focal surfaces lift slightly into `Pure White` (`#FFFFFF`). Structural division relies on `Soft Border` (`#EAE5DC`), avoiding harsh lines.
- **Typography & Ink**: Primary body and editorial titles use deep `Espresso` (`#292821`), providing legible contrast without the clinical starkness of pure black. Supporting metadata, timestamps, and ingredients utilize `Warm Gray` (`#77746C`).
- **Interactive & Semantic Accents**: The lead interactive tone is `Terracotta` (`#E77961`), reserved for focal CTAs, cook timers, and active highlights. `Olive Sage` (`#78886B`) communicates ingredient balance, botanical freshness, and curated tags. `Oat` (`#E9D8BD`) serves as a soft, comforting neutral badge fill.
- **Emotional Sparks**: Seasonal badges and gentle notices use `Soft Pink` (`#EAC8D5`) and `Butter Yellow` (`#F6D879`) sparingly to impart warmth without cluttering the editorial restraint.

## Typography

The typography pairs the structured clarity of **Plus Jakarta Sans** for titles, numerical callouts, and navigational cues with the humanist curves of **Nunito Sans** for editorial copy, cooking instructions, and ingredient stories.

Editorial hierarchy is maintained through substantial scale jumps rather than heavy weight variations. For Mongolian Cyrillic and script adaptations, line-height is intentionally relaxed (1.5–1.6× body size) to accommodate vertical descenders and diacritics without crowding. Headlines utilize optical letter-tightening for an intentional print-publication cadence.

## Layout & Spacing

Layouts follow an asymmetric editorial grid rather than dense, utilitarian data charts. Spacing emphasizes airiness, treating empty space on the `#FAF7F0` canvas as a deliberate visual rest between sensory recipes and culinary photography.

- **Mobile Viewports (under 600px)**: 4-column layout with 20px (`1.25rem`) side margins and 12px (`0.75rem`) gutters. Content shifts between full-bleed photographic reveals and offset indented recipe steps.
- **Tablet / Expanded Viewports (600px+)**: 8-column layout with 24px (`1.5rem`) side margins. Allows recipe imagery and ingredient preparation timelines to rest side-by-side without visual compaction.
- **Vertical Rhythm**: Generous vertical spacing (`space-xl`) isolates featured preparation steps, preventing screen fatigue while cooking hands-on.

## Elevation & Depth

Visual depth avoids cold drop-shadows or stark dark glows. Depth is created through a gentle layered tactile approach:

1. **Substrate Separation**: The canvas sits on `Warm Ivory` (`#FAF7F0`), while interactive cards and floating surfaces utilize `Pure White` (`#FFFFFF`).
2. **Hairline Outlines**: Surface boundaries are articulated through fine `1px` borders in `Soft Border` (`#EAE5DC`), giving components the defined finish of artisan paper stationery.
3. **Warm Ambient Glow**: Floating actions (e.g., active timers or primary sticky buttons) cast an ultra-soft, warm-toned shadow: `box-shadow: 0 10px 30px -4px rgba(41, 40, 33, 0.05), 0 4px 12px -2px rgba(231, 121, 97, 0.12)`.

## Shapes

The shape system expresses Scandinavian ceramic craft—organic, soft, and comfortable to touch.

- **Standard Containers & Cards**: Defined at 16px to 18px radii, balancing architectural clarity with soft physical touchpoints.
- **Hero Recipe Imagery & Featured Modals**: Scaled up to 24px corner radii (`rounded-xl`), creating distinct, pillowy frames for natural food photography.
- **Pills & Chips**: Full continuous rounding (9999px) for nutritional badges, prep tags, and ingredient chips, mimicking smooth pebbles.

## Components

### Buttons
- **Primary Action**: Solid `Terracotta` (`#E77961`) surface, `Pure White` text, 14px vertical padding, fully pill-shaped or soft `rounded-lg` (16px). Subtle warm elevation on press.
- **Secondary Action**: Bordered in `Soft Border` (`#EAE5DC`) over `Pure White`, text in `Espresso` (`#292821`).
- **Tertiary / Ghost**: Borderless, `Espresso` or `Olive Sage` label with subtle underline or trailing editorial glyph (`→`).

### Chips & Dietary Badges
- Pill-shaped tactile containers with 6px vertical and 14px horizontal padding.
- Neutral tags leverage `Oat` (`#E9D8BD`) at 40% opacity with `Espresso` text.
- Herb and sustainability indicators use `Olive Sage` tint (`#78886B` at 12% opacity with `#4D5C43` text).

### Recipe & Step Lists
- Step-by-step markers feature rounded ceramic circle badges containing bold `Plus Jakarta Sans` numerals in `Terracotta` or `Olive Sage`.
- Items are separated by airy spacing (`space-md`) and gentle `#EAE5DC` divider rules instead of boxed enclosure.

### Checkboxes & Toggle Controls
- Custom rounded squares (8px radius) with `#EAE5DC` borders.
- Active state fills with `Olive Sage` (`#78886B`) or `Terracotta` (`#E77961`) displaying an unhurried, hand-drawn check indicator in white.

### Input Fields & Smart Search
- Field surfaces use `Pure White` encased in a crisp `1px` `#EAE5DC` border with `rounded-lg` (16px) corners.
- Placeholder text sits in `Warm Gray` (`#77746C`). Active focus shifts the border smoothly to `Terracotta` without synthetic blue outer glows.

### Editorial Recipe Cards
- Pure white ceramic card backing set against the ivory canvas, surrounded by a 1px `#EAE5DC` border.
- Generous 16px internal padding, paired with 4:3 or 1:1 photography with 14px internal corner curves.
- Time, difficulty, and portion counts display as minimalist metadata rows in `label-md` uppercase typography.

### Specialized App Elements: Cooking Mode Timeline
- A distraction-free step display featuring dynamic sizing: active step scales to `headline-md` in `Espresso`, while inactive steps fade softly to `Warm Gray` at 40% opacity.
- Embedded countdown timers display in large tabular `Plus Jakarta Sans` numbers framed in soft `Butter Yellow` (`#F6D879`) pill rings.