// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: Apache-2.0

// Schedule lines copied from published BLM grazing decisions. Each line
// prints number, kind, begin, end, percent public land and the AUMs BLM's
// Rangeland Administration System computed. The library must reproduce every
// printed AUM figure exactly.

import 'package:aum/aum.dart';
import 'package:test/test.dart';

class Published {
  const Published(
    this.source,
    this.allotment,
    this.number,
    this.kind,
    this.begin,
    this.end,
    this.percentPublicLand,
    this.printedAums, {
    required this.days,
  });

  final String source;
  final String allotment;
  final int number;
  final LivestockKind kind;
  final String begin;
  final String end;
  final double percentPublicLand;
  final int printedAums;
  final int days;
}

/// Grazing Permit Renewals in Gunnison Sage-Grouse Habitat, Grand Junction
/// Field Office, DOI-BLM-CO-G010-2025-0012-EA (decision 08/18/2025).
/// https://eplanning.blm.gov/Project-Home/?id=a0963ef1-a7f2-f011-8406-001dd80ef717
const gunnison = 'DOI-BLM-CO-G010-2025-0012-EA';

/// Edwards Creek, Carson and Porter Canyon allotments, Final Decision,
/// Stillwater Field Office, 06/22/2021.
/// https://eplanning.blm.gov/public_projects/2000791/200381587/20106258/251006258/2021_06_22%20EP%20Final%20Decision%20signed_508.pdf
const stillwater = 'Stillwater FO final decision 06/22/2021';

/// Bair Ranch Company grazing permit renewal (sheep),
/// DOI-BLM-CO-N040-2018-0024-EA.
/// https://eplanning.blm.gov/Documents/?id=f48523a1-a7f2-f011-8407-001dd806295a&spid=4d2fd45a-a8f2-f011-8407-001dd803d7d3
const bair = 'DOI-BLM-CO-N040-2018-0024-EA';

const cases = [
  Published(
    gunnison,
    'Beezer',
    164,
    LivestockKind.cattle,
    '05/01',
    '06/01',
    100,
    173,
    days: 32,
  ),
  Published(
    gunnison,
    'Cook Canyon',
    2,
    LivestockKind.cattle,
    '04/01',
    '12/31',
    100,
    18,
    days: 275,
  ),
  Published(
    gunnison,
    'Timber Ridge (summer)',
    52,
    LivestockKind.cattle,
    '06/15',
    '07/14',
    100,
    51,
    days: 30,
  ),
  Published(
    gunnison,
    'Timber Ridge (winter, crosses New Year)',
    75,
    LivestockKind.cattle,
    '11/15',
    '01/22',
    100,
    170,
    days: 69,
  ),
  Published(
    gunnison,
    'Mabie',
    2,
    LivestockKind.cattle,
    '06/01',
    '10/31',
    100,
    10,
    days: 153,
  ),
  Published(
    gunnison,
    'Thompson (30% public land)',
    144,
    LivestockKind.cattle,
    '10/10',
    '11/16',
    30,
    54,
    days: 38,
  ),
  Published(
    stillwater,
    'Edwards Creek (year-round)',
    275,
    LivestockKind.cattle,
    '03/01',
    '02/28',
    100,
    3300,
    days: 365,
  ),
  Published(
    stillwater,
    'Porter Canyon (year-round)',
    603,
    LivestockKind.cattle,
    '03/01',
    '02/28',
    100,
    7236,
    days: 365,
  ),
  Published(
    bair,
    'Lookout Mtn. #08313 (spring)',
    900,
    LivestockKind.sheep,
    '05/05',
    '06/30',
    35,
    118,
    days: 57,
  ),
  Published(
    bair,
    'Lookout Mtn. #08313 (fall)',
    1400,
    LivestockKind.sheep,
    '09/25',
    '11/20',
    35,
    184,
    days: 57,
  ),
  Published(
    bair,
    'Possum Creek #08202',
    800,
    LivestockKind.sheep,
    '08/22',
    '09/02',
    100,
    63,
    days: 12,
  ),
];

void main() {
  const year = GrazingYear(2025);

  for (final c in cases) {
    test('${c.allotment}: ${c.number} ${c.kind.label} ${c.begin}-${c.end} '
        '${c.percentPublicLand}% = ${c.printedAums} AUMs (${c.source})', () {
      final line = ScheduleLine(
        livestockNumber: c.number,
        kind: c.kind,
        begin: MonthDay.parse(c.begin),
        end: MonthDay.parse(c.end),
        percentPublicLand: c.percentPublicLand,
      );
      expect(line.daysIn(year), c.days, reason: 'both end dates count');
      expect(line.aumsIn(year), c.printedAums);
    });
  }

  test('year-round lines come out exactly 12 AUMs per head', () {
    // Only a 365/12-day month makes these whole numbers; 30.4 gives 3,302
    // and 7,240, and 30 gives 3,346 and 7,337.
    for (final head in [275, 603]) {
      final exact = exactAums(
        head: head,
        kind: LivestockKind.cattle,
        days: 365,
      );
      expect(exact, closeTo(head * 12, 1e-9));
    }
  });

  test('counting only one end date would not match the published figures', () {
    // Thompson: 37 days would give 53, but 54 is printed.
    expect(
      aums(
        head: 144,
        kind: LivestockKind.cattle,
        days: 37,
        percentPublicLand: 30,
      ),
      53,
    );
  });

  // Known discrepancy, left out on purpose: the Alvord allotment adjusted
  // proposed decision prints 651 cattle 03/01-02/28 at 97% public land as
  // 7,577 AUMs, while the arithmetic gives 7,577.64 (7,578). The AUM figure
  // there is likely a fixed preference that the head count was worked back
  // from, not a computed schedule line.
}
