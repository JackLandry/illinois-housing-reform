# Permit-to-Completion Ratio Validation

*Date: 2026-12-15. Reproducible script: [scripts/validate_completion_ratio.R](../scripts/validate_completion_ratio.R).*

## Summary

The Illinois ADU model now estimates annual completion timing from 3,995 permits issued in 2018–2021 in four cities outside California. The [six-place estimate](../prototypes/adu_uptake_benchmarks/output/challenge_multilevel.md) applies these shares through year five. The previous 70% one-year rule and the three-design forecasts are deprecated.

### ADU schedule used in the Illinois model

The table shows distinct building permits and counts of qualifying final dates, grouped by the difference between final and issue calendar years. For example, a permit issued in December and finalized in January falls in +1. Each cohort has four full calendar years of follow-up through at least December 2025.

| City | Permits | Issue year | +1 | +2 | +3 | +4 | Final by +4 |
|---|---:|---:|---:|---:|---:|---:|---:|
| Austin | 1,402 | 199 | 863 | 218 | 45 | 9 | 95.1% |
| Minneapolis | 140 | 43 | 43 | 20 | 14 | 9 | 92.1% |
| Portland | 846 | 219 | 473 | 102 | 16 | 10 | 96.9% |
| Seattle | 1,607 | 208 | 763 | 350 | 130 | 69 | 94.6% |
| Equal-city mean share of permits | — | 20.93% | 48.91% | 15.92% | 5.80% | 3.14% | 94.70% |

Divide each city's counts by all its issued permits, then average the four shares at each lag. Equal city weights limit the influence of high-volume cities. The smallest sample, Minneapolis, consequently gets more weight per permit.

The [calibration script](../prototypes/adu_uptake_il/calibrate_completions.R) uses the municipal exports under `data/raw/adu_benchmarks/`. It keeps new secondary-apartment building permits in Austin, residential building permits in Minneapolis, original positive-unit Portland applications excluding subtypes marked three or more units, and positive-unit Seattle records. A Seattle permit appearing in both ADU files counts once. Permits with no coordinates can still inform timing. A valid final requires a closed or finalized status and a date on or after issuance. The denominator includes unfinalized, expired and withdrawn permits in the exports. Raleigh lacks a usable series of final dates. California plays no role in estimating these weights.

A permit closeout is an administrative proxy for completion. Source coverage and recordkeeping differ. The 5.30% without a qualifying final by +4 can include late completions, missing records and abandoned projects. We leave that share unallocated. This model does not establish a permanent failure rate.

### Why the closeout cities differ from the buildout-rate cities

The four-city closeout sample estimates **completion timing conditional on a permit being issued**. It needs permit and final dates, not a comparable annual count of policy-induced ADUs or a denominator of eligible single-family homes. The buildout-rate model answers a separate question: how many additional ADU permits might policy generate on existing single-family lots? Its donor cities therefore need usable annual existing-home ADU counts, matching eligible-home exposure and relevant policy periods. The city lists are not intended to match.

| City | Used for closeout timing? | Used to estimate buildout rates? | Why |
|---|---|---|---|
| Austin | Yes | No | The closeout extraction can identify issued permits and their final dates. Austin's broader ADU permit series is not used as a buildout donor because ADU tags decline after HOME Phase 1 began classifying some ADUs within two- and three-unit permit categories; that weakens consistency of annual ADU counts ([benchmark notes](../prototypes/adu_uptake_benchmarks/README.md#other-reference-data)). |
| Minneapolis | Yes | Yes | Its records support both permit-to-final timing and a screened annual existing-home ADU rate. The buildout model uses 2022–2025 as its post-reform comparison window; low permit volumes and stricter internal-conversion rules still make the rate uncertain. |
| Portland | Yes | Yes | Its records support both timing and screened annual existing-home ADU counts. The buildout model starts in 2020 to capture more of the one-ADU period before the August 2021 expansion; later observations remain, so changed rules still differ from the modeled one-ADU policy. |
| Seattle | Yes | No | The closeout sample only needs valid issue/final dates. Seattle's buildout records are a poor match for the target rate: multiple ADUs per site are allowed in relevant cases, and substantial new-house-paired construction must be separated from ADUs added to existing homes. In the screened comparison, 2,192 of 4,489 candidate ADUs were paired with new single-family construction ([screening results](../prototypes/adu_uptake_benchmarks/README.md#model-and-data)). |

