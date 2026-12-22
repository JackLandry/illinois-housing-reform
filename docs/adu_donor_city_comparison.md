# ADU donor cities: policy context, eligible homes and rates

Status: exploratory. Tacoma's five policy-anniversary periods now feed the expanded pooled seven-state model, but not the separate six-place `challenge_multilevel` model or the app snapshot. This is a timing-panel inclusion, not a completed data-quality audit or evidence that Tacoma improves out-of-sample prediction. Bellevue remains a candidate only. Numbers for existing cities are copied from `prototypes/adu_uptake_benchmarks/output/non_ca_adu_summary.md` and `challenge_multilevel.md`; Bellevue and Tacoma raw-calendar summaries come from `prototypes/adu_uptake_benchmarks/screen_wa_suburbs.R` (output in `output/wa_suburb_adu_screen.md`).

**Source-reading flags.** For Bellevue and Tacoma I read search-result excerpts of the city pages and the Municode/ADU Rulebook summaries of the codes. Tacoma's May 1, 2019 effective date for Ordinance 28576 was checked in an official-source search excerpt. The Bellevue ADU Reform page itself returned only an image. The existing cities' policy history is from this repo's `docs/adu_rollout_inventory.md` and `prototypes/adu_uptake_benchmarks/ordinance_timelines.md`, which I did not re-verify.

## 1. All cities in the ADU sample

"Eligible SF homes" is the model's denominator: ACS 1-unit homes inside the city, adjusted for zoning or tract overlap where the pipeline does so. Rates are permits per 1,000 eligible single-family homes per year (observed permits, not completions).

| City | Role | Policy regime during the permit window (key dates) | Eligible SF homes | Observed rate per 1,000 per year |
|---|---|---|---|---|
| Chicago, IL | Training panel (pilot areas, North and Northwest) | May 2021 pilot: conversion units and coach houses in five areas; April 2026 permanent program | 60,436 site-years (2022–25) | See `challenge_multilevel.md` (not re-derived here) |
| Raleigh, NC | Training panel | July 2020: detached ADUs on most residential lots (R-1 to R-10) | 102,108 | 0.20–0.38 (2021–25) |
| Durham, NC | Training panel | Oct 2019 Expanding Housing Choices (ADUs by right on qualifying lots, expanded Urban Tier) | 49,646 | 0.32–1.07 (2020–25) |
| Portland, OR | Training panel | ADUs citywide since 1998; SDC waiver 2010 (made permanent with STR covenant Aug 2018); Aug 2021 two-ADU rule | 141,847 | 0.54–1.78 (2018–25); 0.54–0.80 for 2020–25 |
| Bend, OR | Training panel | Single-ADU window 2020–24; July 2025 two-ADU ordinance | 28,701 | 1.19–1.99 (2020–24) |
| Minneapolis, MN | Training panel | 2014 ADUs allowed; Mar 2021 owner-occupancy removed, parking minimums repealed | 91,116 | 0.08–0.11 (2022–25) |
| Seattle, WA | Descriptive/other analyses | 1994 attached; 2009–10 detached citywide; 2019 parking and owner-occupancy removed; June 2025 two detached | 168,957 | 1.95–2.27 (2020–25) |
| Tempe, AZ | Descriptive only (one year) | AZ HB 2720 (2025) state-driven reform | 39,443 | 0.61 (2025 only) |
| **Bellevue, WA** | **Candidate** | Attached ADUs only until June 2025; owner-occupancy removed July 2023; size cap 800 to 1,200 sq ft July 2023; detached allowed June 2025 | 34,363 | 0.20 (2021) rising to 0.76 (2025) |
| **Tacoma, WA** | **Pooled timing donor; not the six-place model or app** | Ord. 28576 effective May 1, 2019; Home in Tacoma changes in 2025 | 61,789 (crude place-level denominator; not used for pooled tract exposure) | Raw calendar-year descriptive rates below; pooled phase observations use five complete anniversary years |

