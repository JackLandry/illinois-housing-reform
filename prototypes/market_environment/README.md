# Market environment: every scenario under four Illinois building markets

[Results](output/summary.md) · [Plan and reasons](../../docs/market_environment_plan.md) · [Figure](output/fig_market_presets.png)

**Question.** The baseline and every reform assume Illinois keeps building at its 2021–25 average pace. What happens to the baseline and to each reform if 2027–2031 looks like an earlier Illinois market instead? Does the ranking of reforms change?

**Answer, in short.** The current baseline is 85,118 net homes finished over 2027–2031, based on the 2022–25 ACS trend. In a market like the 2009–2013 downturn, the baseline falls to 61,839 net homes finished. The fee cut falls from 7,558 to 4,872 extra finished homes, transit density from 3,488 to 1,848, ADUs from 4,317 to 3,421 and Missing Middle from 5,483 to 4,345. In a market like the 2015–2019 apartment boom, transit density rises to 4,696 while ADUs reach 4,134. Fees lead in all four markets and Missing Middle is second. Parking is last everywhere, and transit passes ADUs only in the boom. Transit density loses the most ground in downturns because it acts only on apartments, which swing more than single-family homes. Missing Middle follows single-family building by assumption. The [shared results table](output/results_table.csv) and [comparison tables](output/comparison_tables.md) give every market, reform, setting and range.

## How it works

1. **Presets come from Illinois history (observed).** [`il_permit_cycle.R`](il_permit_cycle.R) sums Census Building Permits Survey permits for every five consecutive years since 1980, separately for single-family homes and homes in 2+ unit buildings. Each preset in [`assumptions.yml`](assumptions.yml) names one window. Its multipliers are that window's permits divided by 2021–25 permits of the same type:

   | Preset | Window | m_sf | m_mf |
   |---|---|---:|---:|
   | Severe downturn | 2009–2013 | 0.79 | 0.53 |
   | Weak | 2010–2014 | 0.85 | 0.69 |
   | Current | 2021–2025 | 1.00 | 1.00 |
   | Multifamily boom | 2015–2019 | 0.96 | 1.35 |

2. **The multipliers are applied in proportion by building type (assumed).** [`apply_market.R`](apply_market.R) reads each scenario's current outcome ([`outcomes_il/output/outcomes.csv`](../outcomes_il/output/outcomes.csv)) and scales it:
   - baseline permits by type (51,403 single-family × m_sf + 44,544 in 2+ unit buildings × m_mf), while homes finished from 2025 (observed) and 2026 (assumed) permits are the same in every market; completions follow the cohort model and the change in completions adjusts the ACS baseline;
   - fees by their own split by type (38.5% of central net extra permits are single-family, with separate weights for each range endpoint and outcome);
   - transit density and parking by m_mf (all their extra homes are in apartment buildings);
   - ADUs and Missing Middle (up to six homes) by m_sf, an **assumption** that homeowner and house-replacement projects track single-family building. Missing Middle's redevelopment and vacant-lot channels are sized from Chicago activity rates, so applying m_sf to them is untested.

   Each model's own uncertainty range is scaled the same way and reported beside the presets, not merged with them.

3. **The fee shortcut is checked against a rerun (estimated).** [`check_fee_rerun.R`](check_fee_rerun.R) reruns the fee model with baseline permits scaled by type. Proportional scaling is within 0.7% of the rerun in every preset.

