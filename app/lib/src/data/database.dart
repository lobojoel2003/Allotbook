// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Opens the on-device SQLite store. Everything Allotbook knows lives here;
/// nothing is sent anywhere.
class AppDatabase {
  AppDatabase._();

  static const fileName = 'allotbook.db';

  /// Schema version. Add a step to [_migrations] for every bump.
  static const version = 1;

  static Future<Database> open({
    DatabaseFactory? factory,
    String? path,
    bool singleInstance = true,
  }) async {
    final dbFactory = factory ?? databaseFactory;
    final dbPath = path ?? p.join(await dbFactory.getDatabasesPath(), fileName);
    return dbFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: version,
        singleInstance: singleInstance,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, _) => _create(db),
        onUpgrade: (db, from, to) async {
          for (var v = from + 1; v <= to; v++) {
            await _migrations[v]?.call(db);
          }
        },
      ),
    );
  }

  static final Map<int, Future<void> Function(Database)> _migrations = {};

  static Future<void> _create(Database db) async {
    final batch = db.batch()
      ..execute('''
        CREATE TABLE permit (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          operator_name TEXT NOT NULL,
          authorization_number TEXT NOT NULL,
          field_office TEXT NOT NULL DEFAULT '',
          address TEXT NOT NULL DEFAULT ''
        )''')
      ..execute('''
        CREATE TABLE allotment (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          permit_id INTEGER NOT NULL REFERENCES permit(id) ON DELETE CASCADE,
          name TEXT NOT NULL,
          number TEXT NOT NULL DEFAULT '',
          percent_public_land REAL NOT NULL DEFAULT 100,
          sort INTEGER NOT NULL DEFAULT 0
        )''')
      ..execute('''
        CREATE TABLE pasture (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          allotment_id INTEGER NOT NULL
            REFERENCES allotment(id) ON DELETE CASCADE,
          name TEXT NOT NULL,
          sort INTEGER NOT NULL DEFAULT 0,
          archived INTEGER NOT NULL DEFAULT 0
        )''')
      ..execute('''
        CREATE TABLE permit_line (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          allotment_id INTEGER NOT NULL
            REFERENCES allotment(id) ON DELETE CASCADE,
          livestock_number INTEGER NOT NULL,
          livestock_class TEXT NOT NULL,
          begin_md TEXT NOT NULL,
          end_md TEXT NOT NULL,
          percent_public_land REAL NOT NULL DEFAULT 100,
          type_of_use TEXT NOT NULL DEFAULT 'A',
          sort INTEGER NOT NULL DEFAULT 0
        )''')
      ..execute('''
        CREATE TABLE season (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          permit_id INTEGER NOT NULL REFERENCES permit(id) ON DELETE CASCADE,
          year INTEGER NOT NULL,
          fee_per_aum REAL,
          UNIQUE (permit_id, year)
        )''')
      ..execute('''
        CREATE TABLE move (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          season_id INTEGER NOT NULL REFERENCES season(id) ON DELETE CASCADE,
          allotment_id INTEGER NOT NULL
            REFERENCES allotment(id) ON DELETE CASCADE,
          date TEXT NOT NULL,
          type TEXT NOT NULL,
          pasture_id INTEGER NOT NULL REFERENCES pasture(id),
          to_pasture_id INTEGER REFERENCES pasture(id),
          livestock_class TEXT NOT NULL,
          head INTEGER NOT NULL CHECK (head > 0),
          note TEXT NOT NULL DEFAULT '',
          created_at TEXT NOT NULL
        )''')
      ..execute(
        'CREATE INDEX move_season ON move (season_id, allotment_id, date)',
      )
      ..execute('''
        CREATE TABLE report_note (
          season_id INTEGER NOT NULL REFERENCES season(id) ON DELETE CASCADE,
          allotment_id INTEGER NOT NULL
            REFERENCES allotment(id) ON DELETE CASCADE,
          remarks TEXT NOT NULL DEFAULT '',
          PRIMARY KEY (season_id, allotment_id)
        )''');
    await batch.commit(noResult: true);
  }
}
