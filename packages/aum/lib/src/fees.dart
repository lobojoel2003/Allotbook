// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: Apache-2.0

/// Federal grazing fee per AUM on BLM and Forest Service land, by grazing
/// year (March 1 through the end of February), as announced each year by BLM
/// instruction memorandum and press release.
///
/// The fee follows the PRIA formula with a $1.35 floor, and may not change
/// by more than 25% from one year to the next (43 CFR 4130.8-1), which is
/// why 2026 rose from $1.35 to $1.69.
const Map<int, double> grazingFeePerAum = {
  2019: 1.35,
  2020: 1.35,
  2021: 1.35,
  2022: 1.35,
  2023: 1.35,
  2024: 1.35,
  2025: 1.35,
  2026: 1.69,
};

/// The fee per AUM for [grazingYear], or null if this library does not know
/// it yet.
double? feeForYear(int grazingYear) => grazingFeePerAum[grazingYear];

/// Grazing fee in whole cents for [aums] at [feePerAum] dollars.
int feeInCents(int aums, double feePerAum) => (aums * feePerAum * 100).round();
