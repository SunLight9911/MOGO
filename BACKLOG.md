# Ажлын нөөц

Эрэмбэ: Critical, дараа нь High, Medium, Low. Ижил зэрэглэлд ID-аар. Төлөвийн утга: `Todo`, `In progress`, `In review`, `Done`, `Blocked`.

Суурь коммит: `eef5e8a`. Зам, мөрийн дугаар тухайн коммит дээр шалгагдсан. Өөр PR `lib/` болон `android/`-г өөрчилж болно.

| ID | Гарчиг | Priority | Category | Owner | Status | Файл |
| --- | --- | --- | --- | --- | --- | --- |
| MOGO-001 | Release AndroidManifest-д `INTERNET` байхгүй тул сүлжээний зураг release дээр унана. Debug/profile дээр зөвшөөрөл бий. Засвар нээлттэй PR #2 (`fix/android-release-internet`) | Critical | bug | David | In review | `android/app/src/main/AndroidManifest.xml`; зөвшөөрөл: `android/app/src/debug/AndroidManifest.xml`, `android/app/src/profile/AndroidManifest.xml` |
| MOGO-002 | Жор бүр пастагийн орц, алхмыг харуулна. `MogoDemo.byId` гарчгийг солих боловч `_base` болон `_Step` статик. David, PR-C | Critical | bug | David | In progress | `lib/features/recipe/presentation/recipe_detail_screen.dart:23-29`, `161-185`; каталог `lib/features/catalog/mogo_demo.dart` |
| MOGO-003 | Хоол хийх горим 3-р алхмаас эхэлнэ (`_index = 2`, дэлгэц `_index + 1`). David, PR-C | Critical | bug | David | In progress | `lib/features/cooking/presentation/cooking_screen.dart:31` |
| MOGO-004 | Жор нээхэд `ListTile` assertion. Давхаргын `ColoredBox` болон `CheckboxListTile` (гарчиг, дэд гарчиг, `secondary`). Энэ тестийн гүйлт жор нээгээгүй тул exception-ыг дахин үүсгээгүй. David, PR-C | Critical | bug | David | In progress | `lib/app/navigation/mogo_shell.dart:53`, `lib/features/recipe/presentation/recipe_detail_screen.dart:128` |
| MOGO-026 | Android `applicationId` эцсийн биш. Одоо `com.mogo.mogo`. **Үүсгэн байгуулагчийн шийдвэр** | Critical | infra | David | Blocked | `android/app/build.gradle.kts:18-19` |
| MOGO-027 | Release барилга debug түлхүүрээр гарын үсэг зурдаг. Keystore байхгүй. **Үүсгэн байгуулагчийн шийдвэр** | Critical | security | David | Blocked | `android/app/build.gradle.kts:32-36` |
| MOGO-005 | CI `main` дээр. `.github/workflows/ci.yml` pull request болон `main` push дээр `pub get --enforce-lockfile`, `dart format`, `flutter analyze`, `flutter test --coverage` ажиллуулна. PR #1, `5fcc122` | High | infra | David | Done | `.github/workflows/ci.yml` |
| MOGO-006 | Flutter 3.47.7 `.fvmrc` болон CI `flutter-version` дээр бэхлэгдсэн. PR #1, `5fcc122` | High | infra | David | Done | `.fvmrc`, `.github/workflows/ci.yml` |
| MOGO-008 | Тестийн суурь ба хамралтын хаалт ≥ 60%. Хэмжсэн суурь 997/1793 (55.61%), Flutter 3.47.7. Хаалт биелээгүй | High | test | Sarah | In progress | `test/widget_test.dart`, `test/mogo_components_test.dart`, `coverage/lcov.info` (gitignore) |
| MOGO-009 | Тогтвортой хадгалалт байхгүй: дуртай, сагс, гал тогоо, сонголт, onboarding үзсэн эсэх. Onboarding зөвхөн `MogoApp._showHome` | High | feature | Apex | Todo | `lib/app/mogo_app.dart:21-41`, `lib/features/catalog/mogo_demo.dart`, `lib/features/grocery/presentation/grocery_screen.dart`, `lib/features/preferences/presentation/preferences_screen.dart` |
| MOGO-010 | Нэгдсэн санах ойн сан байхгүй. Төлөв дэлгэц бүрийн `setState` болон `MogoDemo` статик жагсаалтад тархсан | High | feature | Apex | Todo | `lib/features/catalog/mogo_demo.dart`, `lib/app/navigation/mogo_router.dart` |
| MOGO-011 | Хадгалсан мэт toast, төлөв бичигдэхгүй | High | bug | Mia | Todo | `lib/features/preferences/presentation/preferences_screen.dart:208`, `lib/features/pantry/presentation/add_ingredient_screen.dart:186-196` |
| MOGO-012 | Хоолны төлөвлөгөөний сар «2025 оны 1-р сар», гарчиг үргэлж «Лхагва». Сонгосон өдөр хоолны жагсаалтыг өөрчлөхгүй | High | bug | Mia | Todo | `lib/features/meal_planner/presentation/meal_plan_screen.dart:85`, `131`, `33-37` |
| MOGO-013 | «Дууссаныг арилгах» бүх checkbox-ыг буцаана. Дууссан мөрийг устгахгүй | High | bug | Mia | Todo | `lib/features/grocery/presentation/grocery_screen.dart:76-81` |
| MOGO-014 | Үхсэн шүүлтүүр. Нүүрний chip/ангилал зөвхөн сонголтын өнгийг өөрчилнө. Хайлтын «Гэрт байгаа орцоор» (`_quickIndex` 3) `_ => true` тул шүүхгүй | High | UX | Mia | Todo | `lib/features/home/presentation/home_screen.dart:21-36`, `139`, `216`; `lib/features/search/presentation/search_screen.dart:23-28`, `48-52` |
| MOGO-015 | Тоо зөрүүтэй. Каталог 13 жор, `favorite: true` 7. Нүүр «8 орц · 12 жор». Discover «Бүгд 12». Профайл «12 хадгалсан», «18 бэлэн орц». Гал тогоо толгой 18, харагдах мөр 8 (3 дуусах + 5 нөөц), «14 жор боломжтой» | High | bug | Mia | Todo | `lib/features/catalog/mogo_demo.dart:34-211`, `lib/features/home/presentation/home_screen.dart:183`, `lib/features/discover/presentation/discover_screen.dart:18`, `lib/features/pantry/presentation/pantry_screen.dart:16-27`, `48-56`, `lib/features/profile/presentation/profile_screen.dart:53`, `150`, `168` |
| MOGO-016 | Premium үнэ ба туршилт зохиосон: жилийн `₮119,000` (сард `₮9,900`), сарын `₮19,900`, «7 хоног үнэгүй». `DESIGN_SYSTEM.md` эцсийн үнэ, туршилтын амлалт хориглоно. **Эцсийн үнэ: үүсгэн байгуулагч** | High | UX | Mia | Todo | `lib/features/premium/presentation/premium_screen.dart:114-150`, `lib/docs/DESIGN_SYSTEM.md:455` |
| MOGO-028 | Хоолны зургийн эх, лиценз тодорхойгүй. Stitch экспортын Google хэрэглэгчийн агуулгын URL. **Үүсгэн байгуулагчийн шийдвэр** | High | security | Mia | Blocked | `lib/shared/widgets/chrome/mogo_chrome.dart` (`MogoImages`, мөр 311-347), `lib/docs/DESIGN_SYSTEM.md:687` |
| MOGO-029 | Доод цэс `DESIGN_SYSTEM.md` §6-аас зөрж байна. Спек: Нүүр, Төлөвлөгөө, төв MOGO, Хүнс, Профайл. Код: Нүүр, Нээх, Төлөвлөгөө, Сагс, Профайл. **Үүсгэн байгуулагчийн шийдвэр** | High | UX | Mia | Blocked | `lib/docs/DESIGN_SYSTEM.md:266-275`, `lib/app/navigation/mogo_tab.dart`, `lib/core/constants/mogo_copy.dart:11-12` |
| MOGO-030 | Хоолны төлөвлөгөө засах (солих, нэмэх, хасах). P1 | High | feature | Mia | Todo | `lib/features/meal_planner/presentation/meal_plan_screen.dart` |
| MOGO-031 | Төлөвлөгөөнөөс хүнсний жагсаалт үүсгэх. P1. Одоогийн «сагсанд нэмэх» зөвхөн toast | High | feature | Apex | Todo | `lib/features/meal_planner/presentation/meal_plan_screen.dart`, `lib/features/recipe/presentation/recipe_detail_screen.dart:148-156`, `lib/features/grocery/presentation/grocery_screen.dart` |
| MOGO-033 | Харшилд тулгуурласан санал. Харшлыг хэрэглэгч баталгаажуулна. P1 | High | feature | Mia | Todo | `lib/features/preferences/presentation/preferences_screen.dart`, `lib/docs/DESIGN_SYSTEM.md:297-315` |
| MOGO-036 | Premium төлбөр. P2. Үнэ, туршилт MOGO-016 / үүсгэн байгуулагчаас хамаарна | High | feature | Apex | Todo | `lib/features/premium/presentation/premium_screen.dart` |
| MOGO-037 | Нууцлалын бодлого байхгүй. **Текстийг үүсгэн байгуулагч батална** | High | security | Mia | Blocked | `lib/features/profile/presentation/profile_screen.dart` (нууцлалын toast) |
| MOGO-007 | `README.md` Flutter загвараас солигдсон. SDK pin, CI-ийн шалгалт, таван tab, статик демо өгөгдөл. PR #1, `5fcc122` | Medium | infra | David | Done | `README.md` |
| MOGO-017 | Onboarding-ийн үргэлжлүүлэх товч эхний слайдын зураг, гурван карттай `ListView` дотор, атираанаас доош | Medium | UX | Mia | Todo | `lib/features/onboarding/presentation/onboarding_screen.dart:68-178` |
| MOGO-018 | Хүрэх бай 48dp-ээс бага, аватарт нэр байхгүй. Хайлтын `IconButton` `visualDensity: compact`. Аватар `radius: 16` (32dp) `GestureDetector` | Medium | UX | Mia | Todo | `lib/shared/widgets/chrome/mogo_chrome.dart:178`, `183-185` |
| MOGO-019 | Туслах шинэ мессеж рүү автоматаар гүйлгэхгүй (`ListView` удирдлагагүй). Толгой «MOGO туслах · Онлайн» статик | Medium | UX | Mia | Todo | `lib/features/assistant/presentation/assistant_screen.dart:52-54`, `68` |
| MOGO-020 | Хэл холилдсон. Жишээ: pill `Home` / `Discover`, `Creamy pasta`, `al dente`, `Pasta (Fettuccine)`, `teriyaki`, `Smart Food Life`. Профайл/гал тогооны pill буруу (`Discover`, `Home`) | Medium | UX | Mia | Todo | `lib/features/home/presentation/home_screen.dart:48`, `lib/features/discover/presentation/discover_screen.dart:43`, `lib/features/profile/presentation/profile_screen.dart:17`, `lib/features/pantry/presentation/pantry_screen.dart:30`, `lib/features/search/presentation/search_screen.dart:21`, `lib/core/constants/mogo_copy.dart:6` |
| MOGO-021 | Хоёр widget иж бүрдэл. Feature дэлгэц `mogo_chrome.dart`. Дизайн системийн товч, карт, chip зөвхөн тестэд | Medium | UX | Apex | Todo | `lib/shared/widgets/chrome/mogo_chrome.dart`, `lib/shared/widgets/buttons/`, `lib/shared/widgets/cards/`, `lib/shared/widgets/chips/` |
| MOGO-022 | Мөрүүд тархсан. `MogoCopy` цөөн түлхүүр, дэлгэцүүд шууд мөр бичдэг. ARB / `gen-l10n` байхгүй | Medium | infra | Mia | Todo | `lib/core/constants/mogo_copy.dart`, `lib/features/**/presentation/` |
| MOGO-023 | Stitch HTML `lib/design/` дотор (15 `code.html`). Апп кодтой хамт багтана | Medium | infra | Apex | Todo | `lib/design/stitch_mogo_food_app_ui_ux_design*/code.html` |
| MOGO-024 | Таван tab `IndexedStack` дотор нэг дор бүтэнэ. `Image.network` `cacheWidth` / `cacheHeight` байхгүй | Medium | perf | Apex | Todo | `lib/app/navigation/mogo_shell.dart:24-50`, `lib/shared/widgets/media/mogo_photo.dart:24-28` |
| MOGO-025 | `MogoPhoto` production код тест орчныг `WidgetsBinding.runtimeType` дээр `Test` гэсэн мөрөөр танина | Medium | test | Sarah | Todo | `lib/shared/widgets/media/mogo_photo.dart:14-17` |
| MOGO-032 | Onboarding амт, өрх, төсвийг цуглуулахгүй. Профайл «Анударь Батбаяр» статик. P1 | Medium | feature | Mia | Todo | `lib/features/onboarding/presentation/onboarding_screen.dart`, `lib/features/profile/presentation/profile_screen.dart:33-36` |
| MOGO-034 | Мэдэгдэл байхгүй. Профайл дээрх цэс toast-оор хаагдана. P2 | Medium | feature | Apex | Todo | `lib/features/profile/presentation/profile_screen.dart` |
| MOGO-035 | Гэр бүлийн хуваалцсан жагсаалт байхгүй. Premium текст «4 төхөөрөмж» гэж амлана. P2 | Medium | feature | Apex | Todo | `lib/features/premium/presentation/premium_screen.dart:47-50` |
| MOGO-038 | Сүйрлийн тайлан байхгүй. Хэрэгслийн сонголт үүсгэн байгуулагчаар батлагдана. Хэрэгжүүлэлт блоклогдоогүй | Medium | infra | Apex | Todo | `pubspec.yaml` (хамаарал байхгүй), `lib/main.dart` |
| MOGO-040 | AI backend байхгүй. Туслах бэлэн өгүүлбэр буцаана. P2 | Medium | feature | Apex | Todo | `lib/features/assistant/presentation/assistant_screen.dart:27-40` |
| MOGO-039 | `flutter pub get` 5 багц шинэ хувилбартай, одоогийн хязгаарлалттай нийцэхгүй: `cupertino_icons` 1.0.9 (2.0.0), `material_color_utilities` 0.13.0 (0.13.1), `meta` 1.18.3 (1.19.0), `test_api` 0.7.12 (0.7.16), `vector_math` 2.4.0 (2.4.4) | Low | infra | David | Todo | `pubspec.yaml`, `pubspec.lock` |

