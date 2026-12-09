# Тестийн тайлан

Суурь коммит: `eef5e8a` (`eef5e8aa5e2d60076b01676d821e36c39fc8191d`), 2026-12-09.

Хэмжилт хийсэн өдөр: 2026-12-09. Ажлын мод тухайн коммиттой адил, өөрчлөлтгүй. Командуудыг `/agent/repos/MOGO` дотор, Linux дээр ажиллуулсан. Flutter SDK нь албан ёсны stable архив `flutter_linux_3.47.7-stable.tar.xz` (`https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/`).

Энэ тайлангийн тоог зохиогүй. Доорх гаралт тухайн командын бодит үр дүн.

## Орчин

`flutter --version`:

```
Flutter 3.47.7 • channel stable • https://github.com/flutter/flutter.git
Framework • revision abaf9c5237 (9 weeks ago) • 2026-10-08 09:51:21 -0700
Engine • hash d8a2d6c768c334d53e16277f837970ffa1e2de81 (revision deb287481e) (2 months ago) • 2026-10-07 17:09:12.000Z
Tools • Dart 3.13.5 • DevTools 2.60.0
```

`pubspec.yaml` Dart хязгаар `sdk: ^3.13.5` энэ Dart 3.13.5-тай таарна.

Энэ хэмжилтийг `eef5e8a` дээр хийсэн. Тэр коммитод CI workflow байгаагүй, Flutter SDK файл дээр бэхлээгүй. `main` дээрх `5fcc122` (PR #1)-ээс хойш энэ өгүүлбэр хүчинтэй: `.fvmrc` Flutter **3.47.7**-г бэхэлнэ. `.github/workflows/ci.yml` **pull request** бүр дээр, мөн **`main` руу push** хийхэд ажиллана. Алхмууд: pin шалгалт (суусан хувилбар `.fvmrc`-тай тэнцүү, `3.47.7`), `flutter pub get --enforce-lockfile`, `dart format --set-exit-if-changed .`, `flutter analyze`, `flutter test --coverage`. Хамралтын доод хувь CI-д байхгүй. `integration_test/` энэ ажилд орохгүй. `README.md`-ийн «Run and test» хэсэг эдгээр командын тайлбар бөгөөд CI-тэй таарна. MOGO-005, MOGO-006, MOGO-007 `Done`.

## Командууд

### `flutter pub get`

Гарах код: **0**.

```
Resolving dependencies...
Downloading packages...
  cupertino_icons 1.0.9 (2.0.0 available)
  material_color_utilities 0.13.0 (0.13.1 available)
  meta 1.18.3 (1.19.0 available)
  test_api 0.7.12 (0.7.16 available)
  vector_math 2.4.0 (2.4.4 available)
Got dependencies!
5 packages have newer versions incompatible with dependency constraints.
Try `flutter pub outdated` for more information.
```

`pubspec.lock` өөрчлөгдөөгүй (`git status` цэвэр).

### `flutter analyze`

Гарах код: **0**. Хугацаа: **6.4s**.

```
Analyzing MOGO...
No issues found! (ran in 6.4s)
```

Алдаа 0, анхааруулга 0, info 0. Энэ Flutter **3.47.7** дээрх үр дүн.

Давтан `flutter analyze --no-pub` мөн «No issues found!» (5.5s), гарах код 0. Тайлангийн албан ёсны тоо нь эхний `flutter analyze` (6.4s).

### Flutter 3.50.2 тухай QA-ийн мэдээ

QA: Flutter **3.50.2** дээр `flutter analyze` **48 deprecation info** өгдөг гэж мэдээлсэн. Энэ тайлангийн зохиогч 3.50.2 суулгаагүй, тухайн командыг ажиллуулаагүй. **48 гэсэн тоо энд баталгаажаагүй.** 3.47.7 дээр info 0.

### `flutter test --coverage`

Гарах код: **0**. Эцсийн мөр: `00:02 +10: All tests passed!`

10 тест бүгд амжилттай. Нэрсийг тестийн файлаас жагсаав (4 + 6 = 10, гүйлтийн `+10`-тай таарна).

`test/widget_test.dart`:

1. home uses MOGO theme and Mongolian copy
2. navigation switches tabs and restores home
3. shell fits a compact phone without overflow
4. larger text does not overflow the shell

`test/mogo_components_test.dart`:

5. primary button fires once and ignores a disabled tap
6. loading keeps the primary button size and blocks taps
7. filter and mood chips report selection
8. text field shows a separate error and search can clear
9. error state retry and snackbar are explicit
10. recipe, daily, and premium foundations lay out

Жор нээх, хоол хийх, onboarding, туслах, сонголт, Premium дэлгэцийн урсгал энэ багцад байхгүй. MOGO-004 (`ListTile` assertion) энэ гүйлтээр дахин үүсээгүй.

## Хамралт (`lcov`)

`flutter test --coverage` `coverage/lcov.info` үүсгэсэн (18434 байт, 1966 мөр). `.gitignore` дээр `/coverage/` тул репод ороогүй.

Мөрний хамралт нь `lcov` бичлэгийн `LH` (hit) ба `LF` (found) нийлбэр. 43 файл.

| | Утга |
| --- | --- |
| `LF` | 1793 |
| `LH` | 997 |
| Харьцаа | 997/1793 |
| Хувь | 55.6050195…% |
| Хоёр оронгоор | **55.61%** |

Тооцоо: `55.61` нь 997/1793-ыг хоёр оронд тоймлосон дүн. Хаалга ≥ 60% (MOGO-008) **биелээгүй**. 1793 мөр хэвээр бол 60%-д хүрэх доод `LH` нь 1076 (`1076/1793 = 60.011%`). Дутуу **79** мөр. Энэ нь нэмэлт хэмжилт биш, дээрх `LF`/`LH` дээрх арифметик.

Хамралтын дийлэнх нь `lib/shared/widgets/` болон нүүр, discover, сагс, төлөвлөгөөний build дээр. Жорын дэлгэрэнгүй, хоол хийх, onboarding, туслах, Premium, сонголт бараг хүрээгүй (ихэнхдээ 1–2 мөр, файл ачаалсны ул мөр).

### Файл бүр (`LH/LF`)

| Хувь | LH/LF | Файл |
| --- | --- | --- |
| 1.05% | 1/95 | `lib/features/preferences/presentation/preferences_screen.dart` |
| 1.49% | 1/67 | `lib/features/cooking/presentation/cooking_screen.dart` |
| 1.49% | 1/67 | `lib/features/pantry/presentation/add_ingredient_screen.dart` |
| 1.56% | 1/64 | `lib/features/premium/presentation/premium_screen.dart` |
| 1.61% | 1/62 | `lib/features/onboarding/presentation/onboarding_screen.dart` |
| 1.87% | 2/107 | `lib/features/recipe/presentation/recipe_detail_screen.dart` |
| 1.89% | 1/53 | `lib/features/search/presentation/search_screen.dart` |
| 2.47% | 2/81 | `lib/features/pantry/presentation/pantry_screen.dart` |
| 2.90% | 2/69 | `lib/features/assistant/presentation/assistant_screen.dart` |
| 54.84% | 17/31 | `lib/app/navigation/mogo_shell.dart` |
| 61.29% | 19/31 | `lib/shared/widgets/feedback/mogo_loading_skeleton.dart` |
| 61.54% | 8/13 | `lib/shared/widgets/media/mogo_photo.dart` |
| 62.96% | 17/27 | `lib/app/navigation/mogo_router.dart` |
| 72.41% | 63/87 | `lib/shared/widgets/buttons/mogo_button.dart` |
| 78.38% | 29/37 | `lib/shared/widgets/inputs/mogo_search_field.dart` |
| 80.00% | 12/15 | `lib/app/mogo_app.dart` |
| 80.00% | 4/5 | `lib/features/catalog/mogo_demo.dart` |
| 80.00% | 16/20 | `lib/shared/widgets/feedback/mogo_snackbar.dart` |
| 80.22% | 73/91 | `lib/shared/widgets/chrome/mogo_chrome.dart` |
| 81.03% | 47/58 | `lib/features/profile/presentation/profile_screen.dart` |
| 86.96% | 40/46 | `lib/features/discover/presentation/discover_screen.dart` |
| 87.93% | 51/58 | `lib/features/grocery/presentation/grocery_screen.dart` |
| 91.30% | 21/23 | `lib/shared/widgets/buttons/mogo_icon_button.dart` |
| 92.42% | 61/66 | `lib/features/meal_planner/presentation/meal_plan_screen.dart` |
| 93.45% | 157/168 | `lib/features/home/presentation/home_screen.dart` |
| 95.65% | 44/46 | `lib/features/catalog/recipe_tile.dart` |
| 100% | 14/14 | `lib/app/navigation/mogo_tab.dart` |
| 100% | 3/3 | `lib/core/theme/spacing/mogo_spacing.dart` |
| 100% | 7/7 | `lib/core/theme/theme/mogo_theme.dart` |
| 100% | 1/1 | `lib/core/theme/typography/mogo_typography.dart` |
| 100% | 24/24 | `lib/shared/widgets/buttons/mogo_pressable.dart` |
| 100% | 14/14 | `lib/shared/widgets/cards/mogo_card.dart` |
| 100% | 27/27 | `lib/shared/widgets/cards/mogo_daily_meal_card.dart` |
| 100% | 7/7 | `lib/shared/widgets/cards/mogo_image_frame.dart` |
| 100% | 17/17 | `lib/shared/widgets/cards/mogo_premium_card.dart` |
| 100% | 29/29 | `lib/shared/widgets/cards/mogo_recipe_card.dart` |
| 100% | 24/24 | `lib/shared/widgets/chips/mogo_filter_chip.dart` |
| 100% | 22/22 | `lib/shared/widgets/chips/mogo_mood_chip.dart` |
| 100% | 11/11 | `lib/shared/widgets/chips/mogo_tag_chip.dart` |
| 100% | 7/7 | `lib/shared/widgets/feedback/mogo_error_state.dart` |
| 100% | 28/28 | `lib/shared/widgets/feedback/mogo_status_layout.dart` |
| 100% | 30/30 | `lib/shared/widgets/inputs/mogo_text_field.dart` |
| 100% | 41/41 | `lib/shared/widgets/navigation/mogo_bottom_navigation.dart` |

`lib/core/theme/colors/`, `radius/`, `shadows/` зэрэг зөвхөн тогтмол зарласан файлууд `lcov.info` дотор байхгүй. Тэдгээрийг 0% гэж тоолоогүй. Нийлбэр зөвхөн бичлэгт байгаа 43 файлын `LF`/`LH`.

## Дүгнэлт

Flutter 3.47.7 дээр анализ цэвэр, 10 тест ногоон, мөрний хамралт 55.61% (997/1793). 60%-ийн хаалгад 79 мөр дутуу. Хамралт widget иж бүрдэл рүү хазайсан. Жор, хоол хийх, onboarding, туслахын эвдрэл тестээр хаагдаагүй.
