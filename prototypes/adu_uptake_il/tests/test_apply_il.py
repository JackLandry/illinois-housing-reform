"""Tests for the ADU uptake core logic (tract rate, covariate prep, ramp); uses the committed California model JSON only."""
import json
import sys
import tomllib
from pathlib import Path

import numpy as np
import pandas as pd
import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import apply_il  # noqa: E402

A = tomllib.loads((Path(apply_il.__file__).parent / "assumptions.toml").read_text())
M = json.loads(apply_il.MODEL.read_text())


def make_tracts(values):
    """Tracts that sit at the California mean on every feature except home value."""
    df = pd.DataFrame({f: [M["mean"][f]] * len(values) for f in M["features"]})
    df["median_value"] = values
    return df


def test_rate_rises_with_home_value_and_is_positive():
    c, _ = apply_il.prepare_covariates(make_tracts([200_000, 500_000, 1_000_000]), M)
    r = apply_il.propensity(c, M)
    assert (r > 0).all()
    assert np.all(np.diff(r) >= 0)


def test_clipping_holds_extreme_values_at_california_range():
    c, _ = apply_il.prepare_covariates(make_tracts([1_000, 1e9]), M, clip=True)
    assert c["log_value"].iloc[0] == pytest.approx(M["clip_lo"]["log_value"])
    assert c["log_value"].iloc[1] == pytest.approx(M["clip_hi"]["log_value"])


def test_missing_values_take_state_median_and_are_counted():
    df = make_tracts([300_000, 400_000, 500_000])
    df.loc[0, "owner_share"] = np.nan
    c, n_missing = apply_il.prepare_covariates(df, M)
    assert n_missing == 1
    assert not c[M["features"]].isna().any().any()


def test_flat_ramp_starts_at_flat_year1_then_is_one():
    r = apply_il.ramp(M, "flat", None, A)
    assert len(r) == A["ramp"]["horizon_years"]
    assert r[0] == A["ramp"]["flat_year1"]
    assert (r[1:] == 1).all()


@pytest.mark.parametrize("ca_year", [2021, 2025])
def test_ca_ramp_is_nondecreasing_ends_at_one_and_has_horizon_length(ca_year):
    r = apply_il.ramp(M, "ca_path", ca_year, A)
    assert len(r) == A["ramp"]["horizon_years"]
    assert r[0] == A["ramp"]["year1"]
    assert r[-1] == pytest.approx(1.0)
    assert np.all(np.diff(r[1:]) >= -1e-12)


def test_completion_weights_count_each_city_once_and_keep_unfinished_permits():
    sample = [{"city": "A", "permits": 10, "finals_by_lag": [5, 3, 0, 0, 1]},
              {"city": "B", "permits": 90, "finals_by_lag": [9, 45, 18, 0, 0]}]
    default = apply_il.completion_schedule(sample)
    np.testing.assert_allclose(default, [.30, .40, .10, 0, .05])
    np.testing.assert_allclose(apply_il.completion_schedule(sample, pooled=True), [.14, .48, .18, 0, .01])
    assert default.sum() == pytest.approx(.85)


@pytest.mark.parametrize("counts", [[1, 2], [1, -1, 0, 0, 0], [5, 6, 0, 0, 0], [np.nan, 0, 0, 0, 0]])
def test_reject_invalid_completion_cohorts(counts):
    with pytest.raises(ValueError):
        apply_il.completion_schedule([{"city": "A", "permits": 10, "finals_by_lag": counts}])


def test_cohorts_overlap_and_late_finals_stay_outside_window():
    weights = np.array([.2, .5, .1, .05, .05])
    result = apply_il.completion_path(np.array([100, 50, 0, 0, 20]), weights)
    np.testing.assert_allclose(result, [20, 60, 35, 10, 11.5])
    np.testing.assert_allclose(apply_il.completion_path(np.array([100]), weights), [20])


