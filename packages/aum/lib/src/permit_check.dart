// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: Apache-2.0

import 'actual_use.dart';
import 'aum_math.dart' as math;
import 'calendar_date.dart';
import 'grazing_year.dart';
import 'livestock.dart';
import 'schedule.dart';

/// How serious a finding is.
enum Severity {
  /// Worth knowing; nothing is wrong.
  info,

  /// Allowed, but outside the permit. The rancher should confirm.
  warning,

  /// The entry cannot be right (moves more head than are in a pasture).
  error,
}

/// What a finding is about.
enum FindingCode {
  /// The permit has no line for this kind on the allotment.
  kindNotPermitted,

  /// Livestock go on before the season opens.
  beforeSeason,

  /// Livestock stay on after the season closes.
  afterSeason,

  /// No schedule line covers the date, though the season has started.
  outsideSchedule,

  /// More head on the allotment than the permit allows on that date.
  overPermittedNumber,

  /// The record already uses more AUMs than the permit allows.
  overPermittedAums,

  /// At the current head the season would use more AUMs than permitted.
  projectedOverAums,

  /// More head moved or taken out than are in the pasture.
  moreThanPresent,

  /// The entry is dated after today.
  futureDate,

  /// The entry falls outside the grazing year being kept.
  outsideGrazingYear,

  /// Livestock are still on after the season closed.
  stillOnAfterSeason,

  /// The actual use report deadline.
  reportDue,
}

/// One result of checking a record against the permit.
final class Finding {
  /// Creates a finding.
  const Finding(this.code, this.severity, this.message);

  /// What the finding is about.
  final FindingCode code;

  /// How serious it is.
  final Severity severity;

  /// The finding in plain English, ready to show to a rancher.
  final String message;

  @override
  String toString() => '${severity.name}: $message';
}

/// Where the season stands for one kind of livestock.
final class KindStatus {
  /// Creates a status; see [PermitChecker.statusFor].
  const KindStatus({
    required this.kind,
    required this.headOn,
    required this.permittedAums,
    required this.usedAums,
    required this.exactUsedAums,
    required this.projectedAums,
    required this.seasonStart,
    required this.seasonEnd,
    required this.runOutDate,
  });

  /// The kind of livestock this status covers.
  final LivestockKind kind;

  /// Head on the allotment at the end of the status date.
  final int headOn;

  /// Whole AUMs the permit allows for this kind.
  final int permittedAums;

  /// AUMs used through the status date (periods rounded, then summed).
  final int usedAums;

  /// Unrounded AUMs used through the status date.
  final double exactUsedAums;

  /// AUMs used if today's head stay on through [seasonEnd].
  final int projectedAums;

  /// First permitted day for this kind, or null if none.
  final CalendarDate? seasonStart;

  /// Last permitted day for this kind, or null if none.
  final CalendarDate? seasonEnd;

  /// The day the permitted AUMs run out at the current head, if that comes
  /// before the season ends.
  final CalendarDate? runOutDate;

  /// Share of permitted AUMs used, 0-1 (can exceed 1).
  double get fractionUsed =>
      permittedAums == 0 ? 0 : exactUsedAums / permittedAums;
}

/// Checks a season's record against an allotment's schedule.
final class PermitChecker {
  /// Creates a checker for [schedule] in grazing [year].
  PermitChecker({
    required this.schedule,
    required this.year,
    this.percentPublicLand = 100,
  });

  /// What the permit allows on the allotment.
  final AllotmentSchedule schedule;

  /// The grazing year being kept.
  final GrazingYear year;

  /// Percent public land used for actual-use AUMs.
  final double percentPublicLand;

  ActualUseCalculator get _calculator =>
      ActualUseCalculator(percentPublicLand: percentPublicLand);

