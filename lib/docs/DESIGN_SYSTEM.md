# MOGO — Design System & Complete UI Specification
**Version:** 1.0  
**Status:** Design direction approved for implementation  
**Platform:** Flutter (iOS + Android)  
**Product:** MOGO — Smart Food Life  
**Primary market:** Mongolia, with localization-ready foundations

---

## 0. Cursor instructions — read this first

You are implementing the MOGO mobile app UI. Treat this document as the source of truth for design and UI decisions.

### Working rules
1. Inspect the existing repository before changing anything. If the project is empty, scaffold only the UI foundation needed for the first design implementation.
2. Do not replace, reorganize, or rewrite existing architecture without asking. Do not make unrelated changes.
3. Use Flutter/Dart, clean feature-oriented structure, reusable components, and the current stable Flutter SDK already installed in the environment.
4. Do not invent backend endpoints, authentication, payments, or AI functionality. Use mock/demo data and clearly separated repository interfaces for this design phase.
5. Build polished, responsive, working UI—not static mockup-only screens. Buttons, filters, tabs, search, favorites, recipe steps, serving controls, and grocery checkboxes should behave locally where feasible.
6. Keep code readable and maintainable. Avoid giant widget files, excessive abstraction, duplicate components, and unnecessary dependencies.
7. No hard-coded secrets. Never put AI API keys in the Flutter client.
8. Use Mongolian (Cyrillic) as the initial UI language. Keep strings organized so localization can be added.
9. Use real-looking food imagery from stable image assets or existing project assets. If network images are used for prototype, provide graceful placeholders and do not make layout depend on image loading. Prefer local assets once assets are supplied.
10. Accessibility: sufficient contrast, semantics for icons/buttons, minimum 44–48 dp touch targets, readable text, respect system text scaling, and avoid relying on color alone.
11. Implement light theme first. Dark mode is not in MVP scope unless existing project infrastructure already supports it.
12. Before finishing: run formatter, `flutter analyze`, and relevant tests. Report changed files, what works, analysis/test status, and any remaining issues.
13. Do not continue to the next screen/feature if the requested phase is not complete. Work in small checkpoints and summarize before proceeding.

### Initial task when using this file
First inspect the repository and produce a brief implementation plan. Then implement **Design Foundation + Home screen** only, unless the user explicitly asks for all screens in one pass. Ask for approval at the checkpoint if this is an ongoing guided project.

---

# 1. Brand and product design direction

## Brand essence
**MOGO — Smart Food Life**

Product promise: “Өдөр бүр юу идэхээ бодох шаардлагагүй. MOGO таны амьдралд тохирсон хоолыг төлөвлөж өгнө.”

MOGO is a friendly, premium-feeling food lifestyle companion. It is not a generic AI chat interface, a restaurant delivery app, or a calorie tracker first.

## Visual personality
- Warm
- Fresh
- Feminine-leaning, but inclusive
- Premium yet approachable
- Playful in small doses
- Calm and uncluttered
- Appetizing and lifestyle-oriented

Avoid:
- Barbie/pink-only styling
- Childish cartoons
- Overly corporate/clinical wellness visuals
- Dark, heavy, high-contrast luxury styling
- Excessive gradients, glassmorphism, neon, or decorative clutter
- AI-generated-looking UI patterns, generic chat-first screens, unnecessary sparkle icons everywhere

## Visual inspiration direction
Take inspiration from the *qualities* of modern lifestyle, recipe, editorial, and wellness apps:
- Editorial food photography and Pinterest-like inspiration
- Simple, high-quality card layouts
- Warm neutral surfaces
- Clear hierarchy and whitespace
- Small joyful details and subtle motion

Do not copy any specific app screen or brand identity.

---

# 2. Color system

Use semantic color tokens, not arbitrary color literals inside feature widgets. Define tokens in one place and reference them through theme extensions or centralized theme classes.

## Core palette

