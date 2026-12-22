# Chicago Near-Transit Parking and Discretionary Zoning: 2019–2026 Assessment

> **Update, 2026-12-14:** the 2019–2023 data was rebuilt and the before/after result below (section 4) changed: the two groups no longer appear to decline in lockstep, though the evidence is modest. See [the rebuild](chicago_transit_parking_rebuild.md).
>
> **Rules corrected, 2026-12-14:** the table in section 1 now follows the ordinances themselves. The main change: the 2022 reform also *capped* parking at half the normal minimum in B, C and D zones, so results for 2022–2025 are not the effect of lower minimums alone.

Research snapshot: 2026-12-14. This memo evaluates whether residential projects near Chicago rail transit that require a discretionary City Council rezoning or Planned Development (PD) provide more parking—potentially as a concession to aldermanic or neighborhood concerns—than projects proceeding without a zoning map change (by-right or with Zoning Board of Appeals [ZBA] relief alone), and how parking ratios evolved across Chicago's 2022 and 2025 parking reforms.

It builds on the 2024–2026 permit screen in [chicago_transit_parking_screen.md](chicago_transit_parking_screen.md) and [chicago_transit_parking_pilot.md](chicago_transit_parking_pilot.md), extending the sample back to 2019 using City of Chicago building permits and City Clerk ELMS zoning-reclassification records.

---

## 1. Policy background: Chicago's near-transit parking rules

