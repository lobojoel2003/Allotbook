// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:aum/aum.dart';
import 'package:intl/intl.dart';

import '../data/models.dart';

/// Plain-English text for log entries: "142 pairs into North Bench today".
abstract final class Phrases {
  static final _monthDay = DateFormat('MMM d');
  static final _monthDayYear = DateFormat('MMM d, y');
  static final _weekday = DateFormat('EEEE, MMM d');

  /// "today", "yesterday", "on May 20".
  static String when(CalendarDate date, CalendarDate today) {
    final days = date.daysUntil(today);
    if (days == 0) return 'today';
    if (days == 1) return 'yesterday';
    if (days == -1) return 'tomorrow';
    return 'on ${shortDate(date, today)}';
  }

  /// "May 20", or "May 20, 2025" when not in [today]'s year.
  static String shortDate(CalendarDate date, CalendarDate today) =>
      date.year == today.year
      ? _monthDay.format(date.toDateTime())
      : _monthDayYear.format(date.toDateTime());

  /// "Wednesday, May 20".
  static String dayHeading(CalendarDate date) =>
      _weekday.format(date.toDateTime());

  /// The sentence for an entry, without the date.
  static String entry({
    required UseEventType type,
    required LivestockClass livestockClass,
    required int head,
    required String pasture,
    String? toPasture,
  }) {
    final count = livestockClass.count(head);
    return switch (type) {
      UseEventType.turnIn => '$count into $pasture',
      UseEventType.move => '$count from $pasture to ${toPasture ?? '…'}',
      UseEventType.takeOff => '$count off from $pasture',
      UseEventType.loss => '$count lost in $pasture',
      UseEventType.strayIn => '$count found in $pasture',
      UseEventType.strayOut => '$count missing from $pasture',
    };
  }

  /// The sentence for [move], with [names] looking up pasture names.
  static String forMove(Move move, String Function(int id) names) => entry(
    type: move.type,
    livestockClass: move.livestockClass,
    head: move.head,
    pasture: names(move.pastureId),
    toPasture: move.toPastureId == null ? null : names(move.toPastureId!),
  );

  /// Short action names for buttons.
  static String action(UseEventType type) => switch (type) {
    UseEventType.turnIn => 'Turn in',
    UseEventType.move => 'Move',
    UseEventType.takeOff => 'Take off',
    UseEventType.loss => 'Loss',
    UseEventType.strayIn => 'Stray found',
    UseEventType.strayOut => 'Stray missing',
  };

  /// "1 day", "12 days".
  static String days(int count) => '$count ${count == 1 ? 'day' : 'days'}';

  /// Thousands separators: 7,236.
  static String number(num value) =>
      NumberFormat.decimalPattern().format(value);

  /// "$963.90".
  static String money(double dollars) =>
      NumberFormat.simpleCurrency(name: 'USD').format(dollars);

  /// "82%" or "82.5%".
  static String percent(double value) => value == value.roundToDouble()
      ? '${value.toStringAsFixed(0)}%'
      : '${value.toStringAsFixed(1)}%';
}
