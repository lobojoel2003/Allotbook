<p align="center">
  <img src="docs/images/hero.png" alt="Allotbook: actual use records for public-land grazing permits, shown on three phone screens" width="100%">
</p>

<p align="center">
  <a href="https://github.com/lobojoel2003/Allotbook/actions/workflows/ci.yml"><img src="https://github.com/lobojoel2003/Allotbook/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://github.com/lobojoel2003/Allotbook/releases/latest"><img src="https://img.shields.io/github/v/release/lobojoel2003/Allotbook?label=release&color=33503A" alt="Latest release"></a>
  <img src="https://img.shields.io/badge/platforms-Android%20%7C%20iOS-33503A" alt="Android and iOS">
  <img src="https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter" alt="Flutter 3.50">
  <a href="LICENSE"><img src="https://img.shields.io/badge/app-GPL--3.0-B4532A" alt="App license: GPL-3.0"></a>
  <a href="packages/aum/LICENSE"><img src="https://img.shields.io/badge/aum%20library-Apache--2.0-B4532A" alt="AUM library license: Apache-2.0"></a>
</p>

# Allotbook

**Actual use records for public-land grazing permits.** Allotbook keeps a
rancher's record of every turn-in, move, take-off, loss and stray on a BLM
allotment, on a phone that works without signal, and at gather it fills in the
Actual Grazing Use Report (Form 4130-5).

