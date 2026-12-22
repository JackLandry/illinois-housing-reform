# Missing Middle data plan: results so far

Written 2026-12-20. Implements the first decision in [missing_middle_data_plan.md](missing_middle_data_plan.md): can public records identify the sale of one side of a newly built duplex so it can be compared with a nearby detached home?

**Answer so far: no.** Neither suburban Cook nor Will, Kane or DuPage yields a verified new-duplex-side sale. No duplex-versus-detached price difference is reported, because none can be supported. The headline model and the app are unchanged.

## 1. Cook County

Scripts: `prototypes/missing_middle/illinois/cook_sales.R`, `cook_sales_lib.R`, tests in `tests/test_cook_sales.R`. Aggregate outputs are in `prototypes/missing_middle/illinois/output/` (`cook_first_check.md` and the `cook_*.csv` files).

| Step | Result |
|---|---|
| Recent-build assessor class 2-11/2-12 PINs scanned for permits | 664 PINs |
| Permit records found | 1,112 records across 491 PINs |
| Permit descriptions with duplex / two-family / 2-unit keywords | 35 descriptions, 33 PINs |
| In-window class 2-11 use-B sale candidates | 148 Chicago, 0 suburban Cook |
| Keyword PINs linked to in-window sale candidates | 10 Chicago, 0 suburban Cook |
| Verified individual duplex-side sales | **0** |

Why this is a lead and not evidence:

- **Class means apartments, not form.** Class 2-11/2-12 means two to six apartments. It does not say side-by-side or stacked, nor what the deed transferred. The classification page was read; the linked full schedule was not.
- **Permit text is free text.** A keyword hit is not proof of building form, completion or a separate unit sale.
- **Chicago vs. suburb is MyDec's reported city.** It is a filer-entered field.
- **Reuse terms for Cook and Illinois data are unverified.**

A local manual-review file (`data/cache/missing_middle_cook/cook_manual_reviews.csv`) requires building form, what sold and floor-area scope, with an evidence reference, before any record counts as a verified duplex-side sale. None has been entered.

## 2. Will, Kane and DuPage

Scripts: `collar_duplex.R`, `collar_duplex_lib.R`, tests in `tests/test_collar_duplex.R`. Output: `output/collar_duplex_check.md` and aggregate CSVs. Parcel-level records stay in ignored `data/` folders.

**Method.** Pull parcels whose legal description contains "duplex" from the public county ArcGIS parcel layers, then link by digit-only PIN to the 2021–25 MyDec filings already held locally. Sales are screened to use B, a single parcel, a positive price, no reported exception flag, no major remodel, and a fair-reflection flag that is not false.

| County | Parcel layer fields available | Duplex-labeled parcels | Plat names |
|---|---|---:|---:|
| DuPage | class, legal description (LEGALDES1–9), city; no floor area or year built | 399 | 6 |
| Kane | use code, legal description, city; no building form or area | 231 | 95 |
| Will | PIN, parcel ID, subtype only; no building or subdivision field | not available | — |

| County | Sale type | Screened sales | On duplex-labeled parcels |
|---|---|---:|---:|
| DuPage | new construction | 1,725 | **0** |
| DuPage | resale | 65,367 | 94 (5 plats) |
| Kane | new construction | 4,217 | **0** |
| Kane | resale | 35,999 | 32 (22 plats) |
| Will | new construction | 5,791 | 0 (no flag available) |
| Will | resale | 49,562 | 0 (no flag available) |

What this means:

- **No new-construction duplex-labeled sales.** These labeled parcels sell only as resales, so they look like older stock. They cannot support a new-duplex versus new-detached comparison.
- **The labels are weak evidence even for old stock.** DuPage labels are plat names such as "Westlake Duplex" (246 parcels), "Carolshire II Duplexes" and "Burke Farm Duplex". Kane's text appears to be an assessor grouping like "SUBDIVISION: Duplexes - West Side". I inferred that from a sample of records, and it is not confirmed in county documentation.
- **Resale medians are not comparable.** DuPage median duplex-labeled $253,750 vs. $353,000 for other sales; Kane $274,000 vs. $305,000. These are unadjusted for size, age, lot or location, so they do not show a duplex discount.
- **No floor area anywhere.** None of the three layers has floor area or year built. The existing lot-size comparison (800–3,000 vs. 6,000–20,000 sq ft) is land area only and does not identify building type.

## 3. Source gaps

- The Will, DuPage and Kane open-data pages, and a commercial aggregator's report that Will has 0% building-area coverage, were seen only as **search summaries**. The aggregator is not used as evidence.
- The Cook full classification schedule was not read.
- MyDec's new-construction checkbox is a filer-reported flag, not a build year.
- Data terms for Cook, DuPage, Kane, Will and the Illinois portal are **unverified**.

## 4. What remains open

1. **Building characteristics for DuPage and Kane.** Assessor record cards or portals, or municipal permits, might show floor area, year built and unit count. I have not checked them, and I have not confirmed that any are available in bulk.
2. **Will.** No usable public building-type source has been identified.
3. **Next county group.** The plan's next step is Lake, McHenry and Kendall, then the rest of Illinois. It has not been started.
4. **Fallback.** If no county gives direct duplex-side sales, the Missing Middle price effect stays an assumption with a wide range. It should not be presented as estimated from sales.

## 5. Where to find things

- **Provenance:** `docs/DATA_PROVENANCE.md` (Cook rows and the DuPage/Kane parcel-layer row).
- **Disclosures:** `docs/DISCLOSURES.md` (AI-assisted code, no new dependencies or hosted services).
- **Run commands and details:** `prototypes/missing_middle/illinois/README.md` (Cook and Will/Kane/DuPage sections).
