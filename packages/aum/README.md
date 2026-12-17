# aum

Animal unit month (AUM) arithmetic for Bureau of Land Management grazing
permits and leases, in pure Dart with no dependencies. It is the calculation
core of [Allotbook](../../README.md) and is licensed separately under
**Apache-2.0** so other range tools can use it.

## What it does

| API | Purpose |
| --- | --- |
| `aums()`, `exactAums()` | `head × animal units × days × %PL ÷ (365/12)`, rounded per line, halves up, in integer arithmetic |
| `ScheduleLine`, `AllotmentSchedule` | A permit's terms and conditions (`142 C 05/01 09/30 100% Active`) and the AUMs each line authorizes |
| `ActualUseCalculator` | Turns a log of turn-ins, moves, take-offs, losses and strays into use periods and AUMs per pasture |
| `PermitChecker` | Warns before livestock go on early, stay late, exceed the permitted number, or run past the permitted AUMs |
| `reportLines()` | The dated in/out lines an actual grazing use report (Form 4130-5) asks for |
| `GrazingYear`, `CalendarDate`, `MonthDay` | Date-only types; the grazing year runs March 1 through February |
| `grazingFeePerAum` | Federal grazing fee per AUM, 2019–2026 |

## The rules it follows

* **Month length.** An AUM is one animal unit for 365/12 = 30.4167 days.
  Year-round lines prove it: 275 cattle from 03/01 to 02/28 are printed as
  exactly 3,300 AUMs (`275 × 12`).
* **Both end dates count.** On 05/01, off 09/30 is 153 days.
* **Animal units** (43 CFR 4130.8-1(c)): cow, bull, steer, heifer, horse,
  burro, mule = 1; sheep and goats = 1/5. A calf at side is not billed, so a
  pair counts once. Bison are billed at 1 (check your permit).
* **Rounding** (43 CFR 4130.8-1(e)): each line is rounded to the nearest whole
  AUM; the lines are then summed. Exact halves round up.
* **Moves.** In actual use, the day animals arrive counts for the pasture they
  enter and the day they leave the allotment counts for the pasture they
  leave, so a move day is never billed twice and a season logged `in 05/01,
  out 09/30` bills the same 153 days the permit authorizes.

## Tested against published permits

`test/published_schedules_test.dart` reproduces 11 schedule lines printed in
BLM grazing decisions, covering cattle and sheep, a season that crosses New
Year, year-round lines, and lines at 30% and 35% public land:

| Source | Line | Printed AUMs |
| --- | --- | --- |
| DOI-BLM-CO-G010-2025-0012-EA | Beezer 164 C 05/01–06/01 100% | 173 |
| DOI-BLM-CO-G010-2025-0012-EA | Timber Ridge 75 C 11/15–01/22 100% | 170 |
| DOI-BLM-CO-G010-2025-0012-EA | Thompson 144 C 10/10–11/16 30% | 54 |
| Stillwater FO decision 06/22/2021 | Porter Canyon 603 C 03/01–02/28 100% | 7,236 |
| DOI-BLM-CO-N040-2018-0024-EA | Lookout Mtn. 1,400 S 09/25–11/20 35% | 184 |

…and six more. Source links are in the test file.

## Example

```dart
import 'package:aum/aum.dart';

void main() {
  const year = GrazingYear(2026);
  final schedule = AllotmentSchedule([
    ScheduleLine(
      livestockNumber: 142,
      kind: LivestockKind.cattle,
      begin: MonthDay(5, 1),
      end: MonthDay(9, 30),
    ),
  ]);
  print(schedule.permittedAums(year)); // 714

  final use = const ActualUseCalculator().compute([
    UseEvent(
      date: CalendarDate(2026, 5, 1),
      type: UseEventType.turnIn,
      pasture: 'North Bench',
      kind: LivestockKind.cattle,
      head: 142,
    ),
    UseEvent(
      date: CalendarDate(2026, 6, 15),
      type: UseEventType.move,
      pasture: 'North Bench',
      toPasture: 'South Flat',
      kind: LivestockKind.cattle,
      head: 142,
    ),
    UseEvent(
      date: CalendarDate(2026, 9, 30),
      type: UseEventType.takeOff,
      pasture: 'South Flat',
      kind: LivestockKind.cattle,
      head: 142,
    ),
  ]);
  print(use.aumsByPasture); // {North Bench: 210, South Flat: 504}
}
```

Run `dart run example/aum_example.dart` for a longer example.

## Development

```bash
dart pub get
dart test
```

## License

Apache License 2.0. See [LICENSE](LICENSE).
