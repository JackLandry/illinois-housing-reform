# Illinois parking minimums: review (2026-11-13)

Compiled mainly from web sources, including news and law-firm summaries. On 2026-12-16 we also read [50 ILCS 845 sections 5-1 through 5-95](https://www.ilga.gov/legislation/ILCS/details?ActID=4651), including the current hub, ferry, rail and corridor definitions. We did not read the rest of the full Act. The mapped footprint remains an approximation, not a legal determination.

## 1. The main finding: Illinois already has a state preemption

The **People Over Parking Act** is Article 5 of the Northern Illinois Transit Authority Act (SB 2111, Public Act 104-457). It passed on 2025-10-31 (House 72-33, Senate 36-21), was signed 2025-12-16, and took effect **2026-06-01**.

| Item | What sources say |
|---|---|
| Rule | Local governments, **including home-rule municipalities**, may not impose or enforce minimum car-parking requirements on development projects near transit. |
| Distance tests | Within **1/2 mile** of a "public transportation hub", or within **1/8 mile** of a "public transportation corridor". |
| Hub | (i) a rail transit station (intercity, regional, commuter, light rail, or rapid transit); (ii) a ferry or boat terminal served by a bus stop or rail station; (iii) an intersection of two or more qualifying corridors / bus routes with combined peak headway of 15 minutes or less. |
| Corridor | A street where one or more bus routes have a **combined service interval of 15 minutes or less** during the morning and afternoon peak commute periods. |
| Exclusions | Transient lodging (hotels, B&Bs). Not retroactive for already-approved site plans or development agreements. |
| Still allowed | Parking maximums, bicycle parking minimums, on-street parking rules, EV charging standards. If a developer builds parking voluntarily, the municipality can regulate car-share spaces, public-use set-asides, and fees. |
| Coverage | Chicago Cityscape (paywalled) says eligible transit service was found in **203 Illinois municipalities** as of 2026-05-18. News reports say it covers most of Evanston and most of Oak Park. |

**Amendment.** The compiled section 5-5 cites Public Act 104-543, effective July 10, 2026, and defines a ferry as a dock or similar facility served by a scheduled or on-demand passenger boat crossing a waterway. A ferry terminal is a hub only if served by a bus stop or rail station. The statutory hub definition says an intersection of two or more **corridors**; our route-shape approximation is not a definitive legal interpretation.

## 2. Chicago (already ahead of the state)

- Before reform: about 1 space per residential unit, 2 per single-family home, 2 to 2.5 per 1,000 sq ft commercial. Transit-oriented development areas had these halved, and parts of downtown had none.
- **2022 Connected Communities Ordinance:** expanded transit-served areas and reduced requirements. It left RS and RT residential districts, where most 1 to 6 unit housing is built, out of the reductions. It also set a parking **maximum** near rail in business, commercial and downtown zones: half the normal minimum, unless the city approves more. [Ordinance](https://occprodstoragev1.blob.core.usgovcloudapi.net/lsmatterattachmentspublic/96c22c3f-9fb6-4a13-8902-593d02faa3f0.pdf).
- **July 2025 ordinance (SO2025-0015577):** removed minimums within 1/2 mile of CTA rail and 1/4 mile of listed CTA bus corridors, in all zones except downtown. Downtown sites and sites near only Metra keep half the normal minimum unless the city approves less. Checked against the [ordinance](https://occprodstoragev1.blob.core.usgovcloudapi.net/matterattachmentspublic/d5cbfa2f-bfa3-4c5b-bdc8-5462044a5599.pdf). It took effect on publication; one source says September 25, 2025, which is not confirmed. One source says it covers about three quarters of the city.
- The Parking Reform Network and city pages were blocked or paywalled, so the **residual minimums in Chicago's non-transit areas are unknown to me.**

## 3. Local codes outside Chicago (pre-statewide-law baseline)

No preexisting statewide dataset of local minimums turned up (the Parking Reform Network Illinois page returned 403 and the National Zoning Atlas has not released a full Illinois download). To build a pre-June 1, 2026 baseline outside Chicago, we drew a Census BPS 2021–2025 sampling frame (`data/cache/il_bps_places_2021_2025.csv`, union of the top 35 places by 5+ unit permits and top 35 by population, plus earlier review examples = 60 places covering ~79.3% of 5+ unit permits outside Chicago) and queried municipal zoning codes via search summaries (`prototypes/parking_il/il_municipal_parking_minimums.csv`, summarized by `prototypes/parking_il/summarize_municipal_minimums.R`). **Caveat:** nearly all entries below come from web search summaries rather than full primary code reads (`docs/parking_sources.md`), and 19 of the 60 places yielded only section numbers or ambiguous cross-state results (`NA` in the numeric averages).

Among **41 places outside Chicago** with numeric pre-PA 104-457 multifamily ratios (covering **54.7%** of 2021–2025 5+ unit permits outside Chicago and ~2.29M population):

- **Unweighted:** mean **1.75** spaces/unit, median **1.75** (typical range **1.0 to 2.5**, with one outlier in Fox Lake at 3.5 for 1–2 BR).
- **Population-weighted mean:** **1.63** spaces/unit (**1.68** restricted to the 39 fully verified ratios).
- **5+ unit permit-weighted mean (2021–2025):** **1.64** spaces/unit (**1.58** excluding Fox Lake) when coding Champaign at its outer-city bedroom rule (0.75 for 1.5 BR), or **1.49** (**1.43** excluding Fox Lake) when coding Champaign at **0** to reflect its 2015–2016 repeal in the University and Downtown/Midtown districts where most of its apartment permits sit.
- **By area:** Collar Counties (17 places) average **1.84** unweighted / **1.94** permit-weighted; Suburban Cook (14 places) averages **1.73** unweighted / **1.74** permit-weighted; Downstate (10 places) averages **1.63** unweighted / **1.17** permit-weighted (Champaign's volume pulls down the Downstate permit-weighted mean; other Downstate cities cluster at **1.5–2.0**).

Selected examples from the 41-place numeric table (see `prototypes/parking_il/il_municipal_parking_minimums.csv` for all 60 tracked places, citations, and caveats):

| Place | Multifamily minimum (pre-2026-06-01) | Pre-Act reforms / notes |
|---|---|---|
| Champaign | 0.5/BR outer (~0.75 for 1.5 BR) | **0** in `MFUniv` and `CB1`–`CB3` (2015–16); 0.25/BR In-Town. *Post-Act:* CB 2026-133 repealed citywide 2026-09-01. |
| Naperville | 2.0 per unit | Flat per unit (Sec. 6-9-3). |
| Deerfield | 1.5 (eff/1BR), 2.0 (2+BR) | Art. 8. |
| Joliet | 1.5 per unit (+1/employee) | Sec. 47-8.6 / 47-17.17. |
| Lombard | 1.5 (1–2BR), 2.0 (3+BR) | Plus unassigned visitor formula if assigned (Table 6.3). |
| Arlington Heights | 2.0 (R-5/R-6), 1.5 (R-7) | Max capped at 150% of min. |
| Highland Park | 1.25 (studio), 1.5 (1BR), 2.0 (2+BR) | Sq-ft scale in RO/B4/B5 (1.0 / 1.5 / 2.0) (Sec. 150.851). |
| Wheaton | 2.25 (2.0 + 0.25 guest) | PUDs sometimes reduced to 1.25 (Art. XXII). |
| DeKalb | 1.33 (eff/1BR), 2.33 (2BR), 3.33 (3+BR) | Ord. 2023-011 cut from 1.5 / 2.5+. |
| St. Charles | 1.2 (studio/1BR), 1.7 (2BR), 2.0 (3+BR) | Table 17.24-3 (from city PUD staff report). |
| Bolingbrook | 2.5 per unit | Ch. 54 Art. V Div. 2. |
| Evanston | 1.25 (<=1BR), 1.5 (2BR), 2.0 (3+BR) | Table 16-B (citywide repeal was proposed only). |
| Moline | 1.0 (eff/1BR), 2.0 (2BR), 2.5 (3+BR) | Table 35-5100.3 pre-2026 baseline. *Post-Act:* CB 3031-2026 cut all to 1.0/unit. |
| Downers Grove | 2.0 standard | 1.4 in Downtown Business (`DB`), 1.0 inclusive (`F`). |
| Northbrook | 1.0/BR (cap 2.0/unit) | Ord. 2025-55 (eff. 2025-09-22, pre-Act); 50% cut in downtown overlay (min 1). |
| Schaumburg | 1.5 (1st BR) + 0.5/add'l BR + 1/20 guest | ~1.575 (1BR), ~2.1 (2BR) (Sec. 154.123). |
| Tinley Park | 2.5 per unit | Sec. VIII. |
| Oak Park | 1.0 per unit | Table 10-2; TOD reductions. |
| Glenview / Palatine / Des Plaines / Niles / Maywood | 2.0 per unit | Palatine 2.25 with garages; Maywood 2 covered; Glenview DD uses 1/BR (1–2BR). |
| Waukegan | 1.0 per unit (max 3.0) | Table 10.03-1; 0.5 in L1–L3 lakefront districts. |
| Springfield / Rockford / Bensenville / Plainfield | 1.5 per unit | Rockford 0 in C-4 downtown; Bensenville cut from 2.0 in 2018. |
| Peoria | 2.0 per unit | 1.125 in form-based / Warehouse districts. |
| Cicero | 1.0 (<=2BR), 1.5 (3+BR) | Unified Development Code. |
| Northfield | 1.25 studio, 1.5 1BR, 2.0 2+BR | From earlier review. |
| Clarendon Hills | 2.1 (2.0 + 0.1 visitor) | From earlier review. |
| Will County (unincorporated) | 1.0 eff, 1.5 1BR, 2.0 general | From earlier review. |

**Key timing distinction:** Elmhurst adopted a tiered rewrite (`1.0 / 1.25 / 1.5`, RNT `2.0`) on **2026-07-20** and Champaign passed a citywide repeal (`CB 2026-133`) on **2026-09-01** — both *after* PA 104-457 took effect on 2026-06-01, so they do not belong in a pre-state-law baseline. Conversely, Champaign's University/CB1–CB3 repeal (2015–2016), Rockford C-4 (downtown), Aurora FoxWalk Overlay, DeKalb Ord. 2023-011, and Northbrook Ord. 2025-55 (2025-09-22) were already in effect *before* PA 104-457.

Pattern: outside Chicago, pre-state-law municipal minimums cluster around **1.5 to 2.0 spaces per unit**, supporting the model's `1.5` parameter as a reasonable (slightly conservative for Collar/Cook suburbs) statewide average when accounting for pre-Act reforms in Champaign and older inner-ring suburbs.

## 4. Do the minimums bind? Evidence from the Chicago region

The Center for Neighborhood Technology's *Stalled Out* report (2016 vintage) surveyed Chicago apartment buildings at 4 a.m.:

- Supply averaged **0.61 spaces per unit**; peak use was **0.34 per unit**. A third of spaces were empty.
- Buildings within ten minutes of a CTA train stop supplied about 0.5 per unit and still had a third empty.
- An indoor underground space cost about **$37,300** to build (2016 dollars).

This sample reflects the reductions already in place in transit areas, so it says little about what developers would do without any minimum. It does suggest that demand near transit is well below a 1-per-unit rule.

## 5. What this means for the model

1. **Redefine the counterfactual.** The Act already removed minimums near transit as of 2026-06-01. The remaining policy question is *outside* the 1/2 mile hub and 1/8 mile corridor tests, plus whether the Act binds in practice, since cities can still use other controls and discretionary approval.
2. **The Act's footprint is computable.** The repo has Illinois GTFS and transit frequency work (`prototypes/transit_frequency_il`). Rail stations and bus corridors with combined peak headway of 15 minutes or less can be mapped directly, which gives the covered area without parcels.
3. **Baseline permits already reflect older Chicago reforms** (2013 TOD, 2022, 2025), so Chicago's recent permit data mixes pre- and post-reform periods.
4. **Data gap narrowed, remaining holes.** `prototypes/parking_il/il_municipal_parking_minimums.csv` now covers 41 municipalities with numeric ratios (54.7% of non-Chicago 5+ unit permits), but 19 tracked municipalities—including high-permitting Collar/Downstate places like McHenry, Oswego, Crystal Lake, Lockport, Volo, O'Fallon, North Aurora, Jerseyville, Bloomington, and Mount Prospect—still lack verified code-table numbers because search summaries only returned section citations or mixed out-of-state codes. Direct inspection of Municode / Amlegal / eCode360 / municipal UDO PDFs is needed to fill those 19 and upgrade search summaries to full code reads.

## 6. Open questions

- How should the statute's ferry-transfer and corridor-intersection rules be mapped where data are incomplete?
- What exactly are Chicago's current residential minimums in RS/RT and other districts outside the transit tests?
- How do cities treat projects needing a zoning change, where the Act removes the minimum but approval is discretionary?
