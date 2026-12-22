# Which additional markets should inform the Illinois ADU forecast?

**Earlier analysis.** The [screened model](adu_screened_results.md) now excludes Bellevue, Cary and Montgomery County. The original results below document the decision.

**Status (2026-12-21): Tacoma's corrected timing panel is included in the expanded pooled model, but full donor validation is incomplete.** Ordinance 28576 took effect May 1, 2019 according to an official-source search excerpt. The model now uses five full May-to-May periods through April 30, 2024, preserving the existing 51-tract sample. It has 40, 62 and 239 screened events in phases 1, 2 and 3–5. This changes the pooled ramp and statewide scenario, but does not add Tacoma to the separate six-place `challenge_multilevel` model or refresh the app. No matched holdout comparison has established that Tacoma improves prediction.

## What each source can tell us

| Market | Proposed use | Reason |
|---|---|---|
| Tacoma | Included in pooled timing panel; validation still pending | The [Washington screen](../prototypes/adu_uptake_benchmarks/output/wa_suburb_adu_screen.md) supplies raw permits; the pooled panel assigns them to five policy-anniversary years from May 1, 2019. Calendar-year totals are not the policy-year counts. |
| Montgomery County, MD | First suburban validation case, then a possible rate donor | The [suburban screen](../prototypes/adu_uptake_benchmarks/output/suburb_donor_adu_screen.md) finds 94 permits in 2025 across 244,979 single-family homes, or 0.38 per thousand. Unrelated work and legalizations can inflate counts while including ineligible homes depresses the rate. The net bias is unknown. |
| Cary, NC | Check predicted multi-year totals | Only 13 screened permits in 2021–25. Resolve zoning approvals versus issued building permits and verify zero years. Low counts are informative if coverage is complete. It shares a market with Raleigh and Durham. |
| Bellevue | Keep aside as previously decided | The flag starts in 2021. A later check could compare established rates within comparable policy years. |
| California regional extracts | Separate transfer check | [SCAG and OBI](ca_adu_regional_permit_screen.md) use different host definitions. Compare matched housing markets within stable policy periods after checking parcel linkage. A large number of cities under shared state reforms could dominate a pooled fit. |

These are preliminary classifications from selected sections of the linked project reports, [city comparison](adu_donor_city_comparison.md), [policy notes](adu_policy_documentation.md) and model code. I did not independently review municipal records or ordinances. The policy notes flag incomplete access to Tacoma ordinance text.

## 1. Build a comparable Tacoma panel

Work in [adu_uptake_benchmarks](../prototypes/adu_uptake_benchmarks/). Save the current fit, annual predictions and donor exclusions before changing inputs.

1. **Partly complete:** the date used is May 1, 2019, and the pooled donor panel now uses five full anniversary years ending before the 2025 reform. The date came from an official-source search excerpt; the ordinance text, eligible zones and prior rights still need full review. The period labels are midpoints, not calendar-year totals. Any pre/post change remains descriptive.
2. Extend collect_wa_suburbs.R and screen_wa_suburbs.R to obtain primary-house permits and audit permit status. Resolve the 138 missing issue dates and 29 unmatched parcels flagged across screened Tacoma records. Require confirmed issuance for the main series. Report losses by year and compare with application-date fallback separately. Match new houses on parcel within ±365 days with coverage on both ends. Manually check ambiguous pairs and parcel splits.
3. In model_non_ca_adus.R retain the first qualifying event per site across history, separate co-built units, and flag possible legalizations consistently with existing donors. Check whether current land-use code 11 drops homes reclassified after an ADU. Reconcile annual totals with municipal counts and document differences by exclusion.
4. Intersect city limits and historical eligible zones with tracts. Use the existing ACS vintage, six predictors and eligible-home allocation. Include every exposed tract-year with zero events. Check that counts sum to the screened series, exposure is positive and numerator and denominator cover the same area. Compare with the crude 61,789-home screen as a diagnostic only.

## 2. Decide what Tacoma improves

The pooled model has been refit with Tacoma's first two policy years and mature years. The planned pre-fit prediction at the median city effect and the observed-versus-predicted annual-rate comparison were not completed. Therefore, the updated ramp is an estimate from the included donor set, not a demonstrated improvement over a Tacoma holdout.

