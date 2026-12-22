import importlib.util
import sys
from pathlib import Path

import geopandas as gpd
import pandas as pd
import pytest
from shapely.geometry import box


path = Path(__file__).resolve().parents[1] / "lot_features.py"
spec = importlib.util.spec_from_file_location("lot_features", path)
lot_features = importlib.util.module_from_spec(spec)
spec.loader.exec_module(lot_features)


def test_missing_manifest_tile_is_not_silently_skipped(tmp_path, monkeypatch):
    foot = tmp_path / "UnitedStates"
    foot.mkdir()
    bounds = (-87.7, 41.8, -87.69, 41.81)
    key = lot_features.tiles_for_bounds(*bounds)[0]
    pd.DataFrame({"Location": ["UnitedStates"], "QuadKey": [key]}).to_csv(
        tmp_path / "dataset-links.csv", index=False
    )
    monkeypatch.setattr(lot_features, "FOOT", foot)
    tracts = gpd.GeoDataFrame(geometry=[box(*bounds)], crs=4326)
    with pytest.raises(FileNotFoundError, match=key):
        lot_features.load_buildings(tracts, 26916)


def test_partial_counties_cannot_overwrite_full_county_cache(monkeypatch):
    monkeypatch.setattr(sys, "argv", ["lot_features.py", "--state", "17", "--counties", "031",
                                     "--tracts-file", "selected.txt"])
    with pytest.raises(SystemExit) as exc:
        lot_features.main()
    assert exc.value.code == 2
