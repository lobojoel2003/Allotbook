# Changelog

## 1.0.0

* AUM arithmetic with the 365/12-day month, inclusive day counts and per-line
  half-up rounding in integer arithmetic.
* `ScheduleLine` and `AllotmentSchedule` for permit terms, including seasons
  that cross New Year and year-round lines.
* `ActualUseCalculator` for turning a move log into use periods and AUMs.
* `PermitChecker` for early turnout, late removal, over-number, AUM overrun,
  and the 15-day report deadline.
* `reportLines()` for Form 4130-5 line items.
* Grazing fees for 2019–2026.
* Tests reproducing 11 schedule lines from published BLM decisions.
