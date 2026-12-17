// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:sqflite/sqflite.dart';

import 'models.dart';

/// Reads and writes Allotbook's records.
class Repository {
  Repository(this.db);

  final Database db;

  // ---------------------------------------------------------------- permit

  Future<Permit?> loadPermit() async {
    final rows = await db.query('permit', orderBy: 'id', limit: 1);
    return rows.isEmpty ? null : Permit.fromMap(rows.first);
  }

  Future<Permit> savePermit(Permit permit) async {
    if (permit.id == null) {
      final id = await db.insert('permit', permit.toMap());
      return permit.copyWith(id: id);
    }
    await db.update(
      'permit',
      permit.toMap(),
      where: 'id = ?',
      whereArgs: [permit.id],
    );
    return permit;
  }

  // ------------------------------------------------------------ allotments

  Future<List<Allotment>> loadAllotments(int permitId) async {
    final rows = await db.query(
      'allotment',
      where: 'permit_id = ?',
      whereArgs: [permitId],
      orderBy: 'sort, id',
    );
    final result = <Allotment>[];
    for (final row in rows) {
      final id = row['id'] as int;
      final pastures = await db.query(
        'pasture',
        where: 'allotment_id = ?',
        whereArgs: [id],
        orderBy: 'sort, id',
      );
      final lines = await db.query(
        'permit_line',
        where: 'allotment_id = ?',
        whereArgs: [id],
        orderBy: 'sort, id',
      );
      result.add(
        Allotment.fromMap(
          row,
          pastures: pastures.map(Pasture.fromMap).toList(),
          lines: lines.map(PermitLine.fromMap).toList(),
        ),
      );
    }
    return result;
  }

  /// Saves the permit's allotments, pastures and schedule lines as edited.
  ///
  /// Allotments and pastures that were removed are deleted, unless records
  /// point at them: then a pasture is archived (kept for old reports, hidden
  /// from pickers) and an allotment is kept.
  Future<void> saveAllotments(int permitId, List<Allotment> allotments) {
    return db.transaction((txn) async {
      final keepAllotments = <int>{};
      for (final (index, allotment) in allotments.indexed) {
        final map = allotment.copyWith(permitId: permitId, sort: index).toMap();
        final int allotmentId;
        if (allotment.id == null) {
          allotmentId = await txn.insert('allotment', map);
        } else {
          allotmentId = allotment.id!;
          await txn.update(
            'allotment',
            map,
            where: 'id = ?',
            whereArgs: [allotmentId],
          );
        }
        keepAllotments.add(allotmentId);

        final keepPastures = <int>{};
        for (final (sort, pasture) in allotment.pastures.indexed) {
          final pmap = pasture
              .copyWith(allotmentId: allotmentId, sort: sort)
              .toMap();
          if (pasture.id == null) {
            keepPastures.add(await txn.insert('pasture', pmap));
          } else {
            keepPastures.add(pasture.id!);
            await txn.update(
              'pasture',
              pmap,
              where: 'id = ?',
              whereArgs: [pasture.id],
            );
          }
        }
        final existing = await txn.query(
          'pasture',
          columns: ['id'],
          where: 'allotment_id = ?',
          whereArgs: [allotmentId],
        );
        for (final row in existing) {
          final id = row['id'] as int;
          if (keepPastures.contains(id)) continue;
          final used = Sqflite.firstIntValue(
            await txn.rawQuery(
              'SELECT COUNT(*) FROM move WHERE pasture_id = ? '
              'OR to_pasture_id = ?',
              [id, id],
            ),
          );
          if ((used ?? 0) > 0) {
            await txn.update(
              'pasture',
              {'archived': 1},
              where: 'id = ?',
              whereArgs: [id],
            );
          } else {
            await txn.delete('pasture', where: 'id = ?', whereArgs: [id]);
          }
        }

        await txn.delete(
          'permit_line',
          where: 'allotment_id = ?',
          whereArgs: [allotmentId],
        );
        for (final (sort, line) in allotment.lines.indexed) {
          await txn.insert(
            'permit_line',
            line.copyWith(allotmentId: allotmentId, sort: sort).toMap()
              ..remove('id'),
          );
        }
      }

      final rows = await txn.query(
        'allotment',
        columns: ['id'],
        where: 'permit_id = ?',
        whereArgs: [permitId],
      );
      for (final row in rows) {
        final id = row['id'] as int;
        if (keepAllotments.contains(id)) continue;
        final used = Sqflite.firstIntValue(
          await txn.rawQuery(
            'SELECT COUNT(*) FROM move WHERE allotment_id = ?',
            [id],
          ),
        );
        if ((used ?? 0) == 0) {
          await txn.delete('allotment', where: 'id = ?', whereArgs: [id]);
        }
      }
    });
  }

