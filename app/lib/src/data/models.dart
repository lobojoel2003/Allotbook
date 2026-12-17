// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:aum/aum.dart';

/// Livestock as ranchers count them. Each class bills as its [kind].
enum LivestockClass {
  pairs(LivestockKind.cattle, 'pair', 'pairs', 'Cow/calf pairs'),
  cows(LivestockKind.cattle, 'cow', 'cows', 'Dry cows'),
  yearlings(LivestockKind.cattle, 'yearling', 'yearlings', 'Yearlings'),
  bulls(LivestockKind.cattle, 'bull', 'bulls', 'Bulls'),
  ewes(LivestockKind.sheep, 'ewe', 'ewes', 'Ewes with lambs'),
  sheep(LivestockKind.sheep, 'sheep', 'sheep', 'Dry sheep'),
  horses(LivestockKind.horse, 'horse', 'horses', 'Horses'),
  goats(LivestockKind.goat, 'goat', 'goats', 'Goats'),
  bison(LivestockKind.bison, 'bison', 'bison', 'Bison'),
  burros(LivestockKind.burro, 'burro', 'burros', 'Burros'),
  mules(LivestockKind.mule, 'mule', 'mules', 'Mules');

  const LivestockClass(this.kind, this.singular, this.plural, this.label);

  final LivestockKind kind;
  final String singular;
  final String plural;
  final String label;

  /// "1 pair", "142 pairs".
  String count(int head) => '$head ${head == 1 ? singular : plural}';

  /// The class a schedule line of [kind] defaults to.
  static LivestockClass defaultFor(LivestockKind kind) =>
      values.firstWhere((c) => c.kind == kind);

  static LivestockClass byName(String name) =>
      values.firstWhere((c) => c.name == name, orElse: () => pairs);
}

/// The operator and their grazing authorization.
class Permit {
  const Permit({
    this.id,
    required this.operatorName,
    required this.authorizationNumber,
    this.fieldOffice = '',
    this.address = '',
  });

  factory Permit.fromMap(Map<String, Object?> map) => Permit(
    id: map['id'] as int?,
    operatorName: map['operator_name'] as String? ?? '',
    authorizationNumber: map['authorization_number'] as String? ?? '',
    fieldOffice: map['field_office'] as String? ?? '',
    address: map['address'] as String? ?? '',
  );

  final int? id;
  final String operatorName;
  final String authorizationNumber;
  final String fieldOffice;
  final String address;

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'operator_name': operatorName,
    'authorization_number': authorizationNumber,
    'field_office': fieldOffice,
    'address': address,
  };

  Permit copyWith({
    int? id,
    String? operatorName,
    String? authorizationNumber,
    String? fieldOffice,
    String? address,
  }) => Permit(
    id: id ?? this.id,
    operatorName: operatorName ?? this.operatorName,
    authorizationNumber: authorizationNumber ?? this.authorizationNumber,
    fieldOffice: fieldOffice ?? this.fieldOffice,
    address: address ?? this.address,
  );
}

/// A pasture inside an allotment.
class Pasture {
  const Pasture({
    this.id,
    this.allotmentId,
    required this.name,
    this.sort = 0,
    this.archived = false,
  });

  factory Pasture.fromMap(Map<String, Object?> map) => Pasture(
    id: map['id'] as int?,
    allotmentId: map['allotment_id'] as int?,
    name: map['name'] as String? ?? '',
    sort: map['sort'] as int? ?? 0,
    archived: (map['archived'] as int? ?? 0) == 1,
  );

  final int? id;
  final int? allotmentId;
  final String name;
  final int sort;

  /// Removed from the permit but kept because records point at it.
  final bool archived;

  /// The key this pasture has in the AUM library's events.
  String get key => 'p$id';

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'allotment_id': allotmentId,
    'name': name,
    'sort': sort,
    'archived': archived ? 1 : 0,
  };

  Pasture copyWith({
    int? id,
    int? allotmentId,
    String? name,
    int? sort,
    bool? archived,
  }) => Pasture(
    id: id ?? this.id,
    allotmentId: allotmentId ?? this.allotmentId,
    name: name ?? this.name,
    sort: sort ?? this.sort,
    archived: archived ?? this.archived,
  );
}

/// One line of the permit's schedule for an allotment.
class PermitLine {
  const PermitLine({
    this.id,
    this.allotmentId,
    required this.livestockNumber,
    required this.livestockClass,
    required this.begin,
    required this.end,
    this.percentPublicLand = 100,
    this.typeOfUse = TypeOfUse.active,
    this.sort = 0,
  });

