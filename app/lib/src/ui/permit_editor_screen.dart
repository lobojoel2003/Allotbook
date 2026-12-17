// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:aum/aum.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../data/models.dart';
import '../domain/phrases.dart';
import 'widgets.dart';

/// Enter the permit once: operator, allotments, pastures and schedule.
class PermitEditorScreen extends StatefulWidget {
  const PermitEditorScreen({super.key});

  @override
  State<PermitEditorScreen> createState() => _PermitEditorScreenState();
}

class _AllotmentDraft {
  _AllotmentDraft.from(Allotment a)
    : id = a.id,
      name = TextEditingController(text: a.name),
      number = TextEditingController(text: a.number),
      percent = TextEditingController(
        text: Phrases.percent(a.percentPublicLand).replaceAll('%', ''),
      ),
      pastures = [...a.pastures],
      lines = [...a.lines];

  _AllotmentDraft.empty()
    : id = null,
      name = TextEditingController(),
      number = TextEditingController(),
      percent = TextEditingController(text: '100'),
      pastures = [],
      lines = [];

  final int? id;
  final TextEditingController name;
  final TextEditingController number;
  final TextEditingController percent;
  final List<Pasture> pastures;
  final List<PermitLine> lines;

  double get percentValue =>
      (double.tryParse(percent.text.trim()) ?? 100).clamp(0, 100).toDouble();

  Allotment toAllotment() => Allotment(
    id: id,
    name: name.text.trim(),
    number: number.text.trim(),
    percentPublicLand: percentValue,
    pastures: pastures,
    lines: lines,
  );

  void dispose() {
    name.dispose();
    number.dispose();
    percent.dispose();
  }
}

class _PermitEditorScreenState extends State<PermitEditorScreen> {
  final _operator = TextEditingController();
  final _authorization = TextEditingController();
  final _office = TextEditingController();
  final _address = TextEditingController();
  final List<_AllotmentDraft> _allotments = [];
  bool _saving = false;
  int? _permitId;

  @override
  void initState() {
    super.initState();
    final state = AppScope.read(context);
    final permit = state.permit;
    if (permit != null) {
      _permitId = permit.id;
      _operator.text = permit.operatorName;
      _authorization.text = permit.authorizationNumber;
      _office.text = permit.fieldOffice;
      _address.text = permit.address;
      _allotments.addAll(state.allotments.map(_AllotmentDraft.from));
    }
    if (_allotments.isEmpty) _allotments.add(_AllotmentDraft.empty());
  }

  @override
  void dispose() {
    for (final c in [_operator, _authorization, _office, _address]) {
      c.dispose();
    }
    for (final a in _allotments) {
      a.dispose();
    }
    super.dispose();
  }

  GrazingYear get _year =>
      AppScope.read(context).season?.grazingYear ??
      AppScope.read(context).currentYear;

  String? _problem() {
    if (_operator.text.trim().isEmpty) return 'Enter the operator name.';
    if (_authorization.text.trim().isEmpty) {
      return 'Enter the authorization number from the permit.';
    }
    for (final (i, a) in _allotments.indexed) {
      final label = a.name.text.trim().isEmpty
          ? 'allotment ${i + 1}'
          : a.name.text.trim();
      if (a.name.text.trim().isEmpty) return 'Name allotment ${i + 1}.';
      if (a.pastures.where((p) => !p.archived).isEmpty) {
        return 'Add at least one pasture to $label.';
      }
      if (a.lines.isEmpty) return 'Add the permitted use for $label.';
    }
    return null;
  }

  Future<void> _save() async {
    final problem = _problem();
    if (problem != null) {
      showMessage(context, problem);
      return;
    }
    setState(() => _saving = true);
    final state = AppScope.read(context);
    final navigator = Navigator.of(context);
    await state.savePermit(
      Permit(
        id: _permitId,
        operatorName: _operator.text.trim(),
        authorizationNumber: _authorization.text.trim(),
        fieldOffice: _office.text.trim(),
        address: _address.text.trim(),
      ),
      [for (final a in _allotments) a.toAllotment()],
    );
    if (!mounted) return;
    navigator.popUntil((route) => route.isFirst);
  }

