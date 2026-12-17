// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:aum/aum.dart';
import 'package:flutter/foundation.dart';

import '../data/demo_data.dart';
import '../data/models.dart';
import '../data/repository.dart';
import 'allotment_view.dart';

/// Everything the screens show, loaded from the [Repository].
class AppState extends ChangeNotifier {
  AppState(this.repository, {CalendarDate Function()? clock})
    : _clock = clock ?? CalendarDate.today;

  final Repository repository;
  final CalendarDate Function() _clock;

  bool _loading = true;
  Permit? _permit;
  List<Allotment> _allotments = const [];
  Season? _season;
  List<Move> _moves = const [];
  List<int> _years = const [];
  final Map<int, AllotmentView> _views = {};

  bool get loading => _loading;
  Permit? get permit => _permit;
  List<Allotment> get allotments => _allotments;
  Season? get season => _season;
  List<Move> get moves => _moves;

  /// Grazing years with records, newest first, always including this one.
  List<int> get years => _years;
  CalendarDate get today => _clock();

  /// The grazing year that contains today.
  GrazingYear get currentYear => GrazingYear.containing(today);

  Future<void> load() async {
    _loading = true;
    _permit = await repository.loadPermit();
    if (_permit != null) {
      _allotments = await repository.loadAllotments(_permit!.id!);
      await _openSeason(_season?.year ?? currentYear.year);
    } else {
      _allotments = const [];
      _season = null;
      _moves = const [];
      _years = const [];
    }
    _views.clear();
    _loading = false;
    notifyListeners();
  }

  Future<void> _openSeason(int year) async {
    final permitId = _permit!.id!;
    _season = await repository.seasonFor(permitId, year);
    _moves = await repository.loadMoves(_season!.id!);
    final years = {
      ...await repository.seasonYears(permitId),
      currentYear.year,
    }.toList()..sort((a, b) => b.compareTo(a));
    _years = years;
  }

  Future<void> selectYear(int year) async {
    await _openSeason(year);
    _views.clear();
    notifyListeners();
  }

  /// The season view for [allotment], cached until the log changes.
  AllotmentView viewFor(Allotment allotment) => _views.putIfAbsent(
    allotment.id!,
    () => AllotmentView(
      allotment: allotment,
      season: _season!,
      moves: _moves.where((m) => m.allotmentId == allotment.id).toList(),
      today: today,
    ),
  );

  Allotment? allotmentById(int? id) {
    for (final allotment in _allotments) {
      if (allotment.id == id) return allotment;
    }
    return null;
  }

  // ------------------------------------------------------------------- log

  Future<Move> saveMove(Move move) async {
    final saved = await repository.saveMove(move);
    _moves = await repository.loadMoves(_season!.id!);
    _views.remove(move.allotmentId);
    notifyListeners();
    return saved;
  }

  Future<void> deleteMove(Move move) async {
    await repository.deleteMove(move.id!);
    _moves = await repository.loadMoves(_season!.id!);
    _views.remove(move.allotmentId);
    notifyListeners();
  }

  // ---------------------------------------------------------------- permit

  Future<void> savePermit(Permit permit, List<Allotment> allotments) async {
    final saved = await repository.savePermit(permit);
    await repository.saveAllotments(saved.id!, allotments);
    _season = null;
    await load();
  }

  Future<void> setSeasonFee(double? fee) async {
    await repository.setSeasonFee(_season!.id!, fee);
    _season = await repository.seasonFor(_permit!.id!, _season!.year);
    notifyListeners();
  }

  Future<String> remarksFor(Allotment allotment) =>
      repository.loadRemarks(_season!.id!, allotment.id!);

  Future<void> saveRemarks(Allotment allotment, String remarks) =>
      repository.saveRemarks(_season!.id!, allotment.id!, remarks);

  // ---------------------------------------------------------------- backup

  Future<Map<String, Object?>> exportBackup() => repository.exportBackup();

  Future<void> importBackup(Map<String, Object?> backup) async {
    await repository.importBackup(backup);
    _season = null;
    await load();
  }

  /// Fills the app with a sample permit and season.
  Future<void> loadSample() async {
    await repository.clear();
    await DemoData.write(repository, today: today);
    _season = null;
    await load();
  }

  /// Deletes every record.
  Future<void> eraseAll() async {
    await repository.clear();
    _season = null;
    await load();
  }
}
