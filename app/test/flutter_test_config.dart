// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: GPL-3.0-or-later

import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the app's real fonts so widget tests lay out text the way phones do
/// (the default test font draws every glyph as a full square).
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await loadAppFonts();
  await testMain();
}

Future<void> loadAppFonts() async {
  ByteData read(String path) =>
      ByteData.sublistView(File(path).readAsBytesSync());

  final publicSans = FontLoader('PublicSans');
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    publicSans.addFont(
      Future.value(read('assets/fonts/PublicSans-$weight.ttf')),
    );
  }
  await publicSans.load();

  final root = Platform.environment['FLUTTER_ROOT'];
  final icons = File(
    '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (root != null && icons.existsSync()) {
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(read(icons.path)));
    await loader.load();
  }
}