| Token | Hex | Purpose |
|---|---|---|
| `mogoCoral` | `#F47C68` | Primary brand/action |
| `mogoCoralDark` | `#C65C49` | Accessible pressed/strong text on light surfaces |
| `mogoCoralSoft` | `#FCE8E1` | Secondary action surfaces |
| `mogoCream` | `#FFF8EF` | Main app background |
| `mogoWhite` | `#FFFFFF` | Cards/sheets |
| `mogoSage` | `#A8C6A0` | Fresh/healthy accent |
| `mogoSageDark` | `#557B52` | Sage text/icon |
| `mogoMint` | `#D9E8DC` | Positive/healthy surface |
| `mogoButter` | `#F6D879` | Highlights, badges, rewards |
| `mogoButterSoft` | `#F9EBC6` | Soft highlight surface |
| `mogoPink` | `#EAC8D5` | Favorites/mood accent |
| `mogoSand` | `#E8DFD3` | Neutral secondary surface |
| `mogoText` | `#332C28` | Primary text |
| `mogoTextSecondary` | `#81766E` | Secondary text |
| `mogoTextMuted` | `#A79A90` | Hint/disabled text |
| `mogoBorder` | `#EDE2D5` | Borders/dividers |
| `mogoError` | `#B8423A` | Error text/state |
| `mogoSuccess` | `#557B52` | Success state |
| `mogoWarning` | `#9C7127` | Warning text/state |

## Color proportions
- ~60% warm cream / light neutral background
- ~30% white cards and food imagery
- ~10% coral, sage, butter, and pink accents

Use coral sparingly for the primary action and important interactive states. Do not make every card coral.

## Color usage rules
- Main screen background: `mogoCream`
- Standard content card: `mogoWhite`
- Primary button: `mogoCoral`; button label white
- Secondary button: `mogoCoralSoft`; label `mogoCoralDark`
- Positive/healthy: sage/mint; text/icon should use darker sage
- Highlight/mood: butter yellow with dark brown text
- Favorite/mood accent: soft pink
- Primary text: `mogoText`
- Secondary text: `mogoTextSecondary`
- Disabled: muted neutral, not coral
- Error: error token, with icon/text explanation; never communicate only by color

Do not use `mogoCoral` for small text on cream unless contrast is verified. Prefer `mogoCoralDark` for text.

---

# 3. Typography

## Preferred family
Use **Nunito Sans** (or Nunito if Nunito Sans is unavailable) with Cyrillic coverage. Verify Mongolian Cyrillic glyph coverage before committing the font. If the font asset is not available, use a clean system sans-serif fallback; do not add a broken font reference.

Set typography centrally in `MogoTextTheme` / `ThemeData`.

| Style | Size | Weight | Line height (target) | Usage |
|---|---:|---|---:|---|
| Display | 32 | 800/Bold | 1.15 | Hero headline |
| H1 | 26 | 800/Bold | 1.2 | Screen title |
| H2 | 22 | 700/Bold | 1.25 | Section title |
| H3 | 18 | 700/SemiBold | 1.3 | Card/section title |
| Body Large | 16 | 500/Regular | 1.45 | Main text |
| Body | 14 | 400/Regular | 1.45 | Body/description |
| Label | 13 | 600/SemiBold | 1.3 | Chips/metadata |
| Caption | 12 | 500/Medium | 1.35 | Supporting information |
| Button | 15–16 | 700/Bold | 1.2 | CTA text |

Rules:
- Use sentence case, not ALL CAPS for UI labels.
- Mongolian text must not be clipped or overflow.
- Use at least 14sp for essential text where possible.
- Support system font scaling. Use flexible layouts and avoid fixed heights for text-heavy cards.
- Use line limits only where truncation is intentional and provide detail view for full text.

---

# 4. Spacing, sizing, shape, elevation

## Spacing scale (4 dp base)
`4, 8, 12, 16, 20, 24, 32, 40, 48`

Recommended:
- Screen horizontal padding: 20 dp (compact width may use 16)
- Card content padding: 16–20 dp
- Section gap: 24 dp
- Tight item gap: 8–12 dp
- Bottom content clearance: navigation height + safe area + 16 dp

## Corner radius
| Token | Radius | Usage |
|---|---:|---|
| `radiusXS` | 8 | Tiny chips/compact tags |
| `radiusSM` | 12 | Small controls |
| `radiusButton` | 16 | Buttons/input |
| `radiusCard` | 20 | Standard cards |
| `radiusHero` | 28 | Hero/featured cards |
| `radiusSheet` | 28 | Bottom sheets |
| `radiusPill` | 999 | Pills |

## Borders
- Default border: 1 dp `mogoBorder`
- Avoid strong outlines on every card; use white surface and subtle separation.
- Selected state: coral border (1.5–2 dp) + soft coral background.

