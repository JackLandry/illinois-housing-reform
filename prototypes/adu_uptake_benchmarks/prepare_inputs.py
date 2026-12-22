# Purpose: Fetch/standardize benchmark-city permit inputs and prepare shared ACS, Chicago and BPS caches.
# Inputs: Observed city portal exports and ACS/BPS/TIGER source data; source windows and screening rules are documented in the benchmark README and model scripts.
# Outputs: data/raw/adu_benchmarks/ source snapshots and data/cache/adu_benchmarks/ panels/metadata.
# Pipeline: scripts/rebuild.sh shared stage, before the adu model stage.
# Supports: prototypes/adu_uptake_benchmarks/README.md and the current challenge model report.
# Run: .venv/bin/python -I prototypes/adu_uptake_benchmarks/prepare_inputs.py after scripts/setup.sh and the prerequisites in docs/REBUILD.md.
# Conversion: Retained in Python; this 589-line multi-source downloader/cache builder is not a small isolated conversion and no R parity version exists.
"""Fetch missing city exports and reuse the existing ACS and Chicago spatial pipelines."""

import csv
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
import gzip
import hashlib
import io
import json
import os
import subprocess
import sys
from pathlib import Path
from urllib.parse import urlencode
import zipfile

import pandas as pd

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
RAW = ROOT / "data/raw/adu_benchmarks"
CACHE = ROOT / "data/cache/adu_benchmarks"
sys.path[:0] = [str(HERE.parent / name) for name in ("adu_uptake_chicago", "adu_uptake_ca")]
from build_panel import CACHE as CHICAGO, load_stock
from build_tract_panel import covariates, TRACTS


# 1. Define resilient API helpers, metadata writing, and cached-source behavior.
def get(url, **params):
    return subprocess.check_output(
        ["curl", "-fsSL", "-A", "Mozilla/5.0", "--retry", "3", "--max-time", "180",
         url + "?" + urlencode(params)]
    )


def arcgis_count(layer, where="1=1"):
    return json.loads(get(layer + "/query", where=where, returnCountOnly="true", f="json"))["count"]


def arcgis(layer, fields, geometry=False, where="1=1", page_size=500):
    """Fetch a complete layer, checking that ordered pages cover each feature once."""
    url = layer + "/query"
    count = arcgis_count(layer, where=where)
    features = []
    last_oid = -1
    while len(features) < count:
        page_where = where if last_oid < 0 else f"({where}) AND OBJECTID > {last_oid}"
        out_fields = "OBJECTID" if fields == "*" else f"OBJECTID,{fields}"
        page = json.loads(get(url, where=page_where, outFields=out_fields, outSR=4326,
                              returnGeometry=str(geometry).lower(), orderByFields="OBJECTID ASC",
                              resultRecordCount=page_size, f="geojson"))
        batch = page.get("features") or []
        if not batch:
            raise ValueError(f"Missing ArcGIS page for {layer} at {len(features)}/{count}: {page.get('error')}")
        features.extend(batch)
        last_oid = max(x["properties"]["OBJECTID"] for x in batch)
    if not count or len(features) != count or len({x["properties"]["OBJECTID"] for x in features}) != count:
        raise ValueError(f"Incomplete or duplicate features for {layer}: got {len(features)} vs count {count}")
    return count, features


def features_to_df(features, geometry=False):
    rows = []
    for f in features:
        props = dict(f["properties"])
        if geometry:
            coords = (f.get("geometry") or {}).get("coordinates") or [None, None]
            props["X"], props["Y"] = coords[0], coords[1]
        rows.append(props)
    return pd.DataFrame(rows)


def arcgis_text_search(layer, where, step=20000):
    """Every field for records matching a text search. The server times out when it
    searches a large layer at once, so search it in ranges of record IDs."""
    last = json.loads(get(layer + "/query", where="1=1", f="json", outStatistics=json.dumps(
        [dict(statisticType="max", onStatisticField="OBJECTID", outStatisticFieldName="last")])))
    last = last["features"][0]["attributes"]["last"]

    def search(start):
        page = json.loads(get(layer + "/query", where=f"OBJECTID > {start} AND OBJECTID <= {start + step} AND ({where})",
                              outFields="*", returnGeometry="false", orderByFields="OBJECTID ASC", f="json"))
        if "features" not in page or page.get("exceededTransferLimit"):
            raise ValueError(f"Incomplete search of {layer} after record {start}: {page.get('error')}")
        return [x["attributes"] for x in page["features"]]

    with ThreadPoolExecutor(max_workers=3) as pool:
        return pd.DataFrame([row for rows in pool.map(search, range(0, last, step)) for row in rows])


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def write_metadata(path, payload):
    path.write_text(json.dumps(payload, indent=2) + "\n")


