# Illinois LIHTC Developments Documentation

Automated acquisition via `python scripts/download_data.py lihtc_il`.

## Sources

1. **Illinois Housing Development Authority (IHDA) LIHTC Allocation Spreadsheets**
   - Landing page: <https://www.ihda.org/developers/tax-credits/low-income-tax-credit/> (cached as `ihda_lihtc_page.html`)
   - Files downloaded to `data/raw/lihtc/ihda/` (all updated `2026-10-13`):
     - `IHDA_9PCT_HST_20261013.xlsx`: Historical Board-approved 9% LIHTC awards (1985–2026, 1,022 rows)
     - `IHDA_4PCT_HST_20261013.xlsx`: Historical Board-approved 4% LIHTC awards (1989–2026, 365 rows)
     - `IHDA_9PCT_5YR_20261013.xlsx`: Recent 5-year 9% LIHTC awards (2021–2026, 121 rows, includes Primary Sponsor columns)
     - `IHDA_4PCT_5YR_20261013.xlsx`: Recent 5-year 4% LIHTC awards (2021–2026, 96 rows, includes Primary Sponsor columns)
   - Key fields: `Development`, `Address`, `City`, `Zip`, `County`, `Population`, `Construction` (`NEW`, `REHAB`, `SUBST REHAB`, `ACQUISITION, REHAB`, etc.), `Units`, `Annual Allocation`, `PPA Date`, `Application Date`, `Initial Board Date`, `Current Board Date`, `Closing Date`, `Project Status` (`CLOSED`, `BOARD APPROVED`, `OPEN`, `PPA Received`, `PPA Approved`).
   - Note on twinned deals: Some developments receive both a 4% and a 9% LIHTC award at the same street address (typically distinct tranches/unit counts, though one 2021–2026 address — `1201 N. California Avenue` — should be checked carefully before summing).

2. **HUD Low-Income Housing Tax Credit (LIHTC) ArcGIS FeatureServer (Illinois subset)**
   - Endpoint: `https://services.arcgis.com/VTyQ9soqVukalItT/arcgis/rest/services/LIHTC/FeatureServer/0` (layer metadata cached as `hud_lihtc_layer_metadata.json`)
   - Output: `data/raw/lihtc/hud/hud_lihtc_il.json` (`PROJ_ST = 'IL'`, 1,445 records).
   - `HUD_ID` prefix identifies allocating agency: `ILA*` = IHDA (1,107 rows), `ILB*` = City of Chicago Department of Housing (338 rows).
   - Coding notes (from HUD layer metadata and HUD LIHTC data dictionary conventions):
     - `YR_PIS` / `YR_ALLOC`: `8888` = unconfirmed / not yet placed in service; `9999` = unknown/missing. Placed-in-service years in this FeatureServer run through `2020`.
     - `TYPE`: `1` = New construction, `2` = Acquisition and Rehab, `3` = Both new construction and A/R. (In 2018–2020 IL records, `3` is frequently assigned even to projects IHDA records as `NEW` or `REHAB`.)
     - `CREDIT`: `1` = 30% present value (4%), `2` = 70% present value (9%), `3` = Both, `4` = TCEP/other.
     - `LVL2KX`: geocoding precision (`R` rooftop, `4` ZIP+4, `B` block group, `T` tract, `2`/`Z`/`5` ZIP centroid).
   - **Access limitation on HUD User bulk download:** `https://www.huduser.gov/lihtc/lihtcpub.zip` returns HTTP 202 with `x-amzn-waf-action: challenge` (AWS WAF JavaScript challenge) to automated HTTP clients, so it is not fetched automatically.

## Important Coverage Caveat for Illinois

In Illinois, **both** IHDA and the **City of Chicago Department of Housing (DOH)** allocate LIHTC. IHDA's spreadsheets include Chicago projects that received IHDA allocations (under IHDA's City of Chicago set-aside) and 4% bond deals financed through IHDA, but they **exclude** projects allocated solely under Chicago DOH's separate QAP/bond pool. HUD's ArcGIS layer captures Chicago DOH (`ILB*`) projects only through placed-in-service year 2020; post-2020 Chicago DOH allocations are only published in municipal QAP press releases and PDFs rather than a unified tabular feed.
