// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:aum/aum.dart';

import 'models.dart';
import 'repository.dart';

/// A made-up permit and season for trying the app. Names and numbers are
/// fictional.
class DemoData {
  DemoData._();

  static const operatorName = 'Sage Flat Ranch (sample)';

  /// Writes the sample permit, and the season entries dated up to [today].
  ///
  /// The season is the current grazing year once turnout (May 1) has passed,
  /// otherwise last year's, so the sample always has a season to show.
  static Future<void> write(
    Repository repository, {
    required CalendarDate today,
  }) async {
    final current = GrazingYear.containing(today);
    final year = today >= CalendarDate(current.year, 5, 1)
        ? current
        : GrazingYear(current.year - 1);

    final permit = await repository.savePermit(
      const Permit(
        operatorName: operatorName,
        authorizationNumber: '1234567',
        fieldOffice: 'Sample Field Office',
        address: 'PO Box 100, Sample, ID 83000',
      ),
    );
    await repository.saveAllotments(permit.id!, [
      Allotment(
        name: 'Bench',
        number: '00101',
        pastures: const [
          Pasture(name: 'North Bench'),
          Pasture(name: 'South Flat'),
          Pasture(name: 'Cottonwood'),
        ],
        lines: [
          PermitLine(
            livestockNumber: 142,
            livestockClass: LivestockClass.pairs,
            begin: MonthDay(5, 1),
            end: MonthDay(9, 30),
          ),
          PermitLine(
            livestockNumber: 6,
            livestockClass: LivestockClass.bulls,
            begin: MonthDay(6, 15),
            end: MonthDay(9, 15),
          ),
        ],
      ),
      Allotment(
        name: 'Dry Creek',
        number: '00102',
        percentPublicLand: 82,
        pastures: const [
          Pasture(name: 'Lower Dry Creek'),
          Pasture(name: 'Upper Dry Creek'),
        ],
        lines: [
          PermitLine(
            livestockNumber: 85,
            livestockClass: LivestockClass.yearlings,
            begin: MonthDay(5, 15),
            end: MonthDay(8, 31),
            percentPublicLand: 82,
          ),
        ],
      ),
    ]);

    final allotments = await repository.loadAllotments(permit.id!);
    final season = await repository.seasonFor(permit.id!, year.year);
    final bench = allotments[0];
    final dry = allotments[1];
    int pasture(Allotment a, String name) =>
        a.pastures.firstWhere((p) => p.name == name).id!;

    CalendarDate d(int month, int day) => year.dateOf(MonthDay(month, day));

    Move entry(
      Allotment allotment,
      CalendarDate date,
      UseEventType type,
      String from,
      LivestockClass livestockClass,
      int head, {
      String? to,
      String note = '',
    }) => Move(
      seasonId: season.id!,
      allotmentId: allotment.id!,
      date: date,
      type: type,
      pastureId: pasture(allotment, from),
      toPastureId: to == null ? null : pasture(allotment, to),
      livestockClass: livestockClass,
      head: head,
      note: note,
      createdAt: date.toDateTime(),
    );

    const pairs = LivestockClass.pairs;
    const bulls = LivestockClass.bulls;
    const yearlings = LivestockClass.yearlings;
    final entries = [
      entry(bench, d(5, 1), UseEventType.turnIn, 'North Bench', pairs, 142),
      entry(
        dry,
        d(5, 15),
        UseEventType.turnIn,
        'Lower Dry Creek',
        yearlings,
        85,
      ),
      entry(
        bench,
        d(5, 20),
        UseEventType.loss,
        'North Bench',
        pairs,
        2,
        note: 'Larkspur',
      ),
      entry(bench, d(6, 15), UseEventType.turnIn, 'North Bench', bulls, 6),
      entry(
        bench,
        d(6, 16),
        UseEventType.move,
        'North Bench',
        pairs,
        140,
        to: 'South Flat',
      ),
      entry(
        bench,
        d(6, 16),
        UseEventType.move,
        'North Bench',
        bulls,
        6,
        to: 'South Flat',
      ),
      entry(
        dry,
        d(6, 25),
        UseEventType.move,
        'Lower Dry Creek',
        yearlings,
        85,
        to: 'Upper Dry Creek',
      ),
      entry(
        dry,
        d(7, 10),
        UseEventType.loss,
        'Upper Dry Creek',
        yearlings,
        1,
        note: 'Lightning',
      ),
      entry(
        bench,
        d(7, 20),
        UseEventType.strayOut,
        'South Flat',
        pairs,
        1,
        note: 'Not found at count',
      ),
      entry(
        bench,
        d(8, 2),
        UseEventType.strayIn,
        'South Flat',
        pairs,
        1,
        note: 'Found at Coyote Spring',
      ),
      entry(
        bench,
        d(8, 5),
        UseEventType.move,
        'South Flat',
        pairs,
        140,
        to: 'Cottonwood',
      ),
      entry(
        dry,
        d(8, 14),
        UseEventType.takeOff,
        'Upper Dry Creek',
        yearlings,
        84,
      ),
      entry(bench, d(9, 15), UseEventType.takeOff, 'South Flat', bulls, 6),
      entry(bench, d(9, 28), UseEventType.takeOff, 'Cottonwood', pairs, 140),
    ];
    for (final move in entries) {
      if (move.date <= today) await repository.saveMove(move);
    }
    await repository.saveRemarks(
      season.id!,
      dry.id!,
      'Gathered 17 days early to rest Upper Dry Creek after a dry July.',
    );
  }
}