def fetch_arcgis_extract(layer, where, fields, out_csv, geometry=False, page_size=1000):
    """Fetch an ArcGIS query to CSV and return its provenance metadata block."""
    src_count, features = arcgis(layer, fields, geometry=geometry, where=where, page_size=page_size)
    df = features_to_df(features, geometry=geometry)
    df.to_csv(out_csv, index=False)
    meta = {
        "source_url": layer + "/query",
        "where": where,
        "fields": ["OBJECTID"] + fields.split(",") + (["X", "Y"] if geometry else []),
        "source_count": src_count,
        "fetched_count": len(df),
        "unique_objectids": int(df["OBJECTID"].nunique()),
        "output_file": out_csv.name,
        "sha256": sha256_file(out_csv),
    }
    return df, meta


# 2. Fetch/standardize each city's observed permit and zoning records.
def download_cities(raw):
    stamp = datetime.now(timezone.utc).strftime("%Y%m%d")
    for subdir in ("raleigh", "seattle", "portland", "durham", "bend", "minneapolis", "tempe"):
        (raw / subdir).mkdir(parents=True, exist_ok=True)

    path = raw / "raleigh/raleigh_adu_permits.csv"
    if not path.exists():
        _, features = arcgis("https://services.arcgis.com/v400IkDOw1ad7Yad/arcgis/rest/services/"
                             "ADU_Building_Permits/FeatureServer/0",
                             "permitnum,pin,issueddate,issueddate_yr,jurisdiction_inout_ral,adu_type,"
                             "statuscurrent,statuscurrentmapped,censuslanduse,censuslandusecode,"
                             "workclass,proposedworkdescription,description,originaladdress1", geometry=True)
        permits = features_to_df(features, geometry=True)
        # Write dates as the city's own CSV export does; the models read that form.
        permits["issueddate"] = pd.to_datetime(permits["issueddate"], unit="ms", utc=True).dt.strftime("%Y/%m/%d %H:%M:%S+00")
        permits.to_csv(path, index=False)

    path = raw / "raleigh/raleigh_zoning.geojson"
    if not path.exists():
        _, zones = arcgis("https://maps.raleighnc.gov/arcgis/rest/services/Planning/Zoning/MapServer/0",
                          "ZONE_TYPE", geometry=True)
        path.write_text(json.dumps(dict(type="FeatureCollection", features=zones)))

    columns = {"PRMT_NR": "Permit Number", "YEAR_ISSUED": "Year Issued", "GEOID20": "GEOID20",
               "CLASS": "Zoning Class", "NEW": "New Units Permitted", "STGLSTTITL": "Permit Stage",
               "ISS_DATE": "Issued Date", "FINAL_DATE": "Final Date", "ADDRESS": "Project Address",
               "COMMENTS": "Description of Work", "DEVSITE_ID": "DevSite_ID",
               "CONDO_Y_N": "Condo Parcel or Plat (Y/N)", "LONGITUDE": "Longitude", "LATITUDE": "Latitude"}
    for kind, label in [("DADU", "Detached"), ("AADU", "Attached")]:
        path = raw / f"seattle/seattle_{kind.lower()}.csv"
        if not path.exists():
            _, features = arcgis("https://services.arcgis.com/ZOyb2t4B0UYuYNYH/arcgis/rest/services/"
                                 f"{label}_Accessory_Dwelling_Units_({kind}s)/FeatureServer/0", ",".join(columns))
            permits = pd.DataFrame([f["properties"] for f in features]).rename(columns=columns)
            for date in ("Issued Date", "Final Date"):
                permits[date] = pd.to_datetime(permits[date], unit="ms", utc=True).dt.strftime("%m/%d/%Y")
            permits.to_csv(path, index=False)

    # The city report needs a PortlandMaps API key, so the repository holds a frozen
    # copy (saved 2026-12-15, trimmed to the columns the scripts read).
    path = raw / "portland/portland_adu_permits.csv"
    if not path.exists():
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(gzip.decompress((HERE / "data/portland_adu_permits.csv.gz").read_bytes()))

    # Durham, NC: full building permits history from Oct 2007 (preserve dated snapshot if present).
    durham_dir = raw / "durham"
    if not sorted(durham_dir.glob("durham_building_permits_200710_*.csv")):
        layer = "https://webgis.durhamnc.gov/server/rest/services/PublicServices/Inspections/MapServer/12"
        where = "1=1"
        fields = ("PARCEL_ID,PIN,PIN15,PermitNum,ISSUE_DATE,CO_SIGNOFF_DATE,COMMENTS,DESCRIPTION,"
                  "PROJECT_NAME,PROJECT_TYPE,PID,BLDB_ACTIVITY,DWELLING_UNITS,SQFT_FLOOR,BLD_Type,"
                  "Occupancy,TYPE,PmtStatus")
        src_count, features = arcgis(layer, fields, geometry=True, where=where, page_size=2000)
        df = features_to_df(features, geometry=True)
        out_csv = durham_dir / f"durham_building_permits_200710_{stamp}.csv"
        df.to_csv(out_csv, index=False)
        write_metadata(durham_dir / f"durham_query_metadata_200710_{stamp}.json", {
            "city": "Durham, NC",
            "downloaded_at_utc": datetime.now(timezone.utc).isoformat(),
            "source_url": layer + "/query",
            "where": where,
            "fields": ["OBJECTID"] + fields.split(",") + ["X", "Y"],
            "source_count": src_count,
            "fetched_count": len(df),
            "unique_objectids": int(df["OBJECTID"].nunique()),
            "output_file": out_csv.name,
            "sha256": sha256_file(out_csv),
        })

    durham_zoning = durham_dir / "durham_zoning.geojson"
    if not durham_zoning.exists():
        _, zones = arcgis("https://webgis.durhamnc.gov/server/rest/services/PublicServices/Planning/MapServer/12",
                          "UDO_LABEL", geometry=True, page_size=500)
        durham_zoning.write_text(json.dumps(dict(type="FeatureCollection", features=zones)))

    # Bend, OR: ADU candidates, new SFD permits, and non-SF permits from 2012 onward.
    bend_dir = raw / "bend"
    if not (sorted(bend_dir.glob("bend_adu_permits_*.csv")) and
            sorted(bend_dir.glob("bend_new_sfd_permits_201201_*.csv")) and
            sorted(bend_dir.glob("bend_non_sf_permits_201201_*.csv"))):
        layer = "https://services5.arcgis.com/JisFYcK2mIVg9ueP/ArcGIS/rest/services/Permit_Applications_Point/FeatureServer/0"
        adu_where = ("UseDesc = 'Accessory Dwelling Unit' OR HB2001ADU = 'Y' OR "
                     "UPPER(ApplicationDescription) LIKE '%ADU%' OR "
                     "UPPER(ApplicationDescription) LIKE '%ACCESSORY DWELLING%'")
        adu_fields = ("ApplicationNumber,ApplicationDate,IssueDate,DateFinaled,SQFT,Units,"
                      "ApplicationType,TypeDesc,ApplicationStatus,StatusDesc,UseDesc,Address,"
                      "TAXLOT,OverallStatus,ApplicationDescription,HB2001ADU,ProposedLandUse")
        adu_count, adu_feats = arcgis(layer, adu_fields, geometry=True, where=adu_where, page_size=1000)
        adu_df = features_to_df(adu_feats, geometry=True)
        adu_csv = bend_dir / f"bend_adu_permits_{stamp}.csv"
        adu_df.to_csv(adu_csv, index=False)

        sfd_where = ("UseDesc = 'Single Family Dwelling' AND TypeDesc = 'New Construction/Installation' "
                     "AND IssueDate >= DATE '2012-01-01'")
        sfd_fields = "ApplicationNumber,IssueDate,StatusDesc,TAXLOT,Address"
        sfd_count, sfd_feats = arcgis(layer, sfd_fields, geometry=False, where=sfd_where, page_size=1000)
        sfd_df = features_to_df(sfd_feats, geometry=False)
        sfd_csv = bend_dir / f"bend_new_sfd_permits_201201_{stamp}.csv"
        sfd_df.to_csv(sfd_csv, index=False)

        nsf_where = ("UseDesc IN ('Duplex', 'Townhome (Attached Single Family Dwelling)', 'Multifamily Residential') "
                     "AND IssueDate >= DATE '2012-01-01'")
        nsf_fields = "ApplicationNumber,IssueDate,StatusDesc,UseDesc,TypeDesc,ProposedLandUse,TAXLOT,Address,ApplicationDescription"
        nsf_count, nsf_feats = arcgis(layer, nsf_fields, geometry=False, where=nsf_where, page_size=1000)
        nsf_df = features_to_df(nsf_feats, geometry=False)
        nsf_csv = bend_dir / f"bend_non_sf_permits_201201_{stamp}.csv"
        nsf_df.to_csv(nsf_csv, index=False)

        write_metadata(bend_dir / f"bend_extended_metadata_201201_{stamp}.json", {
            "city": "Bend, OR",
            "downloaded_at_utc": datetime.now(timezone.utc).isoformat(),
            "source_url": layer + "/query",
            "adu_query": {
                "where": adu_where,
                "source_count": adu_count,
                "fetched_count": len(adu_df),
                "unique_objectids": int(adu_df["OBJECTID"].nunique()),
                "output_file": adu_csv.name,
                "sha256": sha256_file(adu_csv),
            },
            "new_sfd_query": {
                "where": sfd_where,
                "source_count": sfd_count,
                "fetched_count": len(sfd_df),
                "unique_objectids": int(sfd_df["OBJECTID"].nunique()),
                "output_file": sfd_csv.name,
                "sha256": sha256_file(sfd_csv),
            },
            "non_sf_query": {
                "where": nsf_where,
                "source_count": nsf_count,
                "fetched_count": len(nsf_df),
                "unique_objectids": int(nsf_df["OBJECTID"].nunique()),
                "output_file": nsf_csv.name,
                "sha256": sha256_file(nsf_csv),
            },
        })

    # Minneapolis, MN: keep the snapshot if present (553 rows in December 2026), else run the same query.
    mpls_dir = raw / "minneapolis"
    mpls_csv = mpls_dir / "minneapolis_adu_permits.csv"
    layer = "https://services.arcgis.com/afSMGVsC7QlRK1kZ/arcgis/rest/services/CCS_Permits/FeatureServer/0"
    where = "UPPER(comments) LIKE '%ADU%' OR UPPER(comments) LIKE '%ACCESSORY DWELLING%'"
    downloaded = not mpls_csv.exists()
    if downloaded:
        arcgis_text_search(layer, where).to_csv(mpls_csv, index=False)
    if not sorted(mpls_dir.glob("minneapolis_query_metadata_*.json")):
        mpls_df = pd.read_csv(mpls_csv)
        # The server times out counting this text search over the whole layer.
        src_count = len(mpls_df) if downloaded else None
        write_metadata(mpls_dir / f"minneapolis_query_metadata_{stamp}.json", {
            "city": "Minneapolis, MN",
            "verified_at_utc": datetime.now(timezone.utc).isoformat(),
            "source_url": layer + "/query",
            "where": where,
            "source_count": src_count,
            "snapshot_file": mpls_csv.name,
            "snapshot_rows": len(mpls_df),
            "unique_objectids": int(mpls_df["OBJECTID"].nunique()),
            "snapshot_preserved": not downloaded,
            "sha256": sha256_file(mpls_csv),
        })

    # Tempe, AZ: download all ADU permits.
    tempe_dir = raw / "tempe"
    if not sorted(tempe_dir.glob("tempe_adu_permits_*.csv")):
        layer = "https://services.arcgis.com/lQySeXwbBg53XWDi/arcgis/rest/services/ADUPermits/FeatureServer/0"
        fields = ("PermitNum,AppliedDate,IssuedDate,CompletedDate,StatusDetail,StatusBucket,"
                  "RemoveFromDataset,Description,Type,OriginalAddress1,PermitType,TotalSqFt,"
                  "HousingUnits,Zone")
        src_count, features = arcgis(layer, fields, geometry=True, where="1=1", page_size=500)
        df = features_to_df(features, geometry=True)
        out_csv = tempe_dir / f"tempe_adu_permits_{stamp}.csv"
        df.to_csv(out_csv, index=False)
        write_metadata(tempe_dir / f"tempe_query_metadata_{stamp}.json", {
            "city": "Tempe, AZ",
            "downloaded_at_utc": datetime.now(timezone.utc).isoformat(),
            "source_url": layer + "/query",
            "where": "1=1",
            "source_count": src_count,
            "fetched_count": len(df),
            "unique_objectids": int(df["OBJECTID"].nunique()),
            "output_file": out_csv.name,
            "sha256": sha256_file(out_csv),
        })

    # Tempe building permits: new houses, to tell ADUs built with a new house from the rest.
    if not sorted(tempe_dir.glob("tempe_building_permits_*.csv")):
        layer = "https://services.arcgis.com/lQySeXwbBg53XWDi/arcgis/rest/services/building_permits/FeatureServer/0"
        where = ("UPPER(Description) LIKE '%ADU%' OR UPPER(Description) LIKE '%ACCESSORY DWELLING%' OR "
                 "UPPER(Description) LIKE '%CASITA%' OR UPPER(Description) LIKE '%GUEST HOUSE%' OR "
                 "Type = 'New Single Family Residential'")
        fields = ("PermitNum,Description,AppliedDate,IssuedDate,CompletedDate,Type,StatusCurrent,OriginalAddress1,"
                  "PermitClass,PermitType,PermitTypeDesc,TotalSqFt,HousingUnits,Zone,Latitude,Longitude")
        _, features = arcgis(layer, fields, where=where)
        df = features_to_df(features)
        for date in ("AppliedDate", "IssuedDate", "CompletedDate"):
            if pd.api.types.is_numeric_dtype(df[date]):
                df[date] = pd.to_datetime(df[date], unit="ms", utc=True).dt.strftime("%Y-%m-%d")
        out_csv = tempe_dir / f"tempe_building_permits_adu_sfd_201901_{stamp}.csv"
        df.to_csv(out_csv, index=False)
        write_metadata(tempe_dir / f"tempe_building_permits_metadata_{stamp}.json", {
            "city": "Tempe, AZ",
            "downloaded_at_utc": datetime.now(timezone.utc).isoformat(),
            "source_url": layer + "/query",
            "where": where,
            "fetched_count": len(df),
            "output_file": out_csv.name,
            "sha256": sha256_file(out_csv),
        })

    durham_zoning = durham_dir / "durham_zoning.geojson"
    if not durham_zoning.exists():
        _, zones = arcgis("https://webgis.durhamnc.gov/server/rest/services/PublicServices/Planning/MapServer/12",
                          "UDO_LABEL", geometry=True, page_size=500)
        durham_zoning.write_text(json.dumps(dict(type="FeatureCollection", features=zones)))

    # Portland, OR: full new single-family dwelling permits (1994+), residential demolitions (2005+), and zoning.
    pdx_dir = raw / "portland"
    if not (sorted(pdx_dir.glob("portland_new_sfd_permits_199408_*.csv")) and
            sorted(pdx_dir.glob("portland_res_demo_permits_200501_*.csv"))):
        pdx_sfd_layer = "https://portlandmaps.com/arcgis/rest/services/Public/BPS_Thematic_Layers/MapServer/8"
        pdx_sfd_where = ("(NEWTYPE = 'Single Family Dwelling' OR SUB = 'Single Family Dwelling') AND "
                         "(NEWCLASS IN ('New Construction', 'Replacement', 'Move', 'First') OR "
                         "WORKDESC IN ('New Construction', 'Replacement', 'Move', 'First'))")
        pdx_sfd_fields = ("FOLDERNUMB,REV,PROP_ADDRE,WORKDESC,SUB,OCC,NEW_UNITS,FOLDER_DES,VALUATION,"
                          "INDATE,ISSUEDATE,STATUS,CONST,PROPLOT,PROPGISID1,PROPERTYRO,FOLDERRSN,"
                          "NEWCLASS,NEWTYPE,IS_ADU,YEAR_,NBRHOOD,PDXBND,X_COORD,Y_COORD,SQFT")
        _, pdx_sfd_meta = fetch_arcgis_extract(
            pdx_sfd_layer, pdx_sfd_where, pdx_sfd_fields,
            pdx_dir / f"portland_new_sfd_permits_199408_{stamp}.csv", geometry=False, page_size=1000
        )

        pdx_demo_layer = "https://portlandmaps.com/arcgis/rest/services/Public/BDS_Permit_Residential_Demo/MapServer/15"
        pdx_demo_where = "1=1"
        pdx_demo_fields = ("APPLICATION,SEQUENCE,STATUS,HOUSE,DIRECTION,PROPSTREET,STREETTYPE,CITY,"
                           "PERMIT,TYPE,WORK_DESCRIPTION,ISSUED,FINALED,DESCRIPTION,PROPERTYKEY,"
                           "STATEIDKEY,PROPKEY,YEAR,NUMNEWUNITS")
        _, pdx_demo_meta = fetch_arcgis_extract(
            pdx_demo_layer, pdx_demo_where, pdx_demo_fields,
            pdx_dir / f"portland_res_demo_permits_200501_{stamp}.csv", geometry=False, page_size=500
        )
        write_metadata(pdx_dir / f"portland_new_sfd_metadata_199408_{stamp}.json", {
            "city": "Portland, OR",
            "downloaded_at_utc": datetime.now(timezone.utc).isoformat(),
            "new_sfd_query": pdx_sfd_meta,
            "res_demo_query": pdx_demo_meta,
        })

    pdx_zoning = pdx_dir / "portland_zoning.geojson"
    if not pdx_zoning.exists():
        _, zones = arcgis("https://portlandmaps.com/arcgis/rest/services/Public/Zoning/MapServer/0",
                          "ZONE,ZONE_DESC", geometry=True, page_size=500)
        pdx_zoning.write_text(json.dumps(dict(type="FeatureCollection", features=zones)))

    # Raleigh, NC: new single-family house and non-SF residential permits from 2019 onward.
    ral_dir = raw / "raleigh"
    if not (sorted(ral_dir.glob("raleigh_new_sfd_permits_201901_*.csv")) and
            sorted(ral_dir.glob("raleigh_non_sf_permits_201901_*.csv")) and
            sorted(ral_dir.glob("raleigh_pre2021_adu_candidates_*.csv"))):
        ral_layer = "https://services.arcgis.com/v400IkDOw1ad7Yad/arcgis/rest/services/Building_Permits/FeatureServer/0"
        ral_fields = ("permitnum,pin,corlotid,devplanid,applieddate,issueddate,issueddate_yr,workclass,"
                      "workclassmapped,permittypemapped,permitclassmapped,censuslanduse,censuslandusecode,"
                      "housingunitstotal,housingunitsexist,statuscurrent,statuscurrentmapped,"
                      "jurisdiction_inout_ral,originaladdress1,proposedworkdescription,description,"
                      "adu_type,missing_middle,const_type,occupancyclass,totalsqft")
        if not sorted(ral_dir.glob("raleigh_pre2021_adu_candidates_*.csv")):
            # Possible ADUs issued before the main ADU layer begins; challenge_multilevel.R checks them.
            words = ("% ADU %", "ADU %", "%ACCESSORY DWELLING%", "%GARAGE APARTMENT%", "%CARRIAGE HOUSE%",
                     "%IN-LAW%", "%SECONDARY DWELLING%")
            ral_where = ("issueddate < DATE '2020-12-01' AND ((adu_type IS NOT NULL AND adu_type <> '') OR "
                         + " OR ".join(f"UPPER(proposedworkdescription) LIKE '{w}'" for w in words) + ")")
            _, ral_meta = fetch_arcgis_extract(
                ral_layer, ral_where, ral_fields,
                ral_dir / f"raleigh_pre2021_adu_candidates_{stamp}.csv", geometry=True, page_size=1000
            )
            write_metadata(ral_dir / f"raleigh_pre2021_adu_metadata_{stamp}.json", {
                "city": "Raleigh, NC",
                "downloaded_at_utc": datetime.now(timezone.utc).isoformat(),
                "pre2021_adu_query": ral_meta,
            })
        if not sorted(ral_dir.glob("raleigh_new_sfd_permits_201901_*.csv")):
            ral_where = ("issueddate >= DATE '2019-01-01' AND "
                         "((workclass IN ('New Residential Dwelling', 'New Single Family Dwelling', 'New Building ') "
                         "AND censuslandusecode = 101) OR workclass = 'New Single Family Dwelling')")
            _, ral_meta = fetch_arcgis_extract(
                ral_layer, ral_where, ral_fields,
                ral_dir / f"raleigh_new_sfd_permits_201901_{stamp}.csv", geometry=True, page_size=1000
            )
            write_metadata(ral_dir / f"raleigh_new_sfd_metadata_{stamp}.json", {
                "city": "Raleigh, NC",
                "downloaded_at_utc": datetime.now(timezone.utc).isoformat(),
                "new_sfd_query": ral_meta,
            })
        if not sorted(ral_dir.glob("raleigh_non_sf_permits_201901_*.csv")):
            ral_nsf_where = (
                "issueddate >= DATE '2019-01-01' AND ("
                "censuslandusecode IN (103,104,105) OR UPPER(workclass) LIKE '%DUPLEX%' OR "
                "UPPER(censuslanduse) LIKE '%DUPLEX%' OR UPPER(censuslanduse) LIKE '%TOWN%' OR "
                "UPPER(censuslanduse) LIKE '%MULTI%')"
            )
            _, ral_nsf_meta = fetch_arcgis_extract(
                ral_layer, ral_nsf_where, ral_fields,
                ral_dir / f"raleigh_non_sf_permits_201901_{stamp}.csv", geometry=False, page_size=1000
            )
            write_metadata(ral_dir / f"raleigh_extended_metadata_{stamp}.json", {
                "city": "Raleigh, NC",
                "downloaded_at_utc": datetime.now(timezone.utc).isoformat(),
                "non_sf_query": ral_nsf_meta,
            })

    # Seattle, WA: new detached single-family house and demolition permits (issued+final and issued not yet complete).
    sea_dir = raw / "seattle"
    if not (sorted(sea_dir.glob("seattle_new_sfd_permits_*.csv")) and
            sorted(sea_dir.glob("seattle_sfd_demo_permits_*.csv"))):
        sea_fields = ("PRMT_NR,RECORDNUMBER,MUP_APNO,CONSTR_PRMT_PARENT,DEVSITE_ID,ADDRESS,DWELTYPE,"
                      "TYPE_UNIT,TYPE_OCC,CONSTRUCTION_ACTION_TYPE,NEW,DEMO,NET_UNITS,CONDO_Y_N,CLASS,"
                      "ZONING_PRIMARY,GEOID20,ISS_DATE,YEAR_ISSUED,FINAL_DATE,STGLSTTITL,COMMENTS,"
                      "LONGITUDE,LATITUDE")
        sea_layers = [
            ("issued_and_final", "https://services.arcgis.com/ZOyb2t4B0UYuYNYH/arcgis/rest/services/Residential_Building_Permits_Issued_and_Final/FeatureServer/0"),
            ("issued_not_yet_complete", "https://services.arcgis.com/ZOyb2t4B0UYuYNYH/arcgis/rest/services/Residential_Building_Permits_Issued_not_yet_complete/FeatureServer/0"),
        ]
        sea_meta = {"city": "Seattle, WA", "downloaded_at_utc": datetime.now(timezone.utc).isoformat()}
        for kind, action, out_name in [
            ("new_sfd", "New", f"seattle_new_sfd_permits_{stamp}.csv"),
            ("sfd_demo", "Demo", f"seattle_sfd_demo_permits_{stamp}.csv"),
        ]:
            where = f"DWELTYPE IN ('Detached Single-Family', 'Detached') AND CONSTRUCTION_ACTION_TYPE = '{action}'"
            frames, layer_metas = [], []
            for label, lyr in sea_layers:
                cnt, feats = arcgis(lyr, sea_fields, geometry=False, where=where, page_size=1000)
                df_part = features_to_df(feats, geometry=False)
                df_part["source_layer"] = label
                frames.append(df_part)
                layer_metas.append({
                    "source_layer": label,
                    "source_url": lyr + "/query",
                    "where": where,
                    "source_count": cnt,
                    "fetched_count": len(df_part),
                    "unique_objectids": int(df_part["OBJECTID"].nunique()),
                })
            out_csv = sea_dir / out_name
            combined = pd.concat(frames, ignore_index=True)
            combined.to_csv(out_csv, index=False)
            sea_meta[kind] = {
                "output_file": out_csv.name,
                "total_rows": len(combined),
                "sha256": sha256_file(out_csv),
                "layers": layer_metas,
            }
        write_metadata(sea_dir / f"seattle_new_sfd_metadata_{stamp}.json", sea_meta)

    # Minneapolis, MN: new single-family house and wrecking permits from 2015 onward
    # (1 year before 2016 ADU records in CCS_Permits).
    mpls_dir = raw / "minneapolis"
    if not (sorted(mpls_dir.glob("minneapolis_new_sfd_permits_201501_*.csv")) and
            sorted(mpls_dir.glob("minneapolis_sfd_demo_permits_201501_*.csv"))):
        mpls_layer = "https://services.arcgis.com/afSMGVsC7QlRK1kZ/arcgis/rest/services/CCS_Permits/FeatureServer/0"
        mpls_fields = ("permitNumber,APN,Display,Longitude,Latitude,dwellingUnitsNew,"
                       "dwellingUnitsEliminated,permitType,occupancyType,workType,status,"
                       "milestone,comments,issueDate,completeDate")
        mpls_sfd_where = "permitType = 'Res' AND occupancyType = 'SFD' AND workType = 'New' AND issueDate >= DATE '2015-01-01'"
        _, mpls_sfd_meta = fetch_arcgis_extract(
            mpls_layer, mpls_sfd_where, mpls_fields,
            mpls_dir / f"minneapolis_new_sfd_permits_201501_{stamp}.csv", geometry=False, page_size=1000
        )
        mpls_demo_where = "permitType = 'Wrecking' AND occupancyType = 'SFD' AND issueDate >= DATE '2015-01-01'"
        _, mpls_demo_meta = fetch_arcgis_extract(
            mpls_layer, mpls_demo_where, mpls_fields,
            mpls_dir / f"minneapolis_sfd_demo_permits_201501_{stamp}.csv", geometry=False, page_size=1000
        )
        write_metadata(mpls_dir / f"minneapolis_new_sfd_metadata_{stamp}.json", {
            "city": "Minneapolis, MN",
            "downloaded_at_utc": datetime.now(timezone.utc).isoformat(),
            "new_sfd_query": mpls_sfd_meta,
            "sfd_demo_query": mpls_demo_meta,
        })


