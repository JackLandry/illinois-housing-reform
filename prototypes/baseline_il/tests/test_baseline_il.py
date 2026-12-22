"""Tests for the Illinois baseline logic (synthetic files; no downloaded data needed)."""
import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import baseline_il as b  # noqa: E402


def test_acl_total_sums_state_rows_and_ignores_total_row(tmp_path):
    f = tmp_path / "acl.txt"
    f.write_text("STATE|COUNTY|TRACT|BLOCK|BLOCK_GEOID|TOTAL HOUSING UNITS|TOTAL GROUP QUARTERS\n"
                 "17|001|0001.00|1000|170010001001000|7|0\n"
                 "17|001|0001.00|1001|170010001001001|3|2\n"
                 "||||TOTAL|10|2\n")
    assert b.acl_total(f, "17") == 10


def test_annual_changes_are_consecutive_differences():
    assert b.annual_changes({"122023": 100, "122024": 130, "122025": 125}) == [
        ("122023", "122024", 30), ("122024", "122025", -5)]


def test_bps_total_units_adds_all_structure_sizes(tmp_path):
    f = tmp_path / "st.txt"
    f.write_text("hdr\n202499,17,2,3,Illinois,1,10,0,1,4,0,1,6,0,1,20,0\n")
    assert b.bps_total_units(f, "Illinois") == 40


def test_bps_total_units_missing_state_raises(tmp_path):
    f = tmp_path / "st.txt"
    f.write_text("hdr\n")
    with pytest.raises(ValueError):
        b.bps_total_units(f, "Illinois")


def test_cases_use_central_mean_and_full_range():
    central = [("a", "b", 30), ("b", "c", 50)]
    everything = central + [("x", "y", 10), ("y", "z", 70)]
    assert b.annual_cases(central, everything) == {"low": 10, "central": 40, "high": 70}


def test_project_starts_at_latest_stock_and_grows_linearly():
    assert b.project(1000, 40, 3) == [1000, 1040, 1080, 1120]


def test_acs_housing_units_reads_estimate_and_moe(tmp_path):
    f = tmp_path / "acs.dat"
    f.write_text("GEO_ID|B25001_E001|B25001_M001\n0100000US|100|5\n0400000US17|5482133|1080\n")
    assert b.acs_housing_units(f, "0400000US17") == (5482133, 1080)


def test_change_moe_is_root_sum_of_squares():
    change, moe = b.change_with_moe((1000, 30), (1100, 40))
    assert change == 100 and moe == pytest.approx(50)


def test_churn_vanishes_when_units_only_move_between_blocks():
    before = {"170010001001000": 10, "170010001001001": 5}
    after = {"170010001001000": 6, "170010001001001": 9, "170010001002000": 2}
    out = b.churn_by_level(before, after, [15, 11])
    assert out[15] == (6, -4)     # one block lost 4, another gained 4, a new block gained 2
    assert out[11] == (2, 0)      # inside one tract only the new units remain
