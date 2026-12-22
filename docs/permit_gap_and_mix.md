# Does the historical permit test match the forecast calendar?

The Illinois model carries the 2021–25 permit pace forward to 2027–31. The original backtest starts immediately after the last observed year. To reproduce the live schedule, skip one year before counting the next five. Both tests below use the same last observed years, ending in 2019 because 2025 is the last available outcome.

| Last observed years | Gap | Median absolute error in total | Median absolute error in share of units in 2+ unit buildings |
|---|---|---:|---:|
| 1984–2019 (36) | None | 15.8% | 6.2 percentage points |
| 1984–2019 | One year | 17.3% | 7.8 points |
| 2003–2019 (17) | None | 32.2% | 7.1 points |
| 2003–2019 | One year | 40.5% | 8.5 points |

Total error divides the absolute miss by actual permitted units. The higher recent median deserves attention, though skipping a year increased the error in only 8 of 17 recent comparisons. Overlapping windows share housing cycles. These results do not establish a consistent penalty for the gap.

## When the total looks right

In 6 of the 8 gap forecasts within 10% of the actual total, the projected share in larger buildings missed by at least 5 percentage points. These are illustrative thresholds. For example, the 2007–11 pace predicted 100,534 units for 2013–17 against 103,289 observed, a 2.7% miss. The projected share in larger buildings was 41.7% against 50.8% observed. This matters because the model gives those buildings longer completion times.

These checks cover gross permits only. They do not validate the separate ACS stock trend or causal reform effects. Run `Rscript prototypes/outcomes_il/backtest_baseline.R` from the repository root with annual Census BPS state files to regenerate `prototypes/outcomes_il/output/bps_gap_mix.csv`.