- [Why](#why)
- [What it does](#what-it-does)
- [Screens](#screens)
- [The filled form](#the-filled-form)
- [How AUMs are counted](#how-aums-are-counted)
- [Install](#install)
- [Build from source](#build-from-source)
- [Project layout](#project-layout)
- [CI/CD, versions and releases](#cicd-versions-and-releases)
- [Privacy](#privacy)
- [Limits](#limits)
- [Sources](#sources)
- [License](#license)

## Why

Ranchers who graze cattle or sheep on Bureau of Land Management land must
report their actual use within 15 days of finishing each season
([43 CFR 4130.3-2(d)](https://www.ecfr.gov/current/title-43/subtitle-B/chapter-II/subchapter-D/part-4100/subpart-4130/section-4130.3-2)).
[Form 4130-5](https://www.blm.gov/sites/blm.gov/files/4130-005.pdf) wants a
separate line for every date livestock went into or came out of each pasture,
plus losses and strays, one allotment per form. BLM bills from it, and the
permittee signs it under 18 U.S.C. 1001, so a season pieced together from
memory in October is a real risk.

BLM manages about 18,000 permits and leases on 21,000 allotments, roughly
12 million AUMs on 155 million acres
([BLM grazing program](https://blm.gov/sites/default/files/docs/2025-02/BLM-Grazing-Program-Infographic.pdf)).
Herd and rotation apps such as PastureMap do not deal with federal permits or
use reports, and the public tools cover monitoring rather than use. Allotbook
does one job: keep the use record as it happens and hand back the report.

## What it does

| | |
| --- | --- |
| **Enter the permit once** | Operator, authorization number, allotments, pastures, percent public land, and each schedule line (`142 C 05/01 09/30 100% Active`), with its AUMs worked out as you type. |
| **Two taps per move** | Each pasture row opens the entry already filled in: *"140 pairs from Cottonwood to North Bench today"*. Open, save. Turn-ins, take-offs, losses and strays work the same way. |
| **Checked before you save** | Warns before cattle go on early, stay past the season, exceed the permitted number, or would run past the permitted AUMs (and says the day they run out). Moving more head than a pasture holds is blocked. |
| **Season at a glance** | Head on by pasture, AUMs used against permitted, where the season is heading, days left, and the report deadline. |
| **Report written at gather** | AUMs and head-days per pasture, every dated line, losses and strays with dates, the AUM calculation, remarks, and the fee at the published rate. |
| **Filled 4130-5** | A PDF laid out like the form, one per allotment, ready to sign, share or print. |
| **Offline, private** | SQLite on the phone. No account, no server, no tracking. JSON backup and restore. |

## Screens

<table>
  <tr>
    <td align="center"><img src="docs/images/screens/home.png" width="250" alt="Season dashboard"><br><sub><b>Season at a glance</b><br>Head on by pasture, AUMs used and projected</sub></td>
    <td align="center"><img src="docs/images/screens/record.png" width="250" alt="Recording a move"><br><sub><b>Two-tap entry</b><br>Opened prefilled from the pasture row</sub></td>
    <td align="center"><img src="docs/images/screens/warning.png" width="250" alt="Permit warning"><br><sub><b>Checked against the permit</b><br>Over number and AUM run-out, before saving</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/images/screens/report.png" width="250" alt="Actual use report"><br><sub><b>Report ready to sign</b><br>Due date, AUMs by pasture, estimated fee</sub></td>
    <td align="center"><img src="docs/images/screens/allotment.png" width="250" alt="Allotment log"><br><sub><b>The log</b><br>Every entry by date, tap to edit</sub></td>
    <td align="center"><img src="docs/images/screens/permit.png" width="250" alt="Permit editor"><br><sub><b>Permit, entered once</b><br>Schedule lines with their AUMs</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/images/screens/welcome.png" width="250" alt="Welcome screen"><br><sub><b>First run</b><br>Enter your permit or try the sample</sub></td>
    <td align="center"><img src="docs/images/screens/home-dark.png" width="250" alt="Dark theme"><br><sub><b>Dark theme</b><br>For early starts</sub></td>
    <td align="center"><img src="docs/brand/icon.svg" width="200" alt="App icon"><br><sub><b>App icon</b><br>The record book and the range</sub></td>
  </tr>
</table>

Screenshots are rendered from the app itself with the sample permit (see
[Contributing](CONTRIBUTING.md#screenshots)).

## The filled form

<table>
  <tr>
    <td><img src="docs/images/form-4130-5-page1.png" alt="Filled Form 4130-5, page 1" width="100%"></td>
    <td><img src="docs/images/form-4130-5-page2.png" alt="Attachment with the calculation of AUMs" width="100%"></td>
  </tr>
  <tr>
    <td align="center"><sub>Page 1: one line per date in or out, remarks with losses and strays, certification</sub></td>
    <td align="center"><sub>Attachment: the calculation of AUMs, period by period</sub></td>
  </tr>
</table>

[Download the sample PDF](docs/sample/Form-4130-5-sample.pdf). A move between
pastures becomes two lines (out of one, into the other), as the form asks.
When a season has more lines than fit, continuation sheets follow. The
attachment shows how every AUM was counted so the field office can check it
against the bill.

## How AUMs are counted

The arithmetic lives in [`packages/aum`](packages/aum), a dependency-free Dart
library under Apache-2.0 so other range tools can use it.

```
AUMs = head x animal units per head x days x %PL / 100 / (365 / 12)
```

- **A month is 365/12 = 30.4167 days.** Year-round schedule lines show it:
  275 cattle from 03/01 to 02/28 are printed as exactly 3,300 AUMs.
- **Both end dates count.** On 05/01, off 09/30 is 153 days.
- **Animal units** follow [43 CFR 4130.8-1(c)](https://www.ecfr.gov/current/title-43/subtitle-B/chapter-II/subchapter-D/part-4100/subpart-4130/section-4130.8-1):
  cow, bull, steer, heifer, horse, burro or mule = 1; sheep or goat = 1/5. A
  calf at side is not billed, so a pair counts once.
- **Rounding:** each line to the nearest whole AUM, halves up, computed in
  integer arithmetic; lines are then summed.
- **Moves:** the day animals arrive counts for the pasture they enter; the day
  they leave the allotment counts for the pasture they leave. No day is billed
  twice, and a season logged *in 05/01, out 09/30* bills the same 153 days as
  the permit.
- **Grazing year:** March 1 through the end of February; a winter line
  `11/15-01/22` stays in one season.

The library is tested against **11 schedule lines printed in published BLM
decisions** (cattle and sheep, a season across New Year, year-round lines, and
lines at 30% and 35% public land); every printed AUM figure is reproduced
exactly. See [`published_schedules_test.dart`](packages/aum/test/published_schedules_test.dart).

| Source | Line | Printed AUMs |
| --- | --- | --- |
| DOI-BLM-CO-G010-2025-0012-EA | Beezer 164 C 05/01-06/01 100% | 173 |
| DOI-BLM-CO-G010-2025-0012-EA | Timber Ridge 75 C 11/15-01/22 100% | 170 |
| DOI-BLM-CO-G010-2025-0012-EA | Thompson 144 C 10/10-11/16 30% | 54 |
| Stillwater FO decision, 06/22/2021 | Porter Canyon 603 C 03/01-02/28 100% | 7,236 |
| DOI-BLM-CO-N040-2018-0024-EA | Lookout Mtn. 1,400 S 09/25-11/20 35% | 184 |

Grazing fees per AUM for 2019-2026 are built in ($1.35 through 2025, $1.69
for 2026) and can be overridden per season.

## Install

Download the latest build from
[**Releases**](https://github.com/lobojoel2003/Allotbook/releases/latest):

| File | For |
| --- | --- |
| `allotbook-X.Y.Z-android.apk` | Android 7.0 and newer. Open it on the phone and allow installing from that source. |
| `allotbook-X.Y.Z-android.aab` | Publishing to Google Play. |
| `allotbook-X.Y.Z-ios-unsigned.ipa` | iOS 15 and newer, after re-signing with your own Apple certificate (or a sideloading tool). |
| `SHA256SUMS.txt` | Checking the downloads: `sha256sum -c SHA256SUMS.txt`. |

Then tap **Enter my permit**, or **Try it with a sample permit** to look
around first.

## Build from source

Requirements: [Flutter](https://docs.flutter.dev/get-started/install) 3.50 or
newer (Dart 3.14), JDK 17 for Android, Xcode for iOS.

```bash
git clone https://github.com/lobojoel2003/Allotbook.git
cd Allotbook/app
flutter pub get
flutter run
```

Run the tests:

```bash
cd packages/aum && dart test        # AUM library: 78 tests
cd app && flutter test              # app: repository, season math, PDF, widgets
```

Release builds:

```bash
cd app
flutter build apk --release          # build/app/outputs/flutter-apk/app-release.apk
flutter build appbundle --release    # build/app/outputs/bundle/release/app-release.aab
flutter build ios --release          # needs a signing team in Xcode
```

## Project layout

```
.
├── app/                     Flutter app (GPL-3.0)
│   ├── lib/src/data/        SQLite schema, repository, sample permit
│   ├── lib/src/state/       app state and per-allotment season view
│   ├── lib/src/report/      report model and Form 4130-5 PDF builder
│   ├── lib/src/ui/          screens: home, record sheet, allotment, report, permit, settings
│   └── test/                unit, widget and screenshot tests
├── packages/aum/            AUM library (Apache-2.0), pure Dart, no dependencies
├── docs/                    README images, icon source, sample filled form
├── tool/version.sh          version bump, tag check, release notes
└── .github/                 CI, release workflow, Dependabot, issue templates
```

## CI/CD, versions and releases

**CI** ([`ci.yml`](.github/workflows/ci.yml)) runs on every push to `main` and
every pull request: format check, `analyze --fatal-infos` and tests for the
library and the app, then a release-configured Android APK build on Ubuntu
and an iOS build without code signing on macOS.

**Versions** follow [semver](https://semver.org). `app/pubspec.yaml` holds
`version: X.Y.Z+BUILD` with `BUILD = X*10000 + Y*100 + Z` (1.0.0 is build
10000), so the Android `versionCode` and iOS build number always increase.
[`tool/version.sh`](tool/version.sh) keeps them in step:

```bash
tool/version.sh bump 1.1.0      # version: 1.1.0+10100
tool/version.sh check v1.1.0    # what the release workflow runs
```

**Releases** ([`release.yml`](.github/workflows/release.yml)) run when a
`vX.Y.Z` tag is pushed. The workflow checks the tag against `pubspec.yaml` and
[`CHANGELOG.md`](CHANGELOG.md), runs the tests, builds the APK, AAB and unsigned
IPA, writes `SHA256SUMS.txt`, and publishes a GitHub release whose notes come
from the changelog.

```bash
tool/version.sh bump 1.1.0
git commit -am "Release 1.1.0"
git tag -a v1.1.0 -m "Allotbook 1.1.0"
git push origin main v1.1.0
```

Or, without pushing a tag: **Actions → Release → Run workflow** on `main` with
tag `v1.1.0`. The run builds `main`'s head and creates the tag there when it
publishes; run it again with the same tag to rebuild that release.

### Android signing

Without secrets, release builds are signed with a CI debug key: they install,
but cannot update an install signed with a different key, and the release
notes say so. To sign releases, create an upload key once:

```bash
keytool -genkeypair -v -keystore upload-keystore.jks -keyalg RSA -keysize 4096 \
  -validity 10000 -alias upload
```

and add these repository secrets (Settings → Secrets and variables → Actions):

| Secret | Value |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | `base64 -w0 upload-keystore.jks` |
| `ANDROID_KEYSTORE_PASSWORD` | keystore password |
| `ANDROID_KEY_ALIAS` | `upload` |
| `ANDROID_KEY_PASSWORD` | key password |

Keep the keystore somewhere safe outside the repository; `*.jks` and
`key.properties` are ignored by git. For local signed builds, put the same
values in `app/android/key.properties` with `storeFile=upload-keystore.jks`
and the keystore in `app/android/app/`.

## Privacy

Allotbook has no account, no server and no analytics. Permits and records
stay in the app's SQLite database on the phone. Nothing leaves it unless you
share a PDF or a backup yourself. Backups are plain JSON; keep them as you
would the paper permit.

## Limits

- **Check before you sign.** Allotbook prepares the report; you certify it.
  The form PDF follows the layout of Form 4130-5 (field names, one line per
  date in or out, remarks, certification). Ask your field office if it wants
  its own printed form, and copy the lines onto it if so.
- **Your permit wins.** Billing follows the regulation and the published
  schedules the library is tested against; if your bill or permit counts
  differently (local yearling conversions, custodial overrides), tell us in an
  issue with the figures.
- **Rules change.** BLM proposed revised grazing regulations in May 2026. The
  AUM rules here will be updated if the final rule changes them.
- Allotbook is an independent open-source project, not affiliated with or
  endorsed by the Bureau of Land Management.

## Sources

- 43 CFR 4130.3-2(d), actual use reports within 15 days; 43 CFR 4130.8-1,
  fees, animal units and rounding; 43 CFR 4100.0-5, definitions.
- [BLM Form 4130-5, Actual Grazing Use Report](https://www.blm.gov/sites/blm.gov/files/4130-005.pdf)
  and [IM 2024-016](https://www.blm.gov/policy/im-2024-016) (OMB 1004-0041).
- [BLM Grazing Program infographic (2025)](https://blm.gov/sites/default/files/docs/2025-02/BLM-Grazing-Program-Infographic.pdf).
- Published schedule lines: Gunnison sage-grouse permit renewals
  (DOI-BLM-CO-G010-2025-0012-EA), Stillwater FO final decision for Edwards
  Creek, Carson and Porter Canyon (2021), Bair Ranch permit renewal
  (DOI-BLM-CO-N040-2018-0024-EA). Links are in the
  [test file](packages/aum/test/published_schedules_test.dart).
- BLM and Forest Service grazing fee announcements, 2019-2026.

## License

- The app (`app/`) and everything outside `packages/aum` are licensed under
  the [GNU General Public License v3.0 or later](LICENSE).
- The AUM library (`packages/aum`) is licensed under the
  [Apache License 2.0](packages/aum/LICENSE).
- [Public Sans](https://github.com/uswds/public-sans) is bundled under the SIL
  Open Font License 1.1 (see `app/assets/fonts/PublicSans-LICENSE.md`).

See [CONTRIBUTING.md](CONTRIBUTING.md), [SECURITY.md](SECURITY.md) and the
[changelog](CHANGELOG.md).
