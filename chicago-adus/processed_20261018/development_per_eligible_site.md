# ADU development per year per potentially eligible site

## Measure and headline rates

Observation cutoff: **October 16, 2026**. The permit extract was downloaded 2026-10-18 and has issue dates through 2026-10-16. Development retains the agreed assumption: a matched ADU construction permit implies construction, and the number of units comes from the selected application. Permit issuance supplies a timing proxy; completion evidence is not required.

**Annual rate = assumed ADU units ÷ (potentially eligible property sites × observed years).** Multiply by 1,000 to express units per 1,000 eligible sites per year. For example, 10 units across 10,000 sites over two years is 0.5 units per 1,000 sites per year. This measures units per property, not units per existing dwelling or the probability that an unused site develops.

| Permit stage | Housing type | Eligible sites | Observed years | ADU units | Units / 1,000 sites / year |
| --- | --- | --- | --- | --- | --- |
| Pilot | Single-family | 55,197 | 4.918 | 37 | 0.136 |
| Pilot | Multifamily | 39,552 | 4.918 | 340 | 1.748 |
| Pilot | Single-family + multifamily | 94,749 | 4.918 | 377 | 0.809 |
| Expansion | Single-family | 111,293 | 0.545 | 6 | 0.099 |
| Expansion | Multifamily | 106,275 | 0.545 | 49 | 0.846 |
| Expansion | Single-family + multifamily | 217,568 | 0.545 | 55 | 0.464 |

Stage 1 exposure runs May 1, 2021–March 31, 2026. Stage 2 runs April 1, 2026 through the cutoff. Each full calendar year contributes one year; a partial year contributes its inclusive observed days divided by 365 (366 in a leap year). The stock pool is held constant within each stage. These are average observed annual paces, with partial periods adjusted for exposure, and are not forecasts.

## Calendar-year development

The 2026 row is split at April 1 because the eligible geography and denominator change. The two 2026 rates should not be added. Every full-year row uses a full year of exposure, and zero-output areas remain in the CSVs.

| Year | Permit stage | Observed days | SFH + MF ADUs | Eligible sites | Units / 1,000 sites / year |
| --- | --- | --- | --- | --- | --- |
| 2021 | Pilot | 245 | 28 | 94,749 | 0.440 |
| 2022 | Pilot | 365 | 116 | 94,749 | 1.224 |
| 2023 | Pilot | 365 | 65 | 94,749 | 0.686 |
| 2024 | Pilot | 366 | 69 | 94,749 | 0.728 |
| 2025 | Pilot | 365 | 85 | 94,749 | 0.897 |
| 2026 | Pilot | 90 | 14 | 94,749 | 0.599 |
| 2026 | Expansion | 199 | 55 | 217,568 | 0.464 |

## Rates by area and housing type

These geographic tables include all screened zoning inside each area polygon. The RS-only table and CSV subset should be used to examine the area-specific RS restrictions. Single-family and multifamily use the same assessor-stock definition in numerator and denominator. Townhomes, mixed-use and ambiguous types remain separate in the CSVs.

### Pilot

| Area | SFH ADUs | SFH units / 1,000 / year | MF ADUs | MF units / 1,000 / year |
| --- | --- | --- | --- | --- |
| North | 22 | 0.495 | 174 | 2.650 |
| Northwest | 11 | 0.369 | 138 | 2.688 |
| West | 3 | 0.194 | 7 | 0.226 |
| South | 0 | 0.000 | 21 | 0.549 |
| Southeast | 1 | 0.025 | 0 | 0.000 |

### Expansion

| Area | SFH ADUs | SFH units / 1,000 / year | MF ADUs | MF units / 1,000 / year |
| --- | --- | --- | --- | --- |
| Zone 1 | 6 | 0.371 | 37 | 1.409 |
| Zone 2 | 0 | 0.000 | 1 | 0.222 |
| Zone 3 | 0 | 0.000 | 1 | 0.581 |
| Zone 4 | 0 | 0.000 | 6 | 1.011 |
| Zone 5 | 0 | 0.000 | 1 | 1.002 |
| Zone 6 | 0 | 0.000 | 1 | 0.558 |
| Zone 7 | 0 | 0.000 | 1 | 0.423 |
| Zone 8 | 0 | 0.000 | 1 | 0.633 |
| Zone 9 | 0 | 0.000 | 0 | 0.000 |
| Zone 10 | 0 | 0.000 | 0 | 0.000 |
| Outside RS areas: RT/RM | 0 | 0.000 | 0 | 0.000 |
| Outside RS areas: B/C | 0 | 0.000 | 0 | 0.000 |

### Expansion: RS-zoned subset

| Area | RS SFH ADUs | SFH units / 1,000 / year | RS MF ADUs | MF units / 1,000 / year |
| --- | --- | --- | --- | --- |
| Zone 1 | 6 | 0.475 | 24 | 1.747 |
| Zone 2 | 0 | 0.000 | 0 | 0.000 |
| Zone 3 | 0 | 0.000 | 1 | 3.190 |
| Zone 4 | 0 | 0.000 | 6 | 1.728 |
| Zone 5 | 0 | 0.000 | 1 | 1.287 |
| Zone 6 | 0 | 0.000 | 0 | 0.000 |
| Zone 7 | 0 | 0.000 | 1 | 0.464 |
| Zone 8 | 0 | 0.000 | 0 | 0.000 |
| Zone 9 | 0 | 0.000 | 0 | 0.000 |
| Zone 10 | 0 | 0.000 | 0 | 0.000 |

