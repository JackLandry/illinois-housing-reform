"""ARCHIVED (not part of scripts/rebuild.sh; nothing live reads its outputs). First-pass status-quo
baseline kept as a record of the Address Count trend analysis in docs/BASELINE_TREND_METHODS.md. The
baseline the model now uses is built in prototypes/outcomes_il/ (see README.md in this folder).
It still runs and its pytest suite still passes, but it is not maintained and its outputs/ folder is not committed.

Illinois status-quo baseline: net change in housing units, from Census Address Count Listing (ACL) files.

Net change comes from differencing statewide ACL totals (it nets out conversions, demolitions and
replacements). Building Permits Survey (BPS) gross units are shown beside it as a diagnostic: the
gap is conversions, ADUs, BPS non-response, permit-to-address lag, and MAF catch-up, minus removals.

Run:  python prototypes/baseline_il/baseline_il.py
Data: python scripts/download_data.py addcount bps   (or the Illinois files only; see data/README.md).
"""
import csv
import tomllib
from pathlib import Path

HERE = Path(__file__).resolve().parent
RAW = HERE.parents[1] / "data" / "raw"
OUT = HERE / "output"


CHURN_LEVELS = {15: "block", 12: "block group", 11: "tract", 5: "county"}


def load_assumptions(path=HERE / "assumptions.toml"):
    with open(path, "rb") as f:
        return tomllib.load(f)


def acl_total(path, state_fips):
    """Sum housing units over block rows of one state; ignores the file's trailing TOTAL row."""
    total = 0
    with open(path, encoding="utf-8") as f:
        next(f)
        for line in f:
            parts = line.rstrip("\n").split("|")
            if parts[0] == state_fips:
                total += int(parts[5])
    return total


def acl_blocks(path, state_fips):
    """{block GEOID: housing units} for one state; skips the trailing TOTAL row."""
    blocks = {}
    with open(path, encoding="utf-8") as f:
        next(f)
        for line in f:
            parts = line.rstrip("\n").split("|")
            if parts[0] == state_fips:
                blocks[parts[4]] = int(parts[5])
    return blocks


def churn_by_level(before, after, prefix_lengths):
    """Gross positive and negative change after summing block changes to GEOID prefixes.

    Blocks missing from one file count as zero. A shrinking gross-negative figure at coarser levels
    means units moved between neighboring areas rather than being removed.
    """
    delta = {g: after.get(g, 0) - before.get(g, 0) for g in before.keys() | after.keys()}
    out = {}
    for n in prefix_lengths:
        agg = {}
        for g, d in delta.items():
            agg[g[:n]] = agg.get(g[:n], 0) + d
        out[n] = (sum(v for v in agg.values() if v > 0), sum(v for v in agg.values() if v < 0))
    return out


def acs_housing_units(path, geo_id):
    """(estimate, margin of error) of B25001 total housing units for one geography in a table-based file."""
    with open(path, encoding="utf-8") as f:
        next(f)
        for line in f:
            parts = line.rstrip("\n").split("|")
            if parts[0] == geo_id:
                return int(parts[1]), int(parts[2])
    raise ValueError(f"{geo_id} not found in {path}")


def change_with_moe(prev, curr):
    """Change between two (estimate, moe) pairs; MOE of a difference is the root sum of squares."""
    return curr[0] - prev[0], (prev[1] ** 2 + curr[1] ** 2) ** 0.5


def annual_changes(totals):
    """totals: ordered {MMYYYY label: units}. Returns [(from_label, to_label, change)]."""
    labels = list(totals)
    return [(a, b, totals[b] - totals[a]) for a, b in zip(labels, labels[1:])]


def bps_total_units(path, state_name):
    """Permitted units (1, 2, 3-4 and 5+ unit structures) for a state in a BPS annual state file."""
    with open(path, newline="", encoding="utf-8") as f:
        for row in csv.reader(f):
            if len(row) > 15 and row[4].strip().lower() == state_name.lower():
                return sum(int(row[i]) for i in (6, 9, 12, 15))
    raise ValueError(f"{state_name} not found in {path}")


def annual_cases(central_changes, all_changes):
    """Central = mean of the central series; low/high = smallest/largest change in the full set."""
    central = [c for _, _, c in central_changes]
    everything = [c for _, _, c in all_changes]
    return {"low": min(everything), "central": sum(central) / len(central), "high": max(everything)}


