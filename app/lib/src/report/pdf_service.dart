// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'actual_use_report.dart';
import 'form_4130_5.dart';

/// Builds report PDFs with the bundled fonts.
abstract final class PdfService {
  static Future<Uint8List> build(ActualUseReport report) async {
    final regular = await rootBundle.load(
      'assets/fonts/PublicSans-Regular.ttf',
    );
    final bold = await rootBundle.load('assets/fonts/PublicSans-Bold.ttf');
    return Form41305.fromFontData(regular: regular, bold: bold).build(report);
  }
}

/// The app's version, "1.0.0 (10000)".
abstract final class AppInfo {
  static Future<String> version() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return info.buildNumber.isEmpty
          ? info.version
          : '${info.version} (${info.buildNumber})';
    } on Object {
      return 'dev';
    }
  }

  /// Just the version name, "1.0.0".
  static Future<String> versionName() async {
    try {
      return (await PackageInfo.fromPlatform()).version;
    } on Object {
      return 'dev';
    }
  }
}
