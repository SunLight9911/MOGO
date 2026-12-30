# MOGO

MOGO is a **Smart Food Life** prototype: a Flutter food and meal app for planning what to eat, browsing recipes, and keeping a grocery list. The interface is Mongolian (Cyrillic).

The shell has five tabs, left to right:

| Tab | Label | Screen |
| --- | --- | --- |
| Home | Нүүр | Greeting, today's meals, and suggestions |
| Discover | Нээх | Browse recipes and favorites |
| Plan | Төлөвлөгөө | Meal plan |
| Grocery | Сагс | Shopping list |
| Profile | Профайл | Profile and settings entry points |

Onboarding opens first. Recipe detail, cooking, search, pantry, the assistant, preferences, and premium are pushed above those tabs.

## SDK

Use **Flutter 3.47.7** (Dart 3.13.5, stable channel, revision `abaf9c523780a608bd46686fd5e53740a07077f8`). That revision is recorded in `.metadata`. The same version is pinned in:

- [`.fvmrc`](.fvmrc) — for [FVM](https://fvm.app)
- [`.github/workflows/ci.yml`](.github/workflows/ci.yml) — `flutter-version: "3.47.7"`

### Install with FVM

```bash
dart pub global activate fvm
fvm install
fvm use 3.47.7
fvm flutter --version
```

`fvm install` reads `.fvmrc`. The local SDK link lives under `.fvm/` and is gitignored.

### Install without FVM

Install the [Flutter 3.47.7 stable SDK](https://docs.flutter.dev/install/archive) and put it on your `PATH`. `flutter --version` should report Flutter 3.47.7 and Dart 3.13.5.

## Run and test

From the repository root, with Flutter 3.47.7 on `PATH` (or prefix each command with `fvm`):

```bash
flutter pub get --enforce-lockfile
flutter run
```

By default the app stays local (`MogoPrefsRepository`) and makes no API calls. To talk to the NestJS backend, pass a base URL:

```bash
flutter run --dart-define=MOGO_API_BASE_URL=http://localhost:3000
```

An empty `MOGO_API_BASE_URL` keeps the current offline behavior. The recipe catalog still loads from `content/recipes/recipes.json`.

Checks (the same ones CI runs):

```bash
dart format --set-exit-if-changed .
flutter analyze
flutter test --coverage
```

`dart format` only rewrites Dart sources. Design exports under `lib/design/` (HTML, PNG, and notes) and generated native plugin registrants are outside that check.

`flutter test --coverage` runs the `*_test.dart` files in `test/` and writes `coverage/lcov.info`. It does not enforce a coverage minimum. Files under `integration_test/` are not part of that command: Flutter runs them only when that directory is passed, and they need a connected device, so CI does not run them yet. Format and analyze still include any Dart you add there.

## Data

The recipe catalog loads from [`content/recipes/recipes.json`](content/recipes/recipes.json) and stays on the device. Favorites, grocery, pantry, preferences, meal plan, and onboarding persist locally. When `MOGO_API_BASE_URL` is set and the cook is signed in, those lists sync with the API in [`api/openapi.yaml`](api/openapi.yaml).
