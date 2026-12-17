// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: GPL-3.0-or-later

// Renders the README screenshots from the real app with the sample permit.
//
//   flutter test --tags screenshots --run-skipped
//
// Output goes to docs/images/screens/. These are images for people, not
// regression tests, so they are skipped in normal runs.
@Tags(['screenshots'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:allotbook/src/app.dart';
import 'package:allotbook/src/data/demo_data.dart';
import 'package:allotbook/src/report/actual_use_report.dart';
import 'package:allotbook/src/state/app_state.dart';
import 'package:allotbook/src/ui/permit_editor_screen.dart';
import 'package:allotbook/src/ui/record_sheet.dart';
import 'package:aum/aum.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

const _out = '../docs/images/screens';

Future<AppState> _state({bool sample = true}) async {
  final repo = await memoryRepository();
  if (sample) await DemoData.write(repo, today: sampleToday);
  final state = AppState(repo, clock: () => sampleToday);
  await state.load();
  return state;
}

/// Pumps the app inside a phone-sized view with a status bar.
Future<void> _pump(
  WidgetTester tester,
  AppState state, {
  ThemeMode mode = ThemeMode.light,
}) async {
  tester.view
    ..physicalSize = const Size(1170, 2532)
    ..devicePixelRatio = 3
    ..padding = const FakeViewPadding(top: 141, bottom: 102)
    ..viewPadding = const FakeViewPadding(top: 141, bottom: 102);
  addTearDown(tester.view.reset);
  // Tests draw shadows as solid outlines; screenshots want real ones.
  debugDisableShadows = false;
  final dark = mode == ThemeMode.dark;
  await tester.pumpWidget(
    RepaintBoundary(
      key: const ValueKey('screen'),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          children: [
            AllotbookApp(state: state, themeMode: mode),
            _StatusBar(dark: dark),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _shoot(WidgetTester tester, String name) async {
  await tester.pumpAndSettle();
  // Asset images decode off the fake clock; wait for them for real.
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      await precacheImage((element.widget as Image).image, element);
    }
  });
  await tester.pumpAndSettle();
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('screen')),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

/// Unmounts the app and restores test defaults.
Future<void> _done(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  debugDisableShadows = true;
}

Future<void> _tapRowAction(
  WidgetTester tester,
  String pasture,
  String action,
) async {
  final row = find.ancestor(
    of: find.text(pasture),
    matching: find.byType(InkWell),
  );
  await tester.tap(find.descendant(of: row.first, matching: find.text(action)));
  await tester.pumpAndSettle();
}

void main() {
  _samplePdf();

  testWidgets('welcome', (tester) async {
    final state = await _state(sample: false);
    await _pump(tester, state);
    await _shoot(tester, 'welcome');
    await _done(tester);
  });

  testWidgets('home', (tester) async {
    final state = await _state();
    await _pump(tester, state);
    await _shoot(tester, 'home');
    await _done(tester);
  });

  testWidgets('home, dark', (tester) async {
    final state = await _state();
    await _pump(tester, state, mode: ThemeMode.dark);
    await _shoot(tester, 'home-dark');
    await _done(tester);
  });

  testWidgets('record a move', (tester) async {
    final state = await _state();
    await _pump(tester, state);
    await _tapRowAction(tester, 'Cottonwood', 'Move');
    await _shoot(tester, 'record');
    await _done(tester);
  });

  testWidgets('warning before saving', (tester) async {
    final state = await _state();
    await _pump(tester, state);
    await _tapRowAction(tester, 'North Bench', 'Turn in');
    await tester.ensureVisible(find.byTooltip('One more'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 10; i++) {
      await tester.tap(find.byTooltip('One more'));
    }
    await tester.pumpAndSettle();
    tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(RecordSheet),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position
        .jumpTo(0);

    await _shoot(tester, 'warning');
    await _done(tester);
  });

  testWidgets('allotment log', (tester) async {
    final state = await _state();
    await _pump(tester, state);
    await tester.tap(find.textContaining('#00101', findRichText: true));
    await tester.pumpAndSettle();
    await _shoot(tester, 'allotment');
    await _done(tester);
  });

  testWidgets('report', (tester) async {
    final state = await _state();
    await _pump(tester, state);
    await tester.scrollUntilVisible(
      find.text('Report ready'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Open'));
    await tester.pumpAndSettle();
    await _shoot(tester, 'report');
    await _done(tester);
  });

  testWidgets('permit', (tester) async {
    final state = await _state();
    await _pump(tester, state);
    final context = tester.element(find.byType(Scaffold).first);
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const PermitEditorScreen()));
    await tester.pumpAndSettle();
    await tester.drag(find.text('OPERATOR'), const Offset(0, -380));
    await _shoot(tester, 'permit');
    await _done(tester);
  });
}

/// Writes the sample filled form for the README and the release.
void _samplePdf() {
  test('sample Form 4130-5', () async {
    final today = CalendarDate(2026, 10, 5);
    final repo = await memoryRepository();
    await DemoData.write(repo, today: today);
    final state = AppState(repo, clock: () => today);
    await state.load();
    final bench = state.allotments.first;
    await state.saveRemarks(
      bench,
      'Bulls off 09/15 as scheduled. Pairs gathered two days early.',
    );
    final report = ActualUseReport.fromView(
      state.viewFor(bench),
      permit: state.permit!,
      remarks: await state.remarksFor(bench),
      appVersion: '1.0.0',
    );
    final bytes = await formBuilder().build(report);
    File('../docs/sample/Form-4130-5-sample.pdf')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes);
    await repo.db.close();
  });
}

/// A phone status bar: 9:41, no signal, battery. Allotbook works anyway.
class _StatusBar extends StatelessWidget {
  const _StatusBar({required this.dark});

  final bool dark;

  @override
  Widget build(BuildContext context) {
    final color = dark ? Colors.white : const Color(0xFF1E2421);
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: 47,
      child: IgnorePointer(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(34, 14, 28, 0),
          child: Row(
            children: [
              Text(
                '9:41',
                style: TextStyle(
                  fontFamily: 'PublicSans',
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: color,
                ),
              ),
              const Spacer(),
              Text(
                'No Service',
                style: TextStyle(
                  fontFamily: 'PublicSans',
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: color,
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.signal_cellular_off_rounded, size: 17, color: color),
              const SizedBox(width: 4),
              Icon(Icons.battery_5_bar_rounded, size: 19, color: color),
            ],
          ),
        ),
      ),
    );
  }
}
