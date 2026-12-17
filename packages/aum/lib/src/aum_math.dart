// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: Apache-2.0

import 'livestock.dart';

/// Days in the average month, 365 / 12 = 30.41667: the divisor that turns
/// head-days into animal unit months on BLM permits and grazing bills.
///
/// Published year-round schedule lines confirm it: 275 cattle from 03/01
/// through 02/28 at 100% public land are printed as exactly 3,300 AUMs
/// (275 x 12). A divisor of 30.4 would give 3,302; 30 would give 3,346.
const double daysPerAum = 365 / 12;

/// Exact (unrounded) animal unit months for [head] animals of [kind] grazing
/// [days] days on land that is [percentPublicLand] percent public.
///
/// `AUMs = head x animal units per head x days x %PL / 100 x 12 / 365`
double exactAums({
  required int head,
  required LivestockKind kind,
  required int days,
  double percentPublicLand = 100,
}) {
  final (numerator, denominator) = _ratio(head, kind, days, percentPublicLand);
  return numerator / denominator;
}

/// Whole AUMs for one schedule line or use period, computed with integer
/// arithmetic so exact cases (3,300.0) never round the wrong way.
///
/// 43 CFR 4130.8-1(e): charges are rounded "to reflect the nearest whole
/// number of animal unit months". Each line is rounded on its own; halves
/// round up.
int aums({
  required int head,
  required LivestockKind kind,
  required int days,
  double percentPublicLand = 100,
}) {
  final (numerator, denominator) = _ratio(head, kind, days, percentPublicLand);
  // floor(n / d + 1/2) without floating point.
  return (2 * numerator + denominator) ~/ (2 * denominator);
}

/// Rounds an AUM figure to the nearest whole number, halves up.
///
/// The value is first rounded to six decimal places so that floating-point
/// noise (1257.4999999999) cannot flip a half. Prefer [aums] for a single
/// line; use this for figures that are already sums of exact AUMs.
int roundAums(double aums) {
  if (aums.isNaN || aums.isInfinite) {
    throw ArgumentError.value(aums, 'aums', 'must be finite');
  }
  final cleaned = (aums * 1e6).roundToDouble() / 1e6;
  return (cleaned + 0.5).floor();
}

/// How many days [head] animals of [kind] can graze before using more than
/// [aums] whole AUMs (after rounding).
int daysAllowedFor({
  required int aums,
  required int head,
  required LivestockKind kind,
  double percentPublicLand = 100,
}) {
  _checkNonNegative(aums, 'aums');
  if (head <= 0 || percentPublicLand <= 0) return 1 << 30;
  final perDay = head * kind.animalUnits * (percentPublicLand / 100);
  var days = ((aums + 0.5) * daysPerAum / perDay).ceil();
  while (days > 0 && _aums(head, kind, days, percentPublicLand) > aums) {
    days--;
  }
  return days;
}

int _aums(int head, LivestockKind kind, int days, double percent) =>
    aums(head: head, kind: kind, days: days, percentPublicLand: percent);

/// AUMs as an exact fraction. Percent public land is taken to hundredths of a
/// percent (basis points), which covers every figure printed on permits.
(int, int) _ratio(int head, LivestockKind kind, int days, double percent) {
  _checkNonNegative(head, 'head');
  _checkNonNegative(days, 'days');
  if (percent.isNaN || percent < 0 || percent > 100) {
    throw ArgumentError.value(percent, 'percentPublicLand', 'must be 0-100');
  }
  final basisPoints = (percent * 100).round();
  final numerator = head * kind.unitsNumerator * days * basisPoints * 12;
  final denominator = kind.unitsDenominator * 10000 * 365;
  return (numerator, denominator);
}

void _checkNonNegative(int value, String name) {
  if (value < 0) throw ArgumentError.value(value, name, 'must not be negative');
}
