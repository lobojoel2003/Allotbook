// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: Apache-2.0

/// A day on the calendar, with no time of day and no time zone.
///
/// Grazing records are kept by the day. Using [DateTime] for them invites
/// daylight-saving and time-zone bugs (a move logged at 11:30 pm can land on
/// the next day in UTC), so every date in this library is a [CalendarDate].
final class CalendarDate implements Comparable<CalendarDate> {
  /// Creates a date, throwing [ArgumentError] if it does not exist.
  factory CalendarDate(int year, int month, int day) {
    if (month < 1 || month > 12) {
      throw ArgumentError.value(month, 'month', 'must be 1-12');
    }
    if (day < 1 || day > daysInMonth(year, month)) {
      throw ArgumentError.value(day, 'day', 'is not a day of $year-$month');
    }
    return CalendarDate._(year, month, day);
  }

  const CalendarDate._(this.year, this.month, this.day);

  /// The calendar day of [dateTime] in its own time zone.
  factory CalendarDate.fromDateTime(DateTime dateTime) =>
      CalendarDate._(dateTime.year, dateTime.month, dateTime.day);

  /// Today, in the device's local time zone.
  factory CalendarDate.today() => CalendarDate.fromDateTime(DateTime.now());

  /// Parses `YYYY-MM-DD` (as written by [toIso]).
  factory CalendarDate.parse(String iso) {
    final match = _isoPattern.firstMatch(iso.trim());
    if (match == null) {
      throw FormatException('Expected YYYY-MM-DD', iso);
    }
    return CalendarDate(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    );
  }

  /// Parses US-style `MM/DD/YYYY`, the format printed on BLM forms and bills.
  factory CalendarDate.parseUs(String us) {
    final match = _usPattern.firstMatch(us.trim());
    if (match == null) {
      throw FormatException('Expected MM/DD/YYYY', us);
    }
    return CalendarDate(
      int.parse(match.group(3)!),
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
    );
  }

  static final _isoPattern = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$');
  static final _usPattern = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})$');

  /// Calendar year, such as 2026.
  final int year;

  /// Month, 1-12.
  final int month;

  /// Day of the month, 1-31.
  final int day;

  /// Whether [year] is a leap year in the Gregorian calendar.
  static bool isLeapYear(int year) =>
      (year % 4 == 0 && year % 100 != 0) || year % 400 == 0;

  /// Number of days in [month] of [year].
  static int daysInMonth(int year, int month) => switch (month) {
    2 => isLeapYear(year) ? 29 : 28,
    4 || 6 || 9 || 11 => 30,
    _ => 31,
  };

  /// Days since 1970-01-01. Computed in UTC so no daylight-saving shift applies.
  int get epochDay =>
      DateTime.utc(year, month, day).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;

  /// The date [days] after this one (or before, if [days] is negative).
  CalendarDate addDays(int days) {
    final shifted = DateTime.utc(year, month, day + days);
    return CalendarDate._(shifted.year, shifted.month, shifted.day);
  }

  /// Signed number of days from this date to [other].
  int daysUntil(CalendarDate other) => other.epochDay - epochDay;

  /// Number of days from [first] to [last], counting both ends.
  ///
  /// This is how grazing periods are counted: livestock on from 05/01 through
  /// 05/31 graze 31 days. Returns 0 when [last] is before [first].
  static int inclusiveDays(CalendarDate first, CalendarDate last) {
    final days = first.daysUntil(last) + 1;
    return days < 0 ? 0 : days;
  }

  /// Whether this date comes before [other].
  bool isBefore(CalendarDate other) => compareTo(other) < 0;

  /// Whether this date comes after [other].
  bool isAfter(CalendarDate other) => compareTo(other) > 0;

  /// Whether this date comes before [other].
  bool operator <(CalendarDate other) => compareTo(other) < 0;

  /// Whether this date is [other] or comes before it.
  bool operator <=(CalendarDate other) => compareTo(other) <= 0;

  /// Whether this date comes after [other].
  bool operator >(CalendarDate other) => compareTo(other) > 0;

  /// Whether this date is [other] or comes after it.
  bool operator >=(CalendarDate other) => compareTo(other) >= 0;

  /// The earlier of two dates.
  static CalendarDate min(CalendarDate a, CalendarDate b) => a <= b ? a : b;

  /// The later of two dates.
  static CalendarDate max(CalendarDate a, CalendarDate b) => a >= b ? a : b;

  /// Local midnight at the start of this day.
  DateTime toDateTime() => DateTime(year, month, day);

  /// `YYYY-MM-DD`.
  String toIso() => '${_pad(year, 4)}-${_pad(month, 2)}-${_pad(day, 2)}';

  /// `MM/DD/YYYY`, as written on Form 4130-5.
  String toUs() => '${_pad(month, 2)}/${_pad(day, 2)}/${_pad(year, 4)}';

  /// `MM/DD`, as written in permit schedules.
  String toMonthDay() => '${_pad(month, 2)}/${_pad(day, 2)}';

  static String _pad(int value, int width) =>
      value.toString().padLeft(width, '0');

  @override
  int compareTo(CalendarDate other) {
    if (year != other.year) return year.compareTo(other.year);
    if (month != other.month) return month.compareTo(other.month);
    return day.compareTo(other.day);
  }

  @override
  bool operator ==(Object other) =>
      other is CalendarDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => toIso();
}
