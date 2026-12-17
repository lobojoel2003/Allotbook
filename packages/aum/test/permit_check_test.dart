// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: Apache-2.0

import 'package:aum/aum.dart';
import 'package:test/test.dart';

CalendarDate d(int month, int day, [int year = 2026]) =>
    CalendarDate(year, month, day);

UseEvent event(
  UseEventType type,
  CalendarDate date,
  String pasture,
  int head, {
  String? to,
  LivestockKind kind = LivestockKind.cattle,
}) => UseEvent(
  date: date,
  type: type,
  pasture: pasture,
  toPasture: to,
  kind: kind,
  head: head,
);

void main() {
  const year = GrazingYear(2026);
  // 142 C 05/01-09/30 100% Active = 714 AUMs.
  final schedule = AllotmentSchedule([
    ScheduleLine(
      livestockNumber: 142,
      kind: LivestockKind.cattle,
      begin: MonthDay(5, 1),
      end: MonthDay(9, 30),
    ),
  ]);
  final checker = PermitChecker(schedule: schedule, year: year);
  final today = d(12, 1);

  List<FindingCode> codes(List<Finding> findings) =>
      findings.map((f) => f.code).toList();

  test('a turnout on the permit has no findings', () {
    final findings = checker.check(
      existing: const [],
      proposed: event(UseEventType.turnIn, d(5, 1), 'North Bench', 142),
      today: today,
    );
    expect(findings, isEmpty);
  });

  test('warns before cattle go on early', () {
    final findings = checker.check(
      existing: const [],
      proposed: event(UseEventType.turnIn, d(4, 25), 'North Bench', 142),
      today: today,
    );
    expect(codes(findings), contains(FindingCode.beforeSeason));
    expect(
      findings.first.message,
      'Season opens 05/01/2026. This is 6 days early.',
    );
    expect(findings.first.severity, Severity.warning);
  });

  test('warns when a move keeps cattle on after the season', () {
    final findings = checker.check(
      existing: [event(UseEventType.turnIn, d(5, 1), 'North Bench', 142)],
      proposed: event(
        UseEventType.move,
        d(10, 2),
        'North Bench',
        142,
        to: 'South Flat',
      ),
      today: today,
    );
    expect(codes(findings), contains(FindingCode.afterSeason));
    expect(
      findings.firstWhere((f) => f.code == FindingCode.afterSeason).message,
      'Season closed 09/30/2026. This is 2 days late.',
    );
  });

  test('taking cattle off late is not itself flagged as late', () {
    final findings = checker.check(
      existing: [event(UseEventType.turnIn, d(5, 1), 'North Bench', 100)],
      proposed: event(UseEventType.takeOff, d(10, 2), 'North Bench', 100),
      today: today,
    );
    expect(codes(findings), isNot(contains(FindingCode.afterSeason)));
  });

  test('warns when more head go on than the permit allows', () {
    final findings = checker.check(
      existing: [event(UseEventType.turnIn, d(5, 1), 'North Bench', 142)],
      proposed: event(UseEventType.turnIn, d(5, 3), 'South Flat', 10),
      today: today,
    );
    expect(codes(findings), contains(FindingCode.overPermittedNumber));
    expect(
      findings
          .firstWhere((f) => f.code == FindingCode.overPermittedNumber)
          .message,
      '152 cattle would be on the allotment; the permit allows 142 on '
      '05/03/2026.',
    );
  });

  test('blocks moving more head than are in the pasture', () {
    final findings = checker.check(
      existing: [event(UseEventType.turnIn, d(5, 1), 'North Bench', 120)],
      proposed: event(
        UseEventType.move,
        d(6, 1),
        'North Bench',
        142,
        to: 'South Flat',
      ),
      today: today,
    );
    final error = findings.firstWhere((f) => f.severity == Severity.error);
    expect(error.code, FindingCode.moreThanPresent);
    expect(error.message, 'Only 120 cattle are in North Bench on 06/01/2026.');

    final empty = checker.check(
      existing: const [],
      proposed: event(UseEventType.takeOff, d(6, 1), 'South Flat', 5),
      today: today,
    );
    expect(
      empty.firstWhere((f) => f.code == FindingCode.moreThanPresent).message,
      'No cattle are in South Flat on 06/01/2026.',
    );
  });

  test('warns that permitted AUMs will run out before the season ends', () {
    // 160 head from 05/01 would use 805 AUMs by 09/30; the permit allows 714.
    final findings = checker.check(
      existing: const [],
      proposed: event(UseEventType.turnIn, d(5, 1), 'North Bench', 160),
      today: d(5, 1),
    );
    final projected = findings.firstWhere(
      (f) => f.code == FindingCode.projectedOverAums,
    );
    expect(
      projected.message,
      'At 160 head through 09/30/2026 this uses 805 AUMs; the permit allows '
      '714. Permitted AUMs run out 09/12/2026.',
    );
  });

  test('warns when the record already uses more than the permit', () {
    final findings = checker.check(
      existing: [event(UseEventType.turnIn, d(5, 1), 'North Bench', 200)],
      proposed: event(UseEventType.takeOff, d(9, 30), 'North Bench', 200),
      today: today,
    );
    expect(codes(findings), contains(FindingCode.overPermittedAums));
    expect(
      findings
          .firstWhere((f) => f.code == FindingCode.overPermittedAums)
          .message,
      'This record uses 1006 AUMs; the permit allows 714.',
    );
  });

  test('flags kinds the permit does not cover', () {
    final findings = checker.check(
      existing: const [],
      proposed: event(
        UseEventType.turnIn,
        d(5, 1),
        'North Bench',
        6,
        kind: LivestockKind.horse,
      ),
      today: today,
    );
    expect(codes(findings), [FindingCode.kindNotPermitted]);
    expect(
      findings.single.message,
      'The permit has no horses on this allotment.',
    );
  });

  test('notes future dates and dates outside the grazing year', () {
    final findings = checker.check(
      existing: const [],
      proposed: event(UseEventType.turnIn, d(5, 1, 2027), 'North Bench', 10),
      today: d(6, 1),
    );
    expect(
      codes(findings),
      containsAll([FindingCode.outsideGrazingYear, FindingCode.futureDate]),
    );
  });

  test('warns about gaps between schedule lines', () {
    final split = PermitChecker(
      schedule: AllotmentSchedule([
        ScheduleLine(
          livestockNumber: 100,
          kind: LivestockKind.cattle,
          begin: MonthDay(4, 15),
          end: MonthDay(6, 15),
        ),
        ScheduleLine(
          livestockNumber: 100,
          kind: LivestockKind.cattle,
          begin: MonthDay(10, 1),
          end: MonthDay(11, 30),
        ),
      ]),
      year: year,
    );
    final findings = split.check(
      existing: const [],
      proposed: event(UseEventType.turnIn, d(7, 4), 'North Bench', 100),
      today: today,
    );
    expect(codes(findings), contains(FindingCode.outsideSchedule));
  });

  group('status', () {
    final events = [
      event(UseEventType.turnIn, d(5, 1), 'North Bench', 142),
      event(UseEventType.move, d(6, 15), 'North Bench', 142, to: 'South Flat'),
    ];

    test('tracks used, projected and permitted AUMs', () {
      final status = checker.statusFor(events, LivestockKind.cattle, d(7, 31));
      expect(status.headOn, 142);
      expect(status.permittedAums, 714);
      // 05/01-06/14 = 45 days (210 AUMs) + 06/15-07/31 = 47 days (219).
      expect(status.usedAums, 429);
      expect(status.projectedAums, 714);
      expect(status.runOutDate, isNull);
      expect(status.fractionUsed, closeTo(0.6, 0.01));
      expect(status.seasonStart, d(5, 1));
      expect(status.seasonEnd, d(9, 30));
    });

    test('review flags cattle still on after the season', () {
      final findings = checker.review(events, d(10, 5));
      expect(codes(findings), contains(FindingCode.stillOnAfterSeason));
      expect(
        findings.first.message,
        '142 cattle still on; season closed 09/30/2026.',
      );
    });

    test('review gives the report deadline once everything is off', () {
      final done = [
        ...events,
        event(UseEventType.takeOff, d(9, 28), 'South Flat', 142),
      ];
      expect(PermitChecker.reportDueDate(events), isNull);
      expect(PermitChecker.reportDueDate(done), d(10, 13));
      final findings = checker.review(done, d(10, 1));
      expect(
        findings.single.message,
        'Actual use report due 10/13/2026 (12 days left).',
      );
      expect(findings.single.severity, Severity.info);
      final late = checker.review(done, d(10, 20));
      expect(late.single.message, 'Actual use report was due 10/13/2026.');
      expect(late.single.severity, Severity.warning);
    });
  });
}