## Shadows/elevation
- Use very subtle shadows only for floating actions/cards.
- Prefer tonal separation and border over heavy shadows.
- Standard card shadow: low opacity, blur ~12, offset y ~3; use theme token and keep consistent.
- Avoid multiple stacked shadows.

## Icon system
- Use a single consistent icon family (Lucide-style rounded outline or Material Symbols rounded, consistently).
- Typical sizes: 20, 24, 28.
- Default stroke feel: light/medium, not filled heavy icons.
- Use emoji only for food/mood illustrations or specific friendly labels; never mix emoji randomly into navigation icons.
- Icon-only controls require semantic labels/tooltips.

---

# 5. Component library specification

Create reusable components under a shared UI/design-system location, with names that are clear and not overly generic. Suggested components:

## Buttons
- `MogoPrimaryButton`
- `MogoSecondaryButton`
- `MogoOutlinedButton`
- `MogoIconButton`
- `MogoTextButton`

Specs:
- Primary: coral fill, white label, 48–54 dp height, 16 dp radius
- Secondary: soft coral fill, coral-dark label
- Outlined: white/transparent surface, subtle border
- Text: no container, coral-dark label
- Icon button: minimum 44–48 dp tap area
- Pressed: subtle scale (0.98) or tonal feedback; animation 100–150 ms
- Disabled: low-emphasis neutral fill and label
- Loading: preserve button dimensions; show compact progress indicator; disable duplicate taps
- Buttons should support full-width and intrinsic-width variants

## Cards
- `MogoCard`: base surface with padding/radius/border
- `MogoRecipeCard`: image, title, time, servings, optional cost, favorite action
- `MogoDailyMealCard`: hero recipe + recommendation label + CTA
- `MogoPlanMealCard`: compact meal planned for date/meal slot
- `MogoGroceryItemTile`: checkbox, item, amount, optional category
- `MogoPremiumCard`: premium benefits and CTA
- `MogoEmptyStateCard`: illustration/icon, title, description, optional action

Card behavior:
- Images maintain a defined aspect ratio and use graceful placeholder.
- Avoid nesting tappable controls without clear gesture separation.
- Card actions should be accessible.
- Favor 20 dp standard radius and 28 dp hero radius.

## Chips and filters
- `MogoFilterChip`: selected, unselected, disabled
- `MogoMoodChip`: icon/emoji + label
- `MogoTagChip`: metadata (time, difficulty, dietary label)
- Selected: coral soft background and coral-dark label, optional coral border
- Unselected: white/cream surface, neutral border
- Keep chips compact, horizontal-scroll where necessary

## Inputs
- `MogoTextField`
- `MogoSearchField`
- `MogoDropdownField`
- `MogoStepper` (serving count)
- `MogoBudgetSelector` (budget presets or slider)
- Input height target 52–56 dp; 16 dp radius
- Clear focus state; label/helper/error are separate
- Avoid floating-label overload; prefer clear label + placeholder
- Keyboard type and validation appropriate to field

## Other components
- `MogoSectionHeader`: title + optional “See all”
- `MogoBottomNavigation`: 5 destinations
- `MogoLoadingSkeleton`: card/image/text skeleton
- `MogoErrorState`: friendly message + retry
- `MogoEmptyState`: icon/illustration + message + CTA
- `MogoToast/Snackbar`: success/failure feedback
- `MogoBottomSheet`: rounded top 28 dp, safe area and drag behavior
- `MogoQuantityStepper`: minus/plus and current count
- `MogoTimerControl`: recipe step timer
- `MogoProgressIndicator`: step progress
- `MogoAppBar`: standard title/back/action behavior

---

# 6. Navigation and app shell

## Bottom navigation — 5 tabs
1. **Нүүр** — Home
2. **Төлөвлөгөө** — Meal plan
3. **MOGO** — central AI “What should I cook?” action
4. **Хүнс** — Grocery list
5. **Профайл** — Profile/settings

MOGO central action may be visually emphasized as a coral circular/floating action, but it must not obscure content or conflict with safe areas. The action opens a purposeful “What should I cook?” experience, not a generic chat by default.

Rules:
- Stable selected-state styling
- Labels visible and clear
- Keep navigation accessible
- Use `GoRouter` if it is already chosen/installed; do not add or change routing package without checking project.
- Support back navigation correctly
- Bottom content must account for navigation + safe area

