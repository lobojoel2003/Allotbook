// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: Apache-2.0

import 'calendar_date.dart';

/// A month and day with no year, as written in a permit's schedule ("05/01").
final class MonthDay implements Comparable<MonthDay> {
  /// Creates a month-day. February 29 is allowed; in a common year it falls
  /// on February 28 (see [inYear]).
  factory MonthDay(int month, int day) {
    if (month < 1 || month > 12) {
      throw ArgumentError.value(month, 'month', 'must be 1-12');
    }
    final maxDay = CalendarDate.daysInMonth(2000, month); // 2000 is leap.
    if (day < 1 || day > maxDay) {
      throw ArgumentError.value(day, 'day', 'is not a day of month $month');
    }
    return MonthDay._(month, day);
  }

  const MonthDay._(this.month, this.day);

  /// Parses `MM/DD` or `MM-DD`.
  factory MonthDay.parse(String text) {
    final match = RegExp(r'^(\d{1,2})[/-](\d{1,2})$').firstMatch(text.trim());
    if (match == null) {
      throw FormatException('Expected MM/DD', text);
    }
    return MonthDay(int.parse(match.group(1)!), int.parse(match.group(2)!));
  }

  /// The month-day of [date].
  factory MonthDay.of(CalendarDate date) => MonthDay._(date.month, date.day);

  /// Month, 1-12.
  final int month;

  /// Day of the month.
  final int day;

  /// This month-day in calendar [year]. February 29 becomes February 28 in a
  /// common year.
  CalendarDate inYear(int year) {
    final lastDay = CalendarDate.daysInMonth(year, month);
    return CalendarDate(year, month, day > lastDay ? lastDay : day);
  }

  /// `MM/DD`.
  @override
  String toString() =>
      '${month.toString().padLeft(2, '0')}/${day.toString().padLeft(2, '0')}';

  @override
  int compareTo(MonthDay other) =>
      month != other.month ? month - other.month : day - other.day;

  @override
  bool operator ==(Object other) =>
      other is MonthDay && other.month == month && other.day == day;

  @override
  int get hashCode => Object.hash(month, day);
}

/// A BLM grazing year, which runs from March 1 through the last day of the
/// following February (43 CFR 4100.0-5, "grazing fee year").
///
/// A grazing year is named for the calendar year in which it begins, so
/// grazing year 2026 runs 03/01/2026 through 02/28/2027.
final class GrazingYear implements Comparable<GrazingYear> {
  /// The grazing year that begins March 1 of [year].
  const GrazingYear(this.year);

  /// The grazing year that contains [date].
  factory GrazingYear.containing(CalendarDate date) =>
      GrazingYear(date.month >= 3 ? date.year : date.year - 1);

  /// The calendar year in which this grazing year begins.
  final int year;

  /// March 1 of [year].
  CalendarDate get start => CalendarDate(year, 3, 1);

  /// The last day of February of the following calendar year.
  CalendarDate get end => CalendarDate(year + 1, 3, 1).addDays(-1);

  /// Number of days in this grazing year (365 or 366).
  int get length => CalendarDate.inclusiveDays(start, end);

  /// Whether [date] falls inside this grazing year.
  bool contains(CalendarDate date) => date >= start && date <= end;

  /// The date in this grazing year that has the given month and day.
  ///
  /// March through December fall in [year]; January and February fall in the
  /// following calendar year, so a winter season written 11/01-02/28 maps to
  /// 11/01/[year] through 02/28/[year]+1.
  CalendarDate dateOf(MonthDay monthDay) =>
      monthDay.inYear(monthDay.month >= 3 ? year : year + 1);

  @override
  int compareTo(GrazingYear other) => year.compareTo(other.year);

  @override
  bool operator ==(Object other) => other is GrazingYear && other.year == year;

  @override
  int get hashCode => year.hashCode;

  @override
  String toString() => 'GY$year';
}
