// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: Apache-2.0

import 'aum_math.dart' as math;
import 'calendar_date.dart';
import 'grazing_year.dart';
import 'livestock.dart';

/// One line of a permit's or lease's mandatory terms and conditions: how many
/// head of which kind may graze an allotment between two dates, the share of
/// the forage that is public, and the AUMs that line authorizes.
///
/// A line reads like `142 C 05/01 09/30 100% Active 715`.
final class ScheduleLine {
  /// Creates a schedule line. [livestockNumber] must not be negative and
  /// [percentPublicLand] must be 0-100.
  ScheduleLine({
    required this.livestockNumber,
    required this.kind,
    required this.begin,
    required this.end,
    this.percentPublicLand = 100,
    this.typeOfUse = TypeOfUse.active,
  }) {
    if (livestockNumber < 0) {
      throw ArgumentError.value(livestockNumber, 'livestockNumber');
    }
    if (percentPublicLand < 0 || percentPublicLand > 100) {
      throw ArgumentError.value(percentPublicLand, 'percentPublicLand');
    }
  }

  /// Number of head permitted.
  final int livestockNumber;

  /// Kind of livestock.
  final LivestockKind kind;

  /// First day of the season (month and day).
  final MonthDay begin;

  /// Last day of the season (month and day).
  final MonthDay end;

  /// Percent of the forage that comes from public land.
  final double percentPublicLand;

  /// Type of use, such as active.
  final TypeOfUse typeOfUse;

  /// Whether the season wraps past the end of December (11/01-02/28).
  bool get crossesNewYear => end.compareTo(begin) < 0;

  /// First grazing day in grazing [year].
  CalendarDate beginIn(GrazingYear year) => _span(year).$1;

  /// Last grazing day in grazing [year].
  CalendarDate endIn(GrazingYear year) => _span(year).$2;

  (CalendarDate, CalendarDate) _span(GrazingYear year) {
    // The season starts on its begin date inside the grazing year (Jan-Feb
    // dates fall in the following calendar year) and ends on the next
    // occurrence of its end date, so 11/15-01/22 and 03/01-02/28 stay whole.
    final first = year.dateOf(begin);
    final sameYear = end.inYear(first.year);
    final last = sameYear < first ? end.inYear(first.year + 1) : sameYear;
    return (first, last);
  }

  /// Grazing days in [year], both ends counted.
  int daysIn(GrazingYear year) {
    final (first, last) = _span(year);
    return CalendarDate.inclusiveDays(first, last);
  }

  /// Whether [date] falls inside this line's season in [year].
  bool covers(CalendarDate date, GrazingYear year) {
    final (first, last) = _span(year);
    return date >= first && date <= last;
  }

  /// Exact AUMs this line authorizes in [year].
  double exactAumsIn(GrazingYear year) => math.exactAums(
    head: livestockNumber,
    kind: kind,
    days: daysIn(year),
    percentPublicLand: percentPublicLand,
  );

  /// Whole AUMs this line authorizes in [year], as printed on the permit.
  int aumsIn(GrazingYear year) => math.aums(
    head: livestockNumber,
    kind: kind,
    days: daysIn(year),
    percentPublicLand: percentPublicLand,
  );

  @override
  String toString() =>
      '$livestockNumber ${kind.code} $begin $end '
      '${_percent(percentPublicLand)}% ${typeOfUse.label}';

  static String _percent(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toString();
}

/// The full grazing schedule for one allotment.
final class AllotmentSchedule {
  /// Creates a schedule from its [lines].
  AllotmentSchedule(Iterable<ScheduleLine> lines)
    : lines = List.unmodifiable(lines);

  /// The schedule lines, as on the permit.
  final List<ScheduleLine> lines;

  /// Kinds of livestock this schedule permits.
  Set<LivestockKind> get kinds => {for (final line in lines) line.kind};

  /// Lines for [kind], in season order.
  List<ScheduleLine> linesFor(LivestockKind kind, GrazingYear year) =>
      lines.where((line) => line.kind == kind).toList()
        ..sort((a, b) => a.beginIn(year).compareTo(b.beginIn(year)));

  /// Head of [kind] permitted on [date] (the sum of every line covering it).
  int permittedHeadOn(CalendarDate date, LivestockKind kind, GrazingYear year) {
    var total = 0;
    for (final line in lines) {
      if (line.kind == kind && line.covers(date, year)) {
        total += line.livestockNumber;
      }
    }
    return total;
  }

  /// Total whole AUMs permitted for [kind] (or all kinds) in [year]. Each line
  /// is rounded on its own and the lines are summed, as on a permit.
  int permittedAums(GrazingYear year, {LivestockKind? kind}) {
    var total = 0;
    for (final line in lines) {
      if (kind == null || line.kind == kind) total += line.aumsIn(year);
    }
    return total;
  }

  /// The earliest permitted day for [kind] in [year], or null if none.
  CalendarDate? seasonStart(LivestockKind kind, GrazingYear year) {
    CalendarDate? first;
    for (final line in lines.where((line) => line.kind == kind)) {
      final begin = line.beginIn(year);
      if (first == null || begin < first) first = begin;
    }
    return first;
  }

  /// The latest permitted day for [kind] in [year], or null if none.
  CalendarDate? seasonEnd(LivestockKind kind, GrazingYear year) {
    CalendarDate? last;
    for (final line in lines.where((line) => line.kind == kind)) {
      final end = line.endIn(year);
      if (last == null || end > last) last = end;
    }
    return last;
  }
}
