// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: Apache-2.0

import 'package:aum/aum.dart';
import 'package:test/test.dart';

void main() {
  test('a month is 365/12 days', () {
    expect(daysPerAum, closeTo(30.416667, 1e-6));
  });

  group('exactAums', () {
    test('one cow for one average month is one AUM', () {
      expect(
        exactAums(head: 12, kind: LivestockKind.cattle, days: 365),
        closeTo(144, 1e-9),
      );
    });

    test('five sheep equal one cow', () {
      expect(
        exactAums(head: 500, kind: LivestockKind.sheep, days: 30),
        closeTo(
          exactAums(head: 100, kind: LivestockKind.cattle, days: 30),
          1e-9,
        ),
      );
      expect(
        exactAums(head: 5, kind: LivestockKind.goat, days: 73),
        closeTo(exactAums(head: 1, kind: LivestockKind.horse, days: 73), 1e-9),
      );
    });

    test('scales with percent public land', () {
      final full = exactAums(head: 100, kind: LivestockKind.cattle, days: 30);
      final part = exactAums(
        head: 100,
        kind: LivestockKind.cattle,
        days: 30,
        percentPublicLand: 62.5,
      );
      expect(part, closeTo(full * 0.625, 1e-9));
    });

    test('rejects impossible inputs', () {
      expect(
        () => exactAums(head: -1, kind: LivestockKind.cattle, days: 1),
        throwsArgumentError,
      );
      expect(
        () => exactAums(head: 1, kind: LivestockKind.cattle, days: -1),
        throwsArgumentError,
      );
      expect(
        () => exactAums(
          head: 1,
          kind: LivestockKind.cattle,
          days: 1,
          percentPublicLand: 101,
        ),
        throwsArgumentError,
      );
    });
  });

  group('rounding', () {
    test('rounds to the nearest whole AUM, halves up', () {
      expect(roundAums(714.49), 714);
      expect(roundAums(714.5), 715);
      expect(roundAums(714.4999999999), 715);
      expect(roundAums(0.49), 0);
      expect(() => roundAums(double.nan), throwsArgumentError);
    });

    test('integer arithmetic keeps exact halves exact', () {
      // 365 head-days at 50% = 6 AUMs exactly; 1 head for 365 days at 12.5%
      // = 1.5 AUMs, which rounds up to 2.
      expect(
        aums(
          head: 1,
          kind: LivestockKind.cattle,
          days: 365,
          percentPublicLand: 12.5,
        ),
        2,
      );
      expect(
        aums(
          head: 1,
          kind: LivestockKind.cattle,
          days: 365,
          percentPublicLand: 50,
        ),
        6,
      );
    });
  });

  group('daysAllowedFor', () {
    test('finds the last day that stays within the AUMs', () {
      final days = daysAllowedFor(
        aums: 714,
        head: 142,
        kind: LivestockKind.cattle,
      );
      expect(days, 153);
      expect(
        aums(head: 142, kind: LivestockKind.cattle, days: days),
        lessThanOrEqualTo(714),
      );
      expect(
        aums(head: 142, kind: LivestockKind.cattle, days: days + 1),
        greaterThan(714),
      );
    });

    test('is unlimited with no head on', () {
      expect(
        daysAllowedFor(aums: 10, head: 0, kind: LivestockKind.cattle),
        greaterThan(100000),
      );
    });
  });

  group('fees', () {
    test('knows the published fee by grazing year', () {
      expect(feeForYear(2024), 1.35);
      expect(feeForYear(2026), 1.69);
      expect(feeForYear(1990), isNull);
    });

    test('bills whole cents', () {
      expect(feeInCents(714, 1.35), 96390);
      expect(feeInCents(698, 1.69), 117962);
    });
  });

  group('ScheduleLine', () {
    const year = GrazingYear(2026);
    final line = ScheduleLine(
      livestockNumber: 142,
      kind: LivestockKind.cattle,
      begin: MonthDay(5, 1),
      end: MonthDay(9, 30),
    );

    test('reads like a permit', () {
      expect(line.toString(), '142 C 05/01 09/30 100% Active');
      expect(
        ScheduleLine(
          livestockNumber: 900,
          kind: LivestockKind.sheep,
          begin: MonthDay(5, 5),
          end: MonthDay(6, 30),
          percentPublicLand: 35.5,
          typeOfUse: TypeOfUse.custodial,
        ).toString(),
        '900 S 05/05 06/30 35.5% Custodial',
      );
    });

    test('places its season in the grazing year', () {
      expect(line.beginIn(year), CalendarDate(2026, 5, 1));
      expect(line.endIn(year), CalendarDate(2026, 9, 30));
      expect(line.daysIn(year), 153);
      expect(line.aumsIn(year), 714);
      expect(line.exactAumsIn(year), closeTo(714.2795, 1e-4));
      expect(line.covers(CalendarDate(2026, 5, 1), year), isTrue);
      expect(line.covers(CalendarDate(2026, 10, 1), year), isFalse);
      expect(line.crossesNewYear, isFalse);
    });

    test('winter seasons run into the next calendar year', () {
      final winter = ScheduleLine(
        livestockNumber: 75,
        kind: LivestockKind.cattle,
        begin: MonthDay(11, 15),
        end: MonthDay(1, 22),
      );
      expect(winter.crossesNewYear, isTrue);
      expect(winter.beginIn(year), CalendarDate(2026, 11, 15));
      expect(winter.endIn(year), CalendarDate(2027, 1, 22));
      expect(winter.covers(CalendarDate(2027, 1, 1), year), isTrue);
    });

    test('a late-winter season starts in the next calendar year', () {
      final lateWinter = ScheduleLine(
        livestockNumber: 10,
        kind: LivestockKind.cattle,
        begin: MonthDay(2, 15),
        end: MonthDay(3, 31),
      );
      expect(lateWinter.beginIn(year), CalendarDate(2027, 2, 15));
      expect(lateWinter.endIn(year), CalendarDate(2027, 3, 31));
      expect(lateWinter.daysIn(year), 45);
    });

    test('rejects bad lines', () {
      expect(
        () => ScheduleLine(
          livestockNumber: -1,
          kind: LivestockKind.cattle,
          begin: MonthDay(5, 1),
          end: MonthDay(9, 30),
        ),
        throwsArgumentError,
      );
      expect(
        () => ScheduleLine(
          livestockNumber: 1,
          kind: LivestockKind.cattle,
          begin: MonthDay(5, 1),
          end: MonthDay(9, 30),
          percentPublicLand: 120,
        ),
        throwsArgumentError,
      );
    });
  });

  group('AllotmentSchedule', () {
    const year = GrazingYear(2026);
    final schedule = AllotmentSchedule([
      ScheduleLine(
        livestockNumber: 100,
        kind: LivestockKind.cattle,
        begin: MonthDay(5, 1),
        end: MonthDay(6, 30),
      ),
      ScheduleLine(
        livestockNumber: 50,
        kind: LivestockKind.cattle,
        begin: MonthDay(6, 1),
        end: MonthDay(9, 30),
      ),
      ScheduleLine(
        livestockNumber: 900,
        kind: LivestockKind.sheep,
        begin: MonthDay(5, 5),
        end: MonthDay(6, 30),
        percentPublicLand: 35,
      ),
    ]);

    test('adds overlapping lines', () {
      expect(
        schedule.permittedHeadOn(
          CalendarDate(2026, 6, 15),
          LivestockKind.cattle,
          year,
        ),
        150,
      );
      expect(
        schedule.permittedHeadOn(
          CalendarDate(2026, 8, 1),
          LivestockKind.cattle,
          year,
        ),
        50,
      );
    });

    test('totals AUMs line by line', () {
      // 100 x 61 = 200.55 -> 201; 50 x 122 = 200.55 -> 201; sheep 118.
      expect(schedule.permittedAums(year, kind: LivestockKind.cattle), 402);
      expect(schedule.permittedAums(year, kind: LivestockKind.sheep), 118);
      expect(schedule.permittedAums(year), 520);
    });

    test('finds the season for each kind', () {
      expect(schedule.kinds, {LivestockKind.cattle, LivestockKind.sheep});
      expect(
        schedule.seasonStart(LivestockKind.cattle, year),
        CalendarDate(2026, 5, 1),
      );
      expect(
        schedule.seasonEnd(LivestockKind.cattle, year),
        CalendarDate(2026, 9, 30),
      );
      expect(schedule.seasonStart(LivestockKind.horse, year), isNull);
      expect(schedule.linesFor(LivestockKind.cattle, year), hasLength(2));
    });
  });

  test('TypeOfUse uses the Form 4130-1 codes', () {
    expect(TypeOfUse.parse('A'), TypeOfUse.active);
    expect(TypeOfUse.parse('custodial'), TypeOfUse.custodial);
    expect(TypeOfUse.nonuse.code, 'N');
    expect(TypeOfUse.ephemeral.code, 'L');
    expect(TypeOfUse.trailing.code, 'T');
    expect(() => TypeOfUse.parse('X'), throwsFormatException);
  });
}
