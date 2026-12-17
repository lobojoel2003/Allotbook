// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:aum/aum.dart';

import '../data/models.dart';

/// Head of one class in one pasture.
typedef ClassCount = ({LivestockClass livestockClass, int head});

/// One allotment's season, worked out from the log.
class AllotmentView {
  AllotmentView({
    required this.allotment,
    required this.season,
    required List<Move> moves,
    required this.today,
  }) : moves = List.unmodifiable(
         <Move>[...moves]..sort((a, b) {
           final byDate = a.date.compareTo(b.date);
           return byDate != 0 ? byDate : (a.id ?? 0).compareTo(b.id ?? 0);
         }),
       ) {
    events = [for (final move in this.moves) move.toEvent()];
    schedule = allotment.schedule;
    checker = PermitChecker(
      schedule: schedule,
      year: season.grazingYear,
      percentPublicLand: allotment.percentPublicLand,
    );
    asOf = _clamp(today);
    final calculator = ActualUseCalculator(
      percentPublicLand: allotment.percentPublicLand,
    );
    use = calculator.compute(
      events.where((e) => e.date <= asOf),
      through: asOf,
    );
    _classCounts = _countByClass(this.moves, asOf);
  }

  final Allotment allotment;
  final Season season;
  final List<Move> moves;
  final CalendarDate today;

  late final List<UseEvent> events;
  late final AllotmentSchedule schedule;
  late final PermitChecker checker;

  /// The day the figures are worked out to: today, kept inside the season.
  late final CalendarDate asOf;

  /// Actual use through [asOf].
  late final ActualUse use;

  late final Map<int, List<ClassCount>> _classCounts;

  GrazingYear get year => season.grazingYear;

  CalendarDate _clamp(CalendarDate date) {
    if (date > year.end) return year.end;
    if (date < year.start) return year.start;
    return date;
  }

  /// Kinds that appear in the permit or the log.
  List<LivestockKind> get kinds {
    final set = {...schedule.kinds, ...moves.map((m) => m.kind)};
    return LivestockKind.values.where(set.contains).toList();
  }

  /// Season status for each kind.
  Map<LivestockKind, KindStatus> get statuses => {
    for (final kind in kinds) kind: checker.statusFor(events, kind, asOf),
  };

  /// Whole AUMs permitted for the season.
  int get permittedAums => schedule.permittedAums(year);

  /// Whole AUMs used through [asOf].
  int get usedAums => use.totalAums();

  /// Head on the allotment now, by class, most first.
  List<ClassCount> get headOn {
    final totals = <LivestockClass, int>{};
    for (final counts in _classCounts.values) {
      for (final c in counts) {
        totals.update(
          c.livestockClass,
          (v) => v + c.head,
          ifAbsent: () => c.head,
        );
      }
    }
    final list = [
      for (final e in totals.entries) (livestockClass: e.key, head: e.value),
    ]..sort((a, b) => b.head.compareTo(a.head));
    return list;
  }

  int get totalHeadOn => headOn.fold(0, (sum, c) => sum + c.head);

  /// Head in [pasture] now, by class.
  List<ClassCount> headIn(Pasture pasture) => _classCounts[pasture.id] ?? [];

  /// Head of [livestockClass] in the pasture with [pastureId] at the end of
  /// [date], from the log (optionally leaving out the entry [excludingId]).
  int headOf(
    int pastureId,
    LivestockClass livestockClass,
    CalendarDate date, {
    int? excludingId,
  }) {
    final counts = _countByClass(
      moves.where((m) => m.id == null || m.id != excludingId),
      date,
    );
    for (final c in counts[pastureId] ?? const <ClassCount>[]) {
      if (c.livestockClass == livestockClass) return c.head;
    }
    return 0;
  }

  /// Findings for the season as a whole.
  List<Finding> get findings => checker.review(events, today);

  /// Checks [draft] against the permit and the rest of the log.
  List<Finding> check(Move draft) {
    final others = [
      for (final move in moves)
        if (draft.id == null || move.id != draft.id) move.toEvent(),
    ];
    // The library counts by kind and pasture key; count by class here so the
    // message names the pasture and says "pairs", not "cattle".
    final findings = checker
        .check(existing: others, proposed: draft.toEvent(), today: today)
        .where((f) => f.code != FindingCode.moreThanPresent)
        .toList();
    if (draft.type != UseEventType.turnIn &&
        draft.type != UseEventType.strayIn) {
      final available = headOf(
        draft.pastureId,
        draft.livestockClass,
        draft.date,
        excludingId: draft.id,
      );
      if (draft.head > available) {
        final name = allotment.pastureById(draft.pastureId)?.name ?? '';
        findings.insert(
          0,
          Finding(
            FindingCode.moreThanPresent,
            Severity.error,
            available == 0
                ? 'No ${draft.livestockClass.plural} are in $name on '
                      '${draft.date.toUs()}.'
                : 'Only ${draft.livestockClass.count(available)} '
                      '${available == 1 ? 'is' : 'are'} in $name on '
                      '${draft.date.toUs()}.',
          ),
        );
      }
    }
    return findings;
  }

  /// Report deadline, once everything is off.
  CalendarDate? get reportDue => PermitChecker.reportDueDate(events);

  /// Whether every animal is off the allotment and the log is not empty.
  bool get isGathered => moves.isNotEmpty && reportDue != null;

  /// Name of the pasture behind a library key.
  String pastureName(String key) => allotment.pastureByKey(key)?.name ?? key;

  static Map<int, List<ClassCount>> _countByClass(
    Iterable<Move> moves,
    CalendarDate through,
  ) {
    final counts = <(int, LivestockClass), int>{};
    final sorted = [...moves]
      ..sort((a, b) {
        final byDate = a.date.compareTo(b.date);
        return byDate != 0
            ? byDate
            : (a.id ?? 1 << 40).compareTo(b.id ?? 1 << 40);
      });
    for (final move in sorted) {
      if (move.date > through) break;
      final from = (move.pastureId, move.livestockClass);
      switch (move.type) {
        case UseEventType.turnIn:
        case UseEventType.strayIn:
          counts[from] = (counts[from] ?? 0) + move.head;
        case UseEventType.move:
          final available = counts[from] ?? 0;
          final moved = move.head > available ? available : move.head;
          counts[from] = available - moved;
          final to = (move.toPastureId!, move.livestockClass);
          counts[to] = (counts[to] ?? 0) + moved;
        case UseEventType.takeOff:
        case UseEventType.loss:
        case UseEventType.strayOut:
          final available = counts[from] ?? 0;
          counts[from] = move.head > available ? 0 : available - move.head;
      }
    }
    final result = <int, List<ClassCount>>{};
    counts.forEach((key, head) {
      if (head <= 0) return;
      (result[key.$1] ??= []).add((livestockClass: key.$2, head: head));
    });
    for (final list in result.values) {
      list.sort((a, b) => b.head.compareTo(a.head));
    }
    return result;
  }
}
