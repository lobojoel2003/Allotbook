// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'src/app.dart';
import 'src/data/database.dart';
import 'src/data/repository.dart';
import 'src/state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString(
      'assets/fonts/PublicSans-LICENSE.md',
    );
    yield LicenseEntryWithLineBreaks(['Public Sans'], text);
  });
  final db = await AppDatabase.open();
  final state = AppState(Repository(db));
  runApp(AllotbookApp(state: state));
  await state.load();
}
