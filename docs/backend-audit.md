# MOGO backend audit

Date: 2026-12-09. MVP date named by the backend task: 2026-12-16.

This is an audit of the Flutter client and of the open pull requests that change its data shapes. It does not add a server. The API that should sit in front of this client is `api/openapi.yaml` (contract v0.1).

## How this was checked

- Local `main` in the environment snapshot was `eef5e8a` ("Initial commit of the MOGO Flutter app"). `git fetch` showed `origin/main` at `34b5c71` ("Add INTERNET permission to the main Android manifest (#2)"). The Dart catalog on that commit matches the snapshot; the three commits after `eef5e8a` add CI, project-tracking docs, and the release `INTERNET` permission.
- Open pull requests on `SunLight9911/MOGO` at audit time: [#4](https://github.com/SunLight9911/MOGO/pull/4), [#5](https://github.com/SunLight9911/MOGO/pull/5), [#7](https://github.com/SunLight9911/MOGO/pull/7), [#8](https://github.com/SunLight9911/MOGO/pull/8), [#9](https://github.com/SunLight9911/MOGO/pull/9).
- Remote heads at audit time: `main`, `chore/ci-sdk-pin`, `docs/project-tracking`, `feat/mvp-hide-fake`, `feat/premium-copy`, `fix/android-release-internet`, `fix/recipe-data`, `fix/recipe-data-followups`, `test/qa-baseline`.
- Model fields below were read from Dart source (`git show` / `git grep`), not from PR descriptions alone. Timer totals were summed from `timerSeconds` on `origin/fix/recipe-data-followups`.

No remote branch defines a `MogoStore` type. A unified store is backlog item MOGO-010 (`BACKLOG.md`), status Todo, owner Apex. It is not an open PR.

## Architecture

MOGO is a single Flutter package (`pubspec.yaml` name `mogo`, `publish_to: none`, SDK `^3.13.5`, version `1.0.0+1`). `lib/main.dart` calls `runApp(const MogoApp())`. There is no dependency injection, repository layer, or code generation.

State is widget-local plus one router:

| Piece | Role |
| --- | --- |
| `MogoApp` (`lib/app/mogo_app.dart`) | `MaterialApp`. Onboarding until `OnboardingScreen.onFinished` flips `_showHome`. That flag is in memory only. |
| `MogoRouter` (`lib/app/navigation/mogo_router.dart`) | `ChangeNotifier`. Tab index, a single `recipeId` (default `'pasta'`), and a stack of `MogoLayer`. |
| `MogoScope` | `InheritedNotifier<MogoRouter>`. Screens read it with `MogoScope.of`. |
| `MogoShell` | `IndexedStack` of five tabs, plus one full-screen child per stack layer. Tabs stay alive, so `setState` in a tab survives a tab switch and dies when the process dies. |

Tabs (`MogoTabIndex`): Home, Discover, Plan, Grocery, Profile.

Overlays (`MogoPlace`): recipe, cooking, search, pantry, add ingredient, assistant, preferences, premium.

Feature folders under `lib/features/` are presentation screens plus `catalog/`. Shared widgets live under `lib/shared/widgets/`. Theme and `MogoCopy` live under `lib/core/`. There is no `lib/data`, `lib/domain`, or `lib/services` directory.

`pubspec.yaml` dependencies are `flutter` (SDK) and `cupertino_icons`. Dev dependencies are `flutter_test` and `flutter_lints`. There is no `http`, `dio`, `retrofit`, `json_serializable`, `freezed`, `flutter_riverpod`, `provider`, `bloc`, `firebase_*`, `shared_preferences`, `hive`, `sqflite`, or `drift`.

`README.md` on `origin/main` states the same boundary: catalog content is mock and static, and nothing loads meals, accounts, or lists from a server.

## Existing integrations, config, and CI

No API client exists. A search of `*.dart`, `*.yaml`, and `*.md` on `origin/main` finds no HTTP client usage. The only network I/O is `Image.network` inside `MogoPhoto` (`lib/shared/widgets/media/mogo_photo.dart`), pointed at hard-coded `https://lh3.googleusercontent.com/aida-public/...` URLs in `MogoImages` (`lib/shared/widgets/chrome/mogo_chrome.dart`). Those URLs are Stitch export assets (MOGO-028, image license still blocked).

`origin/main` (`34b5c71`, PR #2) adds `android.permission.INTERNET` to `android/app/src/main/AndroidManifest.xml`, so release builds can load those images. Debug and profile manifests already had the permission.

There is no `.env`, no flavor config, no base URL, and no backend directory.

CI (`.github/workflows/ci.yml`) is one job, `Flutter 3.47.7`, on pull requests and pushes to `main`:

- `flutter pub get --enforce-lockfile`
- `dart format --set-exit-if-changed .`
- `flutter analyze`
- `flutter test --coverage`

The workflow comment says coverage is collected and a minimum is not enforced. `integration_test/` is not run. There is no backend job and no OpenAPI lint. `.fvmrc` pins Flutter `3.47.7`.

Android `applicationId` is still `com.mogo.mogo` (MOGO-026, blocked). Release builds are signed with the debug keystore (MOGO-027, blocked).

## What the app stores today

Nothing survives a process restart. Writes are toasts or `setState` on top of `const` demo data (`MogoDemo` in `lib/features/catalog/mogo_demo.dart`). `MogoDemo.byId` returns `recipes.first` (the pasta recipe) when the id is unknown. The API contract uses 404 for an unknown id so a client cannot silently open pasta.

### `MogoRecipe` on `origin/main` (`34b5c71`)

```dart
class MogoRecipe {
  final String id;
  final String title;
  final String blurb;
  final String cuisine;
  final String meal;
  final int minutes;
  final String level;
  final int kcal;
  final double rating;
  final String image;
  final String portions;
  final bool favorite; // default false
}
```

`minutes` is a stored `int`. `portions` is display text (`'2 хүний порц'`, `'4 порц'`, `'1 порц'`), not a count. `favorite` is a const flag on the shared catalog, so every viewer sees the same hearts. Seven of the thirteen recipes set `favorite: true`: `pasta`, `noodles`, `avocado`, `teriyaki`, `salmon`, `buuz`, `cake`.

The catalog has these thirteen ids: `pasta`, `khuushuur`, `noodles`, `avocado`, `teriyaki`, `salmon`, `pesto`, `seafood`, `mushroom`, `buuz`, `cake`, `eggs`, `soup`.

Observed `level` strings: `Хялбар` (8), `Хурдан` (1, pesto), `Дунд` (3), `Дунд зэрэг` (1, soup). Observed `meal` strings: `Өглөөний цай`, `Өдрийн хоол`, `Оройн хоол`, `Амттан`. Observed `cuisine` strings are a different set from the preference screen (`Итали зоог`, `Уламжлалт`, `Хурдан хоол`, `Өглөөний цай`, `Эрүүл хоол`, `Монгол амт`, `Амттан`, `Оройн хоол`).

There is no ingredient type and no step type on `main`. Recipe detail (`lib/features/recipe/presentation/recipe_detail_screen.dart`) always renders a private pasta `_base` list of `(label, note, amount, unit)` tuples and four hard-coded steps. The header (title, blurb, cuisine, meal, minutes, level, kcal, image) comes from `MogoDemo.byId`. Servings scale against a hard-coded base of 2, clamped to 1–8. A bookmark icon toggles `_saved` in that screen only. Cooking mode (`lib/features/cooking/presentation/cooking_screen.dart`) ignores the opened recipe: six hard-coded pasta steps, `_index = 2`, `_seconds = 120`, label "Сармисны таймер".

### Grocery on `main` and on the recipe branches

`MogoDemo.grocery` is a const list of records, unchanged on PR #4 and PR #5:

```dart
({String name, String note, String amount, bool checked, String group})
```

Fifteen rows. `amount` is one display string (`'500 г'`, `'2 хумс'`, `'1 л'`), not a number plus a unit. Groups: `Ногоо, жимс`, `Мах, уураг`, `Сүү, цагаан идээ`, `Үр тариа, амтлагч`.

`GroceryScreen` copies `checked` into a `List<bool>` and never writes back to the record. The button labeled "Дууссаныг арилгах" sets every checkbox to false (MOGO-013). It does not delete rows. "Дэлгүүрийн горим эхлүүлэх" shows a toast.

### Pantry, preferences, meal plan, profile, premium

These screens have no model class. Values are literals in the widget.

| Surface | In-memory shape | Persistence |
| --- | --- | --- |
| Pantry stock and expiring rows | Display strings only. Counts `18` / `3` / `14` are literals. Visible rows are 3 expiring + 5 stock. Cookable cards are hard-coded to `eggs` and `soup`. | None. "Гал тогоонд нэмэх" toasts and pops (MOGO-011). |
| Add ingredient | Name text, amount int clamped 0–5000 in steps of 50, category, unit, place, expiry chip. Categories: `Мах, уураг`, `Ногоо, жимс`, `Сүү, өндөг`, `Үр тариа`. Units: `г`, `кг`, `мл`, `л`, `ш`, `боодол`. Places: `Хөргөгч`, `Хөлдөөгч`, `Шүүгээ`. Expiry chips: `+3 хоног`, `+7 хоног`, `+1 сар`. | None. |
| Preferences | Multi-select cuisines (6 labels), diets (5 labels), avoid strings (defaults `Самар`, `Хатуу сармис`, `Далайн сам хорхой`), one cook-time band (`15–20 мин`, `30–45 мин`, `60+ мин`), servings 1–10 (default 2). | Toast only. |
| Meal plan | Week painted as January 2025, days 22–28. Header stays "Лхагва гараг" when the selected day changes. Three slots (breakfast `avocado` 08:00, lunch `teriyaki` 13:00, dinner `pasta` 19:30) do not change with the day. Snack row toasts. "Худалдаж авах жагсаалт гаргах" switches to the grocery tab and does not copy ingredients (MOGO-012, MOGO-030, MOGO-031). | None. |
| Favorites | `recipe.favorite` plus a `favorite:` argument on `RecipeTile`. Discover filters `MogoDemo.recipes.where((recipe) => recipe.favorite)`. The heart is not tappable. Profile copy says "12 хадгалсан"; the catalog has 7 flags (MOGO-015). | None. |
| Search | Case-insensitive contains on `title`, `cuisine`, and `meal`. Quick filters: `< 25 мин` is `minutes < 25`, `Хялбар жор` is `level == 'Хялбар'`. Chip "Гэрт байгаа орцоор" matches everything (`_quickIndex` 3 falls through to `true`, MOGO-014). Recent searches are const strings. | None. |
| Home | Mood chips and category chips change selection color only (MOGO-014). Picks are `byId('pasta')`, `khuushuur`, `noodles`. | None. |
| Assistant | Appends a fixed Mongolian sentence. No network. Cooking shortcut opens cooking mode. On `main` that mode is the pasta timer. | None. |
| Profile | Static person "Анударь Батбаяр", `@anudari.b`, stats `12` / `35` / `8`, streak copy. Logout toasts "Зочин горимд үлдлээ." Language toast says Mongolian is active. Privacy toasts that the page will open later (MOGO-037). | None. |
| Onboarding | Three slides. "Нэвтрэх" calls the same `onFinished` as skipping. No credentials. | Session flag only. |
| Premium (`main`) | Yearly `₮119,000` (copy says `₮9,900` per month) and monthly `₮19,900`, plus a 7-day trial toast. `BACKLOG.md` MOGO-016 marks those figures as prototype copy. The design system forbids treating them as a final price. | Toast only. No receipt. |

Pantry categories (`Сүү, өндөг`, `Үр тариа`) and grocery groups (`Сүү, цагаан идээ`, `Үр тариа, амтлагч`) are two lists. Ingredient units on the recipe branches (`г`, `мл`, `ш`, `хумс`, `халбага`, `чимх`, `зүсэм`) are a third list. The contract keeps them as separate fields.

## Open PRs and the shapes they introduce

### PR #4 `fix/recipe-data` — per-recipe ingredients, steps, tags

The first reviewed head was `4f81ba6`. It adds `MogoIngredient` and `MogoRecipeStep` and hangs them on `MogoRecipe`. On that commit `minutes` is still a stored `int`. `recipeId` moves onto `MogoLayer` so two stacked recipes do not share one id. Cooking starts at step 1 and reads `timerSeconds`. The overlay `ColoredBox` becomes a `Material` (the ListTile assertion, MOGO-004). The branch head is now `fd697c3`, which already uses the derived getter. Buuz on that head is still the 3780-second sum (63 minutes) first seen on `27c272d`, not the 61 minutes on followups `f1fcd0f`. The contract rounding rule is unchanged.

`MogoIngredient` (verified on both #4 and #5):

| Field | Dart type | Meaning in the source comment |
| --- | --- | --- |
| `name` | `String` | Canonical match key: lowercase, trimmed, single spaces, no amount and no preparation. The same food uses the same key on every recipe. |
| `label` | `String` | Text the cook sees. |
| `note` | `String` | Preparation note. Required. May be empty in principle; the demo rows are non-empty. |
| `amount` | `double` | Quantity written for `MogoRecipe.baseServings`. |
| `unit` | `String` | Unit the cook sees. |

`MogoRecipeStep`: `title`, `body`, `timeLabel` (`String`), `timerSeconds` (`int?`, omitted when the step has no countdown), `tip` (`String?`).

`MogoRecipe` gains `baseServings` (`int`, assert `> 0`), `ingredients`, `steps`, and `tags` (`List<String>`, lowercase, from `MogoDemo.tagVocabulary`).

Tag vocabulary on both branches:

`эрүүл`, `цагаан хоол`, `хурдан`, `өглөө`, `орой`, `амттан`, `монгол`, `итали`, `ази`, `махтай`.

Pasta's first ingredient on this branch is `name: 'тахианы цээж'`, `label: 'Тахианы цээж мах'`, `note: 'жижиг шоо дөрвөлжин хэрчсэн'`, `amount: 250`, `unit: 'г'`. Flour keys on #4 are still split: `хуушуурын гурил` and `буузны гурил`.

### PR #5 `fix/recipe-data-followups` — derived minutes, one flour key

Stacked on #4 (GitHub stack position 2). Head `f1fcd0f`. `minutes` is no longer a constructor argument. It is a getter: sum of `timerSeconds` (null counts as 0), divided by 60, then `num.round()`. Dart rounds halfway cases away from zero, so 30 seconds becomes 1 and 90 seconds becomes 2. A step with no timer, such as pasta's "Нэгтгэх" (`timeLabel: 'Бэлэн'`), adds nothing. `MogoDemo.quickMinutes` is `20`. The source comment says the tag `хурдан` is valid only when `minutes` is at most that value. #5 also points both flour lines at `name: 'гурил'` while `label` stays `Хуушуурын гурил` / `Буузны гурил`. `MogoAmountLabel.format` changes how a scaled quantity is drawn (short decimals under 1, `<1` when two decimals would still show 0). That formatter is client display, not a stored field.

Derived minutes from the followups file, next to the stored `minutes` on `origin/main`:

| id | `main` stored `minutes` | #5 sum of `timerSeconds` | #5 rounded minutes | `хурдан` on #5 |
| --- | --- | --- | --- | --- |
| pasta | 25 | 1200 | 20 | no |
| khuushuur | 15 | 1740 | 29 | no |
| noodles | 20 | 600 | 10 | yes |
| avocado | 10 | 660 | 11 | yes |
| teriyaki | 25 | 1260 | 21 | no |
| salmon | 20 | 780 | 13 | no |
| pesto | 15 | 720 | 12 | yes |
| seafood | 30 | 1140 | 19 | no |
| mushroom | 20 | 960 | 16 | no |
| buuz | 45 | 3660 on `f1fcd0f`; 3780 on `fd697c3` | 61 on `f1fcd0f`; 63 on `fd697c3` | no |
| cake | 35 | 1740 | 29 | no |
| eggs | 15 | 540 | 9 | yes |
| soup | 25 | 1080 | 18 | no |

No #5 recipe over 20 minutes carries `хурдан`. Seafood is 19 minutes and does not carry the tag. The rule is an upper bound, not "every short recipe is `хурдан`".

Search's `< 25 мин` filter uses `recipe.minutes`. After #5, that set is not the set `main` produces. A client that builds a #5 `MogoRecipe` with an empty `steps` list will display 0 minutes, because the getter does not read a stored field.

### PR #7 `feat/premium-copy`

Removes the price cards and the trial button. The screen says premium is not ready and the button is "Ойлголоо", which only pops the route. This conflicts with shipping a live charge against the `₮119,000` / `₮19,900` copy. The contract still defines QPay endpoints, because the backend task asks for them, and it refuses to treat the Flutter strings as the price list.

### PR #8 `feat/mvp-hide-fake`

Adds `MogoFeatures` flags, defaulting the assistant, the fake profile, the login link (`showOnboardingLogin = false`), store mode, and several other surfaces to hidden. The widgets stay in source. A backend that assumes the login button is on screen is ahead of this branch.

### PR #9 `test/qa-baseline`

Tests and a 60% line-coverage gate, written against the pre-#4 client: `MogoRecipe` has no ingredient class, and cooking still starts at `_index = 2`. Merging #4 and #9 together will need the tests rebased. The coverage gate is not on `origin/main` yet.

### Divergence the contract has to name

| Topic | `origin/main` | In flight | Contract v0.1 |
| --- | --- | --- | --- |
| Ingredients and steps | Pasta literals on the detail screen. Cooking ignores the open recipe. | #4/#5 put `name`, `label`, `note`, `amount` (`double`), `unit` on each recipe, and steps with `timerSeconds`. | Detail and list both return that object so a #5 `MogoRecipe` can be constructed. `amount` is a number. |
| `minutes` | Stored int. | #4 stores it. #5 derives it from timers. Apex confirmed #4 will merge and the stored field will be replaced by the derived value. The two numbers disagree for every current id (table above). | Response-only. `readOnly: true`. No request schema accepts it. Value is the #5 getter: sum of `timerSeconds` (null counts as 0) / 60, then Dart `num.round()` (half away from zero). |
| Flour key | Absent. | #4: `хуушуурын гурил` and `буузны гурил`. #5: both `гурил`. | Canonical `name` follows the #5 rule. Seed data should use `гурил`. |
| `favorite` | Const on the shared recipe. | Unchanged (still a flag on the demo recipe). | Per-user join. The response field is still `favorite` so it maps onto `MogoRecipe.favorite`. Anonymous reads send `false`. The seven demo flags are not a global column. |
| Unknown recipe id | `byId` returns pasta. | Same helper. | `404` `recipe_not_found`. |
| Grocery `amount` | Display string. | Same record. | Stays a string. It is a different field from ingredient `amount`. |
| Pantry | Display strings, numeric amount only on the add form. | Unchanged. | `name` (canonical), `label` (the text field), `amount` (number), `unit`, plus place, category, expiry. |
| Meal plan | One fake Wednesday, three fixed slots. | Unchanged. #8 may toast "Тун удахгүй" on the snack row. | A Monday-based week of dated slots. |
| Premium | Fake tugrik amounts and a trial toast. | #7 removes the purchase UI. Roadmap file puts payment in P2 (MOGO-036) until the founder sets a price. | Invoice endpoint exists. Amount comes from server configuration. Unconfigured plans return `payments_unconfigured`. The callback does not grant premium by itself. |
| Login UI | "Нэвтрэх" finishes onboarding. | #8 hides it. | Register, login, refresh, and logout exist. Guest `GET /recipes` stays available so the shell can read the catalog before that button returns. |
| Store | Screen `setState` and `MogoDemo`. | No `MogoStore` branch. MOGO-010 is the intended client cache. | User-owned resources are the server copies. A future store should cache these payloads, not invent a second schema. |

## Capabilities missing for a 2026-12-16 backend

Roadmap language in `DEVELOPMENT_ROADMAP.md` puts accounts, notifications, family sync, premium payment, and the AI assistant in P2, and puts on-device or in-memory persistence in P1 (MOGO-009, MOGO-010). The backend task asks for the P2 surface in the same MVP window. The contract covers the task list. It does not pull P2 product copy (prices, trial, "4 devices", "500+ recipes") forward.

| Capability | Today | v0.1 contract |
| --- | --- | --- |
| Auth | No accounts. Logout is a toast. | Email and password. JWT access and JWT refresh. Argon2id password hashes. Refresh rotation and revocation on logout. |
| User | Static profile strings. | `GET` and `PATCH /users/me`. |
| Recipes | 13 const recipes. Search is local and skips ingredients. | Read-only catalog. List with `q`, tags, canonical ingredients, meal, cuisine, level, `maxMinutes`, pagination. Detail by id. |
| Favorites | 7 shared flags. Heart is not a control. | Per-user put/delete. `favorite` on the recipe payload. |
| Weekly meal plan | One painted week in January 2025. | One resource per Monday. Replace week, add, patch, and delete slots. |
| Grocery | 15 const rows, session checkboxes. | CRUD. Optional delete of checked rows (the label on the button). Generate rows from a week. |
| Pantry | Literals. Add does not insert. | CRUD with canonical `name` so a later match can use the #4 comment's key comparison. |
| Preferences | Form state. Allergens are not applied to suggestions (MOGO-033). | Replace-the-document `GET`/`PUT`. Avoid-list is user-entered text. The server must not invent "safe for this allergy". |
| Payments (QPay) | Toast. No merchant call. | Create invoice, inbound callback, payment status. See the security note below. |
| AI assistant | Canned reply. | Out of this contract. Roadmap P2. No endpoint is invented here. |
| Notifications, family sharing, privacy policy, crash reporting | Absent. Several are founder-blocked. | Out of this contract. |

## Approved stack for the later implementation

Recorded here so the contract and the service match. None of this is in the repo yet.

- TypeScript and NestJS, code under `backend/`.
- PostgreSQL and Prisma, migrations checked in.
- JWT access token and JWT refresh token. Passwords hashed with argon2id.
- `class-validator` constraints aligned with this OpenAPI file.
- OpenAPI served by the Nest Swagger module from the same shapes. `api/openapi.yaml` is the source the app reviews; the Nest document should follow it rather than drift.
- Jest and supertest.
- Local Postgres via docker-compose.
- A separate `backend` CI job (install, lint, test, OpenAPI diff or lint). The Flutter job stays as it is.
- Secrets only through the environment. Commit `backend/.env.example` with empty placeholders when the service exists. Do not commit `.env`. Do not commit QPay username, password, invoice code, or JWT secrets. No deploy and no paid project in that step.

Suggested variable names, with no values: `DATABASE_URL`, `JWT_ACCESS_SECRET`, `JWT_REFRESH_SECRET`, `JWT_ACCESS_TTL_SECONDS` (contract default 900), `JWT_REFRESH_TTL_SECONDS` (contract default 2592000), `QPAY_BASE_URL` (sandbox `https://merchant-sandbox.qpay.mn` until a founder says otherwise), `QPAY_USERNAME`, `QPAY_PASSWORD`, `QPAY_INVOICE_CODE`, `QPAY_CALLBACK_URL`, `PREMIUM_MONTHLY_AMOUNT_MNT`, `PREMIUM_YEARLY_AMOUNT_MNT`.

## Risks

Security

- The client has no session. Anything that later stores a JWT on the device needs a deliberate store (the OS keystore), and logout must drop both tokens.
- Refresh tokens are JWTs with a server-side `jti` allowlist so logout and rotation can revoke them. A signature check alone cannot revoke a JWT.
- Password hashes are argon2id. The API never returns `password` or a hash.
- Login failures use one message for an unknown email and a wrong password.
- QPay's callback is not proof of payment. Merchant v2 docs (`developer.qpay.mn`, version 2.0.0, read 2026-12-09) say to confirm with `POST /v2/payment/check`. A third-party SDK page describes a JSON body `{ "invoice_id": "..." }`. Another page of that same site reads `payment_id`. The contract accepts either field and requires the check call, using server credentials, before status becomes `paid`. Bank account numbers inside a QPay check response are not part of the MOGO response.
- Premium becomes active only after that check shows a paid amount covering the invoice. The success path is not a toast.
- Prices on `main` are prototype copy. Turning them into a live charge before the founder sets `PREMIUM_*_AMOUNT_MNT` is the failure MOGO-016 describes. Unset amounts stay `payments_unconfigured`.
- Allergen strings are sensitive. Suggestions may exclude a recipe that contains a listed ingredient. They must not claim a meal is safe.
- Recipe images are third-party URLs with no recorded license (MOGO-028). The API can return the URL the catalog already uses. It should not be treated as a right to redistribute.
- Release signing and `applicationId` are still placeholders (MOGO-026, MOGO-027).
- No privacy policy text exists (MOGO-037). Accounts collect email and food data before that page exists. That is a product gate, not something this contract writes.

Data shape

- Shipping the API against `origin/main` without #4/#5 leaves the client unable to render per-recipe ingredients. Shipping it against #4 without #5 leaves two flour keys and a stored `minutes` that disagrees with the timer sum.
- Grocery `amount` (string) and ingredient `amount` (double) share a name and differ in type. Generated grocery lines copy `label` into grocery `name`, and store the canonical key separately as `ingredientName`.
- `MogoDemo.byId`'s pasta fallback will hide 404s if the client keeps using it for API ids.
- Meal-plan kcal labels on the screen duplicate `recipe.kcal` and can drift. The contract does not add a second kcal field on the slot.
- Preference cuisines and `recipe.cuisine` are different vocabularies. The contract does not merge them.
- Pantry "18 ingredients" and profile "12 saved" do not match the structs on screen (MOGO-015). The API should return counts from the stored rows.

CI and process

- OpenAPI lint is local for this PR. It is not a GitHub Actions step.
- A backend job does not exist yet. Flutter CI will not compile Nest or Prisma.
- PR #9's coverage gate and PR #4's model will conflict until rebased. This contract does not change `lib/` or tests.
- No `MogoStore` PR is open. If that refactor lands with different field names, this contract and the store need a follow-up before the client binds to either.

## Contract scope

`api/openapi.yaml` is OpenAPI 3.0.3, version `0.1.0`. It has no server implementation. Base URL in the file is `http://localhost:3000` for a later Nest process. Paths are under `/v1`.

Recipe JSON uses the Dart names: `id`, `title`, `blurb`, `cuisine`, `meal`, `minutes`, `level`, `kcal`, `rating`, `image`, `portions`, `baseServings`, `favorite`, `tags`, `ingredients[]` (`name`, `label`, `note`, `amount`, `unit`), `steps[]` (`title`, `body`, `timeLabel`, `timerSeconds`, `tip`). `minutes` is `readOnly` and is computed from `timerSeconds`. It is not a column a client can write.

User-owned ids are UUIDs. Recipe ids stay the slug strings the router already uses (`pasta`, `khuushuur`, and the rest).

## Review resolutions

Apex (review on `b69b467`, submitted against `a73bd0c`) and Sarah (review on `b69b467`) asked for the following. The contract now says:

- Grocery import takes required `mode=merge|replace`. Rows collapse on `ingredientName` + `unit`. Numeric `amount` values are summed, then rendered as the display string. `group` for those rows is `Жороос`. Repeating the same mode against an unchanged plan inserts nothing.
- `POST /v1/payments/qpay/invoices` requires `Idempotency-Key`. The same key returns the original payment for 24 hours from `createdAt`. A pending invoice is reused only for 15 minutes, then it expires. The callback signature is the `X-Mogo-Callback-Signature` header (HMAC-SHA256 of the raw body). The secret is not in the URL. The callback is rate limited (`429` + `Retry-After`) and does not extend `paidUntil` when the payment is already `paid`. Monthly coverage is 30 days. Yearly coverage is 365 days, measured from the later of the verification time and the current `paidUntil`.
- `minutes` is `readOnly`. `maxMinutes` is an inclusive bound. The `< 25 мин` chip maps to `maxMinutes=24`. The `хурдан` filter is `maxMinutes=20`.
- `mode=merge` leaves an existing row alone, including when it is checked. It does not add a duplicate. `skipped` counts those keys. A missing recipe id on a slot returns `404` and writes nothing.
- `DELETE /v1/users/me` deletes the account and the rows that belong to it.
- Refresh and logout may return `429` with `Retry-After`. Any operation may return `500` `internal_error` with no stack trace.
- Recipes and favorites are paginated. Grocery and pantry return the full list in v0.1. `date-time` values are UTC with a `Z` offset.
- `PantryCategory` is the four add-ingredient labels, each quoted so the comma stays inside the value.
- `cookTime` and `PremiumStatus.plan` include `null` in the enum.
- Payment operations are marked "Not enabled for MVP" and return `501` `payments_not_enabled` until a founder enables them. The callback, while disabled, returns `200` and does not grant premium.
- Pantry `name` is normalized on write (trim, lowercase, single spaces). A 75% pantry-to-recipe match and grocery undo/restore are out of scope for v0.1.

## OpenAPI lint

Re-run from the repository root on 2026-12-09 after the post-approval follow-ups. No ignore file was added.

`npx --yes @redocly/cli@1.34.5 lint api/openapi.yaml --format=stylish`

Exit code 0. Redocly's recommended ruleset reported the file valid, with two warnings:

- `info-license` at `api/openapi.yaml:2:1`. The repository has no `LICENSE` file, so the spec does not invent one.
- `no-server-example.com` at `api/openapi.yaml:54:10`. The only server URL is `http://localhost:3000`, because this PR does not deploy a host.

`npx --yes @apidevtools/swagger-cli@4.0.4 validate api/openapi.yaml`

Exit code 0. Output: `api/openapi.yaml is valid`. That package's install note says it is abandoned in favor of Redocly.

## What this change deliberately leaves out

No Nest app, no Prisma schema, no docker-compose, no `.env`, no Flutter client, and no migration of `MogoDemo` into SQL. CI on this branch lints `api/openapi.yaml` in a separate OpenAPI job. The Nest service is a later PR.
