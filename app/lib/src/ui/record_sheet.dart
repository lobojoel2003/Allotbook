// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:aum/aum.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../data/models.dart';
import '../domain/phrases.dart';
import '../state/allotment_view.dart';
import 'theme.dart';
import 'widgets.dart';

/// Records a turn-in, move, take-off, loss or stray. Opened prefilled, so a
/// usual move is two taps: open, save.
class RecordSheet extends StatefulWidget {
  const RecordSheet({super.key, this.draft});

  /// An entry to start from. With an id, the sheet edits that entry.
  final Move? draft;

  static Future<void> show(BuildContext context, {Move? draft}) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => RecordSheet(draft: draft),
      );

  /// A turn-in of the permitted number into [pasture] on [date].
  static Move turnInDraft(
    AllotmentView view,
    Pasture pasture,
    CalendarDate date,
  ) {
    final classes = view.allotment.permittedClasses;
    final livestockClass = classes.isEmpty
        ? LivestockClass.pairs
        : classes.first;
    return Move(
      seasonId: view.season.id!,
      allotmentId: view.allotment.id!,
      date: date,
      type: UseEventType.turnIn,
      pastureId: pasture.id!,
      livestockClass: livestockClass,
      head: _permittedRemaining(view, livestockClass, date),
    );
  }

  /// Head of [livestockClass] the permit allows on [date], less what is on.
  static int _permittedRemaining(
    AllotmentView view,
    LivestockClass livestockClass,
    CalendarDate date,
  ) {
    final lines = view.allotment.lines.where(
      (l) => l.livestockClass == livestockClass,
    );
    var permitted = 0;
    for (final line in lines) {
      if (line.toSchedule().covers(date, view.year)) {
        permitted += line.livestockNumber;
      }
    }
    if (permitted == 0) {
      permitted = lines.fold(
        0,
        (m, l) => l.livestockNumber > m ? l.livestockNumber : m,
      );
    }
    final on = view.headOn
        .where((c) => c.livestockClass == livestockClass)
        .fold(0, (sum, c) => sum + c.head);
    final remaining = permitted - on;
    return remaining > 0 ? remaining : 1;
  }

  @override
  State<RecordSheet> createState() => _RecordSheetState();
}

class _RecordSheetState extends State<RecordSheet> {
  late Allotment _allotment;
  late UseEventType _type;
  late LivestockClass _class;
  int? _fromId;
  int? _toId;
  late CalendarDate _date;
  final _head = TextEditingController();
  final _note = TextEditingController();
  bool _headTouched = false;
  bool _showAllClasses = false;
  bool _saving = false;

  bool get _editing => widget.draft?.id != null;

  @override
  void initState() {
    super.initState();
    final state = AppScope.read(context);
    final draft = widget.draft;
    _allotment =
        state.allotmentById(draft?.allotmentId) ?? state.allotments.first;
    _date = draft?.date ?? state.today;
    if (draft != null) {
      _type = draft.type;
      _class = draft.livestockClass;
      _head.text = '${draft.head}';
      _note.text = draft.note;
      _headTouched = _editing;
      if (_needsFrom(_type)) {
        _fromId = draft.pastureId;
        _toId = draft.toPastureId;
      } else {
        _toId = draft.pastureId;
      }
    } else {
      _type = UseEventType.turnIn;
      final classes = _allotment.permittedClasses;
      _class = classes.isEmpty ? LivestockClass.pairs : classes.first;
      _prefill();
    }
  }

  @override
  void dispose() {
    _head.dispose();
    _note.dispose();
    super.dispose();
  }

  AllotmentView get _view => AppScope.read(context).viewFor(_allotment);

  static bool _needsFrom(UseEventType type) =>
      type != UseEventType.turnIn && type != UseEventType.strayIn;

  static bool _needsTo(UseEventType type) =>
      type == UseEventType.turnIn ||
      type == UseEventType.strayIn ||
      type == UseEventType.move;

  int get _headValue => int.tryParse(_head.text.trim()) ?? 0;

  int _headIn(int? pastureId) => pastureId == null
      ? 0
      : _view.headOf(pastureId, _class, _date, excludingId: widget.draft?.id);

