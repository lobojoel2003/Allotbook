# Changelog

All notable changes to Allotbook are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow
[Semantic Versioning](https://semver.org/). Each release is tagged `vX.Y.Z`;
the Android `versionCode` and iOS build number are `X*10000 + Y*100 + Z`.

## [Unreleased]

## [1.0.0] - 2026-12-17

The first release: a full season's actual use record, from turnout to a
filled Form 4130-5.

### Added

- **Permit, entered once.** Operator, authorization number, field office,
  allotments with pastures and percent public land, and every schedule line
  (number, kind or class, begin, end, %PL, type of use) with its AUMs worked
  out as you type.
- **Two-tap log.** Turn in, move, take off, loss, stray found and stray
  missing. Each pasture row opens the entry already filled in ("140 pairs from
  Cottonwood to North Bench today"), so a usual move is open, then save.
- **Checked against the permit before saving.** Warnings for turnout before
  the season opens, livestock left on after it closes, more head than
  permitted, and AUMs that will run out before season's end (with the date).
  Moving or removing more head than a pasture holds is blocked.
- **Season dashboard.** Head on by pasture, AUMs used against permitted, the
  projection to season's end, days left, and the report deadline.
- **Actual use report.** AUMs and head-days per pasture, every dated in/out
  line, losses and strays with dates, the calculation of AUMs period by
  period, remarks, and an estimated fee at the published rate.
- **Filled Form 4130-5 (PDF).** One form per allotment with a line for each
  date in or out, continuation sheets when needed, the certification ready to
  sign, and an attachment with the AUM calculation. Share or print it from the
  phone.
- **Offline storage.** Everything lives in SQLite on the device. Backups
  export as JSON through the share sheet and restore from a file.
- **Sample permit** to try the app without entering anything.
- **`aum` library (Apache-2.0).** Pure-Dart AUM arithmetic: 365/12-day
  months, inclusive day counts, per-line half-up rounding in integer math,
  grazing years, schedule lines that cross New Year, actual use from a move
  log, permit checks, report lines, and the grazing fee for 2019-2026. Tested
  against 11 schedule lines printed in published BLM decisions.
- Light and dark themes in a high-desert palette, with Public Sans bundled so
  nothing is downloaded at run time.
- CI for the library and app (format, analyze, test) with Android and iOS
  builds; tagged releases build a signed-if-configured APK and AAB and an
  unsigned iOS IPA, and publish them with checksums.

[Unreleased]: https://github.com/lobojoel2003/Allotbook/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/lobojoel2003/Allotbook/releases/tag/v1.0.0