  /// Checks [proposed] before it is added to [existing].
  ///
  /// [today] is used to flag entries dated in the future.
  List<Finding> check({
    required Iterable<UseEvent> existing,
    required UseEvent proposed,
    required CalendarDate today,
  }) {
    final findings = <Finding>[];
    final kind = proposed.kind;
    final date = proposed.date;
    final kindName = _plural(kind);

    if (!year.contains(date)) {
      findings.add(
        Finding(
          FindingCode.outsideGrazingYear,
          Severity.warning,
          '${date.toUs()} is outside grazing year ${year.year} '
          '(${year.start.toUs()}-${year.end.toUs()}).',
        ),
      );
    }
    if (date > today) {
      findings.add(
        Finding(
          FindingCode.futureDate,
          Severity.info,
          '${date.toUs()} is in the future.',
        ),
      );
    }

    // Removing more than are there is never right.
    if (proposed.type != UseEventType.turnIn &&
        proposed.type != UseEventType.strayIn) {
      final before = ActualUseCalculator.headcountsOn([
        ...existing,
      ], date)[(proposed.pasture, kind)];
      final available = before ?? 0;
      if (proposed.head > available) {
        findings.add(
          Finding(
            FindingCode.moreThanPresent,
            Severity.error,
            available == 0
                ? 'No $kindName are in ${proposed.pasture} on ${date.toUs()}.'
                : 'Only $available $kindName ${available == 1 ? 'is' : 'are'} '
                      'in ${proposed.pasture} on ${date.toUs()}.',
          ),
        );
      }
    }

    if (!schedule.kinds.contains(kind)) {
      findings.add(
        Finding(
          FindingCode.kindNotPermitted,
          Severity.warning,
          'The permit has no $kindName on this allotment.',
        ),
      );
      return findings;
    }

    final start = schedule.seasonStart(kind, year)!;
    final end = schedule.seasonEnd(kind, year)!;
    final addsHead = proposed.type.addsToAllotment;
    final keepsHeadOn = proposed.type == UseEventType.move || addsHead;

    if (keepsHeadOn && date < start) {
      final early = date.daysUntil(start);
      findings.add(
        Finding(
          FindingCode.beforeSeason,
          Severity.warning,
          'Season opens ${start.toUs()}. This is $early '
          '${early == 1 ? 'day' : 'days'} early.',
        ),
      );
    } else if (keepsHeadOn && date > end) {
      final late = end.daysUntil(date);
      findings.add(
        Finding(
          FindingCode.afterSeason,
          Severity.warning,
          'Season closed ${end.toUs()}. This is $late '
          '${late == 1 ? 'day' : 'days'} late.',
        ),
      );
    } else if (keepsHeadOn && schedule.permittedHeadOn(date, kind, year) == 0) {
      findings.add(
        Finding(
          FindingCode.outsideSchedule,
          Severity.warning,
          'No $kindName are permitted on ${date.toUs()}.',
        ),
      );
    }

    final all = [...existing, proposed];
    if (addsHead) {
      final onAllotment = _headOnAllotment(all, date, kind);
      final permitted = schedule.permittedHeadOn(date, kind, year);
      if (permitted > 0 && onAllotment > permitted) {
        findings.add(
          Finding(
            FindingCode.overPermittedNumber,
            Severity.warning,
            '$onAllotment $kindName would be on the allotment; the permit '
            'allows $permitted on ${date.toUs()}.',
          ),
        );
      }
    }

    // Judge the whole known record, projected from its last entry to the end
    // of the season.
    final lastDate = ActualUseCalculator.sortEvents(all).last.date;
    final status = statusFor(all, kind, CalendarDate.max(date, lastDate));
    if (status.usedAums > status.permittedAums) {
      findings.add(
        Finding(
          FindingCode.overPermittedAums,
          Severity.warning,
          'This record uses ${status.usedAums} AUMs; the permit allows '
          '${status.permittedAums}.',
        ),
      );
    } else if (keepsHeadOn && status.projectedAums > status.permittedAums) {
      final runOut = status.runOutDate;
      findings.add(
        Finding(
          FindingCode.projectedOverAums,
          Severity.warning,
          'At ${status.headOn} head through ${end.toUs()} this uses '
          '${status.projectedAums} AUMs; the permit allows '
          '${status.permittedAums}.'
          '${runOut == null ? '' : ' Permitted AUMs run out ${runOut.toUs()}.'}',
        ),
      );
    }
    return findings;
  }