# 3. Derive Chicago pilot counts from the shared panel; this is why panel building runs first.
def chicago_counts():
    """Use exact site IDs to count both exposures and events within split tracts."""
    _, spatial, _ = load_stock()
    sites = spatial[(spatial.stage == "Pilot") & spatial.eligible_in_principle &
                    (spatial.housing_group == "Single-family") & spatial.tract.notna()]
    projects = pd.read_csv(CHICAGO / "chicago_adu_project_audit.csv", dtype={"site_id": str, "tract": str})
    projects = projects[(projects.coverage == "In panel") & (projects.stage == "Pilot") &
                        (projects.housing_group == "Single-family") & projects.year.between(2022, 2025)]
    events = projects.merge(sites[["site_id", "area", "tract"]], how="left", on=["site_id", "tract"],
                            validate="many_to_one")
    if events.area.isna().any() or sites.site_id.duplicated().any():
        raise ValueError("Pilot sites and project audit do not reconcile")
    counts = sites.groupby(["area", "tract"]).size().rename("sites").reset_index()
    counts = counts.merge(pd.DataFrame({"year": range(2022, 2026)}), how="cross")
    keys = ["area", "tract", "year"]
    observed = events.groupby(keys).size().rename("observed").reset_index()
    counts = counts.merge(observed, on=keys, how="left", validate="one_to_one")
    counts["observed"] = counts.observed.fillna(0).astype(int)
    return counts


