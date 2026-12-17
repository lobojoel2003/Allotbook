// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:aum/aum.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../data/models.dart';
import '../domain/phrases.dart';
import '../state/allotment_view.dart';
import 'allotment_screen.dart';
import 'record_sheet.dart';
import 'report_screen.dart';
import 'settings_screen.dart';
import 'widgets.dart';

/// The season at a glance: what is where, and how many AUMs are left.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final theme = Theme.of(context);
    final permit = state.permit!;
    final season = state.season!;
    final views = [for (final a in state.allotments) state.viewFor(a)];
    final totalHead = views.fold(0, (sum, v) => sum + v.totalHeadOn);
    final isCurrent = season.year == state.currentYear.year;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    Expanded(
                      child: _YearPicker(
                        year: season.year,
                        years: state.years,
                        onSelected: state.selectYear,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Settings',
                      icon: const Icon(Icons.tune_rounded),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const SettingsScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 2, 20, 0),
              sliver: SliverToBoxAdapter(
                child: Text(
                  '${permit.operatorName} · '
                  'Authorization ${permit.authorizationNumber}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
              sliver: SliverToBoxAdapter(
                child: _TodayStrip(
                  today: state.today,
                  totalHead: totalHead,
                  allotments: views.length,
                  isCurrent: isCurrent,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
              sliver: SliverList.separated(
                itemCount: views.length,
                separatorBuilder: (_, _) => const SizedBox(height: 16),
                itemBuilder: (context, index) =>
                    AllotmentCard(view: views[index]),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => RecordSheet.show(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Record'),
      ),
    );
  }
}

class _YearPicker extends StatelessWidget {
  const _YearPicker({
    required this.year,
    required this.years,
    required this.onSelected,
  });

  final int year;
  final List<int> years;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final choices = {...years, year + 1, year}.toList()
      ..sort((a, b) => b.compareTo(a));
    return Align(
      alignment: Alignment.centerLeft,
      child: PopupMenuButton<int>(
        tooltip: 'Grazing year',
        onSelected: onSelected,
        itemBuilder: (_) => [
          for (final y in choices)
            CheckedPopupMenuItem(
              value: y,
              checked: y == year,
              child: Text('Grazing year $y'),
            ),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  'Grazing year $year',
                  style: theme.textTheme.headlineMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.expand_more_rounded,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TodayStrip extends StatelessWidget {
  const _TodayStrip({
    required this.today,
    required this.totalHead,
    required this.allotments,
    required this.isCurrent,
  });

  final CalendarDate today;
  final int totalHead;
  final int allotments;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isCurrent ? Phrases.dayHeading(today) : 'Past season',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: scheme.onPrimary.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  totalHead == 0
                      ? 'Nothing on the allotments'
                      : '${Phrases.number(totalHead)} head on',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: scheme.onPrimary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: scheme.onPrimary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.cloud_off_rounded,
                  size: 16,
                  color: scheme.onPrimary,
                ),
                const SizedBox(width: 6),
                Text(
                  'On this phone',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One allotment: head by pasture, AUMs, season, warnings.
class AllotmentCard extends StatelessWidget {
  const AllotmentCard({super.key, required this.view});

  final AllotmentView view;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final allotment = view.allotment;
    final statuses = view.statuses.values.toList();
    final used = statuses.fold(0.0, (sum, s) => sum + s.exactUsedAums);
    final usedWhole = view.usedAums;
    final permitted = view.permittedAums;
    final projected = statuses.fold(0, (sum, s) => sum + s.projectedAums);
    final kinds = view.schedule.kinds.toList();
    CalendarDate? start;
    CalendarDate? end;
    for (final kind in kinds) {
      final s = view.schedule.seasonStart(kind, view.year);
      final e = view.schedule.seasonEnd(kind, view.year);
      if (s != null && (start == null || s < start)) start = s;
      if (e != null && (end == null || e > end)) end = e;
    }
    final findings = view.findings
        .where((f) => f.code != FindingCode.reportDue)
        .toList();
    final due = view.reportDue;
    final headOn = view.headOn;

    void open() => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AllotmentScreen(allotmentId: allotment.id!),
      ),
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: open,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 12, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            text: allotment.name,
                            children: [
                              if (allotment.number.isNotEmpty)
                                TextSpan(
                                  text: '  #${allotment.number}',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                            ],
                          ),
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                      HeadPill(
                        '${Phrases.percent(allotment.percentPublicLand)} PL',
                        muted: true,
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: scheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    headOn.isEmpty
                        ? (due != null ? 'All off' : 'Nothing on yet')
                        : '${headOn.map((c) => c.livestockClass.count(c.head)).join(' · ')} on',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        aumText(usedWhole),
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 5, left: 6),
                        child: Text(
                          'of ${aumText(permitted)} AUMs',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      Expanded(
                        child: view.totalHeadOn > 0 && projected != usedWhole
                            ? Padding(
                                padding: const EdgeInsets.only(
                                  bottom: 5,
                                  left: 8,
                                ),
                                child: Text(
                                  'On pace for ${aumText(projected)}',
                                  textAlign: TextAlign.end,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: projected > permitted
                                        ? scheme.tertiary
                                        : scheme.onSurfaceVariant,
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  AumBar(
                    used: used,
                    permitted: permitted,
                    projected: view.totalHeadOn > 0 ? projected : null,
                  ),
                  if (start != null && end != null) ...[
                    const SizedBox(height: 18),
                    SeasonBar(start: start, end: end, today: view.asOf),
                    const SizedBox(height: 2),
                    Text(
                      _seasonCaption(view.today, start, end),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const Divider(),
          for (final pasture in allotment.activePastures)
            _PastureRow(view: view, pasture: pasture),
          if (findings.isNotEmpty || due != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final finding in findings) ...[
                    FindingTile(finding, dense: true),
                    const SizedBox(height: 8),
                  ],
                  if (due != null) _ReportDue(view: view, due: due),
                ],
              ),
            )
          else
            const SizedBox(height: 6),
        ],
      ),
    );
  }

  static String _seasonCaption(
    CalendarDate today,
    CalendarDate start,
    CalendarDate end,
  ) {
    if (today < start) {
      return 'Season opens in ${Phrases.days(today.daysUntil(start))}';
    }
    if (today > end) return 'Season closed ${end.toUs()}';
    final left = today.daysUntil(end);
    return left == 0
        ? 'Last day of the season'
        : '${Phrases.days(left)} left in the season';
  }
}

class _PastureRow extends StatelessWidget {
  const _PastureRow({required this.view, required this.pasture});

  final AllotmentView view;
  final Pasture pasture;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final counts = view.headIn(pasture);
    final occupied = counts.isNotEmpty;
    final pastures = view.allotment.activePastures;

    Move draft() {
      final state = AppScope.read(context);
      final date = state.today;
      if (occupied) {
        final top = counts.first;
        final next = pastures.firstWhere(
          (p) => p.id != pasture.id && view.headIn(p).isEmpty,
          orElse: () => pastures.firstWhere(
            (p) => p.id != pasture.id,
            orElse: () => pasture,
          ),
        );
        return Move(
          seasonId: view.season.id!,
          allotmentId: view.allotment.id!,
          date: date,
          type: next.id == pasture.id
              ? UseEventType.takeOff
              : UseEventType.move,
          pastureId: pasture.id!,
          toPastureId: next.id == pasture.id ? null : next.id,
          livestockClass: top.livestockClass,
          head: top.head,
        );
      }
      return RecordSheet.turnInDraft(view, pasture, date);
    }

    return InkWell(
      onTap: () => RecordSheet.show(context, draft: draft()),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 10, 10, 10),
        child: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: occupied ? scheme.primary : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(
                  color: occupied ? scheme.primary : scheme.outline,
                  width: 1.5,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(pasture.name, style: theme.textTheme.titleMedium),
                  Text(
                    occupied
                        ? counts
                              .map((c) => c.livestockClass.count(c.head))
                              .join(' · ')
                        : 'Empty',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: occupied
                          ? scheme.onSurface
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: () => RecordSheet.show(context, draft: draft()),
              icon: Icon(
                occupied ? Icons.swap_horiz_rounded : Icons.login_rounded,
                size: 18,
              ),
              label: Text(occupied ? 'Move' : 'Turn in'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportDue extends StatelessWidget {
  const _ReportDue({required this.view, required this.due});

  final AllotmentView view;
  final CalendarDate due;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final left = view.today.daysUntil(due);
    final late = left < 0;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: late
            ? scheme.tertiary.withValues(alpha: 0.12)
            : scheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            Icons.assignment_turned_in_outlined,
            color: late ? scheme.tertiary : scheme.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Report ready', style: theme.textTheme.titleSmall),
                Text(
                  late
                      ? 'Was due ${due.toUs()}'
                      : 'Due ${due.toUs()} · ${Phrases.days(left)} left',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          FilledButton.tonal(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ReportScreen(allotmentId: view.allotment.id!),
              ),
            ),
            child: const Text('Open'),
          ),
        ],
      ),
    );
  }
}