## P1 / P2 зураглал

P1: MOGO-009 … MOGO-025, MOGO-030, MOGO-031, MOGO-032, MOGO-033.

P2: MOGO-034, MOGO-035, MOGO-036, MOGO-038, MOGO-040.

P0 (Sprint 01): MOGO-001 … MOGO-008.

Үүсгэн байгуулагч (`Blocked`): MOGO-026, MOGO-027, MOGO-028, MOGO-029, MOGO-037. MOGO-016-ийн эцсийн үнэ мөн үүсгэн байгуулагчийнх. MOGO-038-ийн хэрэгсэл сонголт үүсгэн байгуулагчийнх, төлөв нь `Todo`.

## Тооллого

Хүснэгтийн мөр **40**. Дугаар `MOGO-001`–`MOGO-040`, завсаргүй.

Төлөв:

| Status | Тоо | ID |
| --- | --- | --- |
| In review | 1 | MOGO-001 |
| In progress | 4 | MOGO-002, MOGO-003, MOGO-004, MOGO-008 |
| Done | 3 | MOGO-005, MOGO-006, MOGO-007 |
| Blocked | 5 | MOGO-026, MOGO-027, MOGO-028, MOGO-029, MOGO-037 |
| Todo | 27 | үлдсэн |
| In review + In progress + Done + Blocked + Todo | 40 | 1+4+3+5+27 |

Зэрэглэл:

| Priority | Тоо |
| --- | --- |
| Critical | 6 |
| High | 18 |
| Medium | 15 |
| Low | 1 |
| Нийлбэр | 40 |
