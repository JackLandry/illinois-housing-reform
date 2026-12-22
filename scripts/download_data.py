#!/usr/bin/env python3
"""Sanctioned downloader for public inputs used by the Housing Challenge models.

Purpose and use
---------------
Fetch source files and source documentation, preserving the original files in
``data/raw`` and ``data/docs``. This script is the automated source-acquisition
stage used by ``scripts/rebuild.sh``; it does not transform or analyze inputs.
Run from the repository root (requires Python 3 and ``curl``):

    python scripts/download_data.py                 # all registered sources
    python scripts/download_data.py fhfa bps        # selected source keys
    python scripts/download_data.py --list
    python scripts/download_data.py --skip msfootprints nlcd

Inputs are public, observed source data (except the explicitly assumed/manual
USPS USER access step). Source services may change; fetched records are not
immutable vintages. ``data/raw/_download_log.csv`` records each fetched URL,
relative path, byte count, and UTC download time. Existing nonempty files are
reused; partial downloads resume. Codebooks and source documentation go under
``data/docs``. Raw files are gitignored.

Dataset registry
----------------
Paths below are repository-relative. Size means the downloader's actual byte
count recorded in ``_download_log.csv``; except where the source code already
states an approximate volume, a stable expected size is not documented because
several inputs are live, multi-file listings. A key may produce many files.

| Key | Source authority / source URL | Output path | Size |
| --- | --- | --- | --- |
| ``decennial_pl`` | U.S. Census, https://www2.census.gov/programs-surveys/decennial/2020/data/01-Redistricting_File--PL_94-171/Illinois/ | ``data/raw/decennial_pl/`` | One Census archive; exact size logged at download. |
| ``tiger_roads`` | U.S. Census TIGER/Line 2024, https://www2.census.gov/geo/tiger/TIGER2024/ROADS/ | ``data/raw/tiger/roads_2024/`` | County-specific archives; exact size logged. |
| ``sld`` | U.S. EPA Smart Location Database, https://edg.epa.gov/EPADataCommons/public/OA/ | ``data/raw/sld/`` | Code describes the CSV as about 200 MB; actual size logged. |
| ``gtfs_il`` | Transit agencies and Mobility Database, https://files.mobilitydatabase.org/ and agency URLs in ``GTFS_IL`` | ``data/raw/gtfs/<download-date>/`` | Feed/vintage-dependent; no fixed total documented. |
| ``tiger_bg_il`` | U.S. Census TIGER/Line and cartographic boundaries, https://www2.census.gov/geo/tiger/ | ``data/raw/tiger/`` | Two archives; exact size logged. |
| ``census_timing`` | U.S. Census construction timing and FRED, https://www.census.gov/construction/nrc/xls/ and https://fred.stlouisfed.org/ | ``data/raw/census_timing/`` | Four series plus two workbooks; exact size logged. |
| ``chicago_permit_status`` | City of Chicago Data Portal (Socrata dataset ``ydr8-5enu``), https://data.cityofchicago.org/resource/ydr8-5enu.json | ``data/raw/chicago_permits/`` | Current query result; variable, exact size logged. |
| ``lihtc_il`` | Illinois Housing Development Authority and HUD ArcGIS, https://www.ihda.org/developers/tax-credits/low-income-tax-credit/ and https://services.arcgis.com/VTyQ9soqVukalItT/arcgis/rest/services/LIHTC/FeatureServer/0 | ``data/raw/lihtc/`` | Four workbooks and one query result; exact sizes logged. |
| ``subsidized_il`` | HUD ArcGIS, IHDA, and City of Chicago Data Portal, https://services.arcgis.com/VTyQ9soqVukalItT/arcgis/rest/services/ | ``data/raw/subsidized_il/`` | Multiple live layers/files; exact sizes logged. |
| ``acs_b25001`` | U.S. Census ACS 1-year Summary File, https://www2.census.gov/programs-surveys/acs/summary_file/ | ``data/raw/acs1_b25001/`` | Four annual data files; exact sizes logged. |
| ``acs`` | U.S. Census ACS 5-year 2024 table-based Summary File, https://www2.census.gov/programs-surveys/acs/summary_file/2024/table-based-SF/ | ``data/raw/acs/`` | Bulk ZIP size varies; codebooks go to ``data/docs/acs/``. |
| ``bls`` | U.S. Bureau of Labor Statistics QCEW, CES, PPI, and OEWS, https://www.bls.gov/ and https://download.bls.gov/pub/time.series/ | ``data/raw/bls/`` | Multiple years/series; no fixed total documented. |
| ``nlcd`` | MRLC / U.S. Geological Survey Annual NLCD, https://www.mrlc.gov/downloads/sciweb1/shared/mrlc/data-bundles/ | ``data/raw/nlcd/`` | Code describes approximately 1.4 GB per layer; actual sizes logged. |
| ``msfootprints`` | Microsoft Global ML Building Footprints, https://minedbuildings.z5.web.core.windows.net/global-buildings/dataset-links.csv | ``data/raw/msfootprints/`` | Code documents about 13.7 GB for the U.S. tile set (release dated 2026-02-03); actual sizes logged. |
| ``bps`` | U.S. Census Building Permits Survey, https://www2.census.gov/econ/bps/ | ``data/raw/bps/`` | Dynamically listed annual/monthly files; no fixed total documented. |
| ``fhfa`` | Federal Housing Finance Agency House Price Index, https://www.fhfa.gov/ | ``data/raw/fhfa_hpi/`` | Multiple monthly, quarterly, annual files; exact sizes logged. |
| ``usps`` | HUD USER USPS vacancy landing page, https://www.huduser.gov/portal/datasets/usps.html | Manual files belong in ``data/raw/usps_vacancy/``; landing page/docs in ``data/docs/usps_vacancy/`` | Vacancy extracts are not downloaded here; requires a free HUD USER account. |
| ``addcount`` | U.S. Census Address Count Listing Files, https://www2.census.gov/geo/pvs/addcountlisting/ | ``data/raw/addcount/<year>/`` | Year- and geography-dependent; exact sizes logged. |
| ``ntd`` | U.S. Department of Transportation National Transit Database Socrata, https://data.transportation.gov/ | ``data/raw/ntd/`` | Twelve CSV extracts plus metadata; exact sizes logged. |
| ``tiger_extra`` | U.S. Census TIGER/Line and cartographic boundaries, https://www2.census.gov/geo/ | ``data/raw/tiger/`` | Six files; exact sizes logged. |
| ``fhfa_land`` | FHFA land-price research data, https://www.fhfa.gov/document/land-prices_2024_20_june.xlsx | ``data/raw/fhfa_land/`` | One workbook; exact size logged. |
| ``ptaxsim`` | Cook County Assessor PTAXSIM public release, https://ccao-data-public-us-east-1.s3.amazonaws.com/ptaxsim/ptaxsim-2025.0.0.db.bz2 | ``data/raw/cook_assessor/`` | Code documents about 1.1 GB compressed and 10 GB unpacked. |
| ``hcd_apr`` | California HCD Annual Progress Reports, Table A2, https://data.ca.gov/dataset/housing-element-annual-progress-report-apr-data-by-jurisdiction-and-year | ``data/raw/hcd_apr/`` | About 300 MB; the source is updated, exact size logged. |
| ``austin_adu`` | City of Austin (Socrata dataset ``qsf3-fhnv``), https://data.austintexas.gov/d/qsf3-fhnv | ``data/raw/adu_benchmarks/austin/`` | Current query result without applicant or contractor details; exact size logged. |
| ``seattle_adu`` | City of Seattle, https://www.arcgis.com/home/item.html?id=b64a1cf17e0a4223a408e411a15029ae (attached) and https://www.arcgis.com/home/item.html?id=f59b69f4089448a68a0dedbd7dcf98a9 (detached) | ``data/raw/adu_benchmarks/seattle/`` | Two files, about 3 MB each. |
| ``rta_pop`` | RTA People Over Parking ArcGIS service https://services5.arcgis.com/NIHJ1cAxHq972sDH/arcgis/rest/services/People_Over_Parking_Impact_Area/FeatureServer/0 and RTAMS transit layers https://gis.rtams.org/arcgis/rest/services/Transit_Services/Transit_Services/MapServer/ | ``data/raw/rta_people_over_parking/`` | Eight live GeoJSON layers; exact sizes logged. |

Adding an alternative dataset
-----------------------------
Add a focused ``src_<key>()`` function and register it in ``SOURCES``. Save
raw data under a new, clearly named ``data/raw/<key>/`` directory and preserve
source metadata under ``data/docs/<key>/``. Keep original values intact in the
acquisition step; implement harmonization separately. Before treating the
alternative as a drop-in replacement, verify that it has compatible geography,
period, units, definitions, licensing/access terms, and schema expected by each
consumer. Update downstream input checks in ``scripts/rebuild.sh``, source and
limitation notes in ``docs/DATA_PROVENANCE.md``, and the relevant model README.
Do not overwrite a prior vintage silently: use a dated subdirectory or distinct
filename where a source can change over time.

The URLs above are catalogued from the acquisition code; external source pages
and terms were not all read as part of this documentation update. The
downloader does not establish that a source is licensed for redistribution;
check each source's terms and document provenance before publishing derived or
raw data. See ``docs/DATA_PROVENANCE.md``.
"""
import argparse
import csv
import datetime as dt
import os
import re
import subprocess
import sys
import threading
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from urllib.parse import quote, urlparse

