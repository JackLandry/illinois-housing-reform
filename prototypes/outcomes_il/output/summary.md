# The housing outcome: net homes finished by 2031

Every scenario reports **net homes finished by the end of 2031**: homes completed because of the reform, minus existing homes demolished because of it. This is the reform's addition to Illinois's housing stock over 2027–2031. **Net permits** (units authorized minus those demolitions) are reported beside it as the leading indicator. Percentages compare finished homes with projected net stock growth. Definitions and reasons are in [What we count](../../../docs/MODEL_AND_ASSUMPTIONS.md#what-we-count).

## Baseline, 2027–2031

| Measure | Homes | How it is made | Kind |
|---|---:|---|---|
| Gross permits | 95,947 | Assumed future pace of 19,189 a year, the 2021-25 BPS average | Assumed |
| Completions | 92,763 | Historical and future permit cohorts, with build times and shares ever built | Estimated |
| **Net housing growth** | **85,118** | Illinois ACS one-year B25001 grew from 5,452,461 in 2022 to 5,503,532 in 2025. Extend the annual gain of 17,024 for five years, rounding only at the end. | Assumed |

The permit pipeline above measures gross construction for market adjustments. The stock trend already includes losses.

## Each scenario, 2027–2031

| Scenario | Net homes finished | Range | Above baseline | Net permits | Range | Share finished by 2031 |
|---|---:|---:|---:|---:|---:|---:|
| ADUs | **4,300** | 1,800 to 10,500 | 5.1% | 6,300 | 2,600 to 15,200 | 69% |
| Transit-oriented density (4-5 stories) | **3,400** | 1,400 to 8,400 | 4.0% | 7,100 | 2,900 to 17,500 | 48% |
| Parking reduction | **31** | 8 to 100 | 0.04% | 49 | 13 to 160 | 64% |
| Development fees ($25,000 cut) | **7,600** | 4,300 to 11,000 | 8.9% | 10,600 | 6,100 to 15,700 | 71% |
| Missing Middle (up to six homes) | **5,500** | 910 to 15,100 | 6.4% | 14,300 | 3,000 to 42,700 | 38% |

Missing Middle is the selected statewide model's six-home benchmark ([model](../../missing_middle/statewide/implied.md)). Do not add the rows: reforms overlap.

**Under other building markets.** We assume 2021–25 permit volumes and 2022–25 net housing growth continue. [Reforms under four Illinois building markets](../../market_environment/output/summary.md) rescales the baseline and every reform to past five-year Illinois markets (a 2009-13 severe downturn to the 2015-19 apartment boom), in proportion by building type. Transit density loses ground in downturns because it acts only on apartments.

## Where the ranges and timing come from

| Scenario | Range | Timing of permits and completions |
|---|---|---|
| ADUs | Slow adoption (10th percentile) through California-like uptake, averaging over municipal differences | Ramps up over years 1-2; each year's permits follow ADU closeout timing from four cities |
| Transit-oriented density (4-5 stories) | Chicago effect from the bottom of its 95% range to twice the estimate; places outside Chicago respond half to 1.5 times as strongly; central timing | Follows the Auckland and São Paulo upzoning permit series (3%, 35%, 50%, 84%, 100% of full pace); each year's permits finish after Census Midwest build times |
| Parking reduction | Builders drop fewer or more spaces, and building responds less or more strongly to the saving (same regional response cases as development fees) | Cost savings follow the fee ramp (Mayer and Somerville); extra homes per site follow the transit ramp; Census Midwest build times |
| Development fees ($25,000 cut) | Building responds weakly or strongly to the saving (same model, different elasticities); central timing | Pace rises evenly to full over six quarters (Mayer and Somerville 2000): 42%, 96%, then 100%; Census Midwest build times |
| Missing Middle (up to six homes) | Sale price 10% lower with a 26% construction premium on three-to-six-unit buildings (low) to price 10% higher with no premium (high); central 5%; duplex costs at parity | Planned switches start at 50% builder uptake and rise to 90%, multiplied by the 3%, 35%, 50%, 84%, 100% rollout; new-site activity follows that rollout; forgone house completions and demolitions are netted |

**Every scenario follows annual permits through to completion, but its response ramp differs.** The updated ADU model reaches 44.6% of full pace in year one and 81.4% in year two, using phase observations from Raleigh, Durham and Tacoma; Tacoma's phases are complete policy-anniversary years beginning May 1, 2019. It assumes full pace in years three through five and follows ADU closeout records. Transit follows permit series measured after upzonings in Auckland and São Paulo. Fees, and parking's cost savings, follow Mayer and Somerville (2000): the pace rises evenly to full over six quarters. Parking's extra homes per site follow the transit ramp. Missing Middle planned switches add a separate assumed builder-uptake path, starting at 50% and rising to 90%; it multiplies the upzoning rollout. New-site activity follows the upzoning rollout. The non-ADU scenarios share one completion calculation (`prototypes/completion_timing/timing_lib.R`). At full pace from day one, transit would give 13,100 net permits and 9,000 finished, and fees 12,100 and 9,000 ([transit timing](../../tod_il/output/block_projection_summary.md#timing), [fee timing](../../fees_il/output/summary.md#response-timing)).

Reproduce: run the scenario models, then `Rscript prototypes/outcomes_il/outcomes.R`. Needs the Illinois ACS B25001 and annual BPS state files (`python3 scripts/download_data.py acs_b25001 bps`).
