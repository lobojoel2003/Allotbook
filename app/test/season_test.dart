// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:allotbook/src/data/demo_data.dart';
import 'package:allotbook/src/data/models.dart';
import 'package:allotbook/src/domain/phrases.dart';
import 'package:allotbook/src/report/actual_use_report.dart';
import 'package:allotbook/src/state/app_state.dart';
import 'package:aum/aum.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  late AppState state;

  setUp(() async {
    final repo = await memoryRepository();
    await DemoData.write(repo, today: sampleToday);
    state = AppState(repo, clock: () => sampleToday);
    await state.load();
  });

  tearDown(() => state.repository.db.close());

  test('loads the sample season', () {
    expect(state.permit!.operatorName, DemoData.operatorName);
    expect(state.season!.year, 2026);
    expect(state.allotments.map((a) => a.name), ['Bench', 'Dry Creek']);
    expect(state.years, [2026]);
  });

  group('Bench, mid-season', () {
    late final bench = state.viewFor(state.allotments[0]);

    test('knows what is where', () {
      String where(String name) => bench
          .headIn(bench.allotment.pastures.firstWhere((p) => p.name == name))
          .map((c) => c.livestockClass.count(c.head))
          .join(', ');
      expect(where('North Bench'), '');
      expect(where('South Flat'), '6 bulls');
      expect(where('Cottonwood'), '140 pairs');
      expect(bench.totalHeadOn, 146);
    });

    test('works out AUMs per pasture through today', () {
      final names = {for (final p in bench.allotment.pastures) p.key: p.name};
      final byName = {
        for (final e in bench.use.aumsByPasture.entries) names[e.key]: e.value,
      };
      // North Bench 93 + 115 + 5; South Flat 168 + 57 + 14 + 3; Cottonwood 74.
      expect(byName, {'North Bench': 213, 'South Flat': 242, 'Cottonwood': 74});
      expect(bench.usedAums, 529);
      expect(bench.permittedAums, 732); // 714 pairs + 18 bulls
      expect(bench.reportDue, isNull);
      expect(bench.isGathered, isFalse);
    });

    test('checks a proposed move against the permit', () {
      final cottonwood = bench.allotment.pastures.firstWhere(
        (p) => p.name == 'Cottonwood',
      );
      final north = bench.allotment.pastures.firstWhere(
        (p) => p.name == 'North Bench',
      );
      Move move(int head, {UseEventType type = UseEventType.move}) => Move(
        seasonId: state.season!.id!,
        allotmentId: bench.allotment.id!,
        date: sampleToday,
        type: type,
        pastureId: type == UseEventType.turnIn ? north.id! : cottonwood.id!,
        toPastureId: type == UseEventType.move ? north.id : null,
        livestockClass: LivestockClass.pairs,
        head: head,
      );

      expect(bench.check(move(140)), isEmpty);

      final tooMany = bench.check(move(141));
      expect(tooMany.first.severity, Severity.error);
      expect(
        tooMany.first.message,
        'Only 140 pairs are in Cottonwood on 08/20/2026.',
      );

      final over = bench.check(move(10, type: UseEventType.turnIn));
      expect(
        over.map((f) => f.code),
        contains(FindingCode.overPermittedNumber),
      );
    });
  });

  group('Dry Creek, gathered', () {
    late final dry = state.viewFor(state.allotments[1]);

    test('totals at 82% public land and sets the deadline', () {
      expect(dry.usedAums, 94 + 37 + 79);
      expect(dry.permittedAums, 250);
      expect(dry.totalHeadOn, 0);
      expect(dry.reportDue, CalendarDate(2026, 8, 29));
      expect(dry.isGathered, isTrue);
      expect(
        dry.findings.single.message,
        'Actual use report due 08/29/2026 (9 days left).',
      );
    });

    test('builds the report', () async {
      final remarks = await state.remarksFor(dry.allotment);
      final report = ActualUseReport.fromView(
        dry,
        permit: state.permit!,
        remarks: remarks,
        appVersion: '1.0.0',
      );
      expect(
        report.lines.map(
          (l) =>
              '${l.date.toUs()} ${l.pasture} '
              '${l.turnedIn.isEmpty ? 'out ${l.takenOut}' : 'in ${l.turnedIn}'}',
        ),
        [
          '05/15/2026 Lower Dry Creek in 85 yearlings',
          '06/25/2026 Lower Dry Creek out 85 yearlings',
          '06/25/2026 Upper Dry Creek in 85 yearlings',
          '07/10/2026 Upper Dry Creek out 1 yearling',
          '08/14/2026 Upper Dry Creek out 84 yearlings',
        ],
      );
      expect(
        report.lossesAndStrays.single.toString(),
        '07/10/2026 Upper Dry Creek: 1 yearling lost (Lightning)',
      );
      expect(report.totalAums, 210);
      expect(report.feePerAum, 1.69);
      expect(report.estimatedFee, closeTo(354.90, 0.001));
      expect(report.fileName, '4130-5_2026_Dry-Creek-00102.pdf');
      expect(report.remarks, startsWith('Gathered 17 days early'));
    });
  });

  test('the PDF builds, with continuation sheets when needed', () async {
    final bench = state.viewFor(state.allotments[0]);
    final report = ActualUseReport.fromView(
      bench,
      permit: state.permit!,
      remarks: '',
      appVersion: '1.0.0',
    );
    final bytes = await formBuilder().build(report);
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    final text = String.fromCharCodes(bytes);
    expect(RegExp(r'/Type\s*/Page\b').allMatches(text).length, 2);

    // 40 lines: 15 on the form, 25 on one continuation sheet.
    final long = ActualUseReport(
      permit: report.permit,
      allotment: report.allotment,
      grazingYear: 2026,
      lines: List.filled(40, report.lines.first),
      lossesAndStrays: const [],
      periods: report.periods,
      aumsByPasture: report.aumsByPasture,
      headDaysByPasture: report.headDaysByPasture,
      totalAums: report.totalAums,
      permittedAums: report.permittedAums,
      feePerAum: 1.69,
      remarks: '',
      prepared: sampleToday,
      appVersion: '1.0.0',
      headStillOn: 0,
      reportDue: null,
    );
    final longText = String.fromCharCodes(await formBuilder().build(long));
    expect(RegExp(r'/Type\s*/Page\b').allMatches(longText).length, 3);
  });

  test('phrases read like a rancher talks', () {
    expect(
      Phrases.entry(
        type: UseEventType.turnIn,
        livestockClass: LivestockClass.pairs,
        head: 142,
        pasture: 'North Bench',
      ),
      '142 pairs into North Bench',
    );
    expect(
      Phrases.entry(
        type: UseEventType.move,
        livestockClass: LivestockClass.bulls,
        head: 1,
        pasture: 'A',
        toPasture: 'B',
      ),
      '1 bull from A to B',
    );
    expect(Phrases.when(sampleToday, sampleToday), 'today');
    expect(Phrases.when(sampleToday.addDays(-1), sampleToday), 'yesterday');
    expect(Phrases.when(CalendarDate(2026, 5, 20), sampleToday), 'on May 20');
    expect(Phrases.percent(82), '82%');
    expect(Phrases.percent(82.5), '82.5%');
    expect(Phrases.money(963.9), r'$963.90');
    expect(Phrases.number(7236), '7,236');
  });
}