---

# 7. Screen specifications (MVP)

## 7.1 Onboarding / food profile

Goal: gather enough preference context without making setup feel like a long survey.

Flow should be short, friendly, skippable where safe, with clear progress. Use 4–6 steps maximum, or a compact progressive setup.

Suggested steps:
1. Welcome: “Хоолоо сонгох ажлыг MOGO-д даатгая.”
2. Taste/preference: favorite food categories, ingredients, disliked foods
3. Dietary/allergy: allergy and restriction fields; allergy information must be explicit, never inferred
4. Household: number of servings / household size
5. Time and budget: preferred cooking time, optional approximate daily/meal budget
6. Goal: quick meals, healthier, budget, variety, family meals

Design:
- Warm cream background
- Friendly minimal illustration or appetizing food image
- Progress indicator
- Multi-select chip groups
- Continue CTA at bottom; safe-area aware
- Back/skip when appropriate
- Avoid requiring sign-in before user sees value if guest mode is approved for product

Validation:
- Required profile fields only when necessary
- Allergy selection must be clear and user-confirmed
- Do not imply AI-generated meal is guaranteed allergen-free; show safety reminder and encourage ingredient label checks

## 7.2 Home

Goal: answer “What should I cook today?” immediately.

Structure:
- Greeting row: greeting, profile/avatar action
- Subtitle: “Өнөөдөр юу идэх вэ?”
- Featured daily meal card with large food image
- Meal name, cook time, servings, estimated cost (only if data available)
- Recommendation reason (short)
- Primary CTA: “Хоолоо хийх”
- Secondary action: “Өөр хоол санал болго”
- Mood chips: “Хурдан”, “Эрүүл”, “Хэмнэлттэй”, “Гэр бүлийн”, “Амттай зүйл”
- Weekly plan preview
- Favorite/inspiration section
- Quick link to grocery list

Avoid:
- Long feed
- Multiple large CTA buttons competing
- AI chat box taking the entire screen
- Fake precise cost if no source data exists

## 7.3 AI meal picker (“What should I cook?”)

Goal: quickly choose a meal through guided inputs, with optional natural language.

Screen:
- Header “Юу идмээр байна?”
- Mood/goal chips
- Time available choices (10/20/30/45+ minutes)
- Budget choices if user wants
- Available ingredients input (optional)
- Servings selector
- Primary CTA “Надад хоол санал болго”
- Result: recipe cards with explanation and actions
- Regenerate/swap action with a sensible local loading state

Do not present as a blank chat screen. If free-text is included, make it optional and contextual.

## 7.4 Meal planner

Goal: create and edit a 3-day or 7-day plan.

Structure:
- Header “Төлөвлөгөө”
- Week/date navigation
- 3-day / 7-day selector
- Meal slots (breakfast/lunch/dinner only if product scope includes them; otherwise keep meal types configurable)
- Day cards with recipe, time, image thumbnail
- “Хоол солих” action
- “Төлөвлөгөө үүсгэх” CTA
- Show plan generation constraints (time/budget/servings) as compact summary
- Empty state with CTA
- Persist UI changes locally during prototype

Do not crowd all 7 days into narrow cards; use horizontal day selector and a clear day detail view or scroll layout.

## 7.5 Recipe detail

Goal: make the user confident and able to cook.

Top:
- Large image (approx 4:3)
- Recipe title
- Favorite toggle
- Time, servings, difficulty
- Estimated cost only if known

Content:
- Short description
- Ingredient list with quantities
- Servings stepper; quantity updates should be deterministic in UI
- Ingredient checklist
- Substitutions section (mock data for prototype)
- Step-by-step method
- Start Cooking CTA

Recipe cooking mode:
- Full-screen or focused view
- One step at a time
- Large readable text
- Step progress
- Previous/Next
- Timer when a step includes time
- Exit confirmation if progress could be lost
- Screen should not become text-heavy or require constant scrolling

## 7.6 Grocery list

Goal: shopping is easy and ingredients from planned meals are consolidated.

Structure:
- Header “Хүнсний жагсаалт”
- Progress (checked/total)
- Categories (e.g. Ногоо, Мах, Сүү/өндөг, Бусад) if useful
- Grocery item rows with checkbox, quantity, optional note
- Add item control
- Remove/edit quantity
- “Төлөвлөгөөнөөс үүсгэх” CTA
- Empty state
- Completed items visually muted but remain readable