  /// Where the season stands for [kind] at the end of [asOf].
  KindStatus statusFor(
    Iterable<UseEvent> events,
    LivestockKind kind,
    CalendarDate asOf,
  ) {
    final ofKind = events.where((e) => e.kind == kind).toList();
    final use = _calculator.compute(
      ofKind.where((e) => e.date <= asOf),
      through: asOf,
    );
    final headOn = use.headOnAllotment(kind: kind);
    final permitted = schedule.permittedAums(year, kind: kind);
    final start = schedule.seasonStart(kind, year);
    final end = schedule.seasonEnd(kind, year);

    final exactUsed = use.exactTotalAums(kind: kind);
    var exactProjected = exactUsed;
    CalendarDate? runOut;
    if (headOn > 0 && end != null && asOf < end) {
      final remainingDays = asOf.daysUntil(end);
      exactProjected += math.exactAums(
        head: headOn,
        kind: kind,
        days: remainingDays,
        percentPublicLand: percentPublicLand,
      );
    }
    if (headOn > 0 && permitted > 0) {
      // The last day the permit still covers after rounding: whole AUMs stay
      // at or under the permit while the exact figure is below permit + 0.5.
      final perDay =
          headOn * kind.animalUnits * percentPublicLand / 100 / math.daysPerAum;
      if (perDay > 0) {
        final room = permitted + 0.5 - exactUsed;
        final days = room <= 0 ? 0 : ((room / perDay) - 1e-9).floor();
        final date = asOf.addDays(days);
        if (end == null || date < end) runOut = date;
      }
    }

    return KindStatus(
      kind: kind,
      headOn: headOn,
      permittedAums: permitted,
      usedAums: use.totalAums(kind: kind),
      exactUsedAums: exactUsed,
      projectedAums: math.roundAums(exactProjected),
      seasonStart: start,
      seasonEnd: end,
      runOutDate: runOut,
    );
  }

  /// Findings about the season as a whole on [today]: livestock still on
  /// after the season closed, AUMs over the permit, and the actual use report
  /// deadline.
  List<Finding> review(Iterable<UseEvent> events, CalendarDate today) {
    final findings = <Finding>[];
    final list = events.toList();
    final kinds = {...schedule.kinds, ...list.map((e) => e.kind)};
    for (final kind in kinds) {
      final status = statusFor(list, kind, today);
      final end = status.seasonEnd;
      if (status.headOn > 0 && end != null && today > end) {
        findings.add(
          Finding(
            FindingCode.stillOnAfterSeason,
            Severity.warning,
            '${status.headOn} ${_plural(kind)} still on; season closed '
            '${end.toUs()}.',
          ),
        );
      }
      if (status.usedAums > status.permittedAums && status.permittedAums > 0) {
        findings.add(
          Finding(
            FindingCode.overPermittedAums,
            Severity.warning,
            '${status.usedAums} ${kind.label.toLowerCase()} AUMs used; the '
            'permit allows ${status.permittedAums}.',
          ),
        );
      }
    }
    final due = reportDueDate(list);
    if (due != null) {
      final left = today.daysUntil(due);
      findings.add(
        Finding(
          FindingCode.reportDue,
          left < 0 ? Severity.warning : Severity.info,
          left < 0
              ? 'Actual use report was due ${due.toUs()}.'
              : 'Actual use report due ${due.toUs()} '
                    '($left ${left == 1 ? 'day' : 'days'} left).',
        ),
      );
    }
    return findings;
  }

  /// The date the actual use report is due: 15 days after the last livestock
  /// come off (43 CFR 4130.3-2(d)), or null while any are still on.
  static CalendarDate? reportDueDate(Iterable<UseEvent> events) {
    final sorted = ActualUseCalculator.sortEvents(events);
    if (sorted.isEmpty) return null;
    final last = sorted.last.date;
    final counts = ActualUseCalculator.headcountsOn(sorted, last);
    if (counts.values.any((head) => head > 0)) return null;
    return last.addDays(15);
  }

  int _headOnAllotment(
    Iterable<UseEvent> events,
    CalendarDate date,
    LivestockKind kind,
  ) {
    var total = 0;
    ActualUseCalculator.headcountsOn(events, date).forEach((key, head) {
      if (key.$2 == kind) total += head;
    });
    return total;
  }

  static String _plural(LivestockKind kind) => switch (kind) {
    LivestockKind.cattle => 'cattle',
    LivestockKind.sheep => 'sheep',
    LivestockKind.bison => 'bison',
    _ => '${kind.label.toLowerCase()}s',
  };
}