  Future<String?> _askText(String title, {String initial = ''}) {
    final controller = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          onSubmitted: (value) => Navigator.pop(context, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _addPasture(_AllotmentDraft a) async {
    final name = (await _askText('Pasture name'))?.trim();
    if (name == null || name.isEmpty) return;
    setState(() => a.pastures.add(Pasture(name: name)));
  }

  Future<void> _renamePasture(_AllotmentDraft a, int index) async {
    final pasture = a.pastures[index];
    final name = (await _askText(
      'Rename pasture',
      initial: pasture.name,
    ))?.trim();
    if (name == null || name.isEmpty) return;
    setState(() => a.pastures[index] = pasture.copyWith(name: name));
  }

  Future<void> _editLine(_AllotmentDraft a, [int? index]) async {
    final result = await showDialog<_LineResult>(
      context: context,
      builder: (_) => _LineDialog(
        line: index == null ? null : a.lines[index],
        defaultPercent: a.percentValue,
        year: _year,
      ),
    );
    if (result == null) return;
    setState(() {
      if (result.delete) {
        a.lines.removeAt(index!);
      } else if (index == null) {
        a.lines.add(result.line!);
      } else {
        a.lines[index] = result.line!;
      }
    });
  }

  bool _hasRecords(_AllotmentDraft a) =>
      a.id != null &&
      AppScope.read(context).moves.any((m) => m.allotmentId == a.id);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final year = _year;
    return Scaffold(
      appBar: AppBar(
        title: Text(_permitId == null ? 'Your permit' : 'Edit permit'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: const Text('Save'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
        children: [
          Text(
            'Copy these from your grazing permit or lease. You only enter '
            'them once.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SectionLabel('Operator'),
          TextField(
            controller: _operator,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Operator name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _authorization,
            decoration: const InputDecoration(
              labelText: 'Authorization number',
              hintText: 'Permit or lease number',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _office,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'BLM field office'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _address,
            minLines: 1,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Mailing address'),
          ),
          for (final (i, a) in _allotments.indexed) ...[
            SectionLabel(
              'Allotment ${i + 1}',
              trailing: _allotments.length > 1
                  ? IconButton(
                      tooltip: 'Remove allotment',
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () {
                        if (_hasRecords(a)) {
                          showMessage(
                            context,
                            'This allotment has entries in your log. '
                            'Delete them first.',
                          );
                          return;
                        }
                        setState(() => _allotments.removeAt(i).dispose());
                      },
                    )
                  : null,
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: a.name,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'Allotment name',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: a.number,
                            decoration: const InputDecoration(
                              labelText: 'Number',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: a.percent,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Percent public land',
                        suffixText: '%',
                        helperText: 'Used to work out AUMs of actual use.',
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text('Pastures', style: theme.textTheme.titleSmall),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final (j, p) in a.pastures.indexed)
                          if (!p.archived)
                            InputChip(
                              label: Text(p.name),
                              onPressed: () => _renamePasture(a, j),
                              onDeleted: () =>
                                  setState(() => a.pastures.removeAt(j)),
                            ),
                        ActionChip(
                          avatar: const Icon(Icons.add_rounded),
                          label: const Text('Add pasture'),
                          onPressed: () => _addPasture(a),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Permitted use',
                            style: theme.textTheme.titleSmall,
                          ),
                        ),
                        if (a.lines.isNotEmpty)
                          Text(
                            '${aumText(a.toAllotment().schedule.permittedAums(year))} '
                            'AUMs in ${year.year}',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: scheme.primary,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    for (final (j, line) in a.lines.indexed)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          '${line.livestockNumber} '
                          '${line.livestockClass.label.toLowerCase()}',
                        ),
                        subtitle: Text(
                          '${line.begin} – ${line.end} · '
                          '${Phrases.percent(line.percentPublicLand)} PL · '
                          '${line.typeOfUse.label}',
                        ),
                        trailing: Text(
                          '${aumText(line.toSchedule().aumsIn(year))} AUMs',
                          style: theme.textTheme.titleSmall,
                        ),
                        onTap: () => _editLine(a, j),
                      ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => _editLine(a),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Add schedule line'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () =>
                setState(() => _allotments.add(_AllotmentDraft.empty())),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add another allotment'),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: const Text('Save permit'),
          ),
        ],
      ),
    );
  }
}

class _LineResult {
  const _LineResult.save(this.line) : delete = false;
  const _LineResult.delete() : line = null, delete = true;

  final PermitLine? line;
  final bool delete;
}

class _LineDialog extends StatefulWidget {
  const _LineDialog({
    required this.line,
    required this.defaultPercent,
    required this.year,
  });

  final PermitLine? line;
  final double defaultPercent;
  final GrazingYear year;

  @override
  State<_LineDialog> createState() => _LineDialogState();
}

class _LineDialogState extends State<_LineDialog> {
  late final TextEditingController _number;
  late final TextEditingController _begin;
  late final TextEditingController _end;
  late final TextEditingController _percent;
  late LivestockClass _class;
  late TypeOfUse _type;

  @override
  void initState() {
    super.initState();
    final line = widget.line;
    _number = TextEditingController(text: '${line?.livestockNumber ?? ''}');
    _begin = TextEditingController(text: line?.begin.toString() ?? '');
    _end = TextEditingController(text: line?.end.toString() ?? '');
    _percent = TextEditingController(
      text: Phrases.percent(line?.percentPublicLand ?? widget.defaultPercent)
          .replaceAll('%', ''),
    );
    _class = line?.livestockClass ?? LivestockClass.pairs;
    _type = line?.typeOfUse ?? TypeOfUse.active;
  }

  @override
  void dispose() {
    for (final c in [_number, _begin, _end, _percent]) {
      c.dispose();
    }
    super.dispose();
  }

  PermitLine? _line() {
    final number = int.tryParse(_number.text.trim());
    final percent = double.tryParse(_percent.text.trim());
    MonthDay? parse(String text) {
      try {
        return MonthDay.parse(text);
      } on Object {
        return null;
      }
    }

    final begin = parse(_begin.text);
    final end = parse(_end.text);
    if (number == null ||
        number < 0 ||
        begin == null ||
        end == null ||
        percent == null ||
        percent < 0 ||
        percent > 100) {
      return null;
    }
    return PermitLine(
      id: widget.line?.id,
      livestockNumber: number,
      livestockClass: _class,
      begin: begin,
      end: end,
      percentPublicLand: percent,
      typeOfUse: _type,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = _line();
    final dateFormat = [
      FilteringTextInputFormatter.allow(RegExp(r'[0-9/]')),
      LengthLimitingTextInputFormatter(5),
    ];
    return AlertDialog(
      title: Text(widget.line == null ? 'Schedule line' : 'Edit line'),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _number,
            autofocus: widget.line == null,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(labelText: 'Number'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<LivestockClass>(
            initialValue: _class,
            decoration: const InputDecoration(labelText: 'Kind or class'),
            items: [
              for (final c in LivestockClass.values)
                DropdownMenuItem(
                  value: c,
                  child: Text('${c.label} (${c.kind.label})'),
                ),
            ],
            onChanged: (c) => setState(() => _class = c ?? _class),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _begin,
                  keyboardType: TextInputType.datetime,
                  inputFormatters: dateFormat,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Begin',
                    hintText: 'MM/DD',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _end,
                  keyboardType: TextInputType.datetime,
                  inputFormatters: dateFormat,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'End',
                    hintText: 'MM/DD',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _percent,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Public land',
              suffixText: '%',
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<TypeOfUse>(
            initialValue: _type,
            decoration: const InputDecoration(labelText: 'Type of use'),
            items: [
              for (final t in TypeOfUse.values)
                DropdownMenuItem(value: t, child: Text(t.label)),
            ],
            onChanged: (t) => setState(() => _type = t ?? _type),
          ),
          const SizedBox(height: 16),
          Text(
            line == null
                ? 'Fill in every field to see the AUMs.'
                : '${line.toSchedule().daysIn(widget.year)} days · '
                      '${aumText(line.toSchedule().aumsIn(widget.year))} AUMs '
                      'in ${widget.year.year}',
            style: theme.textTheme.titleMedium?.copyWith(
              color: line == null
                  ? theme.colorScheme.onSurfaceVariant
                  : theme.colorScheme.primary,
            ),
          ),
        ],
      ),
      actions: [
        if (widget.line != null)
          TextButton(
            onPressed: () => Navigator.pop(context, const _LineResult.delete()),
            child: const Text('Delete'),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: line == null
              ? null
              : () => Navigator.pop(context, _LineResult.save(line)),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