import json
import urllib.request

ROOT = Path(__file__).resolve().parent.parent
RAW = ROOT / "data" / "raw"
DOCS = ROOT / "data" / "docs"
LOG = RAW / "_download_log.csv"
# Keep argparse help concise and stable; the longer module docstring is the dataset reference.
CLI_DESCRIPTION = """Automated acquisition of the Housing Challenge recommended public datasets.

Usage:
    python scripts/download_data.py                 # everything
    python scripts/download_data.py fhfa bps        # selected sources
    python scripts/download_data.py --list
    python scripts/download_data.py --skip msfootprints nlcd

Data lands in data/raw/<source>/ (gitignored). Codebooks, dictionaries and
other documentation land in data/docs/<source>/ (downloaded locally). Every file fetched
is appended to data/raw/_download_log.csv (url, path, bytes, UTC timestamp)
to feed the data-provenance template. Downloads resume (curl -C -) and
are skipped if the file already exists, so re-running is safe."""
# Some sites (BLS) ask automated clients for a contact. Set DOWNLOAD_CONTACT to add one; none is stored here.
CONTACT = os.environ.get("DOWNLOAD_CONTACT", "")
UA = f"Mozilla/5.0 (housing-challenge research{'; ' + CONTACT if CONTACT else ''})"

_log_lock = threading.Lock()