def project(start_units, per_year, years):
    return [round(start_units + per_year * y) for y in range(years + 1)]


def year_of(label):
    return int(label[2:])


def main():
    A = load_assumptions()
    fips = A["state_fips"]

    def total(label):
        return acl_total(RAW / "addcount" / f"{fips}_Illinois_AddressBlockCountList_{label}.txt", fips)

    dec = {l: total(l) for l in A["acl"]["snapshots"]}
    jul = {l: total(l) for l in A["acl"]["july_snapshots"]}
    dec_changes, jul_changes = annual_changes(dec), annual_changes(jul)
    OUT.mkdir(exist_ok=True)

    rows = []
    for a, b, c in dec_changes:
        bps = bps_total_units(RAW / "bps" / "state" / f"st{year_of(b)}a.txt", "Illinois")
        rows.append({"period": f"Dec {year_of(a)} to Dec {year_of(b)}", "acl_net_change": c,
                     "bps_gross_units_in_year": bps, "acl_minus_bps": c - bps})
    for a, b, c in jul_changes:
        rows.append({"period": f"Jul {year_of(a)} to Jul {year_of(b)}", "acl_net_change": c,
                     "bps_gross_units_in_year": "", "acl_minus_bps": ""})

    acs = {y: acs_housing_units(RAW / "acs1_b25001" / f"acsdt1y{y}-b25001.dat", f"0400000US{fips}")
           for y in A["acs"]["years"]}
    validation = []
    for y in A["acs"]["years"]:
        july = jul.get(f"07{y}")
        validation.append({"year": y, "acl_july_units": july if july else "", "acs1_units": acs[y][0],
                           "acs1_moe": acs[y][1], "acl_minus_acs": (july - acs[y][0]) if july else ""})
    acs_changes = []
    for p, c in zip(A["acs"]["years"], A["acs"]["years"][1:]):
        d, moe = change_with_moe(acs[p], acs[c])
        acs_changes.append({"period": f"ACS {p} to {c}", "acs_change": d, "acs_change_moe": round(moe),
                            "acl_july_change": jul.get(f"07{c}", 0) - jul.get(f"07{p}", 0) if f"07{p}" in jul and f"07{c}" in jul else ""})
    with open(OUT / "acs_validation.csv", "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(validation[0]))
        w.writeheader()
        w.writerows(validation)
    with open(OUT / "acs_change_validation.csv", "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(acs_changes[0]))
        w.writeheader()
        w.writerows(acs_changes)

    churn_rows = []
    labels = list(dec)
    blocks = {l: acl_blocks(RAW / "addcount" / f"{fips}_Illinois_AddressBlockCountList_{l}.txt", fips) for l in labels}
    for a, bb in zip(labels, labels[1:]):
        for n, (up, down) in churn_by_level(blocks[a], blocks[bb], A["acl"]["churn_prefix_lengths"]).items():
            churn_rows.append({"period": f"Dec {year_of(a)} to Dec {year_of(bb)}", "geoid_digits": n,
                               "level": CHURN_LEVELS.get(n, ""), "gross_gain": up, "gross_loss": down, "net": up + down})
    with open(OUT / "acl_churn_by_level.csv", "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(churn_rows[0]))
        w.writeheader()
        w.writerows(churn_rows)
    for r in churn_rows:
        print(r)

    cases = annual_cases(dec_changes, dec_changes + jul_changes)
    start = dec[list(dec)[-1]]
    with open(OUT / "baseline_net_change.csv", "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0]))
        w.writeheader()
        w.writerows(rows)
    paths = {k: project(start, v, A["horizon_years"]) for k, v in cases.items()}
    with open(OUT / "baseline_projection.csv", "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["years_after_latest_dec_snapshot", "low", "central", "high"])
        for y in range(A["horizon_years"] + 1):
            w.writerow([y, paths["low"][y], paths["central"][y], paths["high"][y]])

    print("Illinois housing units (ACL): " + ", ".join(f"{l}={v:,}" for l, v in dec.items()))
    for r in rows:
        print(r)
    for r in validation + acs_changes:
        print(r)
    print("Annual net change: " + ", ".join(f"{k} {v:,.0f}" for k, v in cases.items()))


if __name__ == "__main__":
    main()