| Period | Policy regime | Rail TOD radius | Residential parking minimum |
|---|---|---|---|
| **2013–Jul 2022** | 2013 / 2015 / 2019 TOD Ordinances | 1,320 ft since Nov 2015 (2,640 ft on pedestrian streets); some bus corridors added 2019. The 600 ft and 1,200 ft distances were the 2013 rules | **50% reduction by right** in B, C and D zones (0.5 spaces/unit where the normal minimum is 1). Going below 50% required a **ZBA Special Use**, Type 1 rezoning, or PD. [2015](https://occprodstoragev1.blob.core.usgovcloudapi.net/lsmatterattachmentspublic/f8ccbb3b-d79a-46a1-967c-2354279743c7.pdf), [2019](https://occprodstoragev1.blob.core.usgovcloudapi.net/lsmatterattachmentspublic/e0fe1274-7f94-4b98-a879-ad0a3769fdc6.pdf) |
| **Jul 21, 2022–Jul 15, 2025** | **Connected Communities Ordinance (CCO)** | **0.5 mile** around CTA/Metra rail stations; 0.25 mile around key bus corridors | **50% reduction by right**; down to **0 spaces** via **Administrative Adjustment** (or **by right** if at least 50% of homes are affordable). **Maximum added in B, C and D zones:** no more than 50% of the normal minimum without an Administrative Adjustment. Not in R zones. [Ordinance](https://occprodstoragev1.blob.core.usgovcloudapi.net/lsmatterattachmentspublic/96c22c3f-9fb6-4a13-8902-593d02faa3f0.pdf) |
| **Jul 16, 2025–present** (passed; in effect on publication, possibly Sept 2025) | **By-Right Zero Parking Ordinance** | Same TSL boundaries (0.5 mi rail / 0.25 mi key bus) | **0 spaces by right** across most zoning districts, **except** Downtown "D" districts and Metra-only TSLs (minimums halved; admin adjustment for lower). The 2022 maximum was not changed. [Ordinance](https://occprodstoragev1.blob.core.usgovcloudapi.net/matterattachmentspublic/d5cbfa2f-bfa3-4c5b-bdc8-5462044a5599.pdf) |

Pre-2022 by-right projects faced a 50% parking floor. From July 2022 the same 50% line was still the by-right floor, with an easier route below it, and also became a ceiling in B, C and D zones. From 2025 by-right projects near CTA rail outside downtown could drop to zero. Comparing **by-right/ZBA** vs. **Council rezoning/PD** projects across regimes tests whether discretionary zoning approvals keep parking elevated when legal minimums fall.

---

## 2. Data and sample construction

### 2.1 2024–2026 web-verified screen (`n = 92` clean projects)
Starting from the 101 permit records in [chicago_transit_parking_screen.md](chicago_transit_parking_screen.md) (all `PERMIT - NEW CONSTRUCTION` records issued 2024 through 2026-12-14 with `residential_unit_change >= 10` within 0.5 straight-line miles of CTA or Metra stations):
- **Supplemental verification:** Web searches filled all 27 previously `Unknown` car-space counts (4 as complex-wide shared counts), identified missed alternate-address rezonings and PDs among `No direct match` rows, and added **tenure** (`Rental` vs. `Condo`) and **unit mix / bedroom counts**.
- **Exclusions & deduplication:** Excluded 1 foundation-only permit (`2938 W FULLERTON AVE`), 1 revision permit (`537 W DRUMMOND PL`), 2 duplicate shared-complex rows (`4540 S STATE ST` and `1320 S ASHLAND AVE`, adjusting `4520 S STATE ST`, `1304 S ASHLAND AVE`, and `520 W HOBBIE ST` to complex-wide unit denominators), and 4 unresolved `Council Introduction`/`Referred`-only rows (`917 W BELMONT AVE`, `1628 W DIVISION ST`, `919 W BELMONT AVE`, `1529 N FREMONT ST`).
- **Classification:** Following the research design, **ZBA variations/special uses are grouped with by-right** (`No zoning change (By-right + ZBA)`, `n = 44`), while City Council map amendments and PDs form `Zoning change (Council/PD)` (`n = 48`).

### 2.2 2019–2023 historical extension (`n = 69` projects with parking)
Because Chicago's `residential_unit_change` field is only populated starting in 2024 (`2024: 56`, `2025: 67`, `2026: 52`), we pulled all **7,056** `PERMIT - NEW CONSTRUCTION` records issued 2019–2023 from the Chicago Data Portal (`ydr8-5enu`, verified exact count against Socrata `count(*)`):
- Computed straight-line distances to [cta_stations.geojson](../prototypes/parking_demand/chicago_rail_permits/data/cta_stations.geojson) and [metra_stations.geojson](../prototypes/parking_demand/chicago_rail_permits/data/metra_stations.geojson) (`<= 0.5` miles).
- Parsed 10+ unit residential projects and car-space counts from `work_description`, excluding foundation/caisson/superstructure-only and revision permits and deduplicating by street address (`116` projects, `69` with parsed parking counts).
- Downloaded all **6,799** City Clerk `Zoning Reclassification` records (2010–2026) from ELMS and matched both exact street numbers and address ranges (e.g., `3182-3200 S ARCHER AVE`) introduced on or before permit issuance.

Combining both periods yields **161 clean projects** (2019–2026) with parking counts, unit denominators, rail distances, and zoning classifications.

---

## 3. Results: 2024–2026 web-verified cross-section (`n = 92`)

### 3.1 Unadjusted vs. tenure-stratified comparisons

| Tenure | Zoning group | N | Mean units | Mean spaces/unit | Median | Weighted | % Zero parking |
|---|---|---:|---:|---:|---:|---:|---:|
| **All (clean)** | No zoning change (By-right + ZBA) | 44 | 36.2 | **0.60** | 0.50 | 0.49 | 6.8% |
| **All (clean)** | Zoning change (Council/PD) | 48 | 81.0 | **0.45** | 0.44 | 0.42 | 6.2% |
| **Condo** | No zoning change | 10 | 27.3 | **0.97** | 1.00 | 0.82 | 0.0% |
| **Condo** | Zoning change | 3 | 18.0 | **1.03** | 1.00 | 1.04 | 0.0% |
| **Rental** | No zoning change | 28 | 42.9 | **0.50** | 0.46 | 0.43 | 10.7% |
| **Rental** | Zoning change | 43 | 87.5 | **0.40** | 0.42 | 0.41 | 7.0% |

Unadjusted, rezoned projects appear to have *less* parking (`-0.180` spaces/unit, `p = 0.017` among known-tenure projects). However, this gap is driven by **confounding**:
1. **Tenure:** Condos build roughly **1.00 space/unit** regardless of zoning and disproportionately avoid City Council rezonings (10 of 13 condos are in the no-change group).
2. **Project size & transit proximity:** Rezoned projects are more than twice as large (mean 81.0 vs. 36.2 units), and distance to rail strongly increases parking.

### 3.2 OLS regressions on `spaces_per_unit` (2024–2026, known tenure `n = 84`)

- **Unadjusted (`zoning_change`):** `-0.180` (`SE = 0.074`, `p = 0.017`)
- **+ Tenure (`Rental` vs. `Condo`):** `zoning_change = -0.077` (`SE = 0.065`, `p = 0.24`); `tenureRental = -0.518` (`p < 0.001`)
- **+ Full controls (`tenure + log(units) + dist_miles + rail_type + issued_year`):**
  - `zoning_change`: **`-0.037`** (`SE = 0.063`, `p = 0.56`) — indistinguishable from zero (`-0.014`, `SE = 0.060`, `p = 0.81` when including `Unknown` tenure, `n = 92`).
  - `tenureRental`: **`-0.448`** (`SE = 0.089`, `p < 0.001`)
  - `dist_miles`: **`+0.838`** spaces/unit per mile (`SE = 0.210`, `p < 0.001`)
  - `log(units)`: `-0.054` (`SE = 0.036`, `p = 0.14`)
- **Linear probability model for `zero_parking` (full controls):** `zoning_change = -0.023` (`SE = 0.061`, `p = 0.71`).

### 3.3 Post–July 16, 2025 sensitivity (`n = 33` known tenure)
Among permits issued on or after July 16, 2025, no-change rentals (`n = 10`) average **0.295** spaces/unit (median `0.256`) versus **0.384** (median `0.450`) for rezoned rentals (`n = 17`). In a controlled OLS regression, `zoning_change` flips to **`+0.057`** (`SE = 0.104`, `p = 0.59`)—suggestive of the hypothesized direction, but imprecise given small sample size and the lag between zoning approval and permit issuance.

---

## 4. Results: 2019–2026 Difference-in-Differences (`n = 161`)

### 4.1 Parking ratios across policy regimes

| Policy regime | Zoning change (Council/PD) | N | Mean units | Mean spaces/unit | Median | Weighted | % Zero parking |
|---|---|---:|---:|---:|---:|---:|---:|
| **1. Pre-CCO** (`< Jul 21, 2022`) | No (By-right + ZBA) | 23 | 60.0 | **0.716** | 0.600 | 0.530 | 0.0% |
| **1. Pre-CCO** (`< Jul 21, 2022`) | Yes (Council/PD) | 27 | 135.0 | **0.586** | 0.469 | 0.646 | 0.0% |
| **2. CCO** (`Jul 21, 2022–Jul 15, 2025`) | No (By-right + ZBA) | 31 | 46.5 | **0.642** | 0.529 | 0.499 | 6.5% |
| **2. CCO** (`Jul 21, 2022–Jul 15, 2025`) | Yes (Council/PD) | 42 | 96.7 | **0.458** | 0.417 | 0.400 | 4.8% |
| **3. By-Right 0** (`Jul 16, 2025+`) | No (By-right + ZBA) | 18 | 40.2 | **0.506** | 0.417 | 0.389 | 11.1% |
| **3. By-Right 0** (`Jul 16, 2025+`) | Yes (Council/PD) | 20 | 69.8 | **0.455** | 0.476 | 0.392 | 5.0% |

### 4.2 DiD and 3-regime regressions (`spaces_per_unit`, `n = 161`)
Controlling for condo indicator (`is_condo_mention`), `log(units)`, `dist_miles`, and `rail_type` (CTA vs. Metra):
- **Secular/policy decline:** `post_cco` (Jul 2022+) is **`-0.205` spaces/unit** (`SE = 0.071`, `p = 0.004`). In the 3-regime specification, `CCO` is **`-0.171`** (`SE = 0.077`, `p = 0.027`) and `By-Right 0` is **`-0.270`** (`SE = 0.088`, `p = 0.003`). Zero-parking projects rose from **0%** pre-CCO (0/50) to **6–9%** post-CCO.
- **DiD interaction (`zoning_change × post_cco`):** **`+0.016` spaces/unit** (`SE = 0.095`, `p = 0.87`). In the 3-regime model, `zoning_change × CCO` is **`-0.002`** (`SE = 0.102`, `p = 0.98`) and `zoning_change × By-Right 0` is **`+0.045`** (`SE = 0.119`, `p = 0.71`).
- **Newly-eligible `0.25–0.50 mi` ring:** Both groups fell after Connected Communities (`0.823 → 0.735` for no-change; `0.781 → 0.589` for rezoned), with a triple-difference interaction (`zoning_change × post_cco × ring_0.25_0.50`) of **`-0.113`** (`SE = 0.191`, `p = 0.55`).
- **Covariates:** Condo mention (`+0.414`, `p < 0.001`), distance to rail (`+0.902` per mile, `p < 0.001`), and `log(units)` (`-0.046`, `p = 0.057`).

---

## 5. Summary and limitations

1. **Main takeaway:** Across 2019–2026, near-transit parking fell substantially following Connected Communities (2022, which also added a parking maximum) and the by-right zero-parking reform (2025), **but rezoned/PD projects declined in lockstep with by-right/ZBA projects**. Controlling for condo vs. rental tenure, project size, and distance to rail, there is no statistically significant evidence in permit records that City Council rezonings systematically force higher parking ratios.
2. **Limitations to keep in mind:**
   - **2019–2023 measurement:** Tenure and parking for 2019–2023 rely on `work_description` parsing rather than web verification (leaving some rental/condo tenure unclassified), and zoning changes rely on ELMS title-range matching (which can miss alternate-address rezonings or non-reclassification PDs, attenuating `zoning_change` differences toward zero).
   - **Permit lag:** Permit issue dates lag zoning approvals by 6–18+ months, so many post-July 2025 permits were negotiated prior to the 2025 reform.
   - **Selection:** Small-lot projects seeking lower parking often enter the `ZBA relief only` group (averaging `0.44` spaces/unit among 2024–2026 rentals vs. `0.62` for `No ZBA / By-right`), while large urban TODs disproportionately require Council rezonings/PDs.