Chicago's rate is 28 permits divided by 60,436 eligible site-years. Bellevue and Tacoma rates use the place-level ACS 2020–24 count of 1-unit homes (`acs_wa_places_2024.csv`) as the denominator, so they are **lower bounds on the rate** (no zoning, lot-size or overlay screen). The other cities' denominators are tract-based and zoning-adjusted, so the comparison is not exact.

## 2. Bellevue, WA: what is known

**Observed:** the city's ADU permit layer flags ADUs only from 2021, so I count 2021 onward and treat earlier years as unmeasured. Single-family hosts are guaranteed by using only single-family permit types (Single Family New, Addition, Remodel, Middle Housing New). After the status filter and one-per-parcel rule there are 80 existing-home ADUs in 2021–25 (7, 12, 19, 16, 26) plus 47 new-home ADUs (3, 5, 5, 10, 24); 2026 to date adds 32 and 95 and is excluded from rates as a partial year.

**Policy (partial sources):**

| Date | Change | Source |
|---|---|---|
| 1993, 1998, 2007 | LUC 20.20.120 first adopted and amended (attached ADUs with owner occupancy and an 800 sq ft cap) | Municode history of the section (listing only; text not read) |
| 2021 | Several amendments (Ord. 6567, 6575, 6616). Substance not read | Municode history listing |
| Jul 17, 2023 | Ord. 6746: removed owner-occupancy requirement, allowed separate ownership (condominium), raised size cap from 800 to 1,200 sq ft or 40% of the structure | City ADU Reform LUCA page (search excerpt) |
| Jun 24, 2025 | Ord. 6851: detached ADUs first allowed; up to two ADUs per lot | ADU Rulebook summary |
| Jul 2026 | Ord. 6931 and 6947 (middle-housing wording, re-enactment) | ADU Rulebook summary |

**What it means for the model:** Bellevue's 2021–25 permits are almost entirely attached or internal ADUs, so it is a **restrictive-then-relaxed attached-only regime**, not a legal match for a full detached-ADU reform. The rate rise from 0.20 to 0.76 per 1,000 straddles the 2023 owner-occupancy change, but only 5 years of data on 7–26 permits per year makes any trend very uncertain (one extra permit moves 2021 by 0.03 per 1,000). Bellevue's very high home values (ACS median $1.34M, owner share 52%) also make it unlike Illinois suburbs.

## 3. Tacoma, WA: what is known

**Observed:** 827 ADU permits after cleaning (2006–2026), of which 706 sit on parcels coded 11 (single-family) in the state parcel layer; the rest are on 2-unit/other-use parcels or unmatched (29). 138 permits had no issue date and are dated by application date. Annual existing-home single-family counts (2019–25): 31, 47, 81, 81, 87, 57, 54.

**Policy (partial sources):**

| Date | Change | Source |
|---|---|---|
| Before 2019 | One ADU per lot with a recorded agreement that the owner live on site; detached ADUs mostly only through a Residential Infill Pilot Program | Ord. 28576 text and city summary (search excerpts) |
| Mar 19, 2019 (adopted); effective May 1, 2019 | Ord. 28576 package: detached ADUs allowed in single-family and mixed-residential districts (R-1, R-2, R-2SRD, HMR-SRD); separate ADU land-use permit removed; owner-occupancy requirement and recorded agreement removed | Official-source search excerpt |
| Feb 1, 2025 | Home in Tacoma: two ADUs per lot, attached or detached, on any legally established lot regardless of size; no ADU parking requirement; 1,000 sq ft habitable cap; no owner-occupancy | ADU Rulebook summary of TMC 13.06.080A |
| Mid 2025 | State HB 1337 compliance (two ADUs, no owner-occupancy mandate) | Rollout inventory |

**What it means for the model:** the current pooled panel assigns Tacoma five complete policy years, May 1, 2019–April 30, 2024, as phases 1, 2 and 3–5. It does not interpret calendar 2019 as a full post-policy year. The fitted ramp uses 40, 62 and 239 screened events (mature phases combined) across the pre-existing 51-tract sample. This improves timing coverage but does not resolve the crude denominator, missing-date, eligibility, or concurrent-policy concerns above. The raw calendar rates remain descriptive and are not the policy-year series used by the pooled model.