def extract_bps_places(out_csv):
    """Extract annual 1-unit Census BPS totals for benchmark cities from the compiled BPS archive."""
    # Census renames the file at each update (BPS_Compiled_File_YYYYMM.zip); use the newest downloaded.
    archives = sorted((ROOT / "data/raw/bps/master_data_set").glob("BPS_Compiled_File_*.zip"))
    if not archives:
        raise SystemExit("No compiled BPS archive in data/raw/bps/master_data_set; run: python scripts/download_data.py bps")
    bps_zip = archives[-1]
    print(f"Compiled BPS file: {bps_zip.name}")
    targets = {
        ("37", "55000"): "Raleigh",
        ("37", "19000"): "Durham",
        ("41", "59000"): "Portland",
        ("41", "05800"): "Bend",
        ("53", "63000"): "Seattle",
        ("27", "43000"): "Minneapolis",
    }
    rows = []
    with zipfile.ZipFile(bps_zip) as zf:
        csv_names = [n for n in zf.namelist() if n.endswith(".csv")]
        if len(csv_names) != 1:
            raise ValueError(f"Expected one CSV in {bps_zip}, found {csv_names}")
        with zf.open(csv_names[0]) as fh:
            reader = csv.DictReader(io.TextIOWrapper(fh, encoding="utf-8", errors="replace"))
            for row in reader:
                if row.get("LOCATION_TYPE") == "Place" and row.get("PERIOD") == "Annual":
                    key = (str(row.get("STATE_CODE", "")).zfill(2), str(row.get("FIPS_PLACE_CODE", "")).zfill(5))
                    yr = row.get("YEAR", "")
                    if key in targets and yr.isdigit() and 2018 <= int(yr) <= 2025:
                        rows.append({
                            "place": targets[key],
                            "state_fips": key[0],
                            "place_fips": key[1],
                            "year": int(yr),
                            "units_1_unit": int(row["UNITS_1_UNIT"]),
                            "bldgs_1_unit": int(row["BLDGS_1_UNIT"]),
                            "units_1_unit_rep": int(row["UNITS_1_UNIT_REP"]),
                        })
    pd.DataFrame(rows).sort_values(["place", "year"]).to_csv(out_csv, index=False)