  /// Picks pastures and a head count that make sense for the action.
  void _prefill() {
    final pastures = _allotment.activePastures;
    if (pastures.isEmpty) return;
    if (_needsFrom(_type)) {
      final fromHas = _headIn(_fromId);
      if (_fromId == null || fromHas == 0) {
        var best = pastures.first;
        var bestHead = _headIn(best.id);
        for (final p in pastures.skip(1)) {
          final head = _headIn(p.id);
          if (head > bestHead) {
            best = p;
            bestHead = head;
          }
        }
        _fromId = best.id;
      }
    }
    if (_type == UseEventType.move) {
      if (_toId == null || _toId == _fromId) {
        _toId = pastures
            .firstWhere(
              (p) => p.id != _fromId && _view.headIn(p).isEmpty,
              orElse: () => pastures.firstWhere(
                (p) => p.id != _fromId,
                orElse: () => pastures.first,
              ),
            )
            .id;
      }
    } else if (_needsTo(_type)) {
      _toId ??= pastures.first.id;
    }
    if (!_headTouched) {
      final head = switch (_type) {
        UseEventType.turnIn => RecordSheet._permittedRemaining(
          _view,
          _class,
          _date,
        ),
        UseEventType.move || UseEventType.takeOff => _headIn(_fromId),
        _ => 1,
      };
      _head.text = '${head < 1 ? 1 : head}';
    }
  }

  Move? _buildMove() {
    final head = _headValue;
    if (head <= 0) return null;
    final state = AppScope.read(context);
    final pastureId = _needsFrom(_type) ? _fromId : _toId;
    if (pastureId == null) return null;
    if (_type == UseEventType.move && (_toId == null || _toId == _fromId)) {
      return null;
    }
    return Move(
      id: widget.draft?.id,
      seasonId: state.season!.id!,
      allotmentId: _allotment.id!,
      date: _date,
      type: _type,
      pastureId: pastureId,
      toPastureId: _type == UseEventType.move ? _toId : null,
      livestockClass: _class,
      head: head,
      note: _note.text.trim(),
      createdAt: widget.draft?.createdAt,
    );
  }

  String _pastureName(int? id) => _allotment.pastureById(id)?.name ?? '…';