## 4. Why not use California?

I could not find a recorded reason in this session's history; what the repo documents is:

1. **Policy kept changing.** California loosened ADU rules every year from 2017–2025, so a California year effect mixes policy and market (`docs/abandoned_ideas.md`, market-environment ADU elasticity section; `docs/adu_lit_review.md` section on rates).
2. **Illinois is far from California's value range.** Illinois tracts average about $283k median home value against California's $930k, and 40% of Illinois single-family homes are in tracts below California's first percentile. The old model clipped covariates and extrapolated (`docs/adu_legacy_methods.md`).
3. **Single-state design.** The old model used 15 California counties and one state's statewide laws, with county effects that have no Illinois equivalent.

The California tract model was deprecated in favor of the multi-city, city-level benchmark pipeline. California cities are still used for narrow checks (the new-house ADU attach rate in `DEFERRED.md`). I did not use them as donors here. If your reason was different, tell me and I will record it.

**Update:** the user chose Tacoma over Bellevue as the Washington donor. Full ordinance timelines and documentation status for every city are in [adu_policy_documentation.md](adu_policy_documentation.md).

## 5. Other suburban candidates

Ranked by how likely they are to be usable. "Checked" means I queried the public endpoint; "not checked" means I only saw a search result.

| Candidate | Why it fits | Data status |
|---|---|---|
| Kirkland, WA | Eastside suburb, ADU counts 2017–2026 (6–91 a year) against single-family permits; Missing Middle program | Checked: annual counts only, no permit rows. Good for validation, not a training panel |
| Spokane County, WA | Low-density, lower-cost suburban/rural setting closest to downstate Illinois | Checked: 6,839 permits (2024–25 only), 55 mention ADU; short window |
| Montgomery County, MD | ADUs allowed countywide after ZTA 19-01 (effective Dec 31 2019) | **Checked and screened** (Socrata `m88u-pqki`, county DPS only): existing-home ADU permits 0.14-0.38 per 1,000 single-family homes, 2020-25 (lower bound; 244,979-home denominator has no zoning screen). Boilerplate "This is an Accessory Dwelling Unit" text may overstate. See `suburb_donor_adu_screen.md` |
| Evanston, IL and Oak Park, IL | Closest legal and geographic match to Illinois suburbs | Pending records request per existing pipeline notes |
| Spokane Valley, Redmond, Renton, Kent (WA) | Similar state law to Bellevue and Tacoma | Not found in a public permit feed from my searches |
| Eugene, Hillsboro, Beaverton, Gresham, Salem (OR) | Suburban Oregon donors | No usable open permit feed found; Salem's layer has 626 rows |
| Cary, NC | Same state as Raleigh and Durham; ACT 32 effective Jun 2 2025 | **Checked and screened** (Opendatasoft `permit-applications`, has parcel PIN): 0.02-0.11 per 1,000 (2021-25), counts of 1-6 a year, so noisy; 14 permits in partial 2026 are the first post-reform signal |
| Apex, NC | Same | Checked: no usable permit feed found; rules known only from third-party sites |
| Chapel Hill, NC | Same | Checked: June 2023 reform, but the only open permit layer covers 2013-2016 |

California suburbs are deliberately excluded as discussed above.

## 6. Remaining Tacoma and Bellevue checks

1. Replace the place-level denominator with a tract- and zone-adjusted count to match the existing cities.
2. Read Tacoma Ordinance 28576 in full to confirm the effective date, eligible zones and prior rights, and define which permits are first-ADU legalizations versus conversions. The effective date used here is based on an official-source excerpt, not a full-text review.
3. Reconcile counts to city reports (Bellevue and Tacoma publish ADU summaries).
4. Decide whether Tacoma's 2019 ramp and Bellevue's attached-only regime match the Illinois policy scenario being estimated.
