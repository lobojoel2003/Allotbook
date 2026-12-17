// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: Apache-2.0

import 'package:aum/aum.dart';
import 'package:test/test.dart';

CalendarDate d(int month, int day, [int year = 2026]) =>
    CalendarDate(year, month, day);

UseEvent turnIn(CalendarDate date, String pasture, int head, {int seq = 0}) =>
    UseEvent(
      date: date,
      type: UseEventType.turnIn,
      pasture: pasture,
      kind: LivestockKind.cattle,
      head: head,
      sequence: seq,
    );

UseEvent move(CalendarDate date, String from, String to, int head) => UseEvent(
  date: date,
  type: UseEventType.move,
  pasture: from,
  toPasture: to,
  kind: LivestockKind.cattle,
  head: head,
);

UseEvent remove(
  CalendarDate date,
  String pasture,
  int head, {
  UseEventType type = UseEventType.takeOff,
  String? note,
}) => UseEvent(
  date: date,
  type: type,
  pasture: pasture,
  kind: LivestockKind.cattle,
  head: head,
  note: note,
);

void main() {
  const calc = ActualUseCalculator();

  group('day counting', () {
    test('in 05/01, out 09/30 bills the same 153 days as the permit', () {
      final use = calc.compute([
        turnIn(d(5, 1), 'North Bench', 142),
        remove(d(9, 30), 'North Bench', 142),
      ]);
      expect(use.periods, hasLength(1));
      final period = use.periods.single;
      expect(period.begin, d(5, 1));
      expect(period.end, d(9, 30));
      expect(period.days, 153);
      expect(period.headDays, 142 * 153);
      expect(period.aums, 714); // 21,726 head-days / 30.4167
      expect(use.headOnAllotment(), 0);
    });

    test('a move day counts once, for the pasture moved into', () {
      final use = calc.compute([
        turnIn(d(5, 1), 'North Bench', 100),
        move(d(6, 1), 'North Bench', 'South Flat', 100),
        remove(d(6, 30), 'South Flat', 100),
      ]);
      expect(use.periods.map((p) => p.toString()), [
        'North Bench 100 C 05/01/2026-05/31/2026 31 d 102 AUM',
        'South Flat 100 C 06/01/2026-06/30/2026 30 d 99 AUM',
      ]);
      // 61 days in all, no day billed twice.
      expect(use.periods.fold<int>(0, (sum, p) => sum + p.days), 61);
    });

    test('a split move leaves the rest behind', () {
      final use = calc.compute([
        turnIn(d(5, 1), 'North Bench', 142),
        move(d(5, 11), 'North Bench', 'South Flat', 42),
        remove(d(5, 20), 'North Bench', 100),
        remove(d(5, 20), 'South Flat', 42),
      ]);
      expect(use.periods.map((p) => '${p.pasture} ${p.head} ${p.days}'), [
        'North Bench 142 10',
        'North Bench 100 10',
        'South Flat 42 10',
      ]);
    });

    test('animals in and out the same day graze one day', () {
      final use = calc.compute([
        turnIn(d(7, 4), 'Trap', 20),
        remove(d(7, 4), 'Trap', 20),
      ]);
      expect(use.periods.single.days, 1);
    });

    test('animals still on are counted through the given date', () {
      final events = [turnIn(d(5, 1), 'North Bench', 142)];
      final open = calc.compute(events, through: d(5, 31));
      expect(open.periods.single.days, 31);
      expect(open.headOnAllotment(), 142);
      expect(open.through, d(5, 31));

      final noDate = calc.compute(events);
      expect(noDate.periods.single.days, 1);
    });

    test('a through date before the last event does not cut the record', () {
      final use = calc.compute([
        turnIn(d(5, 1), 'North Bench', 10),
        remove(d(5, 10), 'North Bench', 10),
      ], through: d(5, 5));
      expect(use.periods.single.end, d(5, 10));
    });
  });

  group('a full season with a loss, a move and strays', () {
    final events = [
      turnIn(d(5, 1), 'North Bench', 142),
      remove(
        d(5, 20),
        'North Bench',
        3,
        type: UseEventType.loss,
        note: 'larkspur',
      ),
      move(d(6, 15), 'North Bench', 'South Flat', 139),
      UseEvent(
        date: d(7, 2),
        type: UseEventType.strayIn,
        pasture: 'South Flat',
        kind: LivestockKind.cattle,
        head: 2,
      ),
      remove(d(9, 28), 'South Flat', 141),
    ];
    final use = calc.compute(events);

    test('splits into periods at every change', () {
      expect(
        use.periods.map(
          (p) =>
              '${p.pasture} ${p.head} ${p.begin.toMonthDay()}'
              '-${p.end.toMonthDay()} ${p.days} ${p.aums}',
        ),
        [
          'North Bench 142 05/01-05/20 20 93',
          'North Bench 139 05/21-06/14 25 114',
          'South Flat 139 06/15-07/01 17 78',
          'South Flat 141 07/02-09/28 89 413',
        ],
      );
    });

    test('totals per pasture and season', () {
      expect(use.headDaysByPasture, {
        'North Bench': 142 * 20 + 139 * 25,
        'South Flat': 139 * 17 + 141 * 89,
      });
      expect(use.aumsByPasture, {'North Bench': 207, 'South Flat': 491});
      expect(use.totalAums(), 698);
      expect(use.exactTotalAums(), closeTo(21227 * 12 / 365, 1e-9));
      expect(use.totalAums(kind: LivestockKind.sheep), 0);
      expect(use.problems, isEmpty);
      expect(use.headOnAllotment(), 0);
    });
  });

  test('applies percent public land', () {
    const calc80 = ActualUseCalculator(percentPublicLand: 80);
    final use = calc80.compute([
      turnIn(d(5, 1), 'North Bench', 142),
      remove(d(9, 30), 'North Bench', 142),
    ]);
    // 21,726 x 0.8 / 30.4167 = 571.42
    expect(use.periods.single.aums, 571);
  });

  test('keeps kinds apart in the same pasture', () {
    final use = calc.compute([
      turnIn(d(5, 1), 'North Bench', 10),
      UseEvent(
        date: d(5, 1),
        type: UseEventType.turnIn,
        pasture: 'North Bench',
        kind: LivestockKind.sheep,
        head: 500,
      ),
      remove(d(5, 31), 'North Bench', 10),
      UseEvent(
        date: d(5, 31),
        type: UseEventType.takeOff,
        pasture: 'North Bench',
        kind: LivestockKind.sheep,
        head: 500,
      ),
    ]);
    expect(use.periods, hasLength(2));
    expect(use.totalAums(kind: LivestockKind.cattle), 10); // 310 / 30.4167
    expect(use.totalAums(kind: LivestockKind.sheep), 102); // 3100 / 30.4167
  });

  test('reports removing more head than were there', () {
    final use = calc.compute([
      turnIn(d(5, 1), 'North Bench', 10),
      remove(d(5, 2), 'North Bench', 12),
    ]);
    expect(use.problems, hasLength(1));
    expect(
      use.problems.single.message,
      'Taken out 12 cattle from North Bench, but only 10 were there',
    );
    expect(use.headOnAllotment(), 0);
  });

  test('orders same-day events by sequence, then entry order', () {
    // Moving all 10 then taking 4 off only works in that order.
    UseEvent event(UseEventType type, String pasture, int seq, {String? to}) =>
        UseEvent(
          date: d(5, 5),
          type: type,
          pasture: pasture,
          toPasture: to,
          kind: LivestockKind.cattle,
          head: type == UseEventType.move ? 10 : 4,
          sequence: seq,
        );
    final use = calc.compute([
      event(UseEventType.takeOff, 'South Flat', 2),
      event(UseEventType.move, 'North Bench', 1, to: 'South Flat'),
      turnIn(d(5, 1), 'North Bench', 10),
    ]);
    expect(use.problems, isEmpty);
    expect(use.headOnAllotment(), 6);
  });

  test('headcountsOn reports end-of-day counts', () {
    final events = [
      turnIn(d(5, 1), 'North Bench', 142),
      move(d(6, 1), 'North Bench', 'South Flat', 100),
    ];
    expect(ActualUseCalculator.headcountsOn(events, d(5, 31)), {
      ('North Bench', LivestockKind.cattle): 142,
    });
    expect(ActualUseCalculator.headcountsOn(events, d(6, 1)), {
      ('North Bench', LivestockKind.cattle): 42,
      ('South Flat', LivestockKind.cattle): 100,
    });
  });

  test('empty record', () {
    final use = calc.compute(const []);
    expect(use.periods, isEmpty);
    expect(use.totalAums(), 0);
    expect(use.headAtEnd, isEmpty);
  });

  test('validates events', () {
    expect(() => turnIn(d(5, 1), 'A', 0), throwsArgumentError);
    expect(
      () => UseEvent(
        date: d(5, 1),
        type: UseEventType.move,
        pasture: 'A',
        kind: LivestockKind.cattle,
        head: 1,
      ),
      throwsArgumentError,
    );
    expect(() => move(d(5, 1), 'A', 'A', 1), throwsArgumentError);
    expect(UseEventType.turnIn.addsToAllotment, isTrue);
    expect(UseEventType.loss.removesFromAllotment, isTrue);
    expect(UseEventType.move.addsToAllotment, isFalse);
  });

  group('reportLines', () {
    test('writes a separate line for every date in and out', () {
      final lines = reportLines([
        turnIn(d(5, 1), 'North Bench', 142),
        remove(d(5, 20), 'North Bench', 3, type: UseEventType.loss),
        move(d(6, 15), 'North Bench', 'South Flat', 139),
        UseEvent(
          date: d(7, 2),
          type: UseEventType.strayIn,
          pasture: 'South Flat',
          kind: LivestockKind.cattle,
          head: 2,
          note: 'neighbor\'s gate',
        ),
        remove(
          d(9, 1),
          'South Flat',
          1,
          type: UseEventType.strayOut,
          note: 'not found at gather',
        ),
        remove(d(9, 28), 'South Flat', 140),
      ]);
      expect(lines.map((l) => l.toString()), [
        '05/01/2026 North Bench in 142 C',
        '05/20/2026 North Bench out 3 C (Loss)',
        '06/15/2026 North Bench out 139 C (Moved to South Flat)',
        '06/15/2026 South Flat in 139 C (Moved from North Bench)',
        "07/02/2026 South Flat in 2 C (Stray found: neighbor's gate)",
        '09/01/2026 South Flat out 1 C (Stray missing: not found at gather)',
        '09/28/2026 South Flat out 140 C',
      ]);
    });
  });
}
