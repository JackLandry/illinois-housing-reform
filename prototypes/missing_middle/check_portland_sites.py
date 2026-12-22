# ARCHIVED / ILLUSTRATIVE — not called by scripts/rebuild.sh; not a canonical model stage.
# Purpose: Check the Portland zoning/site layers used in local response analyses.
# Inputs (observed/estimated/assumed): Downloaded Portland zoning and tax-lot layers; spatial inclusion rules are assumptions.
# Outputs: Local site-screen diagnostics and/or cached screen outputs; see README map.
# Pipeline position: none; retained as exploratory research/reproduction code.
# Documentation: threshold_results.md; see also prototypes/missing_middle/README.md for the script map.
# Run from repository root: python3 prototypes/missing_middle/check_portland_sites.py (check the map for required prior downloads).

"""Provisional spatial coverage and threshold checks. Tax lots are not legal lots."""
import geopandas as gp
import pandas as pd
from portland_zoning import DATES, ROOT

lots = gp.read_file(ROOT / "taxlots_wfg.gpkg")
print("Records", len(lots), "unique TLID", lots.TLID.nunique())
print("Sales through", lots.SALEDATE.max(), "built years", lots.YEARBUILT.value_counts().sort_index().tail(7))
print(lots.COUNTY.value_counts(), lots.LANDUSE.value_counts())
print("Median difference in area, sq ft", (lots.area - lots.Shape__Area).abs().median())
sites = lots[lots.LANDUSE.isin(["SFR", "VAC"]) & lots.is_valid & ~lots.is_empty].copy()
sites["sqft"] = sites.Shape__Area
points = gp.GeoDataFrame(geometry=sites.representative_point())
for date in DATES.values():
    z = gp.read_file(ROOT / f"zoning_{date}.gpkg", columns=["ZONE", "OVRLY"])
    assert z.crs == points.crs
    z.geometry = z.make_valid()
    hits = points.sjoin(z, how="inner", predicate="within")
    one = hits[~hits.index.duplicated(keep=False)]
    print(date, "unique zone matches", len(one), "of", len(sites))
    sites[date] = one.ZONE
    sites["z" + date] = one.OVRLY.fillna("").str.contains("z").astype("boolean")
sites.to_file(ROOT / "site_screen.gpkg", layer="sites", driver="GPKG")
for zone, cutoff in [("R5",4500), ("R7",5000), ("R2.5",3200)]:
    mask = (sites[list(DATES.values())] == zone).all(axis=1)
    for date in ["2021_08", "2022_07"]:
        mask &= sites["z" + date].eq(False)
    x = sites.loc[mask & sites.LANDUSE.eq("SFR"), "sqft"]
    delta = x - cutoff
    print("Outside 10 sqft buffer", ((delta >= -250) & (delta < -10)).sum(), ((delta > 10) & (delta < 250)).sum())
    print(zone, len(x), "within 250 below / above", delta.between(-250,0,inclusive="left").sum(),
          delta.between(0,250,inclusive="left").sum(), "within 10 either side", (delta.abs() <= 10).sum())
    print(pd.cut(delta, range(-300,301,50), right=False).value_counts(sort=False).tolist())