  factory PermitLine.fromMap(Map<String, Object?> map) => PermitLine(
    id: map['id'] as int?,
    allotmentId: map['allotment_id'] as int?,
    livestockNumber: map['livestock_number'] as int? ?? 0,
    livestockClass: LivestockClass.byName(map['livestock_class'] as String),
    begin: MonthDay.parse(map['begin_md'] as String),
    end: MonthDay.parse(map['end_md'] as String),
    percentPublicLand: (map['percent_public_land'] as num?)?.toDouble() ?? 100,
    typeOfUse: TypeOfUse.parse(map['type_of_use'] as String? ?? 'A'),
    sort: map['sort'] as int? ?? 0,
  );

  final int? id;
  final int? allotmentId;
  final int livestockNumber;
  final LivestockClass livestockClass;
  final MonthDay begin;
  final MonthDay end;
  final double percentPublicLand;
  final TypeOfUse typeOfUse;
  final int sort;

  LivestockKind get kind => livestockClass.kind;

  ScheduleLine toSchedule() => ScheduleLine(
    livestockNumber: livestockNumber,
    kind: kind,
    begin: begin,
    end: end,
    percentPublicLand: percentPublicLand,
    typeOfUse: typeOfUse,
  );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'allotment_id': allotmentId,
    'livestock_number': livestockNumber,
    'livestock_class': livestockClass.name,
    'begin_md': begin.toString(),
    'end_md': end.toString(),
    'percent_public_land': percentPublicLand,
    'type_of_use': typeOfUse.code,
    'sort': sort,
  };

  PermitLine copyWith({
    int? id,
    int? allotmentId,
    int? livestockNumber,
    LivestockClass? livestockClass,
    MonthDay? begin,
    MonthDay? end,
    double? percentPublicLand,
    TypeOfUse? typeOfUse,
    int? sort,
  }) => PermitLine(
    id: id ?? this.id,
    allotmentId: allotmentId ?? this.allotmentId,
    livestockNumber: livestockNumber ?? this.livestockNumber,
    livestockClass: livestockClass ?? this.livestockClass,
    begin: begin ?? this.begin,
    end: end ?? this.end,
    percentPublicLand: percentPublicLand ?? this.percentPublicLand,
    typeOfUse: typeOfUse ?? this.typeOfUse,
    sort: sort ?? this.sort,
  );
}

/// An allotment with its pastures and schedule.
class Allotment {
  const Allotment({
    this.id,
    this.permitId,
    required this.name,
    this.number = '',
    this.percentPublicLand = 100,
    this.sort = 0,
    this.pastures = const [],
    this.lines = const [],
  });

  factory Allotment.fromMap(
    Map<String, Object?> map, {
    List<Pasture> pastures = const [],
    List<PermitLine> lines = const [],
  }) => Allotment(
    id: map['id'] as int?,
    permitId: map['permit_id'] as int?,
    name: map['name'] as String? ?? '',
    number: map['number'] as String? ?? '',
    percentPublicLand: (map['percent_public_land'] as num?)?.toDouble() ?? 100,
    sort: map['sort'] as int? ?? 0,
    pastures: pastures,
    lines: lines,
  );

  final int? id;
  final int? permitId;
  final String name;
  final String number;

  /// Percent public land used for actual-use AUMs.
  final double percentPublicLand;
  final int sort;
  final List<Pasture> pastures;
  final List<PermitLine> lines;

  /// Pastures still on the permit.
  List<Pasture> get activePastures =>
      pastures.where((p) => !p.archived).toList();

  /// "Bench #05012".
  String get title => number.isEmpty ? name : '$name #$number';

  AllotmentSchedule get schedule =>
      AllotmentSchedule(lines.map((l) => l.toSchedule()));

  /// Classes named in the schedule, most head first.
  List<LivestockClass> get permittedClasses {
    final sorted = [...lines]
      ..sort((a, b) => b.livestockNumber.compareTo(a.livestockNumber));
    return {for (final line in sorted) line.livestockClass}.toList();
  }

  Pasture? pastureById(int? id) {
    for (final pasture in pastures) {
      if (pasture.id == id) return pasture;
    }
    return null;
  }