**Why this is consistent across scenarios.** The fee, parking and transit models already multiply a percentage response by baseline building of each type, so scaling the baseline scales their extra homes. ADUs are the exception: they are estimated from uptake per eligible single-family home, so their link to the market is stated as an assumption ([plan, section 3](../../docs/market_environment_plan.md#3-the-key-observation-almost-every-model-already-scales-with-baseline-building)).

**Shares of baseline.** ADUs rise from 5.1% of net growth today to 5.5% in the severe downturn. Transit falls from 4.1% to 3.0%.

## Reading the annual export

In [results_table.csv](output/results_table.csv), select `period = year` for 2027–2031 or `period = total` for the full five years. Each market has one current-law baseline and seven reform settings with three response cases each. That gives 440 yearly rows and 88 totals. Use both `reform` and `setting` to distinguish the two-, four- and six-home limits. Never add the total row to the annual rows.

The `additional_net_*` columns measure the reform’s effect. The `reform_net_finished` column includes current law. Percentages compare additional finished homes to the current-law net gain in the same market and period. Sum the counts before computing a five-year percentage. Low and high describe the five-year cases, so their order can differ in individual years.

[Annual calculations](annual_reforms.R) use the ADU model’s permit and closeout paths. Transit follows the upzoning schedule. Parking combines separate cost and density schedules by building size from `parking_il/output/annual_inputs.csv`. Fees use the response case’s single-family and apartment permit shares with each type’s completion lag. Like the app, the export scales each annual path to its market total separately for permits and completions. This assumes the same market throughout the period.

Missing Middle permits from newly activated sites follow the upzoning schedule. Planned-site switches also use a separate assumed builder-uptake path, from 50% in year one to 90% in year five, multiplied by that policy schedule. The annual stock series deducts displaced completions and demolitions; negative years are retained.

## Run

```bash
Rscript prototypes/market_environment/il_permit_cycle.R
```

```bash
Rscript prototypes/market_environment/check_fee_rerun.R
```

```bash
Rscript prototypes/market_environment/apply_market.R
```

```bash
Rscript prototypes/market_environment/results_table.R
```

```bash
Rscript -e 'testthat::test_dir("prototypes/market_environment/tests")'
```

Run `Rscript prototypes/fees_il/run_fees.R` before the market stage if the fee range file lacks the single-family weights. Needs the scenario outputs and `prototypes/outcomes_il/output/` from a prior run, and the BPS state files (`python3 scripts/download_data.py bps`). It changes no scenario model.

## Files

| File | What it is |
|---|---|
| `assumptions.yml` | Preset windows, scenario-to-type rules, market rules |
| `il_permit_cycle.R` | Illinois permit history and five-year windows (`output/il_*.csv`) |
| `market_lib.R` | Pure functions: preset multipliers, baseline and scenario scaling |
| `apply_market.R` | Applies the presets; writes `output/market_presets.csv`, `output/summary.md`, `output/fig_market_presets.png`. With `--app` it also writes `app/market.js`, the multipliers and each preset's baseline for the app's building-market choice |
| `results_table.R` | Shared tidy export `output/results_table.csv` (market, reform, setting, case, period, additional net permits and baseline, additional and reform net finished homes, percentage, scaling) and `output/comparison_tables.md`. Annual and five-year rows cover both the baseline and reforms |
| `check_fee_rerun.R` | Fee model rerun under each preset (`output/fee_rerun_check.csv`) |
| `tests/test-market.R` | Current preset reproduces today; halving rules by type; custom presets |
| `ca_adu_cycle_check.R` | Exploratory California check of ADUs against other building; **not used** ([abandoned ideas](../../docs/abandoned_ideas.md#market-environment-an-adu-elasticity-from-california)) |

## What it cannot tell you

- **It is not a forecast.** Presets are past Illinois markets, to be read as "if", not "will".
- **It ignores why the market moves.** A rate shock, recession or cost spike would affect reforms differently.
- **Proportional scaling assumes each reform tips the same share of projects in every market.** Near-break-even projects are more common in weak markets, so fee and parking effects could be proportionally larger there.
- **ADU and Missing Middle uptake track single-family building by assumption.** The Illinois permit history sets the size of the single-family change; it cannot establish the ADU response.
- **Completion timing and demolition rates per extra home are fixed.** Downturns slow construction and strand permits.
- **Multipliers are statewide.** Chicago and downstate markets swing differently.
