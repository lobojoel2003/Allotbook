// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: GPL-3.0-or-later

import 'dart:io';

import 'package:allotbook/src/data/database.dart';
import 'package:allotbook/src/data/repository.dart';
import 'package:allotbook/src/report/form_4130_5.dart';
import 'package:aum/aum.dart';
import 'package:flutter/services.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// A fresh in-memory store. Runs in this isolate so widget tests can use it.
Future<Repository> memoryRepository() async {
  sqfliteFfiInit();
  final db = await AppDatabase.open(
    factory: databaseFactoryFfiNoIsolate,
    path: inMemoryDatabasePath,
    singleInstance: false,
  );
  return Repository(db);
}

/// The day the sample season is viewed on in tests and screenshots.
final sampleToday = CalendarDate(2026, 8, 20);

ByteData _font(String name) {
  final bytes = File('assets/fonts/$name').readAsBytesSync();
  return ByteData.sublistView(bytes);
}

/// The PDF builder with the bundled fonts, read from disk.
Form41305 formBuilder() => Form41305.fromFontData(
  regular: _font('PublicSans-Regular.ttf'),
  bold: _font('PublicSans-Bold.ttf'),
);