# 4. Orchestrate downloads, ACS caches, city panels, and Census place counts.
def main():
    download_cities(RAW)
    if not TRACTS.exists():
        TRACTS.parent.mkdir(parents=True, exist_ok=True)
        url = "https://www2.census.gov/geo/tiger/GENZ2024/shp/" + TRACTS.name
        subprocess.run(["curl", "-fsSL", "--retry", "3", "--remove-on-error", url, "-o", str(TRACTS)], check=True)
    CACHE.mkdir(parents=True, exist_ok=True)
    bps_cache = CACHE / "bps_place_1unit_2018_2025.csv"
    if not bps_cache.exists():
        extract_bps_places(bps_cache)
        print(f"Wrote {bps_cache}", flush=True)
    for state, fips in [("nc", "37"), ("or", "41"), ("wa", "53"), ("mn", "27"), ("az", "04"), ("il", "17"), ("id", "16"), ("nm", "35")]:
        # Save raw ACS values. The Illinois scenario export already clips to California.
        path = CACHE / f"acs_{state}_tracts_2024.csv"
        covariates(fips).to_csv(path)
        print(f"Wrote {path}", flush=True)
    chicago_counts().to_csv(CACHE / "chicago_pilot_counts.csv", index=False)


if __name__ == "__main__":
    main()