def test_observed_completion_schedule_matches_city_cohorts():
    rows = json.loads((Path(apply_il.__file__).parent / A["completion"]["cohorts"]).read_text())
    weights = apply_il.completion_schedule(rows)
    assert {r["city"] for r in rows} == {"Austin", "Minneapolis", "Portland", "Seattle"}
    np.testing.assert_allclose(weights.cumsum(), [.209345, .698493, .857672, .915648, .947014], atol=1e-6)
    steady = apply_il.completion_path(np.full(10, 100.), weights)
    np.testing.assert_allclose(steady[4:], 100 * weights.sum())

@pytest.mark.parametrize("clip", [True, False])
def test_allocation_conserves_target_and_uses_state_scale_for_places(clip):
    t, _ = apply_il.prepare_covariates(make_tracts([90000, 500000, 1500000]), M, clip)
    t["sf_homes"] = [10, 40, 1000]
    target = apply_il.benchmarks(A, M, "full")["pooled"]
    assert target == pytest.approx(1.848100435768 / 10000)
    rates, local = apply_il.allocate(t, t.iloc[:1], M, target)
    assert np.average(rates, weights=t.sf_homes) == pytest.approx(target)
    assert local[0] == pytest.approx(rates[0])
    assert rates[0] < rates[-1]


def test_market_calibration_is_independent_of_tract_slopes():
    full = apply_il.benchmarks(A, M, "full")
    assert full["chicago"] == pytest.approx(28 / 60436)
    assert full["chicago"] < full["median"] < full["california"]
    assert set(apply_il.benchmarks(A, M, "restrictive").values()) == {0.0002}
    changed = {**M, "coef": {**M["coef"], "log_value": 2.0}}
    assert apply_il.benchmarks(A, changed, "full") == full

def test_new_market_rates_and_chicago_calibration():
    rates = apply_il.benchmarks(A, M, "full")
    assert rates["lower"] * 1.920128 == pytest.approx(rates["pooled"])
    assert rates["mixed"] * (28 / 60436) / (3.651449 / 10000) == pytest.approx(rates["local"])
    assert rates["median"] == pytest.approx(5.985 / 10000)
    mid = apply_il.benchmarks(A, M, "mid")
    for key in rates:
        assert mid[key] / rates[key] == pytest.approx(np.exp(M["coef"]["year_2021"]-M["coef"]["year_2025"]))


def test_legal_place_adjustment_splits_chicago_tiers_and_suburb_rules():
    b = A["baseline"]
    pl = pd.DataFrame({
        "sf_homes": [100_000.0, 10_000.0, 10_000.0, 10_000.0],
        "rate": [0.0002, 0.0002, 0.0002, 0.0002],  # 2 per 10,000 everywhere
    }, index=["Chicago", "Evanston", "Oak Park", "Antioch"])
    adj = apply_il.legal_place_adjustment(pl, b)
    # Chicago: 18.93% unrestricted (baseline 0.0444% > 0.02% -> 0 net), 21.52% restricted (0.02% - 0.0021%), 59.55% ineligible (full 0.02%)
    expected_chi_net = (
        b["chicago_restricted_share"] * (0.0002 - b["chicago_restricted_pct"] / 100)
        + (1 - b["chicago_unrestricted_share"] - b["chicago_restricted_share"]) * 0.0002
    ) * 100_000.0
    assert adj.loc["Chicago", "net"] == pytest.approx(expected_chi_net)
    assert adj.loc["Evanston", "net"] == pytest.approx(0.0)  # baseline 0.0439% > 0.02%
    assert adj.loc["Oak Park", "net"] == pytest.approx((0.0002 - 0.00018) * 10_000.0)
    assert adj.loc["Antioch", "net"] == pytest.approx((0.0002 - b["others_pct"] / 100) * 10_000.0)
    # Deduction never exceeds gross permits in any place
    assert (adj["net"] >= 0).all()
    assert (adj["net"] <= adj["gross"]).all()


def test_legal_place_adjustment_allows_high_rate_increment_on_unrestricted_chicago():
    b = A["baseline"]
    pl = pd.DataFrame({"sf_homes": [100_000.0], "rate": [0.001]}, index=["Chicago"])
    adj = apply_il.legal_place_adjustment(pl, b)
    assert adj.loc["Chicago", "gross"] - adj.loc["Chicago", "net"] == pytest.approx(
        adj.loc["Chicago", "baseline_observed"]
    )
