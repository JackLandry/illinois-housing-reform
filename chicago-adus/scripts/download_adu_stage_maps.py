#!/usr/bin/env python3
"""Download Chicago ADU area boundaries and the current zoning context."""

from __future__ import annotations

import json
import time
from datetime import datetime, timezone
from pathlib import Path
from urllib.parse import urlencode
from urllib.request import Request, urlopen


ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "maps_20261016"
OUT.mkdir(parents=True, exist_ok=True)

PILOT_URL = "https://data.cityofchicago.org/resource/ttjb-ayff.geojson?$limit=100"
COMMUNITY_URL = "https://data.cityofchicago.org/resource/igwz-8jzy.geojson?$limit=1000"
RS_LAYER = "https://gisapps.chicago.gov/arcgis/rest/services/ExternalApps/Zoning/MapServer/17"
ZONING_LAYER = "https://gisapps.chicago.gov/arcgis/rest/services/ExternalApps/Zoning/MapServer/15"

# These are the RT/RM and B/C districts where the expanded zoning ordinance
# permits an ADU use. RS-zoned lots are represented by the separate final RS
# area layer, because RS zoning is eligible only inside the areas listed in
# Municipal Code 17-7-0574.
ELIGIBLE_ZONING_WHERE = (
    "ZONE_CLASS LIKE 'RT%' OR ZONE_CLASS LIKE 'RM%' OR "
    "ZONE_CLASS LIKE 'B1%' OR ZONE_CLASS LIKE 'B2%' OR "
    "ZONE_CLASS LIKE 'B3%' OR ZONE_CLASS LIKE 'C1%' OR "
    "ZONE_CLASS LIKE 'C2%'"
)


def get_json(url: str, timeout: int = 120) -> dict:
    request = Request(url, headers={"User-Agent": "Chicago-ADU-analysis/1.0"})
    with urlopen(request, timeout=timeout) as response:
        return json.loads(response.read())


def save_json(filename: str, payload: dict) -> None:
    path = OUT / filename
    path.write_text(json.dumps(payload, ensure_ascii=False, separators=(",", ":")) + "\n")
    print(f"Saved {path.name}: {len(payload.get('features', [])):,} features, {path.stat().st_size:,} bytes")


def arcgis_geojson(layer_url: str, where: str, out_fields: str) -> dict:
    ids_query = urlencode({"where": where, "returnIdsOnly": "true", "f": "json"})
    ids_payload = get_json(f"{layer_url}/query?{ids_query}")
    object_ids = ids_payload.get("objectIds") or []
    object_ids.sort()
    if not object_ids:
        raise RuntimeError(f"No ArcGIS object IDs returned for {where!r}")

    features = []
    for start in range(0, len(object_ids), 700):
        batch = object_ids[start : start + 700]
        query = urlencode(
            {
                "objectIds": ",".join(map(str, batch)),
                "outFields": out_fields,
                "returnGeometry": "true",
                "outSR": "4326",
                "f": "geojson",
            }
        )
        payload = get_json(f"{layer_url}/query?{query}")
        if payload.get("error"):
            raise RuntimeError(f"ArcGIS query failed: {payload['error']}")
        features.extend(payload.get("features", []))
        print(f"Fetched {len(features):,}/{len(object_ids):,} features from {layer_url}")
        time.sleep(0.1)

    if len(features) != len(object_ids):
        raise RuntimeError(f"Expected {len(object_ids)} features; got {len(features)}")
    return {"type": "FeatureCollection", "features": features}


def main() -> None:
    sources = {
        "pilot_areas": {
            "url": "https://data.cityofchicago.org/d/ttjb-ayff",
            "dataset_id": "ttjb-ayff",
            "description": "Original five ADU pilot area polygons (2020 ordinance; effective May 1, 2021).",
        },
        "current_rs_areas": {
            "url": "https://gisapps.chicago.gov/arcgis/rest/services/ExternalApps/Zoning/MapServer/17",
            "description": "Final current Additional Dwelling Unit-Allowed RS Area polygons, Zones 1-10.",
        },
        "expanded_zoning": {
            "url": "https://data.cityofchicago.org/d/7cve-jgbp",
            "arcgis_layer": "https://gisapps.chicago.gov/arcgis/rest/services/ExternalApps/Zoning/MapServer/15",
            "description": "Current RT/RM and B1/B2/B3/C1/C2 zoning polygons used for the expanded 2026 map context. This is a zoning-level visualization, not parcel-level eligibility advice.",
        },
        "community_areas": {
            "url": "https://data.cityofchicago.org/d/igwz-8jzy",
            "dataset_id": "igwz-8jzy",
            "description": "Current City community area boundaries for map context.",
        },
    }

    save_json("adu_pilot_areas_20261016.geojson", get_json(PILOT_URL))
    save_json(
        "adu_allowed_rs_areas_20261016.geojson",
        arcgis_geojson(RS_LAYER, "1=1", "OBJECTID,ADU_AREA,ZONE,TEXT"),
    )
    save_json(
        "adu_expanded_zoning_districts_20261016.geojson",
        arcgis_geojson(ZONING_LAYER, ELIGIBLE_ZONING_WHERE, "OBJECTID,ZONE_CLASS"),
    )
    save_json("community_areas_20261016.geojson", get_json(COMMUNITY_URL))

    metadata = {
        "downloaded_at_utc": datetime.now(timezone.utc).isoformat(),
        "snapshot_date": "2026-10-16",
        "sources": sources,
        "expanded_zoning_filter": ELIGIBLE_ZONING_WHERE,
        "notes": [
            "The original pilot polygon source is the City of Chicago Socrata dataset ttjb-ayff.",
            "The current RS area layer is the City of Chicago ExternalApps/Zoning ArcGIS MapServer layer 17.",
            "The zoning district context is City of Chicago ExternalApps/Zoning ArcGIS MapServer layer 15.",
            "The 2025 ordinance took effect April 1, 2026. December 2025 and February 2026 amendments share that effective date; the current layer reflects the final codified RS-area boundaries, not the superseded intermediate proposal.",
            "The zoning-level map does not account for parcel-level, building, permit, administrative-adjustment, or other code-specific constraints.",
        ],
    }
    (OUT / "source_metadata_20261016.json").write_text(json.dumps(metadata, indent=2) + "\n")
    print(f"Saved {OUT / 'source_metadata_20261016.json'}")


if __name__ == "__main__":
    main()
