// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: Apache-2.0

/// Animal unit month (AUM) arithmetic for BLM public-land grazing permits.
///
/// * [ScheduleLine] and [AllotmentSchedule]: what a permit authorizes.
/// * [ActualUseCalculator]: turns a log of turn-ins, moves and take-offs into
///   use periods and AUMs per pasture.
/// * [PermitChecker]: warns before livestock go on early, stay late, exceed
///   the permitted number, or run past the permitted AUMs.
/// * [reportLines]: the dated lines of an actual grazing use report.
/// * [grazingFeePerAum]: the federal grazing fee by grazing year.
library;

export 'src/actual_use.dart';
export 'src/aum_math.dart';
export 'src/calendar_date.dart';
export 'src/fees.dart';
export 'src/grazing_year.dart';
export 'src/livestock.dart';
export 'src/permit_check.dart';
export 'src/report_lines.dart';
export 'src/schedule.dart';
