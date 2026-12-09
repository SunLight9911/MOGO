# Өөрчлөлтийн тэмдэглэл

Энэ файл дахь формат [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) дээр суурилсан. Хувилбарын дугаар нь `pubspec.yaml`-ийн `version` талбар (`1.0.0+1`). `+` хойших тоо Android `versionCode` / iOS `CFBundleVersion` билдэний дугаар.

## [Unreleased]

### Added

- Төслийн хяналтын баримт: `DEVELOPMENT_ROADMAP.md`, `BACKLOG.md`, `CHANGELOG.md`, `TEST_REPORT.md`.
- Flutter 3.47.7 дээр хэмжсэн analyze, тест, `lcov` хамралтын суурь (`TEST_REPORT.md`).

### Changed

- `main` `5fcc122` (PR #1) Flutter 3.47.7-г `.fvmrc` дээр бэхэлж, `.github/workflows/ci.yml` нэмсэн. Workflow pull request болон `main` push дээр ажиллана. `README.md` энэ SDK болон шалгалтыг тайлбарлана.
- `[1.0.0+1]` доорх «CI workflow байхгүй» мөр зөвхөн `eef5e8a` коммитын төлөв. Одоогийн `main` дээр CI бий.

## [1.0.0+1] - 2026-12-09

Анхны прототип. Коммит `eef5e8a` (`eef5e8aa5e2d60076b01676d821e36c39fc8191d`), «Initial commit of the MOGO Flutter app.»

### Added

- Flutter апп `mogo`, `publish_to: none`, Dart хязгаар `sdk: ^3.13.5`, хувилбар `1.0.0+1`.
- `Nunito Sans` (400–800), Монгол кирилл Ө/Ү-г оруулсан фонт, `assets/fonts/`.
- Сэдэв, өнгө, зай, радиус, сүүдэр, типографи (`lib/core/theme/`).
- `MogoCopy` доторх цөөн Монгол мөр (`lib/core/constants/mogo_copy.dart`).
- Onboarding (`OnboardingScreen`) болон таван tab-тай бүрхүүл: Нүүр, Нээх, Төлөвлөгөө, Сагс, Профайл (`MogoShell`, `IndexedStack`).
- Дэлгэцүүд: хайлт, гал тогоо, орц нэмэх, жорын дэлгэрэнгүй, хоол хийх горим, туслах, сонголт, Premium, профайл.
- Демо каталог `MogoDemo`: 13 жор, хүнсний жагсаалт. Дуртай туг 7 жор дээр.
- Дизайн системийн widget-ууд (`lib/shared/widgets/`) болон дэлгэцийн chrome (`lib/shared/widgets/chrome/mogo_chrome.dart`).
- `lib/docs/DESIGN_SYSTEM.md` болон `lib/design/` доторх Stitch HTML экспортууд.
- Widget тест: `test/widget_test.dart` (4), `test/mogo_components_test.dart` (6).
- Android `applicationId` `com.mogo.mogo`. Release барилга debug түлхүүрээр гарын үсэг зурдаг.

### Known limits

Энэ хувилбар UI прототип. Доорхыг бүтээгдэхүүний амлалт биш гэж үзнэ. Дэлгэрэнгүй нь `BACKLOG.md`.

- Өгөгдөл хадгалагдахгүй. Дуртай, сагс, гал тогоо, сонголт, onboarding-ы төлөв санах ойд.
- Жорын дэлгэрэнгүй бүх жоронд пастагийн орц, алхам харуулна. Хоол хийх горим 3-р алхмаас эхэлнэ.
- Release `AndroidManifest` дээр `INTERNET` байхгүй. Debug болон profile манифест дээр бий.
- `eef5e8a` дээр CI workflow байхгүй, Flutter SDK бэхлээгүй, `README.md` нь Flutter загвар. `5fcc122`-оос хойш энэ гурав `main` дээр засагдсан.
- Premium дэлгэц `₮119,000`, `₮19,900`, «7 хоног үнэгүй» гэсэн зохиомол нөхцөл харуулна.

[Unreleased]: https://github.com/SunLight9911/MOGO/compare/eef5e8aa5e2d60076b01676d821e36c39fc8191d...HEAD
[1.0.0+1]: https://github.com/SunLight9911/MOGO/commit/eef5e8aa5e2d60076b01676d821e36c39fc8191d