## Older applications in the expansion's permit activity

A project's permit stage is determined by the issue date, while its application stage is determined by submission. A permit issued after April 1 can come from a pilot-period application. Those units belong in the observed permit-date activity, but they do not establish an effect of the expansion.

Across the full matched construction sample, 58 ADUs have expansion-period permit dates: 25 from pilot applications and 33 from expansion applications. Within the matched, eligible SFH/MF rate numerator, the corresponding counts are **55 total, 25 older-pipeline and 30 same-stage units**.

The expansion has only 199 days of observation, while the earlier matched timing analysis found a 166-day median from recorded approval to permit issuance among forward observed matches. Recent applications therefore have much less time to reach the permit stage. These stage averages are descriptive and do not establish that changing eligibility increased or reduced development.

## Coverage and reconciliation

| Permit stage | Coverage | Address projects | ADU units |
| --- | --- | --- | --- |
| Expansion | Included: other residential type | 2 | 2 |
| Expansion | Included: single-family or multifamily | 48 | 55 |
| Expansion | No unique residential site link | 1 | 1 |
| Pilot | Included: other residential type | 4 | 4 |
| Pilot | Included: single-family or multifamily | 316 | 377 |
| Pilot | Linked site outside eligibility screen | 1 | 1 |
| Pilot | No unique residential site link | 6 | 8 |

The audit preserves all **448 assumed ADUs at 378 selected addresses**. Of these, 438 units enter some residential-type rate and 432 enter the single-family/multifamily rates. Units without a unique property-site link or outside the denominator screen are retained in the audit and excluded from rate numerators. No units are assigned a housing type or geography by assumption.

A property can have more than one selected address project. Unit quantities retain the existing address-based project selection, while distinct developed-site counts collapse repeated site identifiers within each reporting period. Different projects on a common site retain their separately matched permit families. Distinct site counts across years therefore need not sum to the stage-wide distinct-site count.

## Reproducible method and limits

1. Start with `construction_assumed_projects.csv`: select each address once using its latest linked approved application with a positive unit count, or its latest linked application with a count if none is approved. Retain the existing gross unit estimate and flags. Date the selected quantity using the earliest qualifying permit issue linked to that selected application, as in the construction follow-up.
2. Link the application's recorded assessor PIN candidates to the canonical residential property site in the **permit stage's** stock. Pilot-period permits use 2021 stock; expansion-period permits use 2026 stock, including carryover pilot applications. Condo-unit PINs and explicit tiebacks use the same site collapse as the denominator. A supporting nonresidential parcel does not create a second residential candidate. Require one residential site, then the same eligibility screen as the denominator.
3. Use that stock site's housing type, area and zoning in both numerator and denominator. The application's one-unit/multiple-unit field and current assessor type are not substituted for the chosen stage stock. Reproduce and check the existing application-stage crosswalk as a reconciliation step; retain both application and permit stages in the project audit.
4. Aggregate units and distinct developed sites by permit stage, calendar year, area and housing type. Include every eligible denominator cell, even where it has zero linked development. The RS-only view restricts both numerator and denominator to RS zoning. The combined SFH/MF rate is total units divided by their summed site-years, not an unweighted average of subgroup rates.
5. Divide by stage-specific site-years. These are rates against a fixed stock pool; previously used sites are not removed from the risk set, and eligibility is not reconstructed year by year. The first-year pilot stock/zoning and current expansion stock/zoning are approximations with the limits documented in `property_denominators.md`.

Potentially eligible does not mean confirmed eligible for a specific owner/project. Owner occupancy, annual cap availability, administrative adjustments, remaining ADU capacity, lawful age/unit history and physical/code feasibility remain incompletely observed. Existing-unit legalizations are included, so this is gross assumed program delivery, not verified net new physical housing supply. Current stock can also reflect changes after an earlier project. Permit text/address matching misses some projects, and issued-permit records incompletely observe pending activity. These factors limit both the level and the comparison of rates.

## Saved files

- `development_rates_by_stage.csv`: annualized stage averages by area/type, geographic and RS-only views, with older-pipeline and legalization quantities.
- `development_rates_by_year.csv`: calendar-year rates, with separate 2026 pilot and expansion exposure periods.
- `development_project_site_audit.csv`: every selected project, both stage assignments, site/type links, quantities and exclusions.
- `development_rate_coverage.csv`: exact reconciliation of all selected projects and units.
- `development_rates_metadata.json`: observation dates, conventions and hashes of inputs.

Recreate from the prepared construction and denominator outputs with `python3 scripts/analyze_development_rates.py`. The optional `--through YYYY-MM-DD` argument restricts permit observation; it cannot extend past the latest issue date in the selected permit-source manifest. `ADU_OUTPUT_DIR` chooses a prepared output directory.

Related documentation: [construction follow-up](construction_followup.md), [property denominators](property_denominators.md), [approval-to-permit timing](approval_permit_timing.md). Raw source queries and source refresh dates remain in the dated metadata bundles referenced by those reports.
