# GXTRO Vocallow (`com.gxtro.vocallow`)

Cross-platform (iOS & Android) Taiwan GSAT English vocabulary learning app built with Flutter (Impeller), Drift SQLite + FTS5, FSRS v2 spaced repetition, and the **Marshmallow Modern Minimalist** design system.

- **App Name**: GXTRO Vocallow (Launcher Name: `Vocallow`)
- **Package / Bundle ID**: `com.gxtro.vocallow`
- **Distribution**: Personal / non-profit free educational app with official CEEC 111 vocabulary attribution.

## Prerequisites

- Flutter SDK `>= 3.27.0` (Dart `>= 3.6.0`)
- Xcode (for iOS builds) and/or Android Studio / Android SDK (for Android builds)

## Quick Start

Run the following commands inside the `app/` directory:

```bash
# 1. Generate platform runners (android/, ios/) with the official package ID
flutter create . --org com.gxtro --project-name vocallow --platforms android,ios

# 2. Fetch Dart/Flutter dependencies
flutter pub get

# 3. Generate Drift database code (app_database.g.dart)
dart run build_runner build --delete-conflicting-outputs

# 4. Run on an iOS Simulator, Android Emulator, or physical device
flutter run
```

> **Note**: Update the launcher display name to `Vocallow` in `android/app/src/main/AndroidManifest.xml` (`android:label="Vocallow"`) and `ios/Runner/Info.plist` (`CFBundleDisplayName` = `Vocallow`).

## Bundling the Full CEEC 111 Seed Database

1. Generate `gsat_vocab_seed.sqlite` using the Python ETL pipeline in `../tools/vocab_etl/`.
2. Copy `gsat_vocab_seed.sqlite` into `app/assets/db/gsat_vocab_seed.sqlite`.
3. Run `flutter pub get` and `flutter run`. On startup, `AppDatabase` performs a zero-data-loss `ATTACH` sync that updates content tables (`words`, `morphemes`, `word_morphemes`, `words_fts`) while preserving `user_word_progress` and `review_logs`.

## Architecture Overview

- `lib/theme/marshmallow_theme.dart` — Full Light (`#FCF9F5`) and Dark (`#1A1514`) `ThemeExtension<MarshmallowTheme>`, WCAG AA semantic tokens, Level 1–6 pastel scale, pillowy radii, and soft diffuse shadows.
- `lib/data/models/vocab_models.dart` — Immutable domain models for CEEC compound headwords, morpheme breakdown spans, user progress, FSRS snapshots, and 9 Appendix categories.
- `lib/data/seed/sample_seed_data.dart` — 14 authentic CEEC 111 vocabulary entries (Lv.1–6, compound headwords, `spect`/`port`/`dict` families) plus all 9 Appendix categories for immediate preview.
- `lib/data/db/app_database.dart` — Drift schema matching `docs/03-architecture-and-data.md` (`kk_phonetic`, `tts_text`, nullable `stability`/`difficulty`, `words_fts` FTS5 + triggers, and lossless `ATTACH` sync).
- `lib/domain/srs/fsrs_service.dart` — `dart-fsrs` v2.0.1 wrapper (`learningSteps: const []`, `relearningSteps: const []`, `maximumInterval: 90`, `fsrs_state == 0` sentinel), `RequeuePolicy`, and atomic `UndoEntry` snapshots.
- `lib/services/pronunciation_service.dart` — Offline `flutter_tts` service prioritizing `word.ttsText ?? word.word` with iOS `playback` audio category support.
- `lib/features/` — `home/`, `review/`, `library/`, `morpheme/`, and `settings/` screens using exclusively `lucide_icons_flutter` icons.

## Copyright & Attribution

Vocabulary list source: College Entrance Examination Center (CEEC) *Senior High School English Reference Word List (applicable from academic year 111)* — for non-profit educational use only.
