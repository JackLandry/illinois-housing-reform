# Results of the validation checks

These are the results of the checks in the [validation plan](reform_validation_plan.md). Checks 2, 3 and 4 ran on files already in the repository. Check 1 (Oregon) was run afterwards on the Census Building Permits Survey. Check 5 (Austin) could only be run in a reduced, descriptive form, and check 6 (fees) found no qualifying case, so no response was estimated. None of them changes a central estimate in the [model](MODEL_AND_ASSUMPTIONS.md) or the [five-year comparison](POLICY_SCENARIO_COMPARISON.md).

| Check | Script | Output | Headline |
|---|---|---|---|
| 2. Parking, leave one city out | `prototypes/parking_il/validate_leave_one_out.R` | `output/loo_errors.csv`, `loo_curves.csv`, new "Leave out …" rows in `output/sensitivity.csv` | The commuting curve predicts an unseen city no better than the average of the other six cities. |
| 3. Chicago transit density | `prototypes/tod_il/validate_tod_stability.R` | `output/validate_tod_stability.csv` | The multiplier is stable across big projects and tracts. It is somewhat lower in 2024–25 than in 2021–23. |
| 1. Missing Middle, Oregon HB 2001 | `prototypes/missing_middle/validate_oregon_hb2001.R` | `prototypes/missing_middle/output/oregon_hb2001_did.csv`, `_annual.csv`, `_cities.csv` | Duplex permits rose only slightly in medium cities. Changes in houses are too noisy to say whether homes were added or swapped. |
| 4. ADU timing, Seattle | `prototypes/adu_uptake_benchmarks/validate_adu_timing_seattle.R` | `output/validate_adu_timing_seattle.csv` | Seattle levels off by year three but starts slower than the model assumes. |

| 5. Austin HOME | none (keyword count, described below) | none | Local files cannot link approvals to eligible sites. Multi-unit permit descriptions rose sharply in 2024–25. |
| 6. Fee cut feasibility | none | none | No documented case with dated fee schedules and comparison places was found. Nothing was estimated. |

Run each with `Rscript <script>` from the repository root. Check 2 needs `calibrate_curve.R` run first, and its Illinois rows appear when `run_parking.R` is re-run afterwards (about 20 seconds). Check 3 needs `build_chicago_lots.R` output in `data/cache/tod_il/`. Check 4 reads the Seattle files in `data/raw/adu_benchmarks/seattle/`. Check 1 reads `data/cache/bps_or/oregon_all.csv`, an Oregon-only extract of the compiled Census permit file; the extraction command is in the script header (it takes a few minutes on the 3.5 GB file).

## 2. Parking: does the curve predict a city it has not seen?

**What was done.** The curve (maximum cut, midpoint, steepness fixed at the assumed 0.2) was refit seven times, each time on six of the seven reform cities, and used to predict the omitted city's parking cut. The comparison predictor is the six-city average cut, which ignores commuting. The observed cuts are difference-in-differences from Sohoni and Lee (2025) Table 3. The non-driver shares are read by eye from their Figure 4, so they are approximate.

| Left out | Non-drivers | Observed cut | Curve predicts | Average predicts |
|---|---:|---:|---:|---:|
| Grand Rapids | 12.3% | −8.4% | 11.1% | 27.4% |
| Buffalo (no comparison area) | 17.5% | 14.5% | 14.5% | 23.6% |
| Honolulu | 19.9% | 46.7% | 7.7% | 18.2% |
| Hartford (no comparison area) | 22.0% | 6.2% | 26.4% | 25.0% |
| Cincinnati | 28.4% | 23.2% | 31.9% | 22.1% |
| Champaign | 46.2% | 48.5% | 27.0% | 17.9% |
| Somerville | 48.3% | 25.2% | 42.2% | 21.8% |

**Result.** Mean absolute error is 18.0 points for the curve and 18.2 for the six-city average. The curve is closer in 3 of 7 cities. It is much better only where the left-out city sits among the others (Buffalo, Grand Rapids) and misses badly on Honolulu (predicts 8%, observed 47%) and Champaign (predicts 27%, observed 49%). In this sample, commuting patterns do not predict the cut better than a flat average. The curve is therefore a convenient way to let the cut vary across Illinois tracts, but the cut's dependence on commuting is not established by these seven cities.

**Effect on Illinois (net permits, 2027–31; central 49, completions 31).**

