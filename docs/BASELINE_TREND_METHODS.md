# Baseline Trend Methods: Review

**Adopted method for Illinois.** Extend the 2022–25 change in [ACS one-year table B25001](https://www.census.gov/programs-surveys/acs/data/summary-file.html) over five years. The calculation is (5,503,532 − 5,452,461) × 5 / 3 = 85,118 homes, rounded at the end. The stock change accounts for losses. In alternative markets add the difference in gross completions relative to the current market. See the [implementation](../prototypes/outcomes_il/outcomes.R).

The following exploratory review predates this decision. Address counts are retained for geographic analysis only.

## The critique, in short

- **BPS and most local permit feeds count gross, ground-up additions.** They omit conversions, subdivisions, and many ADU conversions, and they say little about **units removed** (demolition, merger, deconversion). Permits also lead completions by months to years, and some never complete.
- **BPS coverage is uneven** (local response and reporting), so state totals can differ from state agency counts (the California example: about 15,000 vs. 20,000).
- **ACS is a sample survey.** Margins of error for sub-county places often exceed the 0–2% annual change in stock; small places only get 5-year averages.
- **Address Count Listing (ACL) files** are counts from the Master Address File by census block, so they implicitly net out additions, conversions and removals. They measure when an address enters the list (USPS/local/parcel sources), not physical completion.

## Options compared

| Method | What it measures | Net of removals? | Geography / frequency | Main weaknesses | Role in this project |
| --- | --- | --- | --- | --- | --- |
| **ACL files** (Census MAF) | Housing-unit stock by block (2020, Jul/Nov 2023 onward) | **Yes, implicitly** | Block; twice a year | Short history (2020 and 2023+); address-registration lag; 2023–24 files exclude transitory units (check definition consistency across vintages); a 2020 file built from a different process may create a break; no unit-type or demolition detail; 2020→2023 step spans 3 years | **Primary baseline for net change in stock.** Use annual differences from Jul 2023 on; flag the 2020 break |
| **BPS permits** | Gross new-construction authorizations | No | Place/county/state; monthly/annual; long history | Incomplete reporting; excludes conversions and ADU conversions; no removals; permit ≠ completion | Long-run **pipeline** signal and seasonality; use with an explicit completion lag |
| **State/local permit data** (e.g., HCD APR, Chicago portal) | Permits by type, often with unit counts | Only if demolitions and unit counts are reported (*verify per source*) | Parcel/address; continuous | Inconsistent definitions; reporting capacity; "net-new" ambiguity | Calibration and cross-check of BPS; ADU series |
| **Chicago permits: added vs. removed** | Units added from new/renovation permits; units removed from wrecking/demolition and deconversion permits | Possible, if both sides are built | Address; continuous | Demolition permit rows may lack unit counts (*verify*); removals can be uncounted; renovation permits may restate existing units; match to unit stock needed | Case study to **size removals** and test whether ACL net change ≈ permits added − removed |
| **ACS 1-/5-year** | Housing stock and structure type, sampled | Yes (stock) | Tract and up; 5-year rolling | Margins of error exceed annual change; 5-year smoothing | Structure-type mix and tract-level denominators; not a year-to-year trend |
| **Census population estimates housing units** | Modeled annual unit estimates (built from permits plus other inputs) | Partly, by model | State/county/place; annual | Inherits permit and model assumptions | Cross-check, not independent evidence |
| **CINCH / AHS** | National and large-metro loss rates | Yes (loss rates) | National, large metro | Not reliable locally; limited sample | Prior for removal rates where no local data exist |
| **HUD–USPS vacancy, parcel/assessor data** | Address and parcel counts | Yes, if time-stamped | Tract; quarterly (HUD); county (assessor) | Access terms, vintage and definition differences | Triangulation |

## Recommended baseline design

1. **Primary:** state housing-unit change from ACL, annual from 2023 onward, aggregated from blocks to the state (and to places/tracts for scenario allocation). Report 2020→2023 only as a multi-year average.
2. **Gross vs. net decomposition:** BPS (and state/local permits where available) for gross additions with a lag; the residual, ACL net change minus lagged permits, as an implied **removals plus conversions plus lag error** term. Report it as a diagnostic, not as measured demolitions.
3. **Chicago removals test:** from the Chicago permit portal, count units added and units removed (wrecking/demolition and deconversion) by year and compare with ACL net change in Chicago blocks. Record the share of removal permits with usable unit counts. Existing work already flags later removal permits (`chicago-adus/README.md`) but does not subtract them.
4. **Sensitivity:** run scenarios on the ACL baseline, a BPS-only baseline, and a BPS-plus-estimated-removals baseline, and show how much scenario deltas move.
5. **Uncertainty:** carry ACS margins of error only where ACS is used (denominators, structure mix); state ACL limits explicitly (address-registration lag, definitional changes).

## Chicago added-vs-removed check (run 2026-12-10)

Source: Chicago Building Permits (`ydr8-5enu`), field `residential_unit_change`, summed by issue year via the portal's SODA API (aggregate queries only; nothing downloaded or committed).

| Issue year | Units added (positive changes) | Units removed (negative changes) | Removed as share of added |
| --- | --- | --- | --- |
| 2024 | 5,166 | −967 | 19% |
| 2025 | 5,623 | −1,020 | 18% |
| 2026 (partial, data through the pull date) | 4,695 | −811 | 17% |

Findings:

- **The field only exists from 2024.** It is empty for 2006–2023, so this cannot give a long Chicago removals history. Earlier years would need parsing `work_description` (unreliable) or the ACL difference.
- **Removals are material but not mostly demolitions.** Since 2023: new-construction permits +11,887 / −5; renovation/alteration +3,597 / −637 (deconversions and unit reductions); wrecking/demolition −2,156 (1,795 of 2,574 permits have a value). Roughly a quarter of the removals logged are on renovation permits, which a permit-only view of "new construction" misses.
- **Coverage gaps.** Of 1,959 demolition permits issued since 2024, 1,795 (92%) have a unit value and 470 of those are 0, so demolished non-residential or unit-less structures are mixed in. Renovation permits carry a value on about two-thirds of rows. Easy/express permits carry none.
- **Net permit units are not net stock.** Permit "gross added" in Chicago (about 5,000 per year) is also not completions. The numbers above are a permit-side ratio of removals to additions of roughly 17–19%, a lower bound that excludes unrecorded removals.

### Replacement vs. pure loss (`scripts/chicago_replacement_units.py`)

Method: take demolition permits issued 2024 onward with a negative unit change (1,325 permits, 2,156 units). Call one **replaced** if a new-construction permit adding units shares its street address or 10-digit PIN and is issued from 1 year before to 3 years after the demolition.

| | Demolition permits | Units removed | New units on linked permits | Emergency-wreck share |
| --- | --- | --- | --- | --- |
| Replaced (linked to new construction) | 501 (38%) | 765 (35%) | 1,015 | 2% |
| Not linked (pure loss so far) | 824 (62%) | 1,391 (65%) | 0 | 50% |

- Among replaced sites, 129 gain units (+397 total), 273 are one-for-one, and 99 lose units (−147 total). Net across them is +250 units.
- Half the unlinked demolitions are described as emergency wrecks, which fits unsafe buildings that are not rebuilt. The other half (786 units excluding emergency wording) are ordinary demolitions with no replacement permit found.
- Only 5 units (4 permits) are netted out on new-construction permits themselves, so replacement shows up as a separate demolition permit, not as a net figure on the new build. Permits that add units therefore overstate net supply at those sites by the demolished units, about 765 of roughly 11,900 added since 2023 (about 6%).
- Caveats: 2026 is right-censored (replacement may not be permitted yet), so the unlinked share is an upper bound. Address and PIN matching misses lot splits, mergers and renumbered addresses (about 18% of permits lack a PIN list). The 3-year window is arbitrary and should be varied. Demolished units are as reported by the applicant (some are 0 and excluded).

Next step: difference ACL July 2023 → July 2024 → July 2025 for Chicago blocks and compare with permit added minus removed, lagged 1–2 years.

## Illinois baseline, first pass (`prototypes/baseline_il/`)

> **Archived.** This Python first pass is not part of `scripts/rebuild.sh`. The live baseline is built in `prototypes/outcomes_il/outcomes.R`; see `prototypes/baseline_il/README.md`.

Run: `python prototypes/baseline_il/baseline_il.py`; tests: `pytest prototypes/baseline_il`. Needs the Illinois ACL files and BPS state annual files in `data/raw/` (`python scripts/download_data.py addcount bps`). Assumptions are in `assumptions.toml`; outputs in `output/`.

Statewide ACL housing units, December snapshots, with BPS gross permitted units for the same calendar year:

| Period | ACL net change | BPS permitted units | ACL minus BPS |
| --- | --- | --- | --- |
| Dec 2023 → Dec 2024 | +34,294 | 20,326 | +13,968 |
| Dec 2024 → Dec 2025 | +40,448 | 18,551 | +21,897 |

July-to-July changes are +26,293, +47,028 and +23,839 (2023→24, 2024→25, 2025→26).

- **Baseline:** about **37,400 net units per year** (mean of the two December changes), with a **23,800–47,000** range from all observed changes. Over 5 years that is roughly +187,000 units (about +3.4% on 5.56 million), range +119,000 to +235,000. The projection is flat-trend, with no cycle or rate effects.
- **Net exceeds permits.** ACL net change is 1.7–2.2× BPS gross units, even though ACL nets out removals. The gap is plausibly conversions and ADUs that BPS excludes, BPS non-response, and permits issued in earlier years completing; it may also include Master Address File catch-up (addresses entering the list that already existed). The data cannot separate these, so treat the permit-versus-ACL gap as a diagnostic and the ACL change as an upper-leaning estimate of real supply growth.
- **Seasonality and noise.** July-to-July changes swing from +23.8k to +47.0k, and July-to-December changes are uneven, so a single-pair trend is unreliable; the baseline uses same-season pairs.
- **Definitions.** The 2023–24 files exclude transitory units and the later files may include them, per Census documentation; the effect on the 2024→25 change is unchecked and could inflate it. Only three years of December data exist, so no trend or cycle is estimated.
- **Not yet done:** by-type split, Chicago-versus-rest split, validation against ACS or population estimates, and a lagged-permit decomposition.

### Validation against ACS 1-year (B25001, total housing units)

Fetched with `python scripts/download_data.py acs_b25001`; outputs `acs_validation.csv` and `acs_change_validation.csv`. ACS 1-year reference date is July 1, so it is compared with the July ACL snapshots.

| Year | ACL (July) | ACS 1-year (±90% MOE) | ACL − ACS |
| --- | --- | --- | --- |
| 2023 | 5,474,660 | 5,470,727 (±527) | +3,933 |
| 2024 | 5,500,953 | 5,482,133 (±1,080) | +18,820 |
| 2025 | 5,547,981 | 5,503,532 (±1,081) | +44,449 |

| Period | ACS change (±MOE) | ACL July change |
| --- | --- | --- |
| 2022 → 2023 | +18,266 (±633) | n/a (2022 ACL snapshot is a June 2022 file on a different basis) |
| 2023 → 2024 | +11,406 (±1,202) | +26,293 |
| 2024 → 2025 | +21,399 (±1,528) | +47,028 |

- **Levels agree in 2023 and drift apart after.** ACL is within 0.07% of ACS in 2023, and 0.8% above it by 2025. ACL's growth is 2.3× ACS's in 2023→24 and 2.2× in 2024→25; the gap is far outside ACS's margins of error.
- **ACS is not an independent check.** Its 1-year housing-unit totals are controlled to Census population-estimate housing units (my understanding; verify in the ACS accuracy documentation), which start from the 2020 Census and add permit-based and other administrative change. The small margins of error reflect that control, not survey precision for local places. Agreement would have been weak confirmation; disagreement means ACL and the permit-driven series measure different things or differ in coverage.
- **ACS sits closer to BPS than to ACL.** ACS 2023→24 (+11.4k) and 2024→25 (+21.4k) bracket BPS gross units (20.3k in 2024, 18.6k in 2025), while ACL's net change is about double. So the unresolved question is whether ACL growth reflects units missing from permit-based series (conversions, ADUs, non-response) or address-list catch-up and definition changes (transitory units).
- **Consequence for the baseline.** The ACL-based 37,400 per year is the upper end of plausible. An ACS-consistent alternative is about 16,400 per year (mean of the 2023→24 and 2024→25 changes), and BPS gross is about 19,400. Run scenarios against both, and say in the Model & Assumptions document that the baseline level is uncertain by about a factor of two.
- **Not checked:** ACS 5-year (2020–24) for tract-level stock, the 2020 Census count, and the Census population-estimate vintage series directly (the Census API requires a key).

### Real supply or address-list catch-up? (ACL diagnostics)

Output `acl_churn_by_level.csv`: gross gains and losses after summing block changes up to coarser geographies (Dec-to-Dec).

| Period | Level | Gross gain | Gross loss | Net |
| --- | --- | --- | --- | --- |
| Dec 2023 → Dec 2024 | block | 52,275 | −17,981 | 34,294 |
| | block group | 38,888 | −4,594 | 34,294 |
| | tract | 36,917 | −2,623 | 34,294 |
| Dec 2024 → Dec 2025 | block | 64,036 | −23,588 | 40,448 |
| | block group | 44,245 | −3,797 | 40,448 |
| | tract | 42,615 | −2,167 | 40,448 |

- **Most block-level loss is relocation, not removal.** Gross loss falls from about 18–24k at block level to about 2–3k at tract level, so most addresses that "left" a block reappeared in a neighboring one (block reassignment as the Master Address File is cleaned or geocoded). The tract-level loss of about 2–3k per year is the better estimate of true removals, and is the same order as Chicago's permit-recorded removals (about 1k per year, though Chicago is one part of the state). Do not use block-level gross change as a demolition measure.
- **Net exceeds permits everywhere, not in a few places.** Exploratory comparison of county ACL net change with BPS county units (not in the script): Cook 2.2× (2024) and 2.1× (2025), collar counties 1.1× and 2.0×, rest of state 2.0× and 2.6×. A broad, roughly uniform excess fits statewide undercounting of permits or a statewide address-list effect; a handful of newly annexed or newly imported places would not look like this.
- **Gains are concentrated.** In an exploratory block-level run (full block IDs, not in the script), about two-thirds to three-quarters of gross gains were in blocks gaining 5+ units, and only about 10% were +1 or +2 in established blocks. Project-like clusters point to real additions; diffuse trickles that would indicate bulk address-list catch-up are a small share.
- **Conclusion so far:** the evidence leans toward ACL net change mostly reflecting real new addresses (including conversions and units BPS misses), but it cannot rule out some catch-up, and 2024→25 may be inflated (July 2024→July 2025 gross churn was about double the prior year). Keep ACS-consistent (about 16k) and ACL (about 37k) as the low and central baselines, and avoid using the ACL change above about 40k per year without further validation.
- **Next checks:** compare 2024→25 against the Census documentation of MAF updates; check whether new addresses in 2025 sit near permits issued in 2022–2024 (Chicago permit addresses make this testable); check transitory-unit counting.

## Open checks before adopting

- Confirm the 2020 vs. 2023+ ACL definitions of housing units and transitory units; compute state totals under each vintage and compare with ACS and population-estimate totals.
- Check ACL block-to-tract/place changes after redistricting-style geography updates (use the current-block field and the 2020 tract crosswalk already in `data/`).
- Pull the Chicago permit fields that carry unit counts and permit type, then measure removal coverage.
- Compare ACL state change with HCD (California) and BPS for the same years as a validation of the net-vs-gross gap.

## Sources

- Census, [Address Count Listing Files](https://www.census.gov/geographies/reference-files/time-series/geo/addcountlisting.html) and [technical documentation](https://www.census.gov/programs-surveys/geography/technical-documentation/complete-technical-documentation/addcountlisting.2020.html): block-level housing-unit and group-quarters counts, generated twice a year (July and November data).
- Critique text supplied by the participant (Niskanen-style argument on BPS, ACS and ACL limits); original citation to be added.

When this review turns into code or an adopted method, update `docs/MODEL_AND_ASSUMPTIONS.md` and `docs/DATA_PROVENANCE.md`.
