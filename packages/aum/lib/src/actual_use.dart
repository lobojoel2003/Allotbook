// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: Apache-2.0

import 'dart:collection';

import 'aum_math.dart' as math;
import 'calendar_date.dart';
import 'livestock.dart';

/// What happened to livestock on one day.
enum UseEventType {
  /// Turned onto the allotment, into [UseEvent.pasture].
  turnIn('Turned in'),

  /// Moved from [UseEvent.pasture] to [UseEvent.toPasture] on the allotment.
  move('Moved'),

  /// Taken off the allotment from [UseEvent.pasture].
  takeOff('Taken out'),

  /// Died or was lost from [UseEvent.pasture].
  loss('Loss'),

  /// Found on the allotment in [UseEvent.pasture] without having been
  /// counted in (drifted in, or missed at an earlier count).
  strayIn('Stray found'),

  /// Strayed off the allotment from [UseEvent.pasture], or was missing at a
  /// count.
  strayOut('Stray missing');

  const UseEventType(this.label);

  /// How this kind of entry is labelled on a report.
  final String label;

  /// Whether this event adds animals to the allotment.
  bool get addsToAllotment => this == turnIn || this == strayIn;

  /// Whether this event removes animals from the allotment.
  bool get removesFromAllotment =>
      this == takeOff || this == loss || this == strayOut;
}

/// One dated entry in a season's actual-use record.
final class UseEvent {
  /// Creates an entry. [head] must be positive; a move needs a [toPasture]
  /// that differs from [pasture].
  UseEvent({
    required this.date,
    required this.type,
    required this.pasture,
    required this.kind,
    required this.head,
    this.toPasture,
    this.sequence = 0,
    this.note,
  }) {
    if (head <= 0) throw ArgumentError.value(head, 'head', 'must be positive');
    if (type == UseEventType.move) {
      if (toPasture == null) {
        throw ArgumentError.notNull('toPasture');
      }
      if (toPasture == pasture) {
        throw ArgumentError.value(toPasture, 'toPasture', 'same as pasture');
      }
    }
  }

  /// The day it happened.
  final CalendarDate date;

  /// What happened.
  final UseEventType type;

  /// The pasture the animals went into (turn-in, stray found) or came out of
  /// (move, take-off, loss, stray missing).
  final String pasture;

  /// Destination pasture of a [UseEventType.move].
  final String? toPasture;

  /// Kind of livestock.
  final LivestockKind kind;

  /// Number of head.
  final int head;

  /// Orders events on the same day; lower runs first.
  final int sequence;

  /// Free-text note, such as the cause of a loss.
  final String? note;

  @override
  String toString() =>
      '${date.toIso()} ${type.name} $head ${kind.code} $pasture'
      '${toPasture == null ? '' : ' -> $toPasture'}';
}

/// A stretch of days during which the same number of one kind of livestock
/// stayed in one pasture: one line of the "calculation of AUMs".
final class UsePeriod {
  /// Creates a period of [head] animals in [pasture] from [begin] through
  /// [end].
  UsePeriod({
    required this.pasture,
    required this.kind,
    required this.head,
    required this.begin,
    required this.end,
    required this.percentPublicLand,
  });

  /// The pasture grazed.
  final String pasture;

  /// Kind of livestock.
  final LivestockKind kind;

  /// Number of head throughout the period.
  final int head;

  /// First day grazed.
  final CalendarDate begin;

  /// Last day grazed.
  final CalendarDate end;

  /// Percent public land applied to the period.
  final double percentPublicLand;

  /// Days grazed, both ends counted.
  int get days => CalendarDate.inclusiveDays(begin, end);

  /// Head-days (head x days).
  int get headDays => head * days;

  /// Unrounded AUMs for the period.
  double get exactAums => math.exactAums(
    head: head,
    kind: kind,
    days: days,
    percentPublicLand: percentPublicLand,
  );

  /// Whole AUMs for the period, rounded as a grazing bill line.
  int get aums => math.aums(
    head: head,
    kind: kind,
    days: days,
    percentPublicLand: percentPublicLand,
  );