| Left out | Permits | Completions |
|---|---:|---:|
| Honolulu | 16 | 10 |
| Somerville | 41 | 26 |
| Buffalo | 49 | 32 |
| Cincinnati | 52 | 33 |
| Champaign | 58 | 37 |
| Hartford | 70 | 45 |
| Grand Rapids | 80 | 51 |

Honolulu has the most influence downward and Grand Rapids upward. The full range is 10–51 finished homes against a central 31, inside the published 8–100 range. The ranking does not change: parking stays a distant fifth, since even the top value is about 1% of transit density's 3,500.

**Not tested.** Most affected Illinois homes are in more car-dependent places than any calibration city, and the conversion of parking saved into extra homes is untouched by this check.

## 3. Transit density: is Chicago's multiplier stable?

**What was done.** The main specification from `fit_lot_model.R` (Poisson by-right homes per square foot, density band and 2020 use, tract fixed effects, same filters) was rebuilt from the project records, with permit-free lots kept as zeros. The full-sample rebuild reproduces the main model (400–700 band 4.4×; the code stops if total homes differ). It was then refit for early and late periods, without the largest 1, 5 and 10 projects, without each of the 10 tracts with the most by-right homes, and split into "any project on the lot" and "homes per active lot".

| Band (sq ft of lot per home) | Full 2021–25 | 2021–23 | 2024–25 |
|---|---:|---:|---:|
| 1,000–1,350 | 2.4× (1.9–3.1) | 2.8× (2.1–3.8) | 2.0× (1.4–2.8) |
| 400–700 | 4.4× (3.1–6.3) | 5.2× (3.1–8.5) | 3.4× (2.1–5.4) |
| 300 or less | 13.3× (6.8–26.3) | 12.3× (5.2–29.1) | 17.2× (7.2–40.9) |

Ranges are 95% intervals with tract-clustered errors.

**Result.**

- **Period.** The 400–700 multiplier is 5.2 in 2021–23 and 3.4 in 2024–25. The intervals overlap heavily, so the data do not show a real change, but the point estimate is a quarter lower in the later period. An earlier-fit prediction of the later rate would have been about 50% too high. This fits a slowdown in building after 2023, but the check cannot say why.
- **Large projects and tracts.** Removing the largest 1, 5 or 10 projects moves the 400–700 multiplier only to 4.4–4.6. The 16 non-split variants span 3.4–5.2 for that band and only one fell outside the full-sample interval (the 5,000+ band, late period).
- **Where the multiplier comes from.** The chance a lot has any project is not higher in denser bands (400–700: 0.92×, interval 0.72–1.18). The entire multiplier comes from larger projects on the lots that get built (5.3× homes per active lot). In plain terms, denser zoning in Chicago raised how big projects are, not how often they happen. That matters for the Illinois transfer: it argues for treating a multiplier as an effect on project size, which suburban places with different assembly and approval conditions may not share.

**Effect on Illinois.** The Illinois transit-density results were *not* re-run with these alternative multipliers. If the result scaled proportionally with the 400–700 multiplier (an assumption), the range 3.4–5.2 against 4.4 would move 3,500 finished homes to roughly 2,700–4,100, which brackets the ADU estimate (4,300) at the top, so the order of those two is not settled. Selection into denser zoning and transfer to suburbs remain unresolved.

## 4. ADUs: does adoption level off by year three? (Seattle)

**What was done.** Seattle's issued attached and detached ADU permits were counted by policy year from an assumed reform date of 1 August 2019 (not verified here), compared with the mean of the four prior policy years (241.75 a year), and expressed as a share of the mean increment in years 3–5. Seattle already allowed ADUs before 2019, so this measures the extra effect of the 2019 changes, not legalization from zero. COVID-19 overlaps year 1.

| Policy year | Permits | Increase over pre-reform pace | Share of mature increase | Model assumes |
|---|---:|---:|---:|---:|
| 1 | 425 | 183 | 30% | 45% |
| 2 | 615 | 373 | 62% | 81% |
| 3 | 861 | 619 | 102% | 100% |
| 4 | 885 | 643 | 106% | 100% |
| 5 | 796 | 554 | 92% | 100% |