Thus Austin and Seattle contribute evidence about **how long recorded ADU permits take to close**, not about the number of ADU permits Illinois might generate. Minneapolis and Portland inform both quantities, but their closeout shares are not used to fit their buildout rates. See the [buildout model's city selection and screening](../prototypes/adu_uptake_benchmarks/output/challenge_multilevel.md#which-examples-fit-the-challenge) for its full rationale.

To reproduce the schedule, run `Rscript prototypes/adu_uptake_il/calibrate_completions.R` from the repository root with the four municipal exports, dplyr, lubridate and jsonlite. The [saved counts](../prototypes/adu_uptake_il/completion_cohorts.json) feed `prototypes/adu_uptake_benchmarks/fit_challenge.R` directly.

### Earlier checks across building types

The remaining sections report the original exploratory checks from `scripts/validate_completion_ratio.R`. Their broader samples and time windows differ from the filtered cohorts above.

1. **ADUs.** In the earlier municipal extracts, 59%–80% had a recorded closeout by the end of the calendar year following issuance. Subsequent years account for many more closeouts.
2. **Non-ADU Single-Family (1-unit):** Nationally (Census/FRED 2010–2024), **~98.6%** of permitted 1-unit homes complete (**~1%–3% attrition**), with a median lag of ~6.3 months in California Table A2 and ~7.4–7.5 months start-to-completion in the 2025 Census Survey of Construction (SOC).
3. **Non-ADU Multifamily (5+ units):** Nationally (Census/FRED 2010–2024), **~15%–20% of permitted units do not complete** (**0.751** unlagged and **0.831** 2-year lagged completions/permits), and median construction time is **~2+ years** (868 days for 5+ renter projects in CA Table A2; ~19.1 months start-to-completion for 20+ unit buildings in Census SOC).
4. **Chicago:** Chicago's open permit portal shows **82.3%** `COMPLETE` and **15.8%** expired/canceled/suspended for 2018–2022 `PERMIT - NEW CONSTRUCTION` (`n = 7,638`), compared to only **18.3%** (`70/383`) with a `COMPLETE` or CO milestone among ADU-linked permit families ([construction_followup.md](../chicago-adus/processed_20261028/construction_followup.md#L50-L54))—reflecting both portal under-recording of ADU closeouts and higher stalled-project rates.

---

## 1. ADU Completion Rates and Lags (Municipal Benchmarks)

Municipal open-permit datasets in `data/raw/adu_benchmarks/` track individual ADU permits longitudinally from `Issued Date` to `Completed Date` / `Final Date`. Restricting to **2018–2022 issued cohorts** (giving 3+ years of follow-up):

| City / Series | Permits (2018–22) | Within 1 cal. yr | Within 2 yrs | Within 3 yrs | Ever completed | Median lag (days) |
|---|---:|---:|---:|---:|---:|---:|
| **Portland** | 1,435 | 80.1% | 92.2% | 94.2% | **98.0%** | 270 |
| **Austin** | 1,731 | 73.8% | 90.7% | 94.3% | **95.7%** | 378 |
| **Minneapolis** | 303 | 66.0% | 80.2% | 90.4% | **96.0%** | 323 |
| **Seattle (Detached ADU)** | 1,416 | 65.7% | 87.5% | 93.1% | **96.8%** | 428 |
| **Seattle (Attached ADU)** | 1,204 | 59.1% | 80.1% | 90.4% | **96.5%** | 466 |
| **Raleigh** *(status `Complete`)* | 77 | — | — | — | **100.0%** | — |

![ADU completion lag curves across municipal benchmarks](fig_adu_completion_lag_curves.png)

*Notes:* Raleigh's `coissueddate` field is unpopulated, so completion is measured via `statuscurrent == "Complete"` among issued permits (95.3% for 2023–2024 cohorts, `n = 86`). Attached ADUs in Seattle take slightly longer than detached ADUs (median 466 vs. 428 days) but converge to the same ~96.5%–96.8% eventual completion rate.

---

## 2. California HCD APR Table A2: Why `0.68–0.70` Appeared

In `data/raw/hcd_apr/tablea2.csv` (924,139 rows across all housing types, 2018–2025):

### A. Aggregate Annual Ratio (`CO_t / BP_{t-1}`)
Comparing total deduplicated Certificate of Occupancy (CO) units in year $t$ to total deduplicated building permit (BP) units in year $t-1$:

| `UNIT_CAT` | 2022 | 2023 | 2024 | 2025 |
|---|---:|---:|---:|---:|
| **ADU** | 0.674 | 0.684 | 0.715 | 0.744 |
| **SFD** | 0.760 | 0.831 | 0.960 | 0.885 |
| **2 to 4** | 0.725 | 1.246 | 1.348 | 0.849 |
| **5+** | 0.765 | 0.677 | 0.843 | 1.394 |

The former ADU assumption was based on a similar aggregate comparison. This aggregate ratio understates true cohort completion for ADUs when permitting is growing (because year-$t$ COs draw from smaller earlier cohorts while the denominator is year-$t-1$'s larger cohort) and fluctuates above 1.0 for `5+` and `2 to 4` units when permitting drops (e.g., 2024 `5+` permits fell from 48,040 to 32,143 while 2021–22 cohorts finished in 2025).

### B. Longitudinal Permit-Level Tracking Limitations in Table A2
When matching CO dates directly onto deduplicated 2018–2022 permit rows in Table A2, only **40.2%** of ADU units, **35.1%** of SFD units, **52.3%** of 2–4 units, and **22.2%** of 5+ units have a CO recorded on the same permit row—because many California jurisdictions report COs on separate rows without the original `BP_ISSUE_DT1` or do not update permit rows in subsequent APR filings. Table A2 is therefore useful for **time-to-CO distributions** among matched rows (median **191 days** for SFD, **311 days** for ADU, **371 days** for 2–4, **423 days** for 5+ overall, and **868 days** for 5+ renter), but not for measuring eventual non-completion.

---

## 3. Non-ADU Non-Completion Rates

### A. U.S. Census / FRED National Series (2010–2024)
Using monthly seasonally adjusted annual rates from FRED (`PERMIT1`, `COMPU1USA`, `PERMIT5`, `COMPU5MUSA`):

- **1-Unit Single-Family:** Cumulative 2010–2024 completions / permits = **0.986** (1.032 for 2012–24 completions / 2011–23 permits, as ~2–3% of single-family homes are built in areas without building permits). Nationally, **~1%–3%** of single-family permits do not result in a completed home.
- **5+ Units Multifamily:** Cumulative 2010–2024 completions / permits = **0.751**, or **0.831** when lagging permits by 2 years (2013–24 completions / 2011–22 permits). Nationally, **~15%–20%** of permitted 5+ unit multifamily units do not complete, reflecting financing, interest-rate, and cost attrition between permit and construction.

### B. Chicago New Construction Permits (2018–2022)
In `chicago-adus/Building_Permits_20260405.csv` (`PERMIT - NEW CONSTRUCTION`, `n = 7,638`):

| Reported Cost Band | Permits | `COMPLETE` | Expired / Canceled / Suspended / Revoked | Active / Phased |
|---|---:|---:|---:|---:|
| **`<$500k`** (mostly 1–2 unit) | 5,348 | **84.4%** | 14.2% | 1.3% |
| **`$500k–$2M`** (small MF / custom) | 1,528 | **73.6%** | 24.1% | 2.2% |
| **`$2M+`** (large MF / commercial) | 762 | **84.3%** | 9.4% | 6.3% |
| **All New Construction (2018–22)** | **7,638** | **82.3%** | **15.8%** | **2.0%** |

**What `COMPLETE` and `EXPIRED` mean in Chicago.** A 2022 audit by the City of Chicago Inspector General, [*Audit of the Department of Buildings' Permit Inspections Process*](https://igchicago.org/wp-content/uploads/2022/08/Audit-of-the-Department-of-Buildings-Permit-Inspections-Process.pdf), shows how the city's permit statuses relate to real construction. *Read: report pages 1–19 in full, including the city's response as the Inspector General quotes it. Pages 20–39, the rest of the city's response letter, were not read. A [2024 follow-up](https://igchicago.org/wp-content/uploads/2024/06/Follow-up-to-OIGs-Audit-of-DOBs-Permit-Inspections-Process.pdf) reportedly found that the city had not carried out the recommended fixes. It was not read; we saw only a search summary.*

- **A complete permit is a finished building.** Each trade on a permit gets a rough inspection and then a final inspection. The building code says all of them must pass before anyone may occupy the building. A two-flat, for example, needs about ten inspections across five trades. A permit closes only after the final inspections, so `COMPLETE` is strong evidence that construction finished. The audit found nothing suggesting permits are closed before the work is done.
- **An expired or open permit is often a finished building too.** The city inspects only when the permit holder asks. For buildings with fewer than four homes, no certificate of occupancy is needed, so nothing forces that request. Of 5,351 new-construction permits issued in 2017–2019, only 16.7% had all their inspections done by April 2021. The Inspector General checked a targeted sample of 80 of the rest on Google Street View:
  - 42 buildings were fully built, 35 of them single-family homes, some already sold or listed for sale;
  - 20 could not be determined;
  - 18 had not started or had been voided.

  The sample was not random, and the audit says it cannot be extrapolated.
- **Buildings that need a certificate of occupancy are reliably inspected.** These are buildings with four or more homes or more than 10,000 square feet of non-residential space. Across 1,236 such permits, 98.9% of required inspections were done.
- **Records are inconsistent.** The city told auditors that it does not consistently close permits after the final inspections and that its divisions use "closed" differently. The audit uses the older system's open/closed wording. Matching that to the portal's `COMPLETE` and `EXPIRED` labels is our inference.

**What this means here.** The Chicago "ever built" estimate in [`chicago_ever_built.md`](../prototypes/completion_timing/output/chicago_ever_built.md) counts permits that expired before the final inspection as never built. That makes it a floor: 97.7% for single-family homes, 93.2% for 2–4 units and 96.6% for 5+ units. The high case counts those permits as built and gives 99.7–99.9%. The audit points toward the high end, especially for 2–4 unit buildings, which need no certificate of occupancy. Large apartment buildings, which do need one, should change least. Closeouts also lag by years. Only 16.7% of 2017–2019 permits were fully inspected by April 2021, but about 95% of 2016–2020 projects show as built by December 2026. As a result, recent cohorts look less built than they are. That probably explains part of the 48.2% low-case figure for 1–4 unit permits issued in 2021. The same caution applies to the ADU-linked figure above (18.3% complete). That figure can't tell an ADU that was never built from one built without a final inspection.

---

## 4. Implications for Illinois Policy Modeling

*Update, December 15, 2026: the flat 70% has been replaced by [rates estimated from Census timing](../prototypes/completion_timing/output/summary.md) for each building size. The recommendations below predate that change.*

1. **ADUs.** The Illinois model implements the four-city schedule above. The earlier 70% assumption approximates the cumulative share by the end of the following calendar year.
2. **Multifamily (`tod_il`, `parking_il`):** A flat 70% with **no lag** overstates year-1 completions and understates 5-year eventual completions for early cohorts. For 5+ unit projects, **~80%–85% eventual completion** with a **~2-year construction lag** (minimal completions in years 0–1, bulk in years 2–3) matches both U.S. Census/FRED data and California/Chicago construction timelines.
3. **Single-Family:** If single-family new construction is modeled separately, **~97%–99% eventual completion** (~85% in Chicago's portal) with a ~6–9 month lag is appropriate.
