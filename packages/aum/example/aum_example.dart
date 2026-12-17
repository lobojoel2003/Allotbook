// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: Apache-2.0

import 'package:aum/aum.dart';

void main() {
  const year = GrazingYear(2026);

  // What the permit allows: 142 C 05/01 09/30 100% Active.
  final schedule = AllotmentSchedule([
    ScheduleLine(
      livestockNumber: 142,
      kind: LivestockKind.cattle,
      begin: MonthDay(5, 1),
      end: MonthDay(9, 30),
    ),
  ]);
  print('Permitted: ${schedule.permittedAums(year)} AUMs');

  // What happened.
  final events = [
    UseEvent(
      date: CalendarDate(2026, 5, 1),
      type: UseEventType.turnIn,
      pasture: 'North Bench',
      kind: LivestockKind.cattle,
      head: 142,
    ),
    UseEvent(
      date: CalendarDate(2026, 5, 20),
      type: UseEventType.loss,
      pasture: 'North Bench',
      kind: LivestockKind.cattle,
      head: 3,
      note: 'larkspur',
    ),
    UseEvent(
      date: CalendarDate(2026, 6, 15),
      type: UseEventType.move,
      pasture: 'North Bench',
      toPasture: 'South Flat',
      kind: LivestockKind.cattle,
      head: 139,
    ),
    UseEvent(
      date: CalendarDate(2026, 9, 28),
      type: UseEventType.takeOff,
      pasture: 'South Flat',
      kind: LivestockKind.cattle,
      head: 139,
    ),
  ];

  final use = const ActualUseCalculator().compute(events);
  for (final period in use.periods) {
    print(period);
  }
  print('Actual use: ${use.totalAums()} AUMs');
  print('Report due: ${PermitChecker.reportDueDate(events)?.toUs()}');

  // Checking an entry before it is saved.
  final checker = PermitChecker(schedule: schedule, year: year);
  final early = UseEvent(
    date: CalendarDate(2026, 4, 25),
    type: UseEventType.turnIn,
    pasture: 'North Bench',
    kind: LivestockKind.cattle,
    head: 142,
  );
  for (final finding in checker.check(
    existing: const [],
    proposed: early,
    today: CalendarDate(2026, 4, 25),
  )) {
    print(finding);
  }
}
