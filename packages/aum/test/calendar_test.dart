// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: Apache-2.0

import 'package:aum/aum.dart';
import 'package:test/test.dart';

void main() {
  group('CalendarDate', () {
    test('rejects days that do not exist', () {
      expect(() => CalendarDate(2025, 2, 29), throwsArgumentError);
      expect(() => CalendarDate(2026, 13, 1), throwsArgumentError);
      expect(() => CalendarDate(2026, 4, 31), throwsArgumentError);
      expect(CalendarDate(2024, 2, 29).day, 29);
    });

    test('parses ISO and US formats', () {
      expect(CalendarDate.parse('2026-05-01'), CalendarDate(2026, 5, 1));
      expect(CalendarDate.parseUs('05/01/2026'), CalendarDate(2026, 5, 1));
      expect(CalendarDate.parseUs('5/1/2026'), CalendarDate(2026, 5, 1));
      expect(() => CalendarDate.parse('05/01/2026'), throwsFormatException);
      expect(() => CalendarDate.parseUs('2026-05-01'), throwsFormatException);
    });

    test('formats like the form', () {
      final date = CalendarDate(2026, 5, 1);
      expect(date.toIso(), '2026-05-01');
      expect(date.toUs(), '05/01/2026');
      expect(date.toMonthDay(), '05/01');
      expect(date.toString(), '2026-05-01');
    });

    test('adds days across month, year and leap-day boundaries', () {
      expect(CalendarDate(2026, 1, 31).addDays(1), CalendarDate(2026, 2, 1));
      expect(CalendarDate(2026, 12, 31).addDays(1), CalendarDate(2027, 1, 1));
      expect(CalendarDate(2024, 2, 28).addDays(1), CalendarDate(2024, 2, 29));
      expect(CalendarDate(2026, 3, 1).addDays(-1), CalendarDate(2026, 2, 28));
    });

    test('is not shifted by daylight-saving changes', () {
      // US clocks change on 03/08/2026 and 11/01/2026.
      expect(CalendarDate(2026, 3, 7).daysUntil(CalendarDate(2026, 3, 9)), 2);
      expect(
        CalendarDate(2026, 10, 31).daysUntil(CalendarDate(2026, 11, 2)),
        2,
      );
    });

    test('counts grazing days inclusively', () {
      expect(
        CalendarDate.inclusiveDays(
          CalendarDate(2026, 5, 1),
          CalendarDate(2026, 5, 31),
        ),
        31,
      );
      expect(
        CalendarDate.inclusiveDays(
          CalendarDate(2026, 5, 1),
          CalendarDate(2026, 9, 30),
        ),
        153,
      );
      expect(
        CalendarDate.inclusiveDays(
          CalendarDate(2026, 5, 1),
          CalendarDate(2026, 5, 1),
        ),
        1,
      );
      expect(
        CalendarDate.inclusiveDays(
          CalendarDate(2026, 5, 2),
          CalendarDate(2026, 5, 1),
        ),
        0,
      );
    });

    test('compares and orders', () {
      final a = CalendarDate(2026, 5, 1);
      final b = CalendarDate(2026, 6, 1);
      expect(a < b, isTrue);
      expect(a <= a, isTrue);
      expect(b > a, isTrue);
      expect(b >= b, isTrue);
      expect(a.isBefore(b), isTrue);
      expect(b.isAfter(a), isTrue);
      expect(CalendarDate.min(a, b), a);
      expect(CalendarDate.max(a, b), b);
      expect([b, a]..sort(), [a, b]);
      expect({a, CalendarDate(2026, 5, 1)}, hasLength(1));
    });

    test('converts from DateTime without the time of day', () {
      expect(
        CalendarDate.fromDateTime(DateTime(2026, 5, 1, 23, 59)),
        CalendarDate(2026, 5, 1),
      );
      expect(CalendarDate(2026, 5, 1).toDateTime(), DateTime(2026, 5, 1));
    });
  });

  group('MonthDay', () {
    test('parses permit notation', () {
      expect(MonthDay.parse('05/01'), MonthDay(5, 1));
      expect(MonthDay.parse('5-1'), MonthDay(5, 1));
      expect(MonthDay.parse('02/29'), MonthDay(2, 29));
      expect(() => MonthDay.parse('13/01'), throwsArgumentError);
      expect(() => MonthDay.parse('May 1'), throwsFormatException);
      expect(MonthDay(5, 1).toString(), '05/01');
    });

    test('maps Feb 29 to Feb 28 in a common year', () {
      expect(MonthDay(2, 29).inYear(2027), CalendarDate(2027, 2, 28));
      expect(MonthDay(2, 29).inYear(2028), CalendarDate(2028, 2, 29));
    });
  });

  group('GrazingYear', () {
    test('runs March 1 through the end of February', () {
      const year = GrazingYear(2026);
      expect(year.start, CalendarDate(2026, 3, 1));
      expect(year.end, CalendarDate(2027, 2, 28));
      expect(year.length, 365);
      expect(const GrazingYear(2027).end, CalendarDate(2028, 2, 29));
      expect(const GrazingYear(2027).length, 366);
    });

    test('finds the grazing year of a date', () {
      expect(
        GrazingYear.containing(CalendarDate(2026, 3, 1)),
        const GrazingYear(2026),
      );
      expect(
        GrazingYear.containing(CalendarDate(2027, 2, 28)),
        const GrazingYear(2026),
      );
      expect(
        GrazingYear.containing(CalendarDate(2026, 2, 28)),
        const GrazingYear(2025),
      );
    });

    test('places January and February in the following calendar year', () {
      const year = GrazingYear(2026);
      expect(year.dateOf(MonthDay(11, 1)), CalendarDate(2026, 11, 1));
      expect(year.dateOf(MonthDay(2, 28)), CalendarDate(2027, 2, 28));
      expect(year.contains(CalendarDate(2027, 1, 15)), isTrue);
      expect(year.contains(CalendarDate(2026, 2, 15)), isFalse);
    });
  });

  group('LivestockKind', () {
    test('parses codes and names', () {
      expect(LivestockKind.parse('C'), LivestockKind.cattle);
      expect(LivestockKind.parse('sheep'), LivestockKind.sheep);
      expect(() => LivestockKind.parse('llama'), throwsFormatException);
    });

    test('bills five sheep or goats as one animal unit', () {
      expect(LivestockKind.cattle.animalUnits, 1);
      expect(LivestockKind.horse.animalUnits, 1);
      expect(LivestockKind.sheep.animalUnits * 5, closeTo(1, 1e-12));
      expect(LivestockKind.goat.animalUnits * 5, closeTo(1, 1e-12));
    });
  });
}
