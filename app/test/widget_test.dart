// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:allotbook/src/app.dart';
import 'package:allotbook/src/data/demo_data.dart';
import 'package:allotbook/src/state/app_state.dart';
import 'package:allotbook/src/ui/report_screen.dart';
import 'package:aum/aum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

Future<AppState> _state({bool sample = false}) async {
  final repo = await memoryRepository();
  if (sample) await DemoData.write(repo, today: sampleToday);
  final state = AppState(repo, clock: () => sampleToday);
  await state.load();
  return state;
}

Future<void> _pump(WidgetTester tester, AppState state) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    AllotbookApp(state: state, themeMode: ThemeMode.light),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('first run offers the permit or the sample', (tester) async {
    final state = await _state();
    await _pump(tester, state);

    expect(find.text('Allotbook'), findsOneWidget);
    expect(find.text('Enter my permit'), findsOneWidget);

    await tester.ensureVisible(find.text('Try it with a sample permit'));
    await tester.tap(find.text('Try it with a sample permit'));
    await tester.pumpAndSettle();

    expect(find.text('Grazing year 2026'), findsOneWidget);
    expect(find.textContaining('#00101', findRichText: true), findsOneWidget);
    expect(find.text('146 head on'), findsOneWidget);
    await state.repository.db.close();
  });

  testWidgets('a move is two taps: open prefilled, save', (tester) async {
    final state = await _state(sample: true);
    await _pump(tester, state);

    // Cottonwood holds 140 pairs; its row offers a move.
    final row = find.ancestor(
      of: find.text('Cottonwood'),
      matching: find.byType(InkWell),
    );
    await tester.tap(
      find.descendant(of: row.first, matching: find.text('Move')),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('140 pairs from Cottonwood to North Bench'),
      findsOneWidget,
    );
    expect(find.text('Within your permit.'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(
      find.text('Saved: 140 pairs from Cottonwood to North Bench today'),
      findsOneWidget,
    );
    final bench = state.viewFor(state.allotments.first);
    expect(bench.moves.last.type, UseEventType.move);
    expect(bench.moves.last.date, sampleToday);
    await state.repository.db.close();
  });

  testWidgets('warns before more head go on than permitted', (tester) async {
    final state = await _state(sample: true);
    await _pump(tester, state);

    final row = find.ancestor(
      of: find.text('North Bench'),
      matching: find.byType(InkWell),
    );
    await tester.tap(
      find.descendant(of: row.first, matching: find.text('Turn in')),
    );
    await tester.pumpAndSettle();

    // 142 permitted, 140 on: the sheet offers the 2 that are left.
    expect(find.textContaining('2 pairs into North Bench'), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('One more'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('One more'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        '149 cattle would be on the allotment; the permit allows 148 on '
        '08/20/2026.',
      ),
      findsOneWidget,
    );
    expect(find.text('Save anyway'), findsOneWidget);
    await state.repository.db.close();
  });

  testWidgets('the permit needs an operator before it saves', (tester) async {
    final state = await _state();
    await _pump(tester, state);

    await tester.ensureVisible(find.text('Enter my permit'));
    await tester.tap(find.text('Enter my permit'));
    await tester.pumpAndSettle();
    expect(find.text('Your permit'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await tester.pump();
    expect(find.text('Enter the operator name.'), findsOneWidget);
    await state.repository.db.close();
  });

  testWidgets('a gathered allotment has its report ready', (tester) async {
    final state = await _state(sample: true);
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AppScope(
        state: state,
        child: MaterialApp(
          home: ReportScreen(
            allotmentId: state.allotments[1].id!,
            version: '1.0.0',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ready to sign'), findsOneWidget);
    expect(find.text('210 AUMs'), findsOneWidget);
    expect(find.text('Fill Form 4130-5'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byType(TextField),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(find.byType(TextField), 'Rested Upper Dry Creek.');
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(
      await state.remarksFor(state.allotments[1]),
      'Rested Upper Dry Creek.',
    );
    await state.repository.db.close();
  });
}
