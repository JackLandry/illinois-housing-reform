# Data acquisition and provenance

Many, but not all, model inputs are fetched by
[`scripts/download_data.py`](../scripts/download_data.py) (stdlib Python +
`curl`, resumable, idempotent). Municipal snapshots, other local data and
derived inputs have separate acquisition steps in the scenario READMEs; a
complete automated rebuild remains unfinished.
The Challenge rules forbid embedding large source datasets in the submission, so:

- `data/raw/` – downloaded source data. **Gitignored.** Reproduce with the script.
- `data/docs/` – codebooks, dictionaries, table shells, layouts, API metadata. Downloaded on demand. The BLS county lookup is included.
- `data/raw/_download_log.csv` – every file fetched: URL, local path, bytes, UTC timestamp (feeds the data-provenance template).

```bash
python scripts/download_data.py --list
python scripts/download_data.py                      # everything (~30 GB)
python scripts/download_data.py fhfa bps ntd bls     # just the small sources
python scripts/download_data.py --skip msfootprints  # skip the 13.7 GB footprints
```

## Sources

| Key | Dataset | Vintage fetched | Local path | Codebook / docs | Notes |
|---|---|---|---|---|---|
| `acs_b25001` | Census ACS 1-year table B25001 (total housing units, all geographies), table-based Summary File | 2022–2025 | `raw/acs1_b25001/acsdt1y<year>-b25001.dat` | `docs/acs/` | Pipe-delimited (GEO ID, estimate, margin of error); Illinois is `0400000US17`. Used to validate the ACL baseline. |
| `acs` | Census ACS 5-year, table-based Summary File (all tables, all geographies) | 2020–2024 | `raw/acs/acs5_2024_table_based/5YRData.zip` (~12 GB) | `docs/acs/` (table shells, Geos file [gitignored, 88 MB; re-fetch], API `variables.json`/`groups.json`, subject definitions, code lists, accuracy docs) | Join with `Geos20245YR.txt`. Margins of error are included per estimate. |
| `bps` | Census Building Permits Survey | all years available (State/County/Place annual + monthly; Metro through 2023; CBSA from 2024; Master Data Set; Island Areas) | `raw/bps/<geography>/` | `docs/bps/` (file layouts, definitions PDFs) | Core outcome series for housing production. Place/county files are imputed-for-non-response in `*a` annual files; check layouts. |
| `fhfa` | FHFA House Price Index | latest quarterly/monthly at access date | `raw/fhfa_hpi/{monthly,quarterly_datasets,annual}/` | `docs/fhfa_hpi/` (dictionary, specifications, technical note) | State, metro, county, 3/5-digit ZIP, tract (annual). All-transactions and purchase-only. |
| `bls` | QCEW annual (2022–2024, all counties/industries incl. NAICS 23 construction), CES state & metro (`sm`), national CES (`ce`, construction series), PPI industry (`pc`) and commodity (`wp`: lumber, minerals, metals), OEWS state & metro (May 2024) | access date in log | `raw/bls/` | `docs/bls/` (QCEW area/industry/ownership/size titles; LABSTAT readmes) | LABSTAT mapping/series files are stored next to the data files. BLS requires a descriptive User-Agent (script sets one). |
| `nlcd` | USGS Annual NLCD (CONUS) – land cover 2024 and 2014, fractional impervious 2024 | Collection 1 V1 | `raw/nlcd/*.zip` (~4 GB) | `docs/nlcd/` (product page, class legend) | CONUS only; Alaska/Hawaii/PR are separate products. The 2014 layer supports a ten-year land-conversion comparison. |
| `msfootprints` | Microsoft Global ML Building Footprints, US tiles | 2026-02-03 release | `raw/msfootprints/UnitedStates/<quadkey>.csv.gz` (~13.7 GB, 2,415 tiles) | `docs/msfootprints/` | Tiles are keyed by quadkey (`dataset-links.csv` retained). Geometry is GeoJSON-in-CSV (one building per line). CDLA Permissive 2.0. |
| `ntd` | National Transit Database (via data.transportation.gov) | 2022–2024 annual, monthly ridership to latest | `raw/ntd/` | `docs/ntd/*.metadata.json` (Socrata column names/descriptions) | Metrics, service, ridership, stations/facilities, GTFS web links. |
| `sld` | EPA Smart Location Database v3 (block groups, 2010 vintage) | v3.0, Jan 2021 (GTFS mostly 2019–2020) | `raw/sld/EPA_SmartLocationDatabase_V3_Jan_2021_Final.csv` (~200 MB) | `docs/sld/` (technical documentation PDF, landing page) | Transit frequency (`D4C`, `D4D`), distance to transit (`D4A`), job access. Rebuild GEOID from FIPS parts (`GEOID10/20` are in scientific notation). `-99999` = no service nearby **or** no GTFS data. |
| `gtfs_il` | GTFS schedules for Illinois and border transit agencies (agency URL + Mobility Database copy per agency) | current at download date | `raw/gtfs/<YYYY-MM-DD>/<agency>__<copy>.zip` | `docs/gtfs/` (Mobility Database catalog snapshot, GTFS reference) | Folder is dated so re-runs keep earlier snapshots. Processed by `prototypes/transit_frequency_il/build_frequency.R`. |
| `tiger_bg_il` | Census cartographic block groups, Illinois | 2020 and 2010, 1:500k | `raw/tiger/cb_2020_17_bg_500k.zip`, `raw/tiger/gz_2010_17_150_00_500k.zip` | – | 2010 matches SLD v3 geography. |
| `lihtc_il` | Illinois Low-Income Housing Tax Credit (LIHTC) developments: IHDA 4% and 9% awards + HUD ArcGIS IL LIHTC layer | IHDA updated 2026-10-13 (1985–2026); HUD ArcGIS last edited 2025-05-14 (PIS through 2020) | `raw/lihtc/ihda/*.xlsx`, `raw/lihtc/hud/hud_lihtc_il.json` | `docs/lihtc/` | IHDA workbooks cover IHDA-allocated 4% and 9% deals (incl. IHDA's Chicago set-aside) through Oct 2026. HUD FeatureServer adds City of Chicago DOH (`ILB*`) properties through 2020 PIS. `huduser.gov/lihtc/lihtcpub.zip` returns an AWS WAF challenge so is not fetched automatically. |
| `subsidized_il` | Other Illinois subsidized housing: HUD HOME, Multifamily Assisted/Insured/Pipeline, USDA Rural Housing, IHDA PSHDP, Chicago DOH Affordable Rental | HUD ArcGIS current at access (HOME through 2026, MF/Pipeline active); IHDA PSHDP 2021–2026; Chicago `s6ha-ppgi` | `raw/subsidized_il/{hud,ihda_psh,chicago}/` | `docs/subsidized_il/` | Complements `lihtc_il` with non-LIHTC Permanent Supportive Housing (PSHDP), HUD HOME completed activities (incl. Chicago DOH co-funded and standalone projects), Section 202/811/RAD/FHA 542(c)/221(d)(4) properties and pipeline, USDA Rural Housing, and Chicago ARO inclusionary developments. |
| `addcount` | Census **Address Count Listing Files** (MAF-derived housing-unit and group-quarters counts per census block) | 2020 (Jun-2022 snapshot), Jul/Dec 2023, Jul/Dec 2024, Jul/Dec 2025, Jul 2026 | `raw/addcount/<year>/<ST>_AddressBlockCountList_<MMYYYY>.txt` (~2.7 GB) | `docs/addcount/` (landing pages, MAF white paper) | Pipe-delimited: `STATE|COUNTY|TRACT|BLOCK|BLOCK_GEOID|TOTAL_HOUSING_UNITS|TOTAL_GROUP_QUARTERS`. Differencing snapshots gives net housing-stock change (incl. conversions, ADUs, demolitions) — complements BPS. Counts reflect when an address enters the MAF, not completion date. Not differentially-private masked. Block boundaries change after 2020 vintage checks needed. |
| `hcd_apr` | California HCD Annual Progress Reports, Table A2 (housing permits by project) | live file, updated by the state | `raw/hcd_apr/tablea2.csv` (~300 MB) | `raw/hcd_apr/tablea2_data_dictionary.docx` | CC0. Used to remove new-home ADUs from the California donor permits |
| `austin_adu` | City of Austin ADU permits (`qsf3-fhnv`) | live query | `raw/adu_benchmarks/austin/austin_adu_permits.csv` | – | Public domain. Applicant and contractor fields are not requested |
| `seattle_adu` | City of Seattle attached and detached ADU permits | live files | `raw/adu_benchmarks/seattle/seattle_{aadu,dadu}.csv` | – | PDDL |
| `usps` | HUD–USPS vacancy | **manual** | – | `docs/usps_vacancy/MANUAL_STEP.md` | Needs a free HUD USER login; cannot be scripted anonymously. |

## Not downloaded, and why

- **Google Open Buildings** – coverage is Africa, South/Southeast Asia and Latin America; it does **not** include the United States.
  Microsoft footprints (above) are the applicable US building-footprint source.
- **NASA Land Use/Land Cover** – no single authoritative US-wide download; NLCD covers this need. Say so if a NASA product is later required (e.g. MODIS MCD12Q1 / HLS) and it will be added.
- **State, local, tribal and territory open data portals (zoning, parcel, assessment)** – these are per-jurisdiction and heterogeneous, so they can only be fetched once the target state(s) are chosen. The Chicago/Socrata-style portals share an API, so a per-state fetcher is straightforward to add as `src_<state>()` in the script.
- **USPS vacancy** – see above (account required).
- **Detailed Revised Monthly** (Census BPS) and **Customer Request** directories – not part of the standard series.

## Provenance reminders

For each dataset, the Challenge's data-provenance template needs source, version, access date, licence, cleaning steps and limitations.
Source, access time and byte size are in `_download_log.csv`; licences: ACS/BPS/NTD/BLS/FHFA are U.S. government public data; NLCD is public domain (USGS); Microsoft footprints are CDLA Permissive 2.0.
