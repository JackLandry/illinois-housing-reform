# Deprecated ADU methods and results

> Archived for reproducibility. All Illinois projections, defaults and rankings below are historical. Use the [five-city estimate](../prototypes/adu_uptake_benchmarks/output/challenge_multilevel.md) for the handbook scenario. The municipal completion schedule remains in use.

# Core Assumptions and Their Rationale

| Assumption | Value / choice | Rationale | Source |
| ---------- | -------------- | --------- | ------ |
| Unit of analysis | Single-family homes (1-unit detached + attached), by 2020 tract | ADUs are allowed on parcels with an existing single-family building | ACS 2020–24 B25024 |
| Outcome | Annual ADU permits and estimated completions from each permit cohort over five calendar years | Municipal records show some same-year closeouts and a substantial tail after the following year | [Four-city completion calibration](../prototypes/adu_uptake_il/output/summary.md#from-permits-to-completions) |
| Restrictive-law rate | 0.02% of single-family homes per year, flat in home value | Chicago pilot 0.0136%; Evanston and Oak Park about 0.02%; early Seattle about 0.02% | Chicago analysis in this repo; `docs/adu_lit_review.md` §4A (cumulative counts from secondary sources) |
| Mid-law rate | California tract model at its 2021 year effect, evaluated on each Illinois tract's own covariates | California after its 2020 reforms: by-right approval, relaxed owner-occupancy, fee caps | HCD APR Table A2 (single-family-tagged), `prototypes/adu_uptake_ca/fit_tract_model.py` |
| Full-law rate | Same model at its 2025 year effect | Statewide by-right, fee caps, shot clocks, no owner-occupancy rule | Same |
| County effect | The median California county (0.48 of Los Angeles). The mean county multiplier (0.57 of LA) is run as a sensitivity | Illinois has no California county; counties differ widely (San Francisco 0.08 of LA, Imperial 1.76), and Los Angeles alone is about 2.2 times a typical county | `ca_tract_model.md`; municipality alternatives in `ca_municipal_models.md` |
| Tract covariates | Log median home value, owner share, single-family-detached share, BA+ share, median year built, no-vehicle share (ACS 2020–24). Clipped to California's 1st–99th percentile range | Uptake rises with home value and falls with newer stock and higher education, after controlling for the others and for county. Race excluded to keep it out of policy projections. Density: tested at tract level, +0.14 per SD and it improves held-out fit in the R county-effects model (deviance 179.7k vs 183.7k) but needs place land areas for the legal-places adjustment, so it is not in the main run | `prototypes/adu_uptake_ca/output/ca_tract_model.md`, `ca_tract_model_r.md`; Thomaz (LA) on land value, `docs/adu_lit_review.md` |
| Ramp-up | Restrictive: 50% of mature rate in year 1, then flat. Mid and full: California's tract-model year effects from 2018 to the regime year, relative to that year, made non-decreasing; the full path reaches maturity in year 9 | Chicago's pilot never ramped; California's rate plateaued in 2018–20, then rose for five years as laws changed | Chicago analysis; `ca_tract_model.json` |
| Already-legal places | Chicago (18.9% unrestricted and 21.5% restricted under the April 2026 rules) and 11 suburbs on CMAP's May 2023 list are treated as having a baseline | Net effect should exclude places that already allow ADUs | CMAP; `chicago-adus/` |
| Observed baseline in legal places | 0.0444%/yr in Chicago's unrestricted areas and 0.0021%/yr in its restricted RS expansion zones; 0.0439%/yr in Evanston, ~0.018%/yr in Oak Park, and 0.0021%/yr in the other nine heavily restricted suburbs | Observed Chicago pilot rates by restriction tier; Evanston SF permit tally; rough cumulative count for Oak Park; restricted baseline where local ADU rules remain tight | Chicago analysis; `prototypes/adu_uptake_benchmarks/README.md`; lit review |
| Baseline elsewhere | Zero | No statewide ADU law; informal and pre-existing units are not measured | Search of Illinois bills (SB 3726 stalled in committee as of spring 2026) |

# Data Sources and Cleaning Steps

- **ACS 2020–24 5-year tables** (single-family stock, median home value) for tracts and for the 12 legal places.
- **HCD Annual Progress Report Table A2** (California, 924,139 project rows, 281,406 ADU rows, 2018–2025): permits counted once per permit event by issue date, geocoded to 2020 tracts and tagged single-family using SCAG 2024 land use (six Southern California counties) and OBI 2020 single-family zoning (nine Bay Area counties). 106,806 single-family permits in 5,740 tracts; denominators are ACS single-family homes by tract.
- **Chicago ADU analysis** (`chicago-adus/processed_20261018/`): observed ADU units per 1,000 eligible sites per year, and eligible single-family sites by stage.
- **Cost-gap prototype outputs** (`prototypes/cost_gap_il/`): used for tract median value and regime labels.

Full provenance and licensing are in [DATA_PROVENANCE.md](DATA_PROVENANCE.md). The California raw file is large and is not committed (`data/raw/` is untracked); `prototypes/adu_uptake_ca/uptake_ca.py` rebuilds the rates from it.

# Methodological Approach

1. **California tract model** (`prototypes/adu_uptake_ca/fit_tract_model.py`). Poisson regression of single-family ADU permits per tract-year, with offset log(single-family homes), year effects (the California legal regime), the covariates above, and county effects (Los Angeles is the reference). Standard errors cluster by county (15 clusters, so rough). County effects mean the covariate coefficients are learned from comparing tracts within the same county. The county-quartile calibration (`uptake_ca.py`) is no longer used for Illinois. An R version (`regress_tract_model.R`) reproduces the Poisson fit and adds OLS and density variants.
2. **Illinois application** (`prototypes/adu_uptake_il/apply_il.py`, parameters in `assumptions.toml`). For each Illinois tract, predict its rate from its own covariates at the California year effect for the law design (2021 for mid, 2025 for full), add the median California county effect to every tract, multiply by single-family homes, and sum. Apply the ramp to get a path over years. Restrictive stays a flat 0.02%.
3. **Net of legal places.** Remove the gross effect in Chicago and the 11 suburbs, then add back their increment over the observed baseline: the scenario rate minus the baseline, floored at zero. Chicago splits into 18.9% unrestricted (`0.0444%/yr` baseline), 21.5% restricted RS expansion zones (`0.0021%/yr` baseline), and 59.5% ineligible (full rate); Evanston (`0.0439%/yr`) and Oak Park (`0.018%/yr`) use local counts while the nine heavily restricted CMAP suburbs use `0.0021%/yr`.
4. **Completions** sum contributions from the current and previous four permit cohorts. The [calibration](../prototypes/adu_uptake_il/calibrate_completions.R) averages annual shares across Austin, Minneapolis, Portland and Seattle, giving each city equal weight. For 2018–2021 permits, 20.93% closed in the issue year, 48.91% the next year, then 15.92%, 5.80% and 3.14% in subsequent years. The remaining 5.30% includes late or missing closeouts and projects that never finish. The model assigns no additional completions after lag four. The five-year total counts only closeouts expected by the end of year five.

Equation, per tract and year: `permits = homes × exp(year effect(design) + β·x(tract) + typical county effect) × ramp(year)`, summed over tracts, with the legal-place adjustment above.

# Results (summary)

The scenarios cover 3.51 million single-family homes in 3,249 tracts. Net additional permits per year at maturity reach **666** (restrictive), **2,286** (mid) and **3,249** (full).

| Law design | Permits, years 1–5 | Completions, years 1–5 |
|---|---|---|
| Restrictive local-style | 2,995 | 2,100 |
| Mid (California 2021) | 7,466 | 4,761 |
| Full (California 2025) | 7,548 | 4,828 |

Mid and full are similar over five years because most of California's gain from 2021 to 2025 arrives after year 5. At maturity, full is about 42% above mid.

**Tract model fit** (`prototypes/adu_uptake_ca/output/ca_tract_model.md`): leave-counties-out deviance is 29% below a year-effects-only model. Held-out counties are predicted with the median county effect, and predicted/actual single-family permits run 0.61–0.96 across home-value bands, because Los Angeles is in the held-out set and is far above the median county.

Full output: `prototypes/adu_uptake_il/output/summary.md`.

# Limitations and Known Edge Cases

- **Law design is the dominant uncertainty and is not modeled from first principles.** The three designs are chosen anchors, not an estimate of what Illinois would pass.
- **40% of Illinois single-family homes are in tracts with median value below California's 1st percentile ($208k), and most of the rest are below California's typical tract.** The default clips covariates to California's 1st–99th percentile range, which holds those tracts at California's low end: an extrapolation, not a measurement. Not clipping lowers gross mature permits from about 2,365 to 2,062 (mid) and 3,317 to 2,891 (full). Illinois may be lower still.
- **The California model reflects the 15 counties that could be tagged single-family** (SCAG and the Bay Area, 5,740 tracts, 106,806 permits), which exclude the Central Valley, San Diego and the north. SCAG tags use land use; Bay Area tags use zoning (the difference explains only about 15% of the SCAG–Bay gap; most of the gap is Los Angeles County). About 20% of permits fall on non-single-family parcels and are excluded; conversions and junior ADUs on single-family parcels remain. 3.5% of tract-years drop for missing covariates.
- **Chicago rules varied by area.** Use North and Northwest as the primary local comparison for reforms without an owner requirement or annual block cap. The [matched comparison](../prototypes/adu_uptake_chicago/output/california_pilot_comparison.md) finds 28 permits versus 113 predicted in 2022–25. The full-pilot rate remains a historical baseline proxy for existing Chicago permissions. Neither comparison identifies the effect of changing the law.
- **Expansion is a separate cohort.** The [Chicago site model](../prototypes/adu_uptake_chicago/output/chicago_adu_model.md) separates newly eligible stock from returning sites and classifies rules again in April 2026. Three of seven expansion permits through October 27 came from pilot applications. The four remaining permits have a short observation window. Keep these out of the pilot calibration.
- **Other Illinois evidence is thin.** Evanston and Oak Park rates come from cumulative counts in secondary sources, with denominators approximated, and are unverified.
- **The legal-place list is partial.** CMAP's 2023 list is dated and likely omits communities. Missing places make the net slightly too high.
- **Mid is lower than restrictive for the first four years** because the California year effects were flat in 2018–20 (about 70% of the 2021 level) before the 2020 laws took effect; the ramp is made non-decreasing but keeps that plateau. This is a feature of California's data, not a claim that mid-law policy is worse.
- **The typical-county choice is the largest single modeling judgment.** Illinois is treated as the median California county. County effects span 0.08 (San Francisco) to 1.76 (Imperial) of Los Angeles. The mean multiplier (0.57) instead of the median (0.48) raises gross mature permits about 19% (2,806 mid, 3,935 full).
- **Municipality effects were tested and are not used** (see Alternatives tested). They add no held-out accuracy and, applied naively, roughly double the Illinois totals.
- **Baseline of zero outside legal places** ignores informal and pre-existing units, which makes additional-permit counts slightly generous and tells nothing about legalization versus new building.
- **Not carried through:** ACS margins of error, uncertainty in the California rates, physical feasibility (lot size, setbacks), and the cost-gap regime (the ADU rates use home value only).

# Sensitivity Notes

- **Law design** moves five-year permits from about 3,000 (restrictive) to about 7,600 (mid or full), and mature permits by 4.9× (670 to 3,280). Over five years mid and full are identical; at maturity full is 40% higher.
- **Covariates.** Log home value has the largest effect (0.37 per standard deviation within county); older building stock raises the rate and higher BA+ share lowers it, conditional on value. Illinois tracts average $283k against California's $930k, so the result is sensitive to the log-linear extrapolation.
- **Clipping and typical county.** Not clipping covariates lowers gross mature permits by 13% (mid and full). Using the mean county multiplier raises them 19%.
- **Ramp.** Mid reaches its mature rate in year 5 and full in year 9. Year 5 is 71% of mature for full, so a five-year horizon understates full-design output.
- **Completion timing.** Weighting each permit equally across cities gives 2,097, 4,726 and 4,794 completions over five years. Neither weighting addresses differences in local closeout reporting.
- Alternative cost-gap sensitivity (construction cost $85–135/sq ft) is in `prototypes/cost_gap_il/README.md`.

# Alternatives Tested

- **SCAG/Bay-Area dummy instead of county effects.** The earlier version used a dummy for the tagging method (SCAG land use vs Bay Area zoning). Its coefficient (+0.75, 2.1×) is mostly Los Angeles County: with all ADUs untagged it is still 1.83×; excluding LA, SCAG is 1.36× the Bay Area on single-family tags and 1.16× on all ADUs. County effects replace it.
- **Municipality fixed and random effects** (`prototypes/adu_uptake_ca/fit_municipal_models.py`, results in `output/ca_municipal_models.md`). Tracts take the jurisdiction on most of their permits (304 jurisdictions; about 200 tracts with no permits cannot be assigned and are dropped from all three models compared). Findings:
  - The home-value coefficient falls from 0.33 (county effects) to 0.10 and year built from −0.39 to −0.20: most of the value gradient is between cities. Fixed and random effects give nearly identical coefficients. Random-effects sigma is 0.90 (a city one SD up has 2.5× the permits).
  - Held-out deviance is a tie with the county model (182,305 for random effects with the mean multiplier vs 182,470 for county effects with the median). Using the mean multiplier, exp(sigma²/2) = 1.5× the median city, calibrates totals better (predicted/actual 0.92) than the median (0.60).
  - Applied to Illinois they give gross mature permits of 3,500–5,300 (mid) and 4,900–7,400 (full), against 2,567 and 3,599 for county effects on the same sample. They are too high because a city's effect rises with its home value (about 0.6 in logs per +1 log of value) and Illinois' average tract value sits about 1.15 log points below California's average city; the municipality models treat Illinois as an average-permissiveness city, which drops the between-city gradient. A rough correction (×0.5) brings them near the county results. The fix would be to let each city's effect depend on its average covariates (a Mundlak-style term); not done.
- **OLS** (`regress_tract_model.R`): permits per 1,000 homes, weighted by homes. Worse held-out fit than Poisson (deviance 248.5k vs 183.7k) and it predicts negative rates for 23% of Illinois tracts (floored at zero). Gross mature permits are 985 (mid) and 2,634 (full) against 2,365 and 3,317 for Poisson, so OLS gives a much smaller mid scenario and a larger full-to-mid gap (2.7× vs 1.4×).
- **Race and density.** Race (Black, Asian, Hispanic shares) worsened held-out fit in the earlier region-dummy model and is excluded. Density helped in the county-effects R model but needs place land areas for the legal-places adjustment.

# Intended Users and Appropriate Use Cases

**Appropriate:** comparing order of magnitude across ADU law designs, showing why design matters more than legalization alone, and identifying which kinds of places (high-value, near-cost or constrained tracts) would produce most ADUs.

**Not appropriate:** forecasting a particular bill's output, estimating ADU rents or prices, assessing any specific municipality or parcel, or comparing ADUs against the other benchmark scenarios until those are built on the same basis.
