// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:aum/aum.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../data/models.dart';
import '../domain/phrases.dart';
import 'record_sheet.dart';
import 'report_screen.dart';
import 'widgets.dart';

/// One allotment: pastures with AUMs to date, and the log.
class AllotmentScreen extends StatelessWidget {
  const AllotmentScreen({super.key, required this.allotmentId});

  final int allotmentId;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final allotment = state.allotmentById(allotmentId);
    if (allotment == null) return const Scaffold();
    final view = state.viewFor(allotment);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final aumsByPasture = view.use.aumsByPasture;
    final headDays = view.use.headDaysByPasture;
    final groups = <CalendarDate, List<Move>>{};
    for (final move in view.moves.reversed) {
      (groups[move.date] ??= []).add(move);
    }
    String name(int id) => allotment.pastureById(id)?.name ?? '?';

    return Scaffold(
      appBar: AppBar(
        title: Text(allotment.title),
        actions: [
          IconButton(
            tooltip: 'Actual use report',
            icon: const Icon(Icons.description_outlined),
            onPressed: () => _openReport(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Expanded(
                    child: Stat(
                      label: 'Head on',
                      value: Phrases.number(view.totalHeadOn),
                    ),
                  ),
                  Expanded(
                    child: Stat(
                      label: 'AUMs used',
                      value: aumText(view.usedAums),
                      caption: 'of ${aumText(view.permittedAums)} permitted',
                    ),
                  ),
                  Expanded(
                    child: Stat(
                      label: 'Public land',
                      value: Phrases.percent(allotment.percentPublicLand),
                    ),
                  ),
                ],
              ),
            ),
          ),
          for (final finding in view.findings) ...[
            const SizedBox(height: 8),
            FindingTile(finding, dense: true),
          ],
          const SectionLabel('Pastures'),
          Card(
            child: Column(
              children: [
                for (final (i, pasture) in allotment.pastures.indexed)
                  if (!pasture.archived || headDays.containsKey(pasture.key))
                    Column(
                      children: [
                        if (i > 0) const Divider(indent: 16, endIndent: 16),
                        ListTile(
                          title: Text(pasture.name),
                          subtitle: Text(
                            view.headIn(pasture).isEmpty
                                ? 'Empty'
                                : view
                                      .headIn(pasture)
                                      .map(
                                        (c) => c.livestockClass.count(c.head),
                                      )
                                      .join(' · '),
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${aumText(aumsByPasture[pasture.key] ?? 0)} AUMs',
                                style: theme.textTheme.titleMedium,
                              ),
                              Text(
                                '${Phrases.number(headDays[pasture.key] ?? 0)} head-days',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
              ],
            ),
          ),
          SectionLabel('Log · ${view.moves.length} entries'),
          if (view.moves.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      Icons.edit_calendar_outlined,
                      size: 36,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No entries yet. Tap Record when livestock go on.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          for (final entry in groups.entries) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
              child: Text(
                Phrases.dayHeading(entry.key),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            Card(
              child: Column(
                children: [
                  for (final (i, move) in entry.value.indexed) ...[
                    if (i > 0) const Divider(indent: 72),
                    ListTile(
                      contentPadding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
                      leading: EntryIcon(move.type),
                      title: Text(Phrases.forMove(move, name)),
                      subtitle: move.note.isEmpty ? null : Text(move.note),
                      trailing: const Icon(Icons.edit_outlined, size: 20),
                      onTap: () => RecordSheet.show(context, draft: move),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openReport(context),
        icon: const Icon(Icons.description_outlined),
        label: const Text('Report'),
      ),
    );
  }

  void _openReport(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ReportScreen(allotmentId: allotmentId),
    ),
  );
}