def log(url, path, nbytes):
    """Append one fetched resource and its byte count to the UTC download log."""
    RAW.mkdir(parents=True, exist_ok=True)
    new = not LOG.exists()
    with _log_lock, open(LOG, "a", newline="") as f:
        w = csv.writer(f)
        if new:
            w.writerow(["url", "path", "bytes", "downloaded_utc"])
        w.writerow([url, str(path.relative_to(ROOT)), nbytes,
                    dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")])


def fetch(url, dest, quiet=True):
    """Download url -> dest with resume + retries. Returns True on success."""
    dest = Path(dest)
    if dest.exists() and dest.stat().st_size > 0 and not dest.with_name(dest.name + ".part").exists():
        return True
    dest.parent.mkdir(parents=True, exist_ok=True)
    part = dest.with_name(dest.name + ".part")
    # --retry-all-errors: Census servers sometimes drop large transfers mid-stream
    # (curl error 92, HTTP/2 stream not closed), which plain --retry does not retry;
    # with -C - each retry resumes from the partial file.
    cmd = ["curl", "-sSL", "--fail", "-A", UA, "-C", "-", "--retry", "8", "--retry-all-errors",
           "--retry-delay", "5", "--connect-timeout", "30", "-o", str(part), url]
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode == 33:  # range not satisfiable: part is already complete
        r.returncode = 0
    if r.returncode != 0:
        print(f"  FAIL {url}: {r.stderr.strip()[:200]}", file=sys.stderr)
        if part.exists() and part.stat().st_size == 0:
            part.unlink()
        return False
    part.rename(dest)
    log(url, dest, dest.stat().st_size)
    if not quiet:
        print(f"  ok {dest.relative_to(ROOT)} ({dest.stat().st_size/1e6:.1f} MB)")
    return True


def fetch_many(pairs, workers=6):
    """Download independent URL/path pairs concurrently and report how many completed successfully."""
    pairs = list(pairs)
    with ThreadPoolExecutor(workers) as ex:
        res = list(ex.map(lambda p: fetch(*p), pairs))
    print(f"  {sum(res)}/{len(res)} files ok")
    return res


def get_text(url):
    """Read a URL as UTF-8 text with replacement for malformed bytes; used for directory listings and API responses."""
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    with urllib.request.urlopen(req, timeout=60) as r:
        return r.read().decode("utf-8", "replace")


def list_links(url, pattern=r".*"):
    """Hrefs on an Apache-style directory listing (relative links only)."""
    html = get_text(url)
    out = []
    for h in re.findall(r'href="([^"]+)"', html, re.I):
        if h.startswith("/") and h.startswith(urlparse(url).path):  # absolute-path listings (e.g. BLS)
            h = h.rsplit("/", 1)[-1]
        if not h or h.startswith(("?", "/", "http", "#", "mailto")) or h.endswith("/"):
            continue
        if re.search(pattern, h):
            out.append(h)
    return sorted(set(out))


# 1. Shared transfer/logging helpers keep retries, resumability and provenance consistent across sources.
# 2. Source-specific fetchers preserve each authority and file layout without mixing acquisition with analysis.
# --------------------------------------------------------------------------
# Sources
# --------------------------------------------------------------------------

def src_acs():
    """ACS 2020-2024 5-year, table-based Summary File (all tables, all geographies)."""
    b = "https://www2.census.gov/programs-surveys/acs/summary_file/2024/table-based-SF"
    print("ACS 5-year 2024 (2020-2024): bulk table-based summary file + shells")
    fetch(f"{b}/data/5YRData/5YRData.zip", RAW / "acs" / "acs5_2024_table_based" / "5YRData.zip", quiet=False)
    for f in ["ACS20245YR_Table_Shells.txt", "ACS2024_Table_Shells.xlsx", "Geos20245YR.txt",
              "README.txt", "ACS_Table_Based_SF_Excel_Import%20GEO%20Names_Tool.pdf"]:
        fetch(f"{b}/documentation/{f}", DOCS / "acs" / f.replace("%20", "_"), quiet=False)
    # Variable/group/geography metadata from the API (machine-readable codebook).
    api = "https://api.census.gov/data/2024/acs/acs5"
    for f in ["variables.json", "groups.json", "geography.json", "tags.json"]:
        fetch(f"{api}/{f}", DOCS / "acs" / f"api_{f}", quiet=False)
    # Technical documentation: handbooks, subject definitions, code lists.
    t = "https://www2.census.gov/programs-surveys/acs/tech_docs"
    for sub, pat in [("subject_definitions/2024_ACSSubjectDefinitions.pdf", None),
                     ("accuracy/MultiyearACSAccuracyofData2024.pdf", None),
                     ("accuracy/2024_ACS_Accuracy_Document_Worked_Examples.pdf", None),
                     ("code_lists/2024_ACS_Code_Lists.xlsx", None)]:
        fetch(f"{t}/{sub}", DOCS / "acs" / Path(sub).name, quiet=False)


def src_bps():
    """Census Building Permits Survey: state, county, place, metro (annual+monthly) + docs."""
    base = "https://www2.census.gov/econ/bps"
    print("Census Building Permits Survey")
    for d in ["State", "County", "Place", "CBSA (beginning Jan 2024)", "Metro (ending 2023)",
              "Master Data Set", "Detailed Revised Monthly", "Island Areas"]:
        try:
            files = list_links(f"{base}/{quote(d)}/", r"\.(txt|xls|xlsx|csv|zip|pdf)$")
        except Exception as e:
            print(f"  skip {d}: {e}")
            continue
        print(f" {d}: {len(files)} files")
        fetch_many([(f"{base}/{quote(d)}/{f}", RAW / "bps" / re.sub(r"\W+", "_", d.lower()).strip("_") / f.replace("%20", "_")) for f in files])
    try:
        docs = list_links(f"{base}/Documentation/", r"\.(pdf|docx|txt|xls|xlsx)$")
        fetch_many([(f"{base}/Documentation/{f}", DOCS / "bps" / f) for f in docs])
    except Exception as e:
        print(f"  docs: {e}")


FHFA = "https://www.fhfa.gov"
FHFA_FILES = [
    "hpi/download/monthly/hpi_master.csv",
    "hpi/download/monthly/hpi_po_monthly_hist.xlsx",
    "hpi/download/monthly/hpi_po_monthly_nsa.xlsx",
    "hpi/download/monthly/hpi_po_monthly_sa.xlsx",
    "hpi/download/quarterly_datasets/hpi_at_state.csv",
    "hpi/download/quarterly_datasets/hpi_at_metro.csv",
    "hpi/download/quarterly_datasets/hpi_at_us_and_census.csv",
    "hpi/download/quarterly_datasets/hpi_at_nonmetro.xlsx",
    "hpi/download/quarterly_datasets/hpi_at_3zip.xlsx",
    "hpi/download/quarterly_datasets/hpi_po_state.xlsx",
    "hpi/download/quarterly_datasets/hpi_po_metro.xlsx",
    "hpi/download/quarterly_datasets/hpi_po_distressfree.xlsx",
    "hpi/download/quarterly_datasets/hpi_exp_state.xlsx",
    "hpi/download/quarterly_datasets/hpi_exp_metro.xlsx",
    "hpi/download/annual/hpi_at_state.xlsx",
    "hpi/download/annual/hpi_at_cbsa.xlsx",
    "hpi/download/annual/hpi_at_county.xlsx",
    "hpi/download/annual/hpi_at_zip3.xlsx",
    "hpi/download/annual/hpi_at_zip5.xlsx",
    "hpi/download/annual/hpi_at_tract.csv",
    "hpi/download/annual/hpi_at_national.xlsx",
]
FHFA_DOCS = [
    "document/d/hpi/hpi_dictionary.xlsx",
    "document/d/hpi/hpi_specifications.xlsx",
    "hpi/download/quarterly_datasets/hpi_at_tables.pdf",
    "document/d/hpi/2025q1_hpi_technical_note_tables.xlsx",
]


def src_fhfa():
    """FHFA House Price Index (monthly, quarterly, annual; state/metro/county/zip/tract)."""
    print("FHFA HPI")
    fetch_many([(f"{FHFA}/{p}", RAW / "fhfa_hpi" / Path(p).parent.name / Path(p).name) for p in FHFA_FILES], workers=4)
    for p in FHFA_DOCS:
        fetch(f"{FHFA}/{p}", DOCS / "fhfa_hpi" / Path(p).name, quiet=False)
    # Keep dataset landing page as provenance of which files were listed.
    fetch(f"{FHFA}/data/hpi/datasets", DOCS / "fhfa_hpi" / "datasets_page.html")


def src_bls():
    """BLS: QCEW (construction employment/wages by county), state/metro CES, PPI, OEWS."""
    print("BLS")
    q = "https://data.bls.gov/cew/data/files"
    for y in (2024, 2023, 2022):
        fetch(f"{q}/{y}/csv/{y}_annual_singlefile.zip", RAW / "bls" / "qcew" / f"{y}_annual_singlefile.zip", quiet=False)
    for sub, f in [("areas", "area-titles-csv.csv"), ("industry", "industry-titles-csv.csv"),
                   ("aggregation", "agg-level-titles-csv.csv"), ("ownerships", "ownership-titles-csv.csv"),
                   ("size", "size-titles-csv.csv")]:
        fetch(f"https://www.bls.gov/cew/classifications/{sub}/{f}", DOCS / "bls" / "qcew" / f, quiet=False)
    fetch("https://www.bls.gov/cew/about-data/downloadable-file-layouts/quarterly/naics-based-quarterly-layout.htm",
          DOCS / "bls" / "qcew" / "quarterly_layout.html")
    fetch("https://www.bls.gov/cew/about-data/downloadable-file-layouts/annual/naics-based-annual-layout.htm",
          DOCS / "bls" / "qcew" / "annual_layout.html")
    # LABSTAT flat files: sm = state & metro CES; ce = national CES; pc/wp = PPI industry/commodity;
    # oe = OEWS. Mirror each directory (data + series/mapping files; readme -> docs).
    ts = "https://download.bls.gov/pub/time.series"
    # Only the data files relevant to construction/housing; all mapping/series files are kept.
    keep = {
        "sm": r"^sm\.data\.1\.AllData$",
        "ce": r"^ce\.data\.(01a|20a|20b|20c)\.",
        "pc": r"^pc\.data\.0\.Current$",
        "wp": r"^wp\.data\.(0\.Current|9\.Lumber|14\.Minerals|11a\.|11b\.)",
    }
    for code, data_re in keep.items():
        try:
            files = list_links(f"{ts}/{code}/", rf"^{code}\.")
        except Exception as e:
            print(f"  skip {code}: {e}")
            continue
        files = [f for f in files if ".data." not in f or re.search(data_re, f)]
        print(f" time.series/{code}: {len(files)} files")
        fetch_many([(f"{ts}/{code}/{f}", RAW / "bls" / f"time_series_{code}" / f) for f in files], workers=3)
    for code in ("sm", "ce", "pc", "wp"):
        fetch(f"{ts}/{code}/{code}.txt", DOCS / "bls" / f"time_series_{code}" / f"{code}.txt")
    for u in ["https://www.bls.gov/oes/special-requests/oesm24st.zip",
              "https://www.bls.gov/oes/special-requests/oesm24ma.zip"]:
        fetch(u, RAW / "bls" / "oews" / Path(u).name, quiet=False)


def src_nlcd():
    """USGS Annual NLCD (CONUS): land cover 2024 & 2014, fractional impervious 2024."""
    print("Annual NLCD (CONUS) -- ~1.4 GB per layer")
    b = "https://www.mrlc.gov/downloads/sciweb1/shared/mrlc/data-bundles"
    for f in ["Annual_NLCD_LndCov_2024_CU_C1V1.zip", "Annual_NLCD_FctImp_2024_CU_C1V1.zip",
              "Annual_NLCD_LndCov_2014_CU_C1V1.zip"]:
        fetch(f"{b}/{f}", RAW / "nlcd" / f, quiet=False)
    for u, n in [("https://www.mrlc.gov/data", "mrlc_data_page.html"),
                 ("https://www.usgs.gov/centers/eros/science/annual-national-land-cover-database",
                  "annual_nlcd_page.html"),
                 ("https://www.mrlc.gov/data/legends/national-land-cover-database-class-legend-and-description",
                  "nlcd_class_legend.html")]:
        fetch(u, DOCS / "nlcd" / n)


def src_msfootprints():
    """Microsoft Global ML Building Footprints -- United States tiles (~13.7 GB, 2026-02-03 release)."""
    print("Microsoft Building Footprints (US tiles)")
    links = RAW / "msfootprints" / "dataset-links.csv"
    fetch("https://minedbuildings.z5.web.core.windows.net/global-buildings/dataset-links.csv", links)
    pairs = []
    with open(links, newline="") as f:
        for r in csv.DictReader(f):
            if r["Location"] == "UnitedStates":
                pairs.append((r["Url"], RAW / "msfootprints" / "UnitedStates" / f"{r['QuadKey']}.csv.gz"))
    print(f" {len(pairs)} tiles")
    fetch_many(pairs, workers=10)
    for u, n in [("https://github.com/microsoft/GlobalMLBuildingFootprints", "readme_repo.html"),
                 ("https://raw.githubusercontent.com/microsoft/GlobalMLBuildingFootprints/main/README.md", "README.md"),
                 ("https://raw.githubusercontent.com/microsoft/USBuildingFootprints/master/README.md", "US_legacy_README.md")]:
        fetch(u, DOCS / "msfootprints" / n)


NTD_SETS = {
    "ekg5-frzt": "2022-2024_annual_metrics",
    "npsm-38gk": "2024_time_series_2.1_service_by_mode",
    "ectq-t3k3": "2024_time_series_2.2_service_by_agency",
    "wwdp-t4re": "2022-2024_service_by_mode_time_period",
    "8bui-9xvu": "complete_monthly_ridership",
    "5ti2-5uiv": "monthly_modal_time_series",
    "wfz2-eft6": "2022-2024_stations_facilities_by_mode_age",
    "aqct-knjk": "2022-2024_stations_facilities_by_agency",
    "xne5-u6c5": "2024_facility_inventory",
    "qifj-zz6e": "2024_demand_response_counties_places",
    "venb-5asu": "2023_gtfs_weblinks",
    "tnfy-euyi": "weekly_service_reference",
}


def src_ntd():
    """National Transit Database via data.transportation.gov (Socrata) + column metadata."""
    print("National Transit Database")
    for sid, name in NTD_SETS.items():
        fetch(f"https://data.transportation.gov/api/views/{sid}/rows.csv?accessType=DOWNLOAD",
              RAW / "ntd" / f"{sid}_{name}.csv", quiet=False)
        fetch(f"https://data.transportation.gov/api/views/{sid}.json",
              DOCS / "ntd" / f"{sid}_{name}.metadata.json")


def src_usps_vacancy():
    """HUD-USPS vacancy: requires free HUD USER account -> cannot be fetched anonymously."""
    print("USPS vacancy (HUD USER): fetching landing page/docs only")
    fetch("https://www.huduser.gov/portal/datasets/usps.html", DOCS / "usps_vacancy" / "hud_usps_page.html")
    note = DOCS / "usps_vacancy" / "MANUAL_STEP.md"
    note.write_text(
        "# USPS vacancy data -- manual step\n\n"
        "HUD aggregates USPS address-vacancy counts at census-tract level (quarterly). Download requires a\n"
        "free HUD USER account and a click-through, so it cannot be scripted anonymously.\n\n"
        "1. Register / log in: https://www.huduser.gov/portal/datasets/usps.html\n"
        "2. Download the quarterly tract-level files (Excel/CSV) into `data/raw/usps_vacancy/`.\n"
        "3. Add the access date and quarter(s) to the data-provenance template.\n\n"
        "Note: HUD's public API (hudapi/public/usps) is the USPS ZIP crosswalk (ZIP<->tract/county/CBSA), not the\n"
        "vacancy counts; use it only to aggregate ZIP-level data. Unverified whether vacancy is exposed via API.\n")


def src_addcount():
    """Census Address Count Listing Files (MAF-derived housing-unit counts by block; 2020, 2023-2026 releases)."""
    print("Census Address Count Listing Files")
    base = "https://www2.census.gov/geo/pvs/addcountlisting"
    for y in ["2020", "2023", "2024", "2025", "2026"]:
        files = list_links(f"{base}/{y}/", r"\.(txt|zip|csv|pdf|xlsx?)$")
        print(f" {y}: {len(files)} files")
        fetch_many([(f"{base}/{y}/{f}", RAW / "addcount" / y / f) for f in files], workers=6)
    pages = [("https://www.census.gov/geographies/reference-files/time-series/geo/addcountlisting.html", "addcountlisting.html"),
             ("https://www.census.gov/programs-surveys/geography/technical-documentation/records-layout/addcountlisting-record-layouts.html", "record_layouts.html"),
             ("https://www2.census.gov/geo/pdfs/gsp/Geographic_Support_Program-AMS.pdf", "Geographic_Support_Program-AMS_whitepaper.pdf"),
             ("https://www2.census.gov/programs-surveys/research/guidance/nlms/maf-description.pdf", "maf-description.pdf")]
    for y in ["2020", "2023", "2024"]:
        pages.append((f"https://www.census.gov/geographies/reference-files/time-series/geo/addcountlisting.{y}.html", f"addcountlisting.{y}.html"))
    for u, n in pages:
        fetch(u, DOCS / "addcount" / n)


def src_acs_b25001():
    """ACS 1-year table B25001 (total housing units, all geographies), table-based Summary File, 2022-2025."""
    print("ACS 1-year B25001 (housing units), 2022-2025")
    base = "https://www2.census.gov/programs-surveys/acs/summary_file"
    fetch_many([(f"{base}/{y}/table-based-SF/data/1YRData/acsdt1y{y}-b25001.dat",
                 RAW / "acs1_b25001" / f"acsdt1y{y}-b25001.dat") for y in range(2022, 2026)])


TIGER_ROAD_COUNTIES = {
    # California ADU-model sample: nine Bay Area counties and six SCAG counties (prototypes/adu_uptake_ca)
    "06": ["001", "013", "041", "055", "075", "081", "085", "095", "097", "037", "059", "065", "071", "111", "025"],
    # ADU footprint experiment: Chicago and the benchmark cities.
    "17": ["031"],
    "27": ["053"],
    "37": ["063", "183"],
    "41": ["005", "017", "051", "067"],
}


def src_tiger_roads():
    """Census TIGER/Line 2024 all-roads files by county (street right-of-way for footprint lot features)."""
    b = "https://www2.census.gov/geo/tiger/TIGER2024/ROADS"
    pairs = [(f"{b}/tl_2024_{st}{c}_roads.zip", RAW / "tiger" / "roads_2024" / f"tl_2024_{st}{c}_roads.zip")
             for st, cs in TIGER_ROAD_COUNTIES.items() for c in cs]
    print(f"TIGER 2024 roads -- {len(pairs)} county files")
    fetch_many(pairs)
    fetch("https://www2.census.gov/geo/pdfs/maps-data/data/tiger/tgrshp2024/TGRSHP2024_TechDoc.pdf",
          DOCS / "tiger" / "TGRSHP2024_TechDoc.pdf")


def src_sld():
    """EPA Smart Location Database v3 (block groups; transit frequency D4c/D4d from ~2020 GTFS)."""
    print("EPA Smart Location Database v3 (~200 MB CSV)")
    oa = "https://edg.epa.gov/EPADataCommons/public/OA"
    fetch(f"{oa}/EPA_SmartLocationDatabase_V3_Jan_2021_Final.csv",
          RAW / "sld" / "EPA_SmartLocationDatabase_V3_Jan_2021_Final.csv", quiet=False)
    for u, n in [("https://www.epa.gov/sites/default/files/2021-06/documents/"
                  "epa_sld_3.0_technicaldocumentationuserguide_may2021.pdf", "SLD_v3_technical_documentation.pdf"),
                 ("https://www.epa.gov/smartgrowth/smart-location-mapping", "smart_location_mapping_page.html")]:
        fetch(u, DOCS / "sld" / n)


MDB = "https://files.mobilitydatabase.org/{}/latest.zip"
# Illinois fixed-route GTFS plus border systems whose stops can fall within 1/4 mile of Illinois.
# key: (agency, direct URLs from the agency / NTD 2023 weblinks, Mobility Database ids). Every candidate is
# fetched; prototypes/transit_frequency_il picks the copy whose calendar covers the reference date.
GTFS_IL = {
    "cta": ("Chicago Transit Authority", ["https://www.transitchicago.com/downloads/sch_data/google_transit.zip"], ["mdb-389"]),
    "pace": ("Pace Suburban Bus", ["https://www.pacebus.com/gtfsdownload"], ["mdb-2347"]),
    "metra": ("Metra", ["https://schedules.metrarail.com/gtfs/schedule.zip"], ["mdb-1187"]),
    "nictd": ("South Shore Line (NICTD)", ["http://www.mysouthshoreline.com/google/google_transit.zip"], ["mdb-585"]),
    "cumtd": ("Champaign-Urbana MTD", ["https://developer.mtd.org/gtfs/google_transit.zip"], ["ntd-50060"]),
    "connect": ("Connect Transit (Bloomington-Normal)", ["https://rideconnecttransit.com/gtfs"], ["mdb-2267"]),
    "smtd": ("Springfield MTD", ["http://data.smtd.org/gtfs/smtd_gtfs_feed.zip"], ["mdb-3187"]),
    "rmtd": ("Rockford MTD", ["https://dfef8f.p3cdn2.secureserver.net/wpcontent/uploads/2023/08/RMTD_GTFS_AUGUST_2023.zip", "https://rmtd.org/rmtdgtfs/GTFS_FILES.zip"], ["mdb-2019"]),
    "metroqc": ("Quad Cities MetroLINK", ["https://www.metroqc.com/documentcenter/view/404"], ["mdb-201"]),
    "peoria": ("Greater Peoria MTD (CityLink)", [], ["mdb-2208"]),
    "decatur": ("Decatur Public Transit", ["https://gtfs.remix.com/dpts_decatur_il_us.zip"], ["tld-7036"]),
    "mct": ("Madison County Transit", ["https://www.mct.org/mctinfo/gtfs.zip", "https://nextmctbus.org/gtfs"], ["tld-4136"]),
    "metrostl": ("Metro St. Louis (MetroLink, MetroBus IL)", ["https://www.metrostlouis.org/Transit/google_transit.zip"], ["mdb-190"]),
    "dekalb": ("DeKalb Public Transit", ["https://cityofdekalb.com/DocumentCenter/View/16573/cityofdekalb-il-us-091223"], ["mdb-308"]),
    "danville": ("Danville Mass Transit", ["https://www.ridedmt.org/schedules-fares/gtfs-feed", "https://danvillemasstransit.tripshot.com/v1/gtfs.zip"], []),
    "quincy": ("Quincy Transit Lines", ["https://rapid.nationalrtap.org/GTFSFileManagement/UserUploadFiles/13050/qtl_il_gtf.zip"], []),
    "amtrak": ("Amtrak (intercity rail)", ["https://content.amtrak.com/content/gtfs/GTFS.zip"], []),
    "kankakee": ("River Valley Metro (Kankakee)", ["https://rapid.nationalrtap.org/GTFSFileManagement/UserUploadFiles/13076/Transit.zip"], []),
    "jax": ("JAX MTD (Carbondale)", [], ["mdb-3408"]),
    "galesburg": ("Galesburg Transit", ["https://gis.ci.galesburg.il.us/cityofgalesburg-il-us.zip"], ["ntd-50502"]),
    "macomb": ("Go West Transit (Macomb)", ["https://api.transloc.com/gtfs/wiu.zip"], ["ntd-50232"]),
    "scimtd": ("South Central Illinois MTD", ["http://rapid.nationalrtap.org/GTFSFileManagement/UserUploadFiles/11388/gtfs.zip", "http://rapid.nationalrtap.org/GTFSFileManagement/UserUploadFiles/11388/SCT-GTFS.zip"], ["ntd-50327"]),
    "shawnee": ("Shawnee MTD", [], ["mdb-2332"]),
    # border systems
    "davenport": ("Davenport CitiBus (IA)", ["https://s3.amazonaws.com/etatransit.gtfs/citibuspublic.etaspot.net/gtfs.zip"], ["mdb-2304"]),
    "bettendorf": ("Bettendorf Transit (IA)", ["https://data.trilliumtransit.com/gtfs/bettendorf-ia-us/bettendorf-ia-us.zip"], ["mdb-1826"]),
    "dubuque": ("The Jule (Dubuque, IA)", ["https://myride.cityofdubuque.org/GTFS/google_transit.zip"], ["mdb-2083"]),
    "clinton": ("Clinton MTA (IA)", [], ["mdb-202"]),
    "burlington": ("Burlington Urban Service (IA)", [], ["mdb-199"]),
    "beloit": ("Beloit Transit (WI)", [], ["tld-77"]),
    "gary": ("Gary Public Transportation (IN)", ["https://gptc-gtfs.s3.us-east-2.amazonaws.com/gptc_gtfs.zip"], ["tld-4129"]),
}


def src_gtfs_il():
    """GTFS schedules for Illinois transit agencies and border systems (agency URL + Mobility Database copy)."""
    stamp = dt.date.today().isoformat()
    out = RAW / "gtfs" / stamp
    pairs = []
    for key, (_, direct, mdb) in GTFS_IL.items():
        pairs += [(u, out / f"{key}__direct{i}.zip") for i, u in enumerate(direct)]
        pairs += [(MDB.format(m), out / f"{key}__{m}.zip") for m in mdb]
    print(f"GTFS (Illinois + border) -- {len(pairs)} candidate files into {out.relative_to(ROOT)}")
    fetch_many(pairs)
    fetch("https://files.mobilitydatabase.org/feeds_v2.csv", DOCS / "gtfs" / f"mobilitydatabase_feeds_v2_{stamp}.csv")
    fetch("https://gtfs.org/documentation/schedule/reference/", DOCS / "gtfs" / "gtfs_schedule_reference.html")


def src_tiger_bg_il():
    """Census cartographic block groups, Illinois: 2020 (model geography) and 2010 (SLD v3 geography)."""
    print("Illinois block groups (cartographic, 1:500k) -- 2020 and 2010")
    fetch("https://www2.census.gov/geo/tiger/GENZ2020/shp/cb_2020_17_bg_500k.zip",
          RAW / "tiger" / "cb_2020_17_bg_500k.zip", quiet=False)
    fetch("https://www2.census.gov/geo/tiger/GENZ2010/gz_2010_17_150_00_500k.zip",
          RAW / "tiger" / "gz_2010_17_150_00_500k.zip", quiet=False)


def fetch_arcgis_query(fs_url, where, dest, meta_dest=None, out_fields="*", order_by="OBJECTID"):
    """Paginate an ArcGIS FeatureServer query into a JSON attribute list and optionally save layer metadata."""
    if meta_dest is not None:
        fetch(f"{fs_url}?f=json", meta_dest, quiet=False)
    dest = Path(dest)
    if dest.exists() and dest.stat().st_size > 0:
        return True
    dest.parent.mkdir(parents=True, exist_ok=True)
    features = []
    offset = 0
    page_size = 1000
    where_q = quote(where, safe="")
    fields_q = quote(out_fields, safe=",*")
    order_q = quote(order_by, safe=",")
    while True:
        q = (f"{fs_url}/query?where={where_q}&outFields={fields_q}&returnGeometry=false"
             f"&orderByFields={order_q}&resultOffset={offset}&resultRecordCount={page_size}&f=json")
        page = json.loads(get_text(q))
        batch = [f["attributes"] for f in page.get("features", [])]
        features.extend(batch)
        if not page.get("exceededTransferLimit") or not batch:
            break
        offset += len(batch)
    dest.write_text(json.dumps(features, indent=2), encoding="utf-8")
    log(f"{fs_url}/query?where={where}", dest, dest.stat().st_size)
    print(f"  ok {dest.relative_to(ROOT)} ({len(features)} rows, {dest.stat().st_size/1e6:.2f} MB)")
    return True


def src_decennial_pl():
    """2020 Census PL 94-171 redistricting file, Illinois (block population and housing units, with internal points)."""
    print("2020 PL 94-171, Illinois")
    fetch("https://www2.census.gov/programs-surveys/decennial/2020/data/01-Redistricting_File--PL_94-171/Illinois/il2020.pl.zip",
          RAW / "decennial_pl" / "il2020.pl.zip", quiet=False)


def src_census_timing():
    """Census construction timing (authorization to start, start to completion, by region) and FRED permit/completion series."""
    print("Census construction timing")
    for f in ("avg_authtostart_cust.xlsx", "avg_starttocomp_cust.xlsx"):
        fetch(f"https://www.census.gov/construction/nrc/xls/{f}", RAW / "census_timing" / f, quiet=False)
    for series in ("PERMIT1", "PERMIT5", "COMPU1USA", "COMPU5MUSA"):
        # FRED drops requests carrying the script's browser-like User-Agent, so use curl's own.
        subprocess.run(["curl", "-sSL", "--fail", "--retry", "3", "-o", str(RAW / "census_timing" / f"{series}.csv"),
                        f"https://fred.stlouisfed.org/graph/fredgraph.csv?id={series}"], check=True)


def src_chicago_permit_status():
    """Chicago new-construction permits issued 2015-2023 with their current status and milestone (ydr8-5enu).
    Used to estimate the share of permitted homes that get built (prototypes/completion_timing/chicago_ever_built.R)."""
    print("Chicago new-construction permit status")
    from urllib.parse import urlencode
    q = urlencode({
        "$select": "permit_,permit_status,permit_milestone,issue_date,street_number,street_direction,street_name,"
                   "work_description,residential_unit_change,latitude,longitude",
        "$where": "permit_type='PERMIT - NEW CONSTRUCTION' AND issue_date between '2015-01-01T00:00:00' and '2023-12-31T23:59:59'",
        "$order": "permit_", "$limit": "50000"})
    fetch(f"https://data.cityofchicago.org/resource/ydr8-5enu.json?{q}",
          RAW / "chicago_permits" / "new_construction_status_2015_2023.json", quiet=False)


def src_lihtc_il():
    """Illinois LIHTC developments: IHDA 4%/9% workbooks (through Oct 2026) and HUD ArcGIS IL layer (through 2020)."""
    print("Illinois LIHTC developments (IHDA + HUD ArcGIS FeatureServer)")
    ihda_base = "https://www.ihda.org/wp-content/uploads/2026/10"
    ihda_files = [
        "IHDA_9PCT_HST_20261013.xlsx",
        "IHDA_4PCT_HST_20261013.xlsx",
        "IHDA_9PCT_5YR_20261013.xlsx",
        "IHDA_4PCT_5YR_20261013.xlsx",
    ]
    fetch_many([(f"{ihda_base}/{f}", RAW / "lihtc" / "ihda" / f) for f in ihda_files], workers=4)
    fetch("https://www.ihda.org/developers/tax-credits/low-income-tax-credit/",
          DOCS / "lihtc" / "ihda_lihtc_page.html", quiet=False)

    # HUD ArcGIS FeatureServer (covers both IHDA ILA* and Chicago DOH ILB* through 2020 PIS;
    # huduser.gov/lihtc/lihtcpub.zip returns an AWS WAF challenge to automated HTTP clients).
    fs = "https://services.arcgis.com/VTyQ9soqVukalItT/arcgis/rest/services/LIHTC/FeatureServer/0"
    fetch_arcgis_query(fs, "PROJ_ST='IL'", RAW / "lihtc" / "hud" / "hud_lihtc_il.json",
                       meta_dest=DOCS / "lihtc" / "hud_lihtc_layer_metadata.json")


def src_subsidized_il():
    """Other Illinois subsidized housing: HUD HOME/MF Assisted/Insured/Pipeline/USDA RD, IHDA PSHDP, and Chicago DOH."""
    print("Illinois non-LIHTC / multi-program subsidized developments")
    hud_base = "https://services.arcgis.com/VTyQ9soqVukalItT/arcgis/rest/services"
    hud_layers = [
        ("HOME_Program_Activity", "STATE='IL'", "hud_home_il.json", "hud_home_metadata.json", "OBJECTID"),
        ("MULTIFAMILY_PROPERTIES_ASSISTED", "STD_ST='IL'", "hud_mf_assisted_il.json", "hud_mf_assisted_metadata.json", "OBJECTID"),
        ("HUD_Insured_Multifamily_Properties", "STD_ST='IL'", "hud_mf_insured_il.json", "hud_mf_insured_metadata.json", "OBJECTID"),
        ("Multifamily_Properties_and_Pipeline", "State='IL'", "hud_mf_pipeline_il.json", "hud_mf_pipeline_metadata.json", "OBJECTID"),
        ("USDA_Rural_Housing_Assets", "PRJ_ADDRESS_STATE='IL'", "hud_usda_rd_il.json", "hud_usda_rd_metadata.json", "OBJECTID"),
    ]
    for svc, where, out_name, meta_name, order_col in hud_layers:
        fetch_arcgis_query(f"{hud_base}/{svc}/FeatureServer/0", where,
                           RAW / "subsidized_il" / "hud" / out_name,
                           meta_dest=DOCS / "subsidized_il" / meta_name,
                           order_by=order_col)

    ihda_psh = [
        ("https://www.ihda.org/wp-content/uploads/2022/01/Permanent-Sup-Hsng-Dev-Program-PSHDP-2021-Approvals.pdf", "PSHDP_2021_Approvals.pdf"),
        ("https://www.ihda.org/wp-content/uploads/2023/03/Permanent-Sup-Hsng-Dev-Program-PSHDP-2022-Approvals-Round-IX.pdf", "PSHDP_2022_Round_IX_Approvals.pdf"),
        ("https://www.ihda.org/wp-content/uploads/2025/07/2023-Permanent-Sup-Hsng-Dev-Program-PSHDP-Round-X-Approvals-FIN.pdf", "PSHDP_2023_Round_X_Approvals.pdf"),
        ("https://www.ihda.org/wp-content/uploads/2025/05/Permanent-Sup-Hsng-Dev-Program-PSHDP-2025-Approvals-Round-XI_.pdf", "PSHDP_2025_Round_XI_Approvals.pdf"),
        ("https://www.ihda.org/wp-content/uploads/2026/08/2026_PSH_Awardees-for-website.pdf", "PSHDP_2026_Round_XII_Approvals.pdf"),
    ]
    fetch_many([(u, RAW / "subsidized_il" / "ihda_psh" / fn) for u, fn in ihda_psh], workers=4)

    fetch("https://data.cityofchicago.org/resource/s6ha-ppgi.json?$limit=5000",
          RAW / "subsidized_il" / "chicago" / "chicago_affordable_rental.json", quiet=False)
    fetch("https://data.cityofchicago.org/api/views/s6ha-ppgi.json",
          DOCS / "subsidized_il" / "chicago_s6ha_ppgi.metadata.json", quiet=False)


def src_tiger_extra():
    """Further TIGER/Line and cartographic files the transit, parking, fee and ADU models read."""
    print("TIGER extra files")
    base = "https://www2.census.gov/geo"
    fetch_many([
        (f"{base}/tiger/TIGER2020/TABBLOCK20/tl_2020_17_tabblock20.zip", RAW / "tiger" / "tl_2020_17_tabblock20.zip"),
        (f"{base}/tiger/TIGER2024/TRACT/tl_2024_17_tract.zip", RAW / "tiger" / "tl_2024_17_tract.zip"),
        (f"{base}/tiger/TIGER2024/PLACE/tl_2024_17_place.zip", RAW / "tiger" / "tl_2024_17_place.zip"),
        (f"{base}/tiger/GENZ2024/shp/cb_2024_us_tract_500k.zip", RAW / "tiger" / "cb_2024_us_tract_500k.zip"),
        (f"{base}/tiger/GENZ2024/shp/cb_2024_us_county_500k.zip", RAW / "tiger" / "cb_2024_us_county_500k.zip"),
        (f"{base}/docs/maps-data/data/rel2020/tract/tab20_tract20_tract10_natl.txt", RAW / "tiger" / "tab20_tract20_tract10_natl.txt"),
    ], workers=3)


def src_fhfa_land():
    """FHFA land prices and land shares (Davis, Larson, Oliner & Shui, WP 19-01), June 2024 release."""
    print("FHFA land prices")
    fetch("https://www.fhfa.gov/document/land-prices_2024_20_june.xlsx",
          RAW / "fhfa_land" / "land-prices_2024_20_june.xlsx", quiet=False)


def src_ptaxsim():
    """Cook County PTAXSIM database 2025.0.0 (about 1.1 GB compressed, 10 GB unpacked); transit lot model."""
    print("PTAXSIM (Cook County Assessor)")
    db = RAW / "cook_assessor" / "ptaxsim.db"
    if db.exists() and db.stat().st_size > 0:
        return
    bz = RAW / "cook_assessor" / "ptaxsim-2025.0.0.db.bz2"
    if fetch("https://ccao-data-public-us-east-1.s3.amazonaws.com/ptaxsim/ptaxsim-2025.0.0.db.bz2", bz, quiet=False):
        subprocess.run(["bunzip2", "-k", str(bz)], check=True)
        bz.with_suffix("").rename(db)
        bz.unlink()


def src_hcd_apr():
    """California HCD Annual Progress Report Table A2 and its data dictionary (about 300 MB, CC0).
    Screens new-home ADUs out of the California donor permits. HCD updates the file, so a rerun can differ from the 2026-10-18 copy."""
    print("California HCD Annual Progress Report, Table A2")
    base = "https://publish.data.ca.gov/dataset/81b0841f-2802-403e-b48e-2ef4b751f77c/resource"
    fetch(f"{base}/fe505d9b-8c36-42ba-ba30-08bc4f34e022/download/tablea2.csv",
          RAW / "hcd_apr" / "tablea2.csv", quiet=False)
    fetch(f"{base}/354a375a-821d-4d4e-97ab-4d79c2925fce/download/annualprogressreport_tablea2_datadictionary-2.docx",
          RAW / "hcd_apr" / "tablea2_data_dictionary.docx", quiet=False)


def src_austin_adu():
    """Austin ADU permits (Socrata qsf3-fhnv, public domain) for ADU completion timing (calibrate_completions.R).
    The dataset also has applicant and contractor names, addresses and phone numbers; they are not requested."""
    print("Austin ADU permits")
    from urllib.parse import urlencode
    q = urlencode({
        "$select": "permittype,permit_number,permit_class,work_class,applieddate,issue_date,status_current,completed_date,housing_units",
        "$order": "permit_number", "$limit": "50000"})
    fetch(f"https://data.austintexas.gov/resource/qsf3-fhnv.csv?{q}",
          RAW / "adu_benchmarks" / "austin" / "austin_adu_permits.csv", quiet=False)


def src_seattle_adu():
    """Seattle attached and detached ADU permits (City of Seattle open data, PDDL) for ADU completion timing."""
    print("Seattle ADU permits")
    for name, item in {"aadu": "b64a1cf17e0a4223a408e411a15029ae", "dadu": "f59b69f4089448a68a0dedbd7dcf98a9"}.items():
        fetch(f"https://data-seattlecitygis.opendata.arcgis.com/api/download/v1/items/{item}/csv?layers=0",
              RAW / "adu_benchmarks" / "seattle" / f"seattle_{name}.csv", quiet=False)


RTA_LAYERS = {
    "impact_area": "https://services5.arcgis.com/NIHJ1cAxHq972sDH/arcgis/rest/services/People_Over_Parking_Impact_Area/FeatureServer/0",
    "municipalities": "https://services5.arcgis.com/NIHJ1cAxHq972sDH/arcgis/rest/services/MUNICIPALITIES/FeatureServer/0",
    "pace_bus_routes": "https://gis.rtams.org/arcgis/rest/services/Transit_Services/Transit_Services/MapServer/0",
    "cta_bus_routes": "https://gis.rtams.org/arcgis/rest/services/Transit_Services/Transit_Services/MapServer/1",
    "cta_stations": "https://gis.rtams.org/arcgis/rest/services/Transit_Services/Transit_Services/MapServer/2",
    "cta_rail_lines": "https://gis.rtams.org/arcgis/rest/services/Transit_Services/Transit_Services/MapServer/3",
    "metra_stations": "https://gis.rtams.org/arcgis/rest/services/Transit_Services/Transit_Services/MapServer/4",
    "metra_rail_lines": "https://gis.rtams.org/arcgis/rest/services/Transit_Services/Transit_Services/MapServer/5",
}


def src_rta_pop():
    """RTA People Over Parking Act map layers (live services: a rerun gets the current version)."""
    print("RTA People Over Parking Act layers")
    for name, url in RTA_LAYERS.items():
        fetch(f"{url}/query?where=1%3D1&outFields=*&outSR=4326&f=geojson",
              RAW / "rta_people_over_parking" / f"{name}.geojson", quiet=False)


# 3. Registry and CLI dispatch make source selection explicit and keep alternatives easy to register.
SOURCES = {
    "decennial_pl": src_decennial_pl, "tiger_roads": src_tiger_roads, "sld": src_sld, "gtfs_il": src_gtfs_il, "tiger_bg_il": src_tiger_bg_il,
    "census_timing": src_census_timing, "chicago_permit_status": src_chicago_permit_status, "lihtc_il": src_lihtc_il, "subsidized_il": src_subsidized_il, "acs_b25001": src_acs_b25001,
    "acs": src_acs, "bls": src_bls, "nlcd": src_nlcd, "msfootprints": src_msfootprints,
    "bps": src_bps, "fhfa": src_fhfa, "usps": src_usps_vacancy, "addcount": src_addcount, "ntd": src_ntd,
    "tiger_extra": src_tiger_extra, "fhfa_land": src_fhfa_land, "ptaxsim": src_ptaxsim, "rta_pop": src_rta_pop,
    "hcd_apr": src_hcd_apr, "austin_adu": src_austin_adu, "seattle_adu": src_seattle_adu,
}


def main():
    """Parse source-key and skip options, then call each selected registered acquisition function."""
    ap = argparse.ArgumentParser(description=CLI_DESCRIPTION, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("sources", nargs="*", help=f"subset of: {', '.join(SOURCES)}")
    ap.add_argument("--skip", nargs="*", default=[], help="sources to skip")
    ap.add_argument("--list", action="store_true")
    a = ap.parse_args()
    if a.list:
        for k, f in SOURCES.items():
            print(f"{k:14s} {f.__doc__.strip().splitlines()[0]}")
        return
    todo = a.sources or list(SOURCES)
    bad = [s for s in todo + a.skip if s not in SOURCES]
    if bad:
        ap.error(f"unknown source(s): {bad}")
    for s in todo:
        if s not in a.skip:
            SOURCES[s]()


if __name__ == "__main__":
    main()