  Pasture? pastureByKey(String key) {
    for (final pasture in pastures) {
      if (pasture.key == key) return pasture;
    }
    return null;
  }

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'permit_id': permitId,
    'name': name,
    'number': number,
    'percent_public_land': percentPublicLand,
    'sort': sort,
  };

  Allotment copyWith({
    int? id,
    int? permitId,
    String? name,
    String? number,
    double? percentPublicLand,
    int? sort,
    List<Pasture>? pastures,
    List<PermitLine>? lines,
  }) => Allotment(
    id: id ?? this.id,
    permitId: permitId ?? this.permitId,
    name: name ?? this.name,
    number: number ?? this.number,
    percentPublicLand: percentPublicLand ?? this.percentPublicLand,
    sort: sort ?? this.sort,
    pastures: pastures ?? this.pastures,
    lines: lines ?? this.lines,
  );
}

/// A grazing year's record for the permit.
class Season {
  const Season({this.id, required this.permitId, required this.year, this.fee});

  factory Season.fromMap(Map<String, Object?> map) => Season(
    id: map['id'] as int?,
    permitId: map['permit_id'] as int,
    year: map['year'] as int,
    fee: (map['fee_per_aum'] as num?)?.toDouble(),
  );

  final int? id;
  final int permitId;
  final int year;

  /// Fee per AUM entered by the user; null uses the published fee.
  final double? fee;

  GrazingYear get grazingYear => GrazingYear(year);

  /// The fee per AUM in effect: the user's, else the published one.
  double? get feePerAum => fee ?? feeForYear(year);

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'permit_id': permitId,
    'year': year,
    'fee_per_aum': fee,
  };
}

/// One entry in the season's log: a turn-in, move, take-off, loss or stray.
class Move {
  const Move({
    this.id,
    required this.seasonId,
    required this.allotmentId,
    required this.date,
    required this.type,
    required this.pastureId,
    this.toPastureId,
    required this.livestockClass,
    required this.head,
    this.note = '',
    this.createdAt,
  });

  factory Move.fromMap(Map<String, Object?> map) => Move(
    id: map['id'] as int?,
    seasonId: map['season_id'] as int,
    allotmentId: map['allotment_id'] as int,
    date: CalendarDate.parse(map['date'] as String),
    type: UseEventType.values.byName(map['type'] as String),
    pastureId: map['pasture_id'] as int,
    toPastureId: map['to_pasture_id'] as int?,
    livestockClass: LivestockClass.byName(map['livestock_class'] as String),
    head: map['head'] as int,
    note: map['note'] as String? ?? '',
    createdAt: DateTime.tryParse(map['created_at'] as String? ?? ''),
  );

  final int? id;
  final int seasonId;
  final int allotmentId;
  final CalendarDate date;
  final UseEventType type;

  /// The pasture animals went into (turn-in, stray found) or left.
  final int pastureId;

  /// Destination of a move.
  final int? toPastureId;
  final LivestockClass livestockClass;
  final int head;
  final String note;
  final DateTime? createdAt;

  LivestockKind get kind => livestockClass.kind;

  /// The library event for this entry. Same-day entries apply in the order
  /// they were recorded.
  UseEvent toEvent() => UseEvent(
    date: date,
    type: type,
    pasture: 'p$pastureId',
    toPasture: toPastureId == null ? null : 'p$toPastureId',
    kind: kind,
    head: head,
    sequence: id ?? 1 << 40,
    note: note.isEmpty ? null : note,
  );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'season_id': seasonId,
    'allotment_id': allotmentId,
    'date': date.toIso(),
    'type': type.name,
    'pasture_id': pastureId,
    'to_pasture_id': toPastureId,
    'livestock_class': livestockClass.name,
    'head': head,
    'note': note,
    'created_at': (createdAt ?? DateTime.now()).toIso8601String(),
  };

  Move copyWith({
    int? id,
    CalendarDate? date,
    UseEventType? type,
    int? pastureId,
    int? Function()? toPastureId,
    LivestockClass? livestockClass,
    int? head,
    String? note,
  }) => Move(
    id: id ?? this.id,
    seasonId: seasonId,
    allotmentId: allotmentId,
    date: date ?? this.date,
    type: type ?? this.type,
    pastureId: pastureId ?? this.pastureId,
    toPastureId: toPastureId == null ? this.toPastureId : toPastureId(),
    livestockClass: livestockClass ?? this.livestockClass,
    head: head ?? this.head,
    note: note ?? this.note,
    createdAt: createdAt,
  );
}
