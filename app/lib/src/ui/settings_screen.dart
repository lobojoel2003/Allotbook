// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: GPL-3.0-or-later

import 'dart:convert';

import 'package:aum/aum.dart';
import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../app.dart';
import '../domain/phrases.dart';
import '../report/pdf_service.dart';
import 'permit_editor_screen.dart';
import 'widgets.dart';

/// Permit, fee, backups, and about.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _version = '';

  @override
  void initState() {
    super.initState();
    AppInfo.version().then((v) {
      if (mounted) setState(() => _version = v);
    });
  }

  Future<void> _editFee() async {
    final state = AppScope.read(context);
    final season = state.season!;
    final published = feeForYear(season.year);
    final controller = TextEditingController(
      text: season.fee?.toStringAsFixed(2) ?? '',
    );
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Grazing fee, ${season.year}'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            prefixText: '\$ ',
            suffixText: 'per AUM',
            helperText: published == null
                ? 'No published fee known for ${season.year}.'
                : 'Leave empty to use the published '
                      '${Phrases.money(published)}.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result == null) return;
    final value = double.tryParse(result.trim());
    await state.setSeasonFee(value);
  }

  Future<void> _export() async {
    final state = AppScope.read(context);
    final data = await state.exportBackup();
    final json = const JsonEncoder.withIndent('  ').convert(data);
    final name = 'allotbook-backup-${state.today.toIso()}.json';
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            utf8.encode(json),
            mimeType: 'application/json',
            name: name,
          ),
        ],
        fileNameOverrides: [name],
        subject: 'Allotbook backup',
      ),
    );
    if (mounted && result.status == ShareResultStatus.success) {
      showMessage(context, 'Backup shared.');
    }
  }

  Future<void> _import() async {
    final state = AppScope.read(context);
    const group = XTypeGroup(
      label: 'Allotbook backup',
      extensions: ['json'],
      mimeTypes: ['application/json'],
      uniformTypeIdentifiers: ['public.json'],
    );
    final file = await openFile(acceptedTypeGroups: [group]);
    if (file == null || !mounted) return;
    final confirmed = await _confirm(
      'Replace everything with this backup?',
      'Your current permit and records on this phone will be replaced.',
      'Replace',
    );
    if (!confirmed) return;
    try {
      final data = jsonDecode(await file.readAsString());
      await state.importBackup(Map<String, Object?>.from(data as Map));
      if (mounted) showMessage(context, 'Backup restored.');
    } on Object catch (error) {
      if (mounted) {
        showMessage(
          context,
          error is FormatException ? error.message : 'Could not read the file.',
        );
      }
    }
  }

  Future<bool> _confirm(String title, String body, String action) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final season = state.season;
    final permit = state.permit;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          const SectionLabel('Permit'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.badge_outlined),
                  title: Text(permit?.operatorName ?? ''),
                  subtitle: Text(
                    'Authorization ${permit?.authorizationNumber ?? ''} · '
                    '${state.allotments.length} '
                    '${state.allotments.length == 1 ? 'allotment' : 'allotments'}',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const PermitEditorScreen(),
                    ),
                  ),
                ),
                if (season != null) ...[
                  const Divider(indent: 16, endIndent: 16),
                  ListTile(
                    leading: const Icon(Icons.payments_outlined),
                    title: Text('Grazing fee, ${season.year}'),
                    subtitle: Text(
                      season.feePerAum == null
                          ? 'Not set'
                          : '${Phrases.money(season.feePerAum!)} per AUM'
                                '${season.fee == null ? ' (published)' : ' (yours)'}',
                    ),
                    trailing: const Icon(Icons.edit_outlined),
                    onTap: _editFee,
                  ),
                ],
              ],
            ),
          ),
          const SectionLabel('Your data'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.upload_file_outlined),
                  title: const Text('Export backup'),
                  subtitle: const Text(
                    'Save a copy somewhere other than this phone.',
                  ),
                  onTap: _export,
                ),
                const Divider(indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.restore_page_outlined),
                  title: const Text('Restore backup'),
                  onTap: _import,
                ),
                const Divider(indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.science_outlined),
                  title: const Text('Load sample permit'),
                  subtitle: const Text('Replaces your records with a demo.'),
                  onTap: () async {
                    final navigator = Navigator.of(context);
                    if (await _confirm(
                      'Load the sample permit?',
                      'Your permit and records on this phone will be '
                          'replaced with sample data.',
                      'Load sample',
                    )) {
                      await state.loadSample();
                      navigator.pop();
                    }
                  },
                ),
                const Divider(indent: 16, endIndent: 16),
                ListTile(
                  leading: Icon(
                    Icons.delete_forever_outlined,
                    color: theme.colorScheme.error,
                  ),
                  title: Text(
                    'Erase everything',
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                  onTap: () async {
                    final navigator = Navigator.of(context);
                    if (await _confirm(
                      'Erase everything?',
                      'This deletes your permit and every record on this '
                          'phone. Export a backup first if you need one.',
                      'Erase',
                    )) {
                      await state.eraseAll();
                      navigator.popUntil((route) => route.isFirst);
                    }
                  },
                ),
              ],
            ),
          ),
          const SectionLabel('About'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.menu_book_rounded),
                  title: const Text('Allotbook'),
                  subtitle: Text(
                    'Version $_version\n'
                    'Records stay on this phone. Nothing is uploaded.',
                  ),
                  isThreeLine: true,
                ),
                const Divider(indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.gavel_outlined),
                  title: const Text('Licenses'),
                  subtitle: const Text(
                    'App: GPL-3.0 · AUM library: Apache-2.0',
                  ),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: 'Allotbook',
                    applicationVersion: _version,
                    applicationLegalese:
                        'Copyright 2026 The Allotbook Authors.\n'
                        'Allotbook is not affiliated with the Bureau of Land '
                        'Management. Check every report before you sign it.',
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
