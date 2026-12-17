// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:allotbook/src/data/demo_data.dart';
import 'package:allotbook/src/data/models.dart';
import 'package:allotbook/src/data/repository.dart';
import 'package:aum/aum.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  late Repository repo;

  setUp(() async => repo = await memoryRepository());
  tearDown(() => repo.db.close());

  test('starts empty', () async {
    expect(await repo.loadPermit(), isNull);
  });

  test('saves a permit with allotments, pastures and schedule', () async {
    final permit = await repo.savePermit(
      const Permit(operatorName: 'Test Ranch', authorizationNumber: '42'),
    );
    await repo.saveAllotments(permit.id!, [
      Allotment(
        name: 'Bench',
        number: '00101',
        percentPublicLand: 90,
        pastures: const [
          Pasture(name: 'A'),
          Pasture(name: 'B'),
        ],
        lines: [
          PermitLine(
            livestockNumber: 100,
            livestockClass: LivestockClass.pairs,
            begin: MonthDay(5, 1),
            end: MonthDay(9, 30),
            percentPublicLand: 90,
          ),
        ],
      ),
    ]);
    final allotments = await repo.loadAllotments(permit.id!);
    expect(allotments, hasLength(1));
    final bench = allotments.single;
    expect(bench.title, 'Bench #00101');
    expect(bench.percentPublicLand, 90);
    expect(bench.pastures.map((p) => p.name), ['A', 'B']);
    expect(
      bench.lines.single.toSchedule().toString(),
      '100 C 05/01 09/30 90% Active',
    );
    expect(bench.permittedClasses, [LivestockClass.pairs]);
  });

  test('archives a removed pasture that records point at', () async {
    await DemoData.write(repo, today: sampleToday);
    final permit = (await repo.loadPermit())!;
    final allotments = await repo.loadAllotments(permit.id!);
    final bench = allotments.first;
    // North Bench has entries; a new empty pasture does not.
    final edited = bench.copyWith(
      pastures: [...bench.pastures.where((p) => p.name != 'North Bench')],
    );
    await repo.saveAllotments(permit.id!, [edited, allotments[1]]);
    final reloaded = (await repo.loadAllotments(permit.id!)).first;
    final north = reloaded.pastures.firstWhere((p) => p.name == 'North Bench');
    expect(north.archived, isTrue);
    expect(reloaded.activePastures.map((p) => p.name), [
      'South Flat',
      'Cottonwood',
    ]);
  });

  test('creates one season per grazing year', () async {
    final permit = await repo.savePermit(
      const Permit(operatorName: 'X', authorizationNumber: '1'),
    );
    final a = await repo.seasonFor(permit.id!, 2026);
    final b = await repo.seasonFor(permit.id!, 2026);
    expect(a.id, b.id);
    expect(a.feePerAum, 1.69); // published fee for 2026
    await repo.setSeasonFee(a.id!, 1.5);
    expect((await repo.seasonFor(permit.id!, 2026)).feePerAum, 1.5);
    await repo.seasonFor(permit.id!, 2025);
    expect(await repo.seasonYears(permit.id!), [2026, 2025]);
  });

  test('saves, edits and deletes log entries', () async {
    await DemoData.write(repo, today: sampleToday);
    final permit = (await repo.loadPermit())!;
    final season = await repo.seasonFor(permit.id!, 2026);
    final moves = await repo.loadMoves(season.id!);
    // Entries dated after 08/20 are not written yet.
    expect(moves, hasLength(12));
    expect(moves.first.date, CalendarDate(2026, 5, 1));
    expect(moves.first.livestockClass, LivestockClass.pairs);

    final edited = await repo.saveMove(moves.first.copyWith(head: 141));
    expect((await repo.loadMoves(season.id!)).first.head, 141);
    await repo.deleteMove(edited.id!);
    expect(await repo.loadMoves(season.id!), hasLength(11));
  });

  test('round-trips a backup', () async {
    await DemoData.write(repo, today: sampleToday);
    final backup = await repo.exportBackup();
    expect(backup['format'], Repository.backupFormat);

    final other = await memoryRepository();
    await other.importBackup(backup);
    final permit = (await other.loadPermit())!;
    expect(permit.operatorName, DemoData.operatorName);
    final season = await other.seasonFor(permit.id!, 2026);
    expect(await other.loadMoves(season.id!), hasLength(12));
    expect(
      await other.loadRemarks(
        season.id!,
        (await other.loadAllotments(permit.id!))[1].id!,
      ),
      contains('Gathered 17 days early'),
    );
    await other.db.close();
  });

  test('rejects files that are not backups', () async {
    expect(
      () => repo.importBackup({'format': 'something-else'}),
      throwsFormatException,
    );
    expect(
      () => repo.importBackup({
        'format': Repository.backupFormat,
        'version': Repository.backupVersion + 1,
      }),
      throwsFormatException,
    );
  });

  test('sample uses last season before turnout', () async {
    await DemoData.write(repo, today: CalendarDate(2027, 4, 1));
    final permit = (await repo.loadPermit())!;
    expect(await repo.seasonYears(permit.id!), [2026]);
  });
}
