// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:aum/aum.dart';

import '../data/models.dart';
import '../state/allotment_view.dart';

/// One dated line of the form: into or out of a pasture.
class FormLine {
  const FormLine({
    required this.date,
    required this.pasture,
    this.turnedIn = '',
    this.takenOut = '',
    this.remark = '',
    required this.type,
  });

  final CalendarDate date;
  final String pasture;
  final String turnedIn;
  final String takenOut;
  final String remark;
  final UseEventType type;
}

/// A loss or stray, for the remarks.
class LossOrStray {
  const LossOrStray({
    required this.date,
    required this.pasture,
    required this.text,
  });

  final CalendarDate date;
  final String pasture;
  final String text;

  @override
  String toString() => '${date.toUs()} $pasture: $text';
}

/// A use period with the pasture's name.
class PeriodLine {
  const PeriodLine({required this.pasture, required this.period});

  final String pasture;
  final UsePeriod period;
}

/// Everything that goes on one allotment's actual grazing use report.
class ActualUseReport {
  ActualUseReport({
    required this.permit,
    required this.allotment,
    required this.grazingYear,
    required this.lines,
    required this.lossesAndStrays,
    required this.periods,
    required this.aumsByPasture,
    required this.headDaysByPasture,
    required this.totalAums,
    required this.permittedAums,
    required this.feePerAum,
    required this.remarks,
    required this.prepared,
    required this.appVersion,
    required this.headStillOn,
    required this.reportDue,
  });

  /// Builds the report from the season's log.
  factory ActualUseReport.fromView(
    AllotmentView view, {
    required Permit permit,
    required String remarks,
    required String appVersion,
  }) {
    final allotment = view.allotment;
    String name(int? id) => allotment.pastureById(id)?.name ?? '';
    final lines = <FormLine>[];
    final losses = <LossOrStray>[];
    for (final move in view.moves) {
      final count =
          '${move.head} ${_classText(move.livestockClass, move.head)}';
      final note = move.note.trim();
      final from = name(move.pastureId);
      switch (move.type) {
        case UseEventType.turnIn:
          lines.add(
            FormLine(
              date: move.date,
              pasture: from,
              turnedIn: count,
              remark: note,
              type: move.type,
            ),
          );
        case UseEventType.move:
          final to = name(move.toPastureId);
          lines
            ..add(
              FormLine(
                date: move.date,
                pasture: from,
                takenOut: count,
                remark: 'To $to',
                type: move.type,
              ),
            )
            ..add(
              FormLine(
                date: move.date,
                pasture: to,
                turnedIn: count,
                remark: 'From $from',
                type: move.type,
              ),
            );
        case UseEventType.takeOff:
          lines.add(
            FormLine(
              date: move.date,
              pasture: from,
              takenOut: count,
              remark: note.isEmpty ? 'Off allotment' : note,
              type: move.type,
            ),
          );
        case UseEventType.loss:
          lines.add(
            FormLine(
              date: move.date,
              pasture: from,
              takenOut: count,
              remark: 'Loss',
              type: move.type,
            ),
          );
          losses.add(
            LossOrStray(
              date: move.date,
              pasture: from,
              text: '$count lost${note.isEmpty ? '' : ' ($note)'}',
            ),
          );
        case UseEventType.strayIn:
          lines.add(
            FormLine(
              date: move.date,
              pasture: from,
              turnedIn: count,
              remark: 'Stray found',
              type: move.type,
            ),
          );
          losses.add(
            LossOrStray(
              date: move.date,
              pasture: from,
              text: '$count found${note.isEmpty ? '' : ' ($note)'}',
            ),
          );
        case UseEventType.strayOut:
          lines.add(
            FormLine(
              date: move.date,
              pasture: from,
              takenOut: count,
              remark: 'Stray missing',
              type: move.type,
            ),
          );
          losses.add(
            LossOrStray(
              date: move.date,
              pasture: from,
              text: '$count missing${note.isEmpty ? '' : ' ($note)'}',
            ),
          );
      }
    }

    final names = <String, String>{
      for (final p in allotment.pastures) p.key: p.name,
    };
    return ActualUseReport(
      permit: permit,
      allotment: allotment,
      grazingYear: view.year.year,
      lines: lines,
      lossesAndStrays: losses,
      periods: [
        for (final period in view.use.periods)
          PeriodLine(
            pasture: names[period.pasture] ?? period.pasture,
            period: period,
          ),
      ],
      aumsByPasture: {
        for (final e in view.use.aumsByPasture.entries)
          names[e.key] ?? e.key: e.value,
      },
      headDaysByPasture: {
        for (final e in view.use.headDaysByPasture.entries)
          names[e.key] ?? e.key: e.value,
      },
      totalAums: view.usedAums,
      permittedAums: view.permittedAums,
      feePerAum: view.season.feePerAum,
      remarks: remarks.trim(),
      prepared: view.today,
      appVersion: appVersion,
      headStillOn: view.totalHeadOn,
      reportDue: view.reportDue,
    );
  }

  static String _classText(LivestockClass c, int head) => switch (c) {
    LivestockClass.pairs => head == 1 ? 'cow/calf pair' : 'cow/calf pairs',
    LivestockClass.ewes => head == 1 ? 'ewe with lambs' : 'ewes with lambs',
    _ => head == 1 ? c.singular : c.plural,
  };

  final Permit permit;
  final Allotment allotment;
  final int grazingYear;
  final List<FormLine> lines;
  final List<LossOrStray> lossesAndStrays;
  final List<PeriodLine> periods;
  final Map<String, int> aumsByPasture;
  final Map<String, int> headDaysByPasture;
  final int totalAums;
  final int permittedAums;
  final double? feePerAum;
  final String remarks;
  final CalendarDate prepared;
  final String appVersion;

  /// Head still on when the report was made (0 once gathered).
  final int headStillOn;
  final CalendarDate? reportDue;

  /// Estimated fee, from [totalAums] and [feePerAum].
  double? get estimatedFee =>
      feePerAum == null ? null : feeInCents(totalAums, feePerAum!) / 100;

  /// File name for the PDF.
  String get fileName {
    final safe = allotment.name.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-');
    final number = allotment.number.isEmpty ? '' : '-${allotment.number}';
    return '4130-5_${grazingYear}_$safe$number.pdf'.replaceAll('--', '-');
  }
}