**Result.** Years 3–5 are flat within about ±8%, so the leveling off by year three is supported. Seattle ramps more slowly at the start: 23% of the five-year increase arrives in years 1–2 against the model's 29.6%. Holding the mature level fixed, the Seattle profile sums to 0.92 of the assumed profile. Applied to Illinois, that scales the 4,300 central estimate to about **3,950** (an 8% reduction), assuming finished homes scale like permits (not modelled, so only approximate). The ADU result stays in its published 1,800–10,500 range and its rank (third) is unchanged.

**Sensitivity.** A linear pre-reform baseline gives the same shape (factor 0.92). A January 2020 start gives 0.97. Attached and detached permits alone give 0.91–1.00 across the two start dates. Excluding ADUs on sites that also received a new single-family house permit within a year removes 38% of permits and shifts the profile earlier (factor 1.10–1.12); because that screen changes the answer, how the model's calibration cities defined ADU permits matters for comparison and was not checked here. Treat all of this as one city with no sampling uncertainty on the counts.

## 1. Missing Middle: Oregon HB 2001

**What was done.** HB 2001 required duplexes on single-family lots in 20 medium cities (10,000–25,000 people; deadline 30 June 2021) and broader middle housing in larger cities and the Portland metro (deadline 30 June 2022). The city lists come from the Oregon Department of Land Conservation and Development's list dated 2019-11-20 (read in full). For each city I took annual permitted buildings from the Census Building Permits Survey (observed, though Census imputes counts for places that do not report), averaged 2016–19 before and 2022–25 after (large and metro cities: 2023–25), and measured the change per 100 pre-reform one-unit buildings. Fifty Oregon places not on any list, with 10–200 one-unit buildings a year before, are the comparison group. The difference is the treated change minus the comparison change.

**Worked example.** Medium cities averaged about 100 one-unit buildings a year per 100 baseline and permitted 15.5 fewer afterwards; comparison places permitted 18.5 fewer. Difference: +3.0 one-unit buildings per 100. Two-unit buildings rose 3.4 against 0.5 in comparison places, a difference of +2.9 per 100, or about 5.8 extra homes per 100 pre-reform houses if duplexes were purely additional.

| Group (cities with usable data) | One-unit buildings | Two-unit buildings | Homes in 1–4 unit buildings | Interval for homes (bootstrap, 95%) |
|---|---:|---:|---:|---:|
| Medium cities, all places (15 of 20) | +3.0 | +2.9 | +7.1 | −13.7 to +28.5 |
| Medium cities, fully reported (9) | −10.8 | −0.7 | −14.7 | −34.8 to +2.4 |
| Large and metro excluding Portland, all places (29) | +15.2 | −0.1 | +15.8 | −5.9 to +45.2 |
| Large and metro, fully reported (22) | +0.1 | −0.6 | −0.4 | −20.7 to +22.0 |
| Portland alone (1) | +24.6 | −5.3 | +11.3 | not estimated |

Numbers are per 100 pre-reform one-unit buildings relative to the comparison group.

**What this shows.**
- **No clear duplex take-up.** Two-unit buildings rise by about three per 100 houses in the full medium-city sample and fall slightly in the fully reported sample. Both intervals include zero. Annual duplex permits in medium cities were 0.5–3.6 per 100 pre-reform houses in 2016–19 and 4.4–5.6 in 2021–25 (`oregon_hb2001_annual.csv`), so a rise did occur, but comparison places also rose from about 0.8–2.0 to 1.3–2.5.
- **The swap-versus-addition question cannot be settled.** One-unit permits move with the market. The intervals for total homes in 1–4 unit buildings run from large losses to large gains, and the sign flips between the full and fully reported samples. The pattern the plan calls "swap" (houses down, duplexes up) does not show clearly, and neither does "addition".
- **Comparison with the model.** The model's two-home scenario adds 3,078 permits and 644 finished homes (2,574 planned switches, 499 net homes from switches) and the four-home scenario adds 9,746 permits. Oregon's duplex response of roughly 3 per 100 houses is small, in the same direction as the model's finding that duplex-only reform is modest, but the Oregon intervals are too wide to test the model's magnitude. Oregon rules also differ from the model: they require duplexes only, local design and parking rules apply, and Portland's four-home and cottage-cluster rules are covered separately in [earlier work](../prototypes/missing_middle/counterfactual.md).

