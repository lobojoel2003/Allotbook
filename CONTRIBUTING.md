# Contributing to Allotbook

Thanks for helping. Allotbook is used to file a federal report, so changes
that touch the numbers need tests and a source.

## Layout

| Path | What | License |
| --- | --- | --- |
| `app/` | Flutter app (Android, iOS) | GPL-3.0-or-later |
| `packages/aum/` | Pure-Dart AUM library | Apache-2.0 |
| `docs/` | README images, brand assets, sample form | GPL-3.0-or-later |
| `tool/` | Versioning helper | GPL-3.0-or-later |

## Setup

You need Flutter 3.50 or newer (Dart 3.14).

```bash
cd packages/aum && dart pub get && dart test
cd ../../app && flutter pub get && flutter test
```

Before you push:

```bash
dart format lib test
flutter analyze --fatal-infos
```

CI runs the same checks, then builds Android and iOS.

## AUM arithmetic

The rules live in `packages/aum` and are documented in its README. If you
change how AUMs are counted or rounded, add a test case taken from a
published source: a permit or lease schedule, a grazing decision, or a
grazing bill. Put the source and link in the test, as
`test/published_schedules_test.dart` does.

## Screenshots

README images come from the app itself:

```bash
cd app
flutter test --tags screenshots --run-skipped
```

This writes `docs/images/screens/*.png` and `docs/sample/Form-4130-5-sample.pdf`.

## Releases

1. Move the "Unreleased" notes in `CHANGELOG.md` under a new
   `## [X.Y.Z] - YYYY-MM-DD` heading.
2. `tool/version.sh bump X.Y.Z` (sets `version: X.Y.Z+BUILD` in
   `app/pubspec.yaml`, with `BUILD = X*10000 + Y*100 + Z`).
3. Commit, then tag and push: `git tag -a vX.Y.Z -m "Allotbook X.Y.Z" && git push origin vX.Y.Z`.
   Or run **Actions → Release → Run workflow** on `main` with tag `vX.Y.Z`;
   the workflow creates the tag on that commit when it publishes.

The release workflow checks the tag against `pubspec.yaml` and the changelog,
runs the tests, builds the APK, AAB and unsigned IPA, and publishes the
release with checksums.

## Privacy

Never put a real permit, authorization number or rancher's name in a test,
screenshot or issue. Use the sample permit.
