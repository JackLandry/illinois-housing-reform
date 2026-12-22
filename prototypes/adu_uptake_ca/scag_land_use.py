# ARCHIVED / EXPLORATORY: California prototype or optional feature analysis; not a current Illinois estimator and not called as a production stage by scripts/rebuild.sh.
"""Look up SCAG 2024 existing land use for the parcels (APNs) that have ADU permits in HCD APR Table A2.

SCAG publishes parcel-level land use for six Southern California counties (public ArcGIS services). We query by APN
and send only parcel numbers (public property identifiers). Output: data/cache/scag_adu_parcel_land_use.csv with one
row per (county, normalized APN) found, keeping LU24 and LU24_2ND codes.

Run: .venv/bin/python -I prototypes/adu_uptake_ca/scag_land_use.py
"""
import json
import time
import urllib.parse
import urllib.request
from pathlib import Path

import pandas as pd

ROOT = Path(__file__).resolve().parents[2]
ROWS = ROOT / "data/cache/hcd_adu_rows_geo.csv"
OUT = ROOT / "data/cache/scag_adu_parcel_land_use.csv"
BASE = "https://maps.scag.ca.gov/scaggis/rest/services/LDX/Existinglanduse_poly_{svc}/MapServer/0/query"
SERVICES = {"Los Angeles": "LA", "Orange": "OR", "Riverside": "RV", "San Bernardino": "SB", "Ventura": "VN", "Imperial": "IM"}
FIELDS = "APN24,APN19,CITY,COUNTY,LU24,LU24_2ND,LU19"
CHUNK = 400
TARGET_LEN = {"Los Angeles": 10, "Orange": 8, "Riverside": 9, "San Bernardino": 9, "Ventura": 10, "Imperial": 9}


def candidates(apn: str, target: int) -> list[str]:
    """Plausible SCAG-format forms of an APN reported with lost leading zeros or an extra trailing segment."""
    out = [apn]
    if len(apn) < target:
        out.append(apn.zfill(target))                      # leading zeros dropped (reported as a number)
    if len(apn) > target:
        out += [apn[:target], apn.zfill(target + 4)[:target]]  # trailing "-0000" segment, with or without a lost zero
    if len(apn) == target + 3:
        out.append(apn.zfill(target + 4)[:target])
    return list(dict.fromkeys(out))


def query(svc: str, field: str, apns: list[str]) -> list[dict]:
    where = f"{field} IN (" + ",".join(f"'{a}'" for a in apns) + ")"
    body = urllib.parse.urlencode({"where": where, "outFields": FIELDS, "returnGeometry": "false", "f": "json"}).encode()
    for attempt in range(5):
        try:
            with urllib.request.urlopen(urllib.request.Request(BASE.format(svc=svc), data=body), timeout=120) as r:
                j = json.load(r)
            if "error" in j:
                raise RuntimeError(j["error"])
            return [f["attributes"] for f in j.get("features", [])]
        except Exception:
            time.sleep(3 * (attempt + 1))
    raise RuntimeError(f"failed: {svc} {field} {apns[:2]}")


def main():
    d = pd.read_csv(ROWS, usecols=["CNTY_NAME", "APN"], dtype=str)
    d["apn"] = d.APN.fillna("").str.replace(r"\D", "", regex=True)
    d = d[d.apn.str.len() >= 6].drop_duplicates(["CNTY_NAME", "apn"])
    prior = pd.read_csv(OUT, dtype=str) if OUT.exists() else pd.DataFrame()
    done = set(zip(prior.county, prior.apn)) if len(prior) else set()
    found = prior.to_dict("records") if len(prior) else []
    for county, svc in SERVICES.items():
        apns = [a for a in d[d.CNTY_NAME == county].apn if (county, a) not in done]
        cand = {a: candidates(a, TARGET_LEN[county]) for a in apns}
        by_key = {}
        for a, cs in cand.items():
            for c in cs:
                by_key.setdefault(c, []).append(a)
        got = set()
        for field in ("APN24", "APN19"):  # second pass catches parcels renumbered since 2019
            todo = [k for k, owners in by_key.items() if not all(o in got for o in owners)]
            for i in range(0, len(todo), CHUNK):
                for rec in query(svc, field, todo[i:i + CHUNK]):
                    for orig in by_key.get(rec[field], []):
                        if orig not in got or True:
                            got.add(orig)
                            found.append({"county": county, "apn": orig, "matched_on": field, **rec})
            print(f"{county}: {len(got):,}/{len(apns):,} previously unmatched now matched after {field}", flush=True)
    out = pd.DataFrame(found).drop_duplicates(["county", "apn", "LU24", "matched_on"])
    OUT.parent.mkdir(parents=True, exist_ok=True)
    out.to_csv(OUT, index=False)
    print(f"wrote {OUT} ({len(out):,} rows)")


if __name__ == "__main__":
    main()