**Sample and weaknesses.**
- **Coverage.** Only 15 of the 20 medium cities have complete place records in the BPS file for the windows used (Canby, Klamath Falls, Prineville, Roseburg and The Dalles drop out). Only 9 are fully reported without Census imputation. Ontario's tiny pre-reform base (2.8 houses a year) is handled by pooling; the typical-city view in the CSV (`did_median`) is noisier and sometimes has the opposite sign.
- **Pandemic.** 2020–21 are excluded, but the 2021 boom (143 one-unit permits per 100 baseline in medium cities) and 2023–25 rate shock hit all places.
- **Control contamination.** Some comparison places may allow duplexes voluntarily; that biases differences toward zero. Reform dates are the statutory deadlines (assumed), not the dates each city actually adopted rules; earlier or later adoption blurs the window. Permits are not completions and demolitions are not netted out.
- **Pre-trends.** Medium cities and comparison places moved similarly in 2016–19 (both flat near 100), so pre-trends are not obviously divergent, but with 15 cities this is a weak test.

**Effect on Illinois estimates.** None applied. Oregon neither supports nor contradicts the two-home path; because the plan says to report descriptive changes when attribution is unclear, no input was varied. The Missing Middle ranking position (second of five) is unchanged.

## 5. Austin HOME (reduced, descriptive only)

**What was done.** The first annual report (read in full: the November 2025 council memo) states that HOME Phase 1 took effect 5 February 2024 and that 436 new housing units were approved, in two-unit, three-unit and duplex configurations. I checked whether the local Austin files (`data/raw/portland_rip/Austin_new_points.json`, the issued-permit extract) can link approvals to eligible sites. They cannot: the records carry only a date, coordinates and a free-text description. There is no HOME flag, parcel or zoning code, and the live permit feed was not queried for a HOME identifier.

As a crude descriptive screen, I counted new-construction permits per calendar year whose description mentions two- or three-unit, duplex or triplex forms (the count is rows, not projects, and depends on wording):

| Year | New permits | Multi-unit wording | Single-family wording |
|---|---:|---:|---:|
| 2022 | 3,328 | 118 | 2,537 |
| 2023 | 1,893 | 85 | 1,307 |
| 2024 | 2,060 | 208 | 1,236 |
| 2025 | 2,462 | 688 | 1,553 |
| 2026 (partial) | 2,408 | 319 | 1,726 |

Multi-unit wording rose about eightfold from 2023 to 2025 while single-family wording rose only about 20%. This is consistent with HOME shifting projects toward two and three homes, but it is not a measurement of uptake: wording changed with the code (for example, "townhouse" and per-unit permit rows), the counts cannot separate preserved homes, replacements and new sites, and the three-home model was not rerun against it.

**Conclusion.** The planned comparison of the share choosing two or three homes against the three-home model needs site-level HOME approvals. Without them, only the 436-unit total and the wording trend are available. No Illinois input was varied and the ranking is unchanged.

## 6. Fees: is there a case to test?

**What was done.** I reviewed the [fee evidence review](fee_cut_elasticity_and_implementation.md) and ran one web search for a jurisdiction with published before-and-after fee schedules, a known effective date, comparison places and permit data. The review's studies are either long panels with no clean dated dollar change (Florida and DuPage), pro formas without permit outcomes (RAND), or non-fee incentives (Bavaria, France, tax credits). The search returned inclusionary-requirement cuts and affordable-housing fee waivers (Redwood City, San Jose, Austin SMART Housing), which are conditioned on affordability set-asides and are too recent or too selective to compare. Search results were read as summaries only.

**Conclusion.** No qualifying case was found, so per the plan I stopped and estimated nothing. The evidence gap stands: the 7,600 central finished-home estimate for fees rests on elasticity assumptions, not on a validated local before-and-after response. Because fees are already the largest of the five central estimates, this is the largest unvalidated input.

## Overall

Five of the six checks produced something. None overturns the five-year ranking. The weakest link in the evidence is the fee estimate (check 6), which no local before-and-after case validates. Oregon (check 1) gives only a small, noisy duplex response and cannot say whether homes are added or swapped. The parking curve's dependence on commuting cannot be established from seven cities, the transit multiplier is robust to large projects but may be lower in recent years, and ADU timing is slightly slower than assumed (scale factor 0.92, about 3,950 rather than 4,300 completions). Austin shows a rise in multi-unit permit wording but no site-level linkage. Central estimates were left unchanged pending review.