The following A/B/C comparison remains to be run with identical Illinois inputs, baseline deductions, completion lags and regulatory assumptions:

| Fit | Tacoma observations | Comparison |
|---|---|---|
| A | None | Reproduce the reference forecast |
| B | Years 3–5 only | B minus A measures the effect of adding mature observations |
| C | Years 1–5 | C minus B measures the effect of adding early observations, including any changes to other fitted coefficients |

Hold out each entire market in turn. Compare A, B and C on the same original markets, averaging absolute rate errors equally across markets. Show Raleigh and Durham early-year ratio errors individually and Tacoma as a separate external check. Report both ramp multipliers, annual and five-year Illinois permits and completions, and changes for Chicago, suburbs and downstate. Repeat with stricter legalization exclusions and alternative date handling. With three rollouts, show individual results alongside averages.

**Decision rule.** Prefer C if coverage and timing checks pass, average early-ratio error improves on the original rollouts and average held-out rate error does not increase versus A. Prefer B if only mature rates are credible and B improves held-out rates. Keep A if results depend on ambiguous records or neither alternative qualifies. Report all three as sensitivities. Avoid choosing based on the direction of the Illinois change.

## 3. Test suburban transfer and publish the comparison

For Montgomery, remove boilerplate-only hits, separate existing-unit legalizations, and match the county permitting footprint excluding separately permitting municipalities. For Cary, verify feed continuity before filling zeros. Build comparable exposures, then compare each held-out total with A and the preferred Tacoma fit. If both overpredict, investigate suburban transfer before changing statewide assumptions. Test Montgomery separately as a rate donor only after reconciling coverage. Preserve an independent check if it enters training.

Publish the audit and model comparison even if A wins. When a donor is accepted as fully validated, add required downloads and caches to the rebuild, update fixed count checks and donor descriptions, rerun the ADU stage and refresh provenance, methods and range calculations. Tacoma's timing-only update is already in the analytical pooled snapshot; record app integration as pending in `APP_PLAN.md` and leave the app snapshot unchanged until requested.

## 4. Test California neighborhood predictors alongside Tacoma

Start this analysis in parallel with the Tacoma audit. California can help answer a different question. Within a given city and year, do neighborhoods with different housing values, housing stock and household characteristics have similar relative uptake patterns to those in the six-market model?

| 2018–25 extract | Screened events | Distinct raw county, jurisdiction and APN combinations | First use |
|---|---:|---:|---|
| Southern California | 82,690 | 74,694 | Test tract predictors first. Check Riverside and San Bernardino for overlap with Illinois alongside coastal cities. |
| Bay Area | 19,957 | 19,221 | Independent replication after verifying actual host use. Check sensitivity to missing parcel IDs in San Jose. |

Counts come from all rows of both local no_sfd_match extracts. Raw keys are a diagnostic. Repeated keys can represent multiple units or records. Verify normalized parcel histories before selecting the first qualifying event. The [regional screen](ca_adu_regional_permit_screen.md) was reviewed for definitions and limitations and the [timeline](ca_adu_law_timeline.md) in part. Underlying laws and individual permits were not independently reviewed.

1. Rebuild the tag caches and check reuse terms before production use. Match actual existing single-family hosts and eligible housing denominators by tract, including zero-event tracts. Audit 2024 land-use backcasting in SCAG and the 2020 zoning proxy in OBI. Start with 2018–24 and check 2025 separately for legalizations and incomplete new-house matching.
2. Compare the six ACS predictors jointly with Illinois, reporting the share of eligible Illinois homes covered by comparable tracts by region. Select on housing characteristics before looking at uptake. Check results excluding Los Angeles city, which supplies 44% of SCAG events.
3. Fit regional Poisson models with eligible homes as exposure and a separate intercept for each jurisdiction-year. Compare predicted tract shares within cities against the existing model. This absorbs common local annual changes while leaving neighborhood differences to estimate the predictor relationships.
4. Test California-derived slopes in place of the current six slopes, refitting levels and ramp on non-California training markets only. Compare held-out tract allocation and city totals against the original approach, including the Chicago pilot and suburban checks. Report Illinois changes by region. Use California slopes centrally only if gains persist across markets and the two regional samples give compatible results. Otherwise publish the sensitivity. Keep California out of the rollout timing estimate because successive reforms overlap.