Prototype interactions:
- Check/uncheck item
- Add item
- Delete item
- Edit quantity
- Progress updates
- Mock consolidation; do not pretend backend sync exists

## 7.7 Favorites

- Saved recipe grid/list with consistent recipe cards
- Search/filter if list grows
- Empty state encourages saving a recipe
- Favorite state consistent across Home, Planner, Recipe detail

## 7.8 Profile / preferences

- User avatar/name optional
- Preference summary
- Allergies/restrictions
- Household servings
- Budget/cooking-time preferences
- Language setting (Mongolian first)
- Notifications
- Subscription section (mock status during UI-only phase)
- Privacy/help/about
- Sign-in/account section only when auth implementation exists; do not show fake connected account status

## 7.9 Subscription / premium

MOGO Premium should feel like an extension of the brand, not a hard-selling ad.

Content:
- Premium value proposition: “Өдөр бүр хоол сонгох, төлөвлөхөд илүү амар.”
- Benefits: personalized daily picks, weekly plans, budget-aware planning, smart grocery list, cooking guidance (only if feature exists)
- Pricing display must use a configurable/mock value and be marked as placeholder in prototype. Do not invent final price or promise trial terms.
- Restore/manage subscription controls only when implemented; otherwise clearly prototype/disabled.

---

# 8. UX behavior, speed and interaction

## Three-tap principle
Common tasks should take about 1–3 taps:
- See daily recommendation: app open
- Start cooking: 1 tap from meal card
- Suggest another meal: 1 tap
- Add recipe to favorites: 1 tap
- Check grocery item: 1 tap
- Swap planned meal: 1–2 taps
- Start meal plan: obvious CTA

## Motion
- Button press: 100–150 ms, subtle scale to 0.98 or tonal feedback
- Card transition: 150–220 ms
- Tab transition: 150–200 ms
- Bottom sheet: natural, short slide
- Favorite: small heart scale/pop
- Loading: skeleton shimmer or simple placeholder, not prolonged spinner
- Use animations only when they improve feedback; avoid continuous decorative animation

## State design
Every screen must account for:
- Initial/loading
- Loaded content
- Empty
- Error/retry
- Offline where relevant
- Disabled/loading CTA
- Success feedback

Use mock/local state in UI prototype; clearly separate from later backend implementation.

---

# 9. Food photography and assets

Food imagery is a major brand asset. Use consistent photographic style:
- Natural window light
- Warm but true-to-food colors
- Appetizing and realistic
- Clean tabletop/setting
- Food is the subject; avoid busy props
- Consistent crop and aspect ratio
- Prefer realistic home-cooked food that feels achievable in Mongolia
- Mix Mongolian everyday dishes with international familiar meals
- Avoid obviously synthetic, distorted food photos

Asset handling:
- Keep image assets in `assets/images/food/` or the existing asset convention.
- Use named assets and an image abstraction/widget.
- If remote image placeholders are used during prototype, add fallback surfaces and do not rely on internet for essential UI layout.
- Do not hotlink assets that have unclear licensing for production.
- Use placeholder image assets in development if approved/licensing is not settled; replace with licensed assets before release.

Suggested sample recipes for prototype (sample data, not nutritional/medical claims):
- Үхрийн махтай ногооны хуурга
- Тахиатай паста
- Өндөгтэй авокадо талх
- Ногоотой будаатай bowl
- Гэрийн банш
- Шарсан загас, ногоо
- Овъёостой өглөөний хоол

---

# 10. Responsive and accessibility

- Design for common phone widths (approximately 320–430 dp); test compact and large phones.
- Avoid horizontal overflow.
- Use scrollable layouts where needed.
- Use safe areas for status/navigation bars.
- Do not hard-code device-specific dimensions.
- Tablet can use a wider max content width and 2-column recipe grids, but phone is primary.
- Ensure contrast is appropriate; verify coral label contrast and use darker coral for text.
- Minimum touch area 44–48 dp.
- Add semantics to icon-only controls.
- Support system text scaling.
- Form controls must have labels and error text.
- Keyboard should not cover primary form actions.
- Respect reduced motion if available.

---

# 11. Suggested Flutter implementation

Use existing project conventions first. If new project is empty, a reasonable structure:

```text
lib/
  app/
    mogo_app.dart
    router/
    theme/
      mogo_colors.dart
      mogo_spacing.dart
      mogo_radius.dart
      mogo_typography.dart
      mogo_theme.dart
  core/
    assets/
    localization/
    utils/
  shared/
    widgets/
      buttons/
      cards/
      chips/
      inputs/
      feedback/
      navigation/
  features/
    onboarding/
      presentation/
    home/
      presentation/
    ai_meal_picker/
      presentation/
    meal_planner/
      presentation/
    recipes/
      presentation/
    grocery_list/
      presentation/
    favorites/
      presentation/
    profile/
      presentation/
    premium/
      presentation/
```

UI-only prototype:
- Use sample data in a dedicated mock/data file.
- Avoid fake repository/API integrations.
- Keep widgets focused and small.
- Do not build backend/auth/subscription/AI during the design phase unless explicitly requested.
- State management should follow the project's existing choice. If no choice exists and the app is small at this stage, choose a simple maintainable solution; don't introduce packages reflexively.
- Theme all screens through centralized tokens.
- Avoid literal hex colors inside individual screen widgets.

---

# 12. Definition of Done — design implementation

A UI phase is complete only when:
- [ ] All screens match MOGO's palette and visual direction
- [ ] Typography is consistent and Mongolian text fits
- [ ] Spacing, radii, and cards use tokens
- [ ] Components are reused where appropriate
- [ ] Loading, empty, error, and success states are considered
- [ ] Common prototype interactions work
- [ ] No overflowing text/layout on tested phone widths
- [ ] Safe areas and keyboard behavior work
- [ ] Icons are consistent
- [ ] Images have graceful loading/error fallback
- [ ] No unexplained arbitrary colors or styling
- [ ] `flutter analyze` has no new issues (or issues are documented)
- [ ] Tests relevant to UI behavior pass
- [ ] Developer reports files changed and known limitations

---

# 13. Recommended implementation checkpoints

Do not build all screens in one uncontrolled code generation pass. Work through these checkpoints:

### Checkpoint A — Design foundation
- Color tokens
- Typography
- Spacing/radius/elevation tokens
- Theme
- Button, card, chip, icon button, app bar
- Bottom navigation
- Skeleton/error/empty components

### Checkpoint B — Home screen
- Greeting/header
- Daily recommendation hero card
- Mood filter chips
- Weekly plan preview
- Favorites/inspiration preview
- Navigation behavior
- Local mock data and interactions

### Checkpoint C — AI meal picker
- Guided preference choices
- Optional ingredient entry
- Results cards
- Local regenerate/filter interactions

### Checkpoint D — Meal planner
- Date/day selection
- Meal slots and plan cards
- Swap UI and mock state

### Checkpoint E — Recipe detail + cooking mode
- Detail screen
- Ingredient list and serving adjuster
- Step-by-step cooking mode
- Timer interaction

### Checkpoint F — Grocery + favorites
- Grocery list, checkboxes, categories, add/edit/delete
- Favorites list and empty state

### Checkpoint G — Profile + premium
- Preferences UI
- Subscription mock presentation
- Settings and support placeholders

At each checkpoint: run format, analyze, test; summarize before moving to the next.

---

# 14. Cursor prompt to begin

Paste this into Cursor after adding this document to the repository (e.g. `docs/DESIGN_SYSTEM.md`):

> Read `docs/DESIGN_SYSTEM.md` fully and treat it as the design source of truth. First inspect the repository and summarize its current structure, Flutter version, dependencies, and existing architecture. Do not edit files yet. Propose a short plan for Checkpoint A (Design Foundation) and Checkpoint B (Home screen), identify any risks or decisions that conflict with existing code, and wait for approval. When approved, implement only Checkpoint A, then run formatter, flutter analyze, and tests. Report the exact files changed, components created, results, and remaining issues. Do not proceed to Checkpoint B until I approve.

---

## 15. Product design decisions to revisit later (not blockers for visual prototype)

- Final logo and wordmark
- Final font asset licensing and Cyrillic glyph verification
- Final food photo library and usage rights
- Pricing and subscription/trial terms
- Dark mode
- Exact AI usage limits
- Family account model
- Nutrition and calorie features
- Notification frequency
- Backend data/API contract

**End of Design System Specification.**