  @override
  String toString() =>
      '$pasture $head ${kind.code} ${begin.toUs()}-${end.toUs()} '
      '$days d $aums AUM';
}

/// Something in the record that does not add up.
final class UseProblem {
  /// Creates a problem found at [event].
  const UseProblem(this.event, this.message);

  /// The entry that does not add up.
  final UseEvent event;

  /// What is wrong, in plain English.
  final String message;

  @override
  String toString() => '${event.date.toUs()}: $message';
}

/// The actual use of one allotment for one season.
final class ActualUse {
  ActualUse._(this.periods, this.problems, this._endCounts, this.through);

  /// Use periods, ordered by pasture, kind and start date.
  final List<UsePeriod> periods;

  /// Removals of more animals than were present, and similar errors.
  final List<UseProblem> problems;

  /// The last day counted.
  final CalendarDate? through;

  final Map<(String, LivestockKind), int> _endCounts;

  /// Head in each pasture at the end of [through].
  Map<(String, LivestockKind), int> get headAtEnd =>
      UnmodifiableMapView(_endCounts);

  /// Head of [kind] (or all kinds) still on the allotment at the end of
  /// [through].
  int headOnAllotment({LivestockKind? kind}) {
    var total = 0;
    _endCounts.forEach((key, head) {
      if (kind == null || key.$2 == kind) total += head;
    });
    return total;
  }

  /// Head-days per pasture.
  Map<String, int> get headDaysByPasture {
    final result = <String, int>{};
    for (final period in periods) {
      result.update(
        period.pasture,
        (value) => value + period.headDays,
        ifAbsent: () => period.headDays,
      );
    }
    return result;
  }

  /// Whole AUMs per pasture: each period rounded, then summed, as on a bill.
  Map<String, int> get aumsByPasture {
    final result = <String, int>{};
    for (final period in periods) {
      result.update(
        period.pasture,
        (value) => value + period.aums,
        ifAbsent: () => period.aums,
      );
    }
    return result;
  }

  /// Whole AUMs for [kind] (or every kind), each period rounded then summed.
  int totalAums({LivestockKind? kind}) => periods
      .where((p) => kind == null || p.kind == kind)
      .fold(0, (sum, p) => sum + p.aums);

  /// Unrounded AUMs for [kind] (or every kind).
  double exactTotalAums({LivestockKind? kind}) => periods
      .where((p) => kind == null || p.kind == kind)
      .fold(0.0, (sum, p) => sum + p.exactAums);
}

/// Turns a log of turn-ins, moves, take-offs, losses and strays into use
/// periods and AUMs.
///
/// Day-counting rules (the same inclusive counting permits use, so a season
/// logged as "in 05/01, out 09/30" bills the 153 days the permit authorizes):
///
/// * the day animals are turned in counts for the pasture they go into;
/// * the day animals leave the allotment (taken out, lost, strayed off)
///   counts for the pasture they leave;
/// * the day animals move between pastures counts for the pasture they move
///   into, so no day is billed twice.
final class ActualUseCalculator {
  /// Creates a calculator that bills every period at [percentPublicLand].
  const ActualUseCalculator({this.percentPublicLand = 100});

  /// Percent public land applied to every period.
  final double percentPublicLand;