  // --------------------------------------------------------------- seasons

  /// The season for [year], created if it does not exist yet.
  Future<Season> seasonFor(int permitId, int year) async {
    final rows = await db.query(
      'season',
      where: 'permit_id = ? AND year = ?',
      whereArgs: [permitId, year],
    );
    if (rows.isNotEmpty) return Season.fromMap(rows.first);
    final season = Season(permitId: permitId, year: year);
    final id = await db.insert('season', season.toMap());
    return Season(permitId: permitId, year: year, fee: season.fee, id: id);
  }

  /// Every grazing year that has a season, newest first.
  Future<List<int>> seasonYears(int permitId) async {
    final rows = await db.query(
      'season',
      columns: ['year'],
      where: 'permit_id = ?',
      whereArgs: [permitId],
      orderBy: 'year DESC',
    );
    return [for (final row in rows) row['year'] as int];
  }

  Future<void> setSeasonFee(int seasonId, double? fee) => db.update(
    'season',
    {'fee_per_aum': fee},
    where: 'id = ?',
    whereArgs: [seasonId],
  );

  // ----------------------------------------------------------------- moves

  Future<List<Move>> loadMoves(int seasonId) async {
    final rows = await db.query(
      'move',
      where: 'season_id = ?',
      whereArgs: [seasonId],
      orderBy: 'date, id',
    );
    return rows.map(Move.fromMap).toList();
  }

  Future<Move> saveMove(Move move) async {
    if (move.id == null) {
      final id = await db.insert('move', move.toMap());
      return move.copyWith(id: id);
    }
    await db.update(
      'move',
      move.toMap(),
      where: 'id = ?',
      whereArgs: [move.id],
    );
    return move;
  }

  Future<void> deleteMove(int id) =>
      db.delete('move', where: 'id = ?', whereArgs: [id]);

  // --------------------------------------------------------------- remarks

  Future<String> loadRemarks(int seasonId, int allotmentId) async {
    final rows = await db.query(
      'report_note',
      where: 'season_id = ? AND allotment_id = ?',
      whereArgs: [seasonId, allotmentId],
    );
    return rows.isEmpty ? '' : rows.first['remarks'] as String;
  }

  Future<void> saveRemarks(int seasonId, int allotmentId, String remarks) =>
      db.insert('report_note', {
        'season_id': seasonId,
        'allotment_id': allotmentId,
        'remarks': remarks,
      }, conflictAlgorithm: ConflictAlgorithm.replace);

  // ---------------------------------------------------------------- backup

  static const backupFormat = 'allotbook-backup';
  static const backupVersion = 1;
  static const _tables = [
    'permit',
    'allotment',
    'pasture',
    'permit_line',
    'season',
    'move',
    'report_note',
  ];

  /// Every table, as plain JSON-ready maps.
  Future<Map<String, Object?>> exportBackup() async {
    final data = <String, Object?>{
      'format': backupFormat,
      'version': backupVersion,
      'exported_at': DateTime.now().toUtc().toIso8601String(),
    };
    for (final table in _tables) {
      data[table] = await db.query(table, orderBy: _orderFor(table));
    }
    return data;
  }

  /// Replaces everything with [backup] (as written by [exportBackup]).
  Future<void> importBackup(Map<String, Object?> backup) async {
    if (backup['format'] != backupFormat) {
      throw const FormatException('This file is not an Allotbook backup.');
    }
    final version = backup['version'];
    if (version is! int || version > backupVersion) {
      throw const FormatException(
        'This backup was made by a newer Allotbook. Update the app first.',
      );
    }
    await db.transaction((txn) async {
      for (final table in _tables.reversed) {
        await txn.delete(table);
      }
      for (final table in _tables) {
        final rows = backup[table];
        if (rows is! List) continue;
        for (final row in rows) {
          await txn.insert(table, Map<String, Object?>.from(row as Map));
        }
      }
    });
  }

  /// Deletes every record.
  Future<void> clear() => db.transaction((txn) async {
    for (final table in _tables.reversed) {
      await txn.delete(table);
    }
  });

  static String? _orderFor(String table) =>
      table == 'report_note' ? 'season_id, allotment_id' : 'id';
}
