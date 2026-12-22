# Illinois cost-gap prototype

A cross-cutting tract feasibility screen supporting the [Participant Handbook](../../project%20rules/Participant%20Handbook.md) benchmark scenarios: a first test of whether a simple price-to-cost ratio can tell us, using only national data, **where in Illinois the market can build new homes, and which constraint binds**: market demand, construction cost, or regulation.

For every 2020 census tract:

```
R = price of a new single-family home / minimum profitable production cost (MPPC)

MPPC = (hard construction cost + basic land allowance) / (1 − soft-cost share − normal profit share)
```

| Regime | R | Reading | Reforms that can bite |
|---|---|---|---|
| below cost | < 0.90 | New homes sell for less than they cost to build | Little; regulation isn't what's stopping construction |
| near cost | 0.90–1.25 | Cost decides whether projects pencil out | Fee and parking cuts |
| constrained | > 1.25 | Price far above cost; regulation or scarcity binds | Zoning reforms: ADUs, middle housing |

## Run

```bash
python scripts/download_data.py acs bps fhfa bls addcount fhfa_land tiger
Rscript prototypes/cost_gap_il/cost_gap.R                                    # writes output/ (a few minutes)
Rscript -e 'testthat::test_dir("prototypes/cost_gap_il/tests")'              # core-logic tests (or scripts/test-r.R)
```

R packages: tidyverse, readxl, sf, yaml, patchwork, testthat (all already pinned in [`docs/R_DEPENDENCIES.md`](../../docs/R_DEPENDENCIES.md)). The ACS archive is read with the command-line `unzip` tool. It runs in `scripts/rebuild.sh`, stage `shared`.

**Files.** [`assumptions.yml`](assumptions.yml) holds every number the model assumes, with its source and a label (observed, estimated or assumed). [`cost_gap_lib.R`](cost_gap_lib.R) holds the pure logic (cost formula, regime cut points, 2010-to-2020 tract crosswalk) that the tests exercise. [`cost_gap.R`](cost_gap.R) loads the data and runs the pipeline in numbered steps. The model was ported from Python to R with identical results: the tract CSV agrees column by column (to its 4-significant-digit rounding) and `summary.md` is byte-identical.

Outputs: `output/summary.md`, `output/il_tract_cost_gap.csv` (one row per tract), `output/il_cost_gap_map.png`, `output/il_cost_gap_validation.png`.

## Data

| Input | Source | Role |
|---|---|---|
| New-home price, tier 1 | FHFA land-price dataset (Davis, Larson, Oliner & Shui), standardized value of a 2,000 sq ft, 15-year-old house on a quarter-acre lot, 2015$ | Size-standardized price; 2,170 IL tracts |
| Inflation 2015→2024 | FHFA annual HPI, by tract (falls back to county, then state median) | |
| 2010→2020 tracts | Census tract relationship file, land-area weights | |
| New-home price, tiers 2–3 | ACS 2020–24: B25107 (median value, built 2010+) and B25077 (median value, scaled by 1.62) | Fallback; tier 3 exists for nearly every tract in every state |
| Cost | Census CNH Midwest price per sq ft × NAHB 2024 cost shares; QCEW county construction wages | MPPC |
| Validation | ACS B25127 (single-family by year built), Census Address Counts 2020→2026, BPS county permits 2020–24 | |

All assumptions are in [`assumptions.yml`](assumptions.yml), separate from the mechanics in [`cost_gap.R`](cost_gap.R).

## First results (default assumptions)

- **Regimes, share of detached single-family homes:** below cost 35%, near cost 25%, constrained 40%.
  Downstate is mostly below cost. The collar counties are near cost or constrained. Chicago's North Side, the North Shore, and parts of DuPage are highly constrained.
- **Validation:** the share of single-family homes built 2000–19 rises from 6% (R < 0.6) to a peak of 22–24% near cost (R 0.9–1.25), then falls to 9% (R 1.6–2.0). The share built 2020+ shows the same hump. Theory predicts exactly this: little building below cost, the most near cost, and less again where regulation binds.
  At the county level, R correlates with BPS permits per unit (Spearman 0.63).
- **Fallback tier:** where both exist, the ACS-only tier agrees with FHFA at r = 0.83 (log R) and assigns the same regime 70% of the time. That's usable for a data-poor state, but with visibly wider uncertainty.
- **Illustrative $25k fee cut:** tracts holding about 258k single-family homes move from below cost to near cost, and tracts holding 268k move from near cost to constrained. Constrained tracts are unaffected, by construction.

## Sensitivity and known problems

- **Construction cost level matters a lot.** At $85/sq ft, 21% of homes are below cost and 54% constrained. At $135/sq ft, those shares are 54% and 19%. The near-cost share stays at about 25% either way; only *which* tracts are near cost changes.
  The validation can serve as calibration: at the default $104, construction peaks right in the near-cost band, which supports the default.
- **The R > 2.0 bin builds more than expected.** That reflects (a) Chicago infill such as Lincoln Park and the South Loop, where townhouse redevelopment happens on expensive land, and (b) new Will County subdivisions, where new homes push up the median value (reverse causality, mostly in the ACS tiers).
- **Address Count growth is noisy.** It includes address-list maintenance, not just new construction, so the validation leans on ACS year-built instead.
- **No price data** for 59 tracts (0.4% of single-family homes).
- **Single-family only.** R prices a detached house, so it says little about multifamily feasibility in dense tracts.
- **Uncertainty not yet propagated.** ACS margins of error and FHFA's interpolation error aren't carried through.