  /// Builds the actual use from [events].
  ///
  /// Animals still on the allotment after the last event are counted through
  /// [through] (for a season in progress, today). When [through] is null they
  /// are counted through the date of the last event.
  ActualUse compute(Iterable<UseEvent> events, {CalendarDate? through}) {
    final sorted = sortEvents(events);
    if (sorted.isEmpty) {
      return ActualUse._(const [], const [], const {}, through);
    }

    final first = sorted.first.date;
    var last = sorted.last.date;
    if (through != null && through > last) last = through;

    final counts = <(String, LivestockKind), int>{};
    final open = <(String, LivestockKind), _OpenPeriod>{};
    final periods = <UsePeriod>[];
    final problems = <UseProblem>[];

    var index = 0;
    for (var day = first; day <= last; day = day.addDays(1)) {
      final departed = <(String, LivestockKind), int>{};
      while (index < sorted.length && sorted[index].date == day) {
        _apply(sorted[index], counts, departed, problems);
        index++;
      }

      // Every pasture/kind seen so far, present today = still there at the
      // end of the day + left the allotment today.
      final keys = {...counts.keys, ...departed.keys, ...open.keys};
      for (final key in keys) {
        final present = (counts[key] ?? 0) + (departed[key] ?? 0);
        final current = open[key];
        if (current != null && current.head == present) {
          current.end = day;
          continue;
        }
        if (current != null) {
          periods.add(current.close(key, percentPublicLand));
          open.remove(key);
        }
        if (present > 0) open[key] = _OpenPeriod(present, day);
      }
    }

    for (final entry in open.entries) {
      periods.add(entry.value.close(entry.key, percentPublicLand));
    }

    periods.sort((a, b) {
      final byPasture = a.pasture.compareTo(b.pasture);
      if (byPasture != 0) return byPasture;
      final byKind = a.kind.index.compareTo(b.kind.index);
      if (byKind != 0) return byKind;
      return a.begin.compareTo(b.begin);
    });

    counts.removeWhere((_, head) => head == 0);
    return ActualUse._(
      List.unmodifiable(periods),
      List.unmodifiable(problems),
      counts,
      last,
    );
  }

  /// Head in each pasture at the end of [date] (events on [date] included).
  static Map<(String, LivestockKind), int> headcountsOn(
    Iterable<UseEvent> events,
    CalendarDate date,
  ) {
    final counts = <(String, LivestockKind), int>{};
    for (final event in sortEvents(events)) {
      if (event.date > date) break;
      _apply(event, counts, {}, []);
    }
    counts.removeWhere((_, head) => head == 0);
    return counts;
  }

  /// [events] in the order they are applied: by date, then sequence.
  static List<UseEvent> sortEvents(Iterable<UseEvent> events) {
    final list = events.toList();
    // Stable: keeps entry order for equal date and sequence.
    final indexed = [for (var i = 0; i < list.length; i++) (i, list[i])];
    indexed.sort((a, b) {
      final byDate = a.$2.date.compareTo(b.$2.date);
      if (byDate != 0) return byDate;
      final bySequence = a.$2.sequence.compareTo(b.$2.sequence);
      if (bySequence != 0) return bySequence;
      return a.$1.compareTo(b.$1);
    });
    return [for (final entry in indexed) entry.$2];
  }

  static void _apply(
    UseEvent event,
    Map<(String, LivestockKind), int> counts,
    Map<(String, LivestockKind), int> departed,
    List<UseProblem> problems,
  ) {
    final from = (event.pasture, event.kind);
    int take(int head) {
      final available = counts[from] ?? 0;
      if (head > available) {
        problems.add(
          UseProblem(
            event,
            '${event.type.label} $head ${event.kind.label.toLowerCase()} '
            'from ${event.pasture}, but only $available '
            '${available == 1 ? 'was' : 'were'} there',
          ),
        );
      }
      final taken = head > available ? available : head;
      counts[from] = available - taken;
      return taken;
    }

    switch (event.type) {
      case UseEventType.turnIn:
      case UseEventType.strayIn:
        counts[from] = (counts[from] ?? 0) + event.head;
      case UseEventType.move:
        final moved = take(event.head);
        final to = (event.toPasture!, event.kind);
        counts[to] = (counts[to] ?? 0) + moved;
      case UseEventType.takeOff:
      case UseEventType.loss:
      case UseEventType.strayOut:
        final removed = take(event.head);
        departed[from] = (departed[from] ?? 0) + removed;
    }
  }
}

class _OpenPeriod {
  _OpenPeriod(this.head, this.begin) : end = begin;

  final int head;
  final CalendarDate begin;
  CalendarDate end;

  UsePeriod close((String, LivestockKind) key, double percentPublicLand) =>
      UsePeriod(
        pasture: key.$1,
        kind: key.$2,
        head: head,
        begin: begin,
        end: end,
        percentPublicLand: percentPublicLand,
      );
}