  Future<void> _save(Move move) async {
    setState(() => _saving = true);
    final state = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    await state.saveMove(move);
    navigator.pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Saved: ${Phrases.forMove(move, _pastureName)} '
            '${Phrases.when(move.date, state.today)}',
          ),
        ),
      );
  }

  Future<void> _delete() async {
    final move = widget.draft!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this entry?'),
        content: Text(Phrases.forMove(move, _pastureName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final navigator = Navigator.of(context);
    await AppScope.read(context).deleteMove(move);
    navigator.pop();
  }

  Future<void> _pickDate() async {
    final state = AppScope.read(context);
    final year = state.season!.grazingYear;
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.toDateTime(),
      firstDate: year.start.addDays(-60).toDateTime(),
      lastDate: year.end.toDateTime(),
    );
    if (picked != null) {
      setState(() {
        _date = CalendarDate.fromDateTime(picked);
        _prefill();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final move = _buildMove();
    final findings = move == null ? const <Finding>[] : _view.check(move);
    final blocked = findings.any((f) => f.severity == Severity.error);
    final warned = findings.any((f) => f.severity == Severity.warning);
    final pastures = _allotment.activePastures;
    final today = state.today;

    final classChoices = {
      ..._allotment.permittedClasses,
      ..._view.headOn.map((c) => c.livestockClass),
      _class,
      if (_showAllClasses || _allotment.permittedClasses.isEmpty)
        ...LivestockClass.values,
    }.toList();

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.94,
      ),
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 12, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _editing ? 'Edit entry' : 'Record',
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                  if (_editing)
                    IconButton(
                      tooltip: 'Delete entry',
                      onPressed: _delete,
                      icon: const Icon(Icons.delete_outline_rounded),
                    ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (state.allotments.length > 1 && !_editing) ...[
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final a in state.allotments)
                            ChoiceChip(
                              label: Text(a.name),
                              avatar: const Icon(Icons.landscape_outlined),
                              selected: a.id == _allotment.id,
                              onSelected: (_) => setState(() {
                                _allotment = a;
                                _fromId = null;
                                _toId = null;
                                final classes = a.permittedClasses;
                                if (classes.isNotEmpty) _class = classes.first;
                                _prefill();
                              }),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],
                    _TypeGrid(
                      selected: _type,
                      onSelected: (type) => setState(() {
                        _type = type;
                        if (!_editing) _headTouched = false;
                        _prefill();
                      }),
                    ),
                    const SizedBox(height: 18),
                    _FieldLabel('Livestock'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final c in classChoices)
                          ChoiceChip(
                            label: Text(c.label),
                            selected: c == _class,
                            onSelected: (_) => setState(() {
                              _class = c;
                              _prefill();
                            }),
                          ),
                        if (!_showAllClasses &&
                            _allotment.permittedClasses.isNotEmpty)
                          ActionChip(
                            label: const Text('Other…'),
                            onPressed: () =>
                                setState(() => _showAllClasses = true),
                          ),
                      ],
                    ),
                    if (_needsFrom(_type)) ...[
                      const SizedBox(height: 18),
                      _FieldLabel(
                        _type == UseEventType.move ? 'From' : 'Pasture',
                      ),
                      _PastureChoices(
                        pastures: pastures,
                        selected: _fromId,
                        countFor: (p) => _headIn(p.id),
                        unit: _class,
                        onSelected: (id) => setState(() {
                          _fromId = id;
                          if (_toId == id) _toId = null;
                          _prefill();
                        }),
                      ),
                    ],
                    if (_needsTo(_type)) ...[
                      const SizedBox(height: 18),
                      _FieldLabel(switch (_type) {
                        UseEventType.move => 'To',
                        UseEventType.strayIn => 'Found in',
                        _ => 'Into',
                      }),
                      _PastureChoices(
                        pastures: [
                          for (final p in pastures)
                            if (_type != UseEventType.move || p.id != _fromId)
                              p,
                        ],
                        selected: _toId,
                        countFor: (p) => _headIn(p.id),
                        unit: _class,
                        onSelected: (id) => setState(() => _toId = id),
                      ),
                    ],
                    const SizedBox(height: 18),
                    _FieldLabel('Head'),
                    _HeadInput(
                      controller: _head,
                      unit: _class,
                      onChanged: () => setState(() => _headTouched = true),
                    ),
                    if (_needsFrom(_type) && _headIn(_fromId) > 0) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          ActionChip(
                            label: Text(
                              'All ${_class.count(_headIn(_fromId))}',
                            ),
                            onPressed: () => setState(() {
                              _head.text = '${_headIn(_fromId)}';
                              _headTouched = true;
                            }),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 18),
                    _FieldLabel('Date'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Today'),
                          selected: _date == today,
                          onSelected: (_) => setState(() {
                            _date = today;
                            _prefill();
                          }),
                        ),
                        ChoiceChip(
                          label: const Text('Yesterday'),
                          selected: _date == today.addDays(-1),
                          onSelected: (_) => setState(() {
                            _date = today.addDays(-1);
                            _prefill();
                          }),
                        ),
                        ChoiceChip(
                          avatar: const Icon(Icons.event_rounded),
                          label: Text(
                            _date == today || _date == today.addDays(-1)
                                ? 'Other date'
                                : Phrases.shortDate(_date, today),
                          ),
                          selected:
                              _date != today && _date != today.addDays(-1),
                          onSelected: (_) => _pickDate(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: _note,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Note (optional)',
                        hintText: switch (_type) {
                          UseEventType.loss => 'Cause, e.g. larkspur',
                          UseEventType.strayIn => 'Where they were found',
                          UseEventType.strayOut => 'Last seen',
                          _ => 'Anything BLM should know',
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  border: Border(top: BorderSide(color: scheme.outlineVariant)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // What will be saved, and what the permit says about it,
                    // stay in view right above the button.
                    if (move != null) ...[
                      _Preview(
                        sentence: Phrases.forMove(move, _pastureName),
                        when: Phrases.when(move.date, today),
                      ),
                      const SizedBox(height: 8),
                      if (findings.isEmpty)
                        const FindingTile(
                          Finding(
                            FindingCode.reportDue,
                            Severity.info,
                            'Within your permit.',
                          ),
                          dense: true,
                        ),
                      for (final finding in findings) ...[
                        FindingTile(finding, dense: true),
                        if (finding != findings.last) const SizedBox(height: 6),
                      ],
                      const SizedBox(height: 10),
                    ],
                    FilledButton.icon(
                      onPressed: move == null || blocked || _saving
                          ? null
                          : () => _save(move),
                      style: FilledButton.styleFrom(
                        backgroundColor: warned ? Palette.redRock : null,
                        minimumSize: const Size.fromHeight(56),
                      ),
                      icon: Icon(
                        warned
                            ? Icons.warning_amber_rounded
                            : Icons.check_rounded,
                      ),
                      label: Text(
                        blocked
                            ? 'Fix the entry to save'
                            : warned
                            ? 'Save anyway'
                            : 'Save',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _TypeGrid extends StatelessWidget {
  const _TypeGrid({required this.selected, required this.onSelected});

  final UseEventType selected;
  final ValueChanged<UseEventType> onSelected;

  static const _rows = [
    [UseEventType.turnIn, UseEventType.move, UseEventType.takeOff],
    [UseEventType.loss, UseEventType.strayIn, UseEventType.strayOut],
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final (i, row) in _rows.indexed) ...[
          if (i > 0) const SizedBox(height: 8),
          Row(
            children: [
              for (final (j, type) in row.indexed) ...[
                if (j > 0) const SizedBox(width: 8),
                Expanded(
                  child: _TypeTile(
                    type: type,
                    selected: type == selected,
                    onTap: () => onSelected(type),
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _TypeTile extends StatelessWidget {
  const _TypeTile({
    required this.type,
    required this.selected,
    required this.onTap,
  });

  final UseEventType type;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = selected ? scheme.onPrimary : scheme.onSurface;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? scheme.primary : scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? scheme.primary : scheme.outlineVariant,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              children: [
                Icon(EntryIcon.iconFor(type), color: fg, size: 22),
                const SizedBox(height: 4),
                Text(
                  Phrases.action(type),
                  style: theme.textTheme.labelLarge?.copyWith(color: fg),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PastureChoices extends StatelessWidget {
  const _PastureChoices({
    required this.pastures,
    required this.selected,
    required this.countFor,
    required this.unit,
    required this.onSelected,
  });

  final List<Pasture> pastures;
  final int? selected;
  final int Function(Pasture) countFor;
  final LivestockClass unit;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    if (pastures.isEmpty) {
      return const Text('Add pastures to this allotment in the permit.');
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final p in pastures)
          ChoiceChip(
            label: Text(
              countFor(p) > 0 ? '${p.name} · ${countFor(p)}' : p.name,
            ),
            selected: p.id == selected,
            onSelected: (_) => onSelected(p.id!),
          ),
      ],
    );
  }
}

class _HeadInput extends StatelessWidget {
  const _HeadInput({
    required this.controller,
    required this.unit,
    required this.onChanged,
  });

  final TextEditingController controller;
  final LivestockClass unit;
  final VoidCallback onChanged;

  void _step(int delta) {
    final value = (int.tryParse(controller.text) ?? 0) + delta;
    controller.text = '${value < 1 ? 1 : value}';
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final head = int.tryParse(controller.text) ?? 0;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          IconButton.filledTonal(
            tooltip: 'One fewer',
            onPressed: () => _step(-1),
            icon: const Icon(Icons.remove_rounded),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: controller,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  onChanged: (_) => onChanged(),
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                  ),
                  decoration: const InputDecoration(
                    isDense: true,
                    filled: false,
                    contentPadding: EdgeInsets.zero,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
                Text(
                  head == 1 ? unit.singular : unit.plural,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton.filledTonal(
            tooltip: 'One more',
            onPressed: () => _step(1),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.sentence, required this.when});

  final String sentence;
  final String when;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.25)),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: '$sentence '),
            TextSpan(
              text: when,
              style: TextStyle(color: scheme.primary),
            ),
          ],
        ),
        style: theme.textTheme.titleLarge?.copyWith(height: 1.3),
      ),
    );
  }
}
