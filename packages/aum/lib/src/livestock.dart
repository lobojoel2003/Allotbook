// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: Apache-2.0

/// Kinds of livestock authorized on BLM grazing permits and leases, and how
/// many animal units each head counts as when AUMs are billed.
///
/// 43 CFR 4130.8-1(c): for calculating the fee, an animal unit month is a
/// month's use and occupancy of the range by one cow, bull, steer, heifer,
/// horse, burro, or mule, or five sheep or five goats, each six months of age
/// or older when it begins grazing on public land (or weaned, whatever its
/// age). Under 4130.8-1(d) a calf at side is not billed, so a cow/calf pair
/// counts as one head.
enum LivestockKind {
  /// Cattle: cows, bulls, steers, heifers. One animal unit per head.
  cattle('C', 'Cattle', 1, 1),

  /// Sheep. Five head make one animal unit.
  sheep('S', 'Sheep', 1, 5),

  /// Horses. One animal unit per head.
  horse('H', 'Horse', 1, 1),

  /// Burros. One animal unit per head.
  burro('B', 'Burro', 1, 1),

  /// Mules. One animal unit per head.
  mule('M', 'Mule', 1, 1),

  /// Goats. Five head make one animal unit.
  goat('G', 'Goat', 1, 5),

  /// Bison are not named in 4130.8-1(c); BLM schedules list them as "I"
  /// (indigenous animal). Billed here at one animal unit per head, like
  /// cattle; check your permit.
  bison('I', 'Bison', 1, 1);

  const LivestockKind(
    this.code,
    this.label,
    this.unitsNumerator,
    this.unitsDenominator,
  );

  /// Short code. "C" (cattle) and "I" (bison) are the codes BLM prints on
  /// schedules; the others are the usual initials.
  final String code;

  /// Display name, as written in the "kind" column of a permit.
  final String label;

  /// Animal units per head as a fraction: 1/1 for a cow, 1/5 for a sheep.
  final int unitsNumerator;

  /// Denominator of [animalUnits] (5 for sheep and goats, else 1).
  final int unitsDenominator;

  /// Animal units per head (1 cow = 1 AU; 5 sheep = 1 AU).
  double get animalUnits => unitsNumerator / unitsDenominator;

  /// Looks up a kind by its [code], [label] or enum [name], ignoring case.
  static LivestockKind parse(String value) {
    final text = value.trim().toLowerCase();
    for (final kind in values) {
      if (kind.code.toLowerCase() == text ||
          kind.name == text ||
          kind.label.toLowerCase() == text) {
        return kind;
      }
    }
    throw FormatException('Unknown livestock kind', value);
  }
}

/// Type of use on a schedule line, with the one-letter codes printed on
/// Form 4130-1.
enum TypeOfUse {
  /// Active use: the grazing billed as AUMs.
  active('A', 'Active'),

  /// Custodial use.
  custodial('D', 'Custodial'),

  /// Nonuse: permitted AUMs not grazed that year.
  nonuse('N', 'Nonuse'),

  /// Ephemeral use.
  ephemeral('L', 'Ephemeral'),

  /// Trailing: crossing public land on the way to other range.
  trailing('T', 'Trailing');

  const TypeOfUse(this.code, this.label);

  /// The one-letter code printed on Form 4130-1.
  final String code;

  /// Display name.
  final String label;

  /// Looks up a type of use by code, label or name, ignoring case.
  static TypeOfUse parse(String value) {
    final text = value.trim().toLowerCase();
    for (final type in values) {
      if (type.code.toLowerCase() == text ||
          type.name == text ||
          type.label.toLowerCase() == text) {
        return type;
      }
    }
    throw FormatException('Unknown type of use', value);
  }
}
