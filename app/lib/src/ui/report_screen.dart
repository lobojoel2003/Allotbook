// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: GPL-3.0-or-later

import 'dart:async';

import 'package:aum/aum.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../domain/phrases.dart';
import '../report/actual_use_report.dart';
import '../report/pdf_service.dart';
import '../state/app_state.dart';
import 'pdf_screen.dart';
import 'widgets.dart';

/// The actual grazing use report for one allotment, before it becomes a PDF.
class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key, required this.allotmentId, this.version});

  final int allotmentId;

  /// App version for the PDF footer; looked up when null.
  final String? version;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final _remarks = TextEditingController();
  late final AppState _state = AppScope.read(context);
  Timer? _saveTimer;
  String _version = '';
  bool _loaded = false;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    _version = widget.version ?? '';
    _load();
  }

  Future<void> _load() async {
    final state = _state;
    final allotment = state.allotmentById(widget.allotmentId)!;
    final remarks = await state.remarksFor(allotment);
    final version = widget.version ?? await AppInfo.versionName();
    if (!mounted) return;
    setState(() {
      _remarks.text = remarks;
      _version = version;
      _loaded = true;
    });
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _persistRemarks();
    _remarks.dispose();
    super.dispose();
  }

  void _persistRemarks() {
    if (!_loaded || !_dirty) return;
    _dirty = false;
    final allotment = _state.allotmentById(widget.allotmentId);
    if (allotment != null) _state.saveRemarks(allotment, _remarks.text);
  }

  ActualUseReport _report() {
    final state = AppScope.read(context);
    final allotment = state.allotmentById(widget.allotmentId)!;
    return ActualUseReport.fromView(
      state.viewFor(allotment),
      permit: state.permit!,
      remarks: _remarks.text,
      appVersion: _version,
    );
  }

  Future<void> _openPdf() async {
    _persistRemarks();
    final report = _report();
    final navigator = Navigator.of(context);
    final bytes = await PdfService.build(report);
    await navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => PdfScreen(bytes: bytes, fileName: report.fileName),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final allotment = state.allotmentById(widget.allotmentId);
    if (allotment == null) return const Scaffold();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final report = _report();
    final difference = report.totalAums - report.permittedAums;
    final due = report.reportDue;
    final today = state.today;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Actual use report'),
            Text(
              '${allotment.title} · Grazing year ${report.grazingYear}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
        children: [
          _StatusBanner(
            headStillOn: report.headStillOn,
            due: due,
            today: today,
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Stat(
                          label: 'Actual use',
                          value: '${aumText(report.totalAums)} AUMs',
                        ),
                      ),
                      Expanded(
                        child: Stat(
                          label: 'Permitted',
                          value: '${aumText(report.permittedAums)} AUMs',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Stat(
                          label: difference <= 0
                              ? 'Under permit'
                              : 'Over permit',
                          value: '${aumText(difference.abs())} AUMs',
                          color: difference > 0 ? scheme.tertiary : null,
                        ),
                      ),
                      Expanded(
                        child: Stat(
                          label: 'Estimated fee',
                          value: report.estimatedFee == null
                              ? '—'
                              : Phrases.money(report.estimatedFee!),
                          caption: report.feePerAum == null
                              ? 'Set the fee in Settings'
                              : 'at ${Phrases.money(report.feePerAum!)}/AUM',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SectionLabel('AUMs by pasture'),
          Card(
            child: Column(
              children: [
                for (final (i, entry) in report.aumsByPasture.entries.indexed)
                  Column(
                    children: [
                      if (i > 0) const Divider(indent: 16, endIndent: 16),
                      ListTile(
                        title: Text(entry.key),
                        subtitle: Text(
                          '${Phrases.number(report.headDaysByPasture[entry.key] ?? 0)} head-days',
                        ),
                        trailing: Text(
                          '${aumText(entry.value)} AUMs',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                if (report.aumsByPasture.isEmpty)
                  const ListTile(title: Text('No use recorded yet.')),
              ],
            ),
          ),
          SectionLabel('Form lines · ${report.lines.length}'),
          Card(
            child: Column(
              children: [
                for (final (i, line) in report.lines.indexed) ...[
                  if (i > 0) const Divider(indent: 16, endIndent: 16),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 112,
                          child: Text(
                            line.date.toUs(),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                line.pasture,
                                style: theme.textTheme.titleSmall,
                              ),
                              Text(
                                line.turnedIn.isNotEmpty
                                    ? 'In: ${line.turnedIn}'
                                    : 'Out: ${line.takenOut}',
                                style: theme.textTheme.bodyMedium,
                              ),
                              if (line.remark.isNotEmpty)
                                Text(
                                  line.remark,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (report.lines.isEmpty)
                  const ListTile(title: Text('No entries yet.')),
              ],
            ),
          ),
          if (report.lossesAndStrays.isNotEmpty) ...[
            const SectionLabel('Losses and strays'),
            Card(
              child: Column(
                children: [
                  for (final item in report.lossesAndStrays)
                    ListTile(
                      leading: const Icon(Icons.report_outlined),
                      title: Text(item.text),
                      subtitle: Text('${item.date.toUs()} · ${item.pasture}'),
                    ),
                ],
              ),
            ),
          ],
          const SectionLabel('Calculation of AUMs'),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  for (final line in report.periods)
                    ListTile(
                      dense: true,
                      title: Text(
                        '${line.pasture} · ${line.period.head} '
                        '${line.period.kind.label.toLowerCase()}',
                      ),
                      subtitle: Text(
                        '${line.period.begin.toUs()} – ${line.period.end.toUs()}'
                        ' · ${Phrases.days(line.period.days)}'
                        ' · ${Phrases.percent(line.period.percentPublicLand)} PL',
                      ),
                      trailing: Text(
                        '${line.period.aums}',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  if (report.periods.isEmpty)
                    const ListTile(title: Text('Nothing to calculate yet.')),
                ],
              ),
            ),
          ),
          const SectionLabel('Remarks'),
          TextField(
            controller: _remarks,
            minLines: 3,
            maxLines: 8,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) {
              _dirty = true;
              _saveTimer?.cancel();
              _saveTimer = Timer(
                const Duration(milliseconds: 600),
                _persistRemarks,
              );
            },
            decoration: const InputDecoration(
              hintText:
                  'Reasons for less than full active use, gates, water, '
                  'anything else for the field office.',
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openPdf,
        icon: const Icon(Icons.picture_as_pdf_outlined),
        label: const Text('Fill Form 4130-5'),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.headStillOn,
    required this.due,
    required this.today,
  });

  final int headStillOn;
  final CalendarDate? due;
  final CalendarDate today;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final String title;
    final String detail;
    final IconData icon;
    var color = scheme.primary;
    if (headStillOn > 0 || due == null) {
      icon = Icons.timelapse_rounded;
      title = 'Season in progress';
      detail = headStillOn > 0
          ? '${Phrases.number(headStillOn)} head still on. The report '
                'fills in as you record.'
          : 'Nothing recorded yet.';
    } else {
      final left = today.daysUntil(due!);
      icon = Icons.assignment_turned_in_outlined;
      if (left < 0) {
        color = scheme.tertiary;
        title = 'Report overdue';
        detail = 'It was due ${due!.toUs()}, 15 days after gather.';
      } else {
        title = 'Ready to sign';
        detail =
            'Due ${due!.toUs()} · ${Phrases.days(left)} left '
            '(15 days after gather, 43 CFR 4130.3-2(d)).';
      }
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(detail, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
