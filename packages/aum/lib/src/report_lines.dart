// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: Apache-2.0

import 'actual_use.dart';
import 'calendar_date.dart';
import 'livestock.dart';

/// One line of an actual grazing use report: a date, a pasture, and the
/// number and kind of livestock turned in or taken out on that date.
///
/// Form 4130-5 asks for a separate line for each date livestock were turned
/// into or taken out of an allotment or pasture, so a move between pastures
/// becomes two lines: out of one, into the other.
final class ReportLine {
  /// Creates a report line.
  const ReportLine({
    required this.date,
    required this.pasture,
    required this.kind,
    required this.type,
    this.turnedIn = 0,
    this.takenOut = 0,
    this.remark,
  });

  /// Date livestock were turned in or taken out.
  final CalendarDate date;

  /// Pasture (or allotment) concerned.
  final String pasture;

  /// Kind of livestock.
  final LivestockKind kind;

  /// The kind of entry the line came from.
  final UseEventType type;

  /// Head turned in on [date], or 0.
  final int turnedIn;

  /// Head taken out on [date], or 0.
  final int takenOut;

  /// Remark for the line, such as "Loss: larkspur".
  final String? remark;

  @override
  String toString() =>
      '${date.toUs()} $pasture '
      '${turnedIn > 0 ? 'in $turnedIn' : 'out $takenOut'} ${kind.code}'
      '${remark == null ? '' : ' ($remark)'}';
}

/// The report lines for [events], in date order.
List<ReportLine> reportLines(Iterable<UseEvent> events) {
  final lines = <ReportLine>[];
  for (final event in ActualUseCalculator.sortEvents(events)) {
    final note = event.note?.trim();
    String? remark(String what) =>
        note == null || note.isEmpty ? what : '$what: $note';
    switch (event.type) {
      case UseEventType.turnIn:
        lines.add(
          ReportLine(
            date: event.date,
            pasture: event.pasture,
            kind: event.kind,
            type: event.type,
            turnedIn: event.head,
            remark: note == null || note.isEmpty ? null : note,
          ),
        );
      case UseEventType.move:
        lines
          ..add(
            ReportLine(
              date: event.date,
              pasture: event.pasture,
              kind: event.kind,
              type: event.type,
              takenOut: event.head,
              remark: 'Moved to ${event.toPasture}',
            ),
          )
          ..add(
            ReportLine(
              date: event.date,
              pasture: event.toPasture!,
              kind: event.kind,
              type: event.type,
              turnedIn: event.head,
              remark: 'Moved from ${event.pasture}',
            ),
          );
      case UseEventType.takeOff:
        lines.add(
          ReportLine(
            date: event.date,
            pasture: event.pasture,
            kind: event.kind,
            type: event.type,
            takenOut: event.head,
            remark: note == null || note.isEmpty ? null : note,
          ),
        );
      case UseEventType.loss:
        lines.add(
          ReportLine(
            date: event.date,
            pasture: event.pasture,
            kind: event.kind,
            type: event.type,
            takenOut: event.head,
            remark: remark('Loss'),
          ),
        );
      case UseEventType.strayIn:
        lines.add(
          ReportLine(
            date: event.date,
            pasture: event.pasture,
            kind: event.kind,
            type: event.type,
            turnedIn: event.head,
            remark: remark('Stray found'),
          ),
        );
      case UseEventType.strayOut:
        lines.add(
          ReportLine(
            date: event.date,
            pasture: event.pasture,
            kind: event.kind,
            type: event.type,
            takenOut: event.head,
            remark: remark('Stray missing'),
          ),
        );
    }
  }
  return lines;
}
