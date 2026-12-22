# States: the Illinois method, made portable

`states/` holds a state-agnostic version of the Illinois Housing Challenge method, plus one folder per state.
Nothing here modifies the Illinois code in `prototypes/`; the shared functions are *copies* with a note saying where
each came from. Everything is R with the tidyverse.

```
states/
  run_state.R               Rscript states/run_state.R <abbr>   runs baseline, ADUs, fees, TOD, parking, Missing Middle and writes summaries
  _template/
    R/                      shared code (Census readers, cohorts, timing, baseline, ADUs, fees, TOD, parking, reports)
    borrowed/               borrowed parameters (illinois_parameters.yml) and six of the ADU donor markets
    state.template.yml      copy this to start a new state
    tests/test_core.R       Rscript -e 'testthat::test_dir("states/_template/tests")'
  in/                       Indiana example: configuration, local inputs, source inventory and outputs
```

The Indiana example estimates a baseline and all five benchmark scenarios. TOD, parking and Missing Middle are first-pass
estimates with unresolved local inputs. See [the state requirements guide](REQUIREMENTS.md) for
what is demonstrated, what remains uncertain and what is needed to add a state.

## Labels to search for
| Label | Meaning |
|---|---|
| `STATE-INPUT` | A value or file you must supply for each state (`state.yml`, local data). |
| `STATE-ASSUMPTION` | A modeling choice that may need a local judgment. |
| `CHECK-LOCAL` | Local law or market facts that could move the result materially. |
| `BORROWED-FROM-ILLINOIS` | An Illinois-measured parameter reused until a local value exists. Listed with origin in `_template/borrowed/illinois_parameters.yml`. |

## How the pieces are known
- **Observed national data, any state:** Census Building Permits Survey (BPS), ACS 5-year tract and county tables, ACS 1-year housing units, Baum-Snow and Han tract coefficients. Downloaded by `scripts/download_data.py` into `data/raw` (not committed).
- **Development fees:** Indiana opts into county ACS values for homes and rents in newer buildings where available; statewide ACS premiums fill suppressed estimates. A new state should enable this input only after reviewing local coverage and evidence. The $50,000 starting fee, 50% cut, full pass-through, timing and demolition assumptions remain separately identified in the state report.
- **Estimated:** the ADU model (the current Illinois negative binomial model, fitted on 305 markets in seven states), building-response elasticities, cohort completions.
- **Borrowed from Illinois (needs local replacement for a rigorous result):** demolition rates, share ever built, ADU closeout lags, price-feedback elasticity, and several parking/TOD behavioral and cost inputs. A state's optional `local_parameters.yml` overrides selected nested values from `illinois_parameters.yml`; unlisted values remain shared defaults.
- **TOD (first pass, national data):** `Rscript states/run_state.R <abbr> tod` (after `baseline`). Uses the EPA Smart Location Database, 2020 Census blocks and 2010 block groups (TIGER), ACS values, plus Chicago behavior borrowed from Illinois. Validation: `states/_template/validation/tod_illinois_check.R`. Needs `python scripts/download_data.py sld` and the TIGER files `tl_2020_<fips>_tabblock20.zip` and `gz_2010_<fips>_150_00_500k.zip` in `data/raw/tiger/`.
- **Parking (first pass):** `Rscript states/run_state.R in parking` -> `output/parking_summary.md`. Place-level, borrowed Illinois economics; validated on Illinois (49 vs 49 permits). Baseline spaces per apartment equal 1.25 times ACS renter vehicles per household (B25046 / B25003, county fallback). A zero local rule excludes a place and `outside_share` limits exposure. Ordinance re-read for the top places in Indiana and Illinois: [PARKING_ORDINANCE_REREAD.md](PARKING_ORDINANCE_REREAD.md). Optional inputs: `local_data/parking_minimums.csv`, `local_data/place_crosswalk.csv`.
- **Missing Middle (first pass):** `Rscript states/run_state.R <abbr> middle` -> `output/middle_summary.md`. County single-family permits and FHFA land shares; sale-price ratios, costs, lot fit and building activity borrowed from Illinois. The result is very sensitive to the borrowed price ratios.

### Household vehicles and larger parking cuts (exploratory)

After the national downloads above and `Rscript states/run_state.R in baseline`,
run `Rscript states/explore_parking_vehicles.R in`. It writes separate
`parking_vehicle_*` tables and `states/in/output/parking_vehicle_summary.md`;
the central parking results and app are unchanged. ACS B25046 aggregate vehicles
divided by B25003 occupied households gives all-household and renter means
without the B25044 5+ category truncation. Place and county fallback sources are
explicit in the output. Neither mean measures demand in new apartments.

Only buildings with 5+ homes in places with non-driver commute share <=10%
receive a possible extra cut. Buildings with 2-4 homes retain the existing
commute curve, and single-family homes remain excluded. Shared statewide price
feedback can still affect the smaller multi-unit buildings indirectly.
The grid varies a 0/10/25/50% cushion over vehicles and a 34/77% share of builders
constrained by minimums; these are assumptions, not measured suburban behavior.
For constrained builders, take the larger of the existing cut and the vehicle
gap, never their sum. Other builders keep the existing curve. Separate cohorts
go through the existing nonlinear economics and shared statewide feedback.
Run focused checks with
`Rscript -e 'testthat::test_file("states/_template/tests/test_parking_vehicles.R")'`.
These outputs are sensitivities, not confidence bounds or a revised headline.

## Validation that the portable code matches Illinois

Run on Illinois (FIPS 17) the code reproduces the existing results exactly: ACS tract covariates match
`data/cache/adu_benchmarks/acs_il_tracts_2024.csv`; the ADU model gives 1,507 gross permits a year before
subtracting ADUs already allowed, matching the published model; the baseline gives 85,118 net homes added. These are tests in `tests/test_core.R`.

## Adding a state

1. Copy `_template/state.template.yml` to `states/<abbr>/state.yml`. Set the state's full name, two-letter abbreviation,
   two-digit FIPS, five BPS years, five-year outcome-window start and four consecutive ACS one-year survey years.
   Set the annual ADU deduction only when current-law production is supported by evidence. Otherwise mark it
   unresolved rather than treating zero as verified.
2. Download shared national inputs with
   `python scripts/download_data.py bps acs acs_b25001`. The ACS 5-year archive is large and shared by states.
   Baseline, ADU and fee modules use these data. For TOD, also acquire the national EPA SLD file and the state's 2020
   Census block and 2010 block-group TIGER archives. Parking additionally needs the state's 2024 place-boundary archive.
   Keep source data under ignored `data/raw/`; do not commit it.
3. Run `Rscript states/run_state.R <abbr> baseline adu fees` and review `states/<abbr>/output/summary.md`,
   sensitivities and diagnostics. Run TOD and parking as separate stages after baseline with
   `Rscript states/run_state.R <abbr> tod` and `Rscript states/run_state.R <abbr> parking`. These are first-pass modules,
   not a substitute for checking local zoning, ordinances and state law.
4. Add local overrides only where evidence supports them. Document each observed, estimated, assumed, borrowed or
   unresolved input, source-reading level and effect in `states/<abbr>/LOCAL_INPUTS.md`; use
   `local_data/parking_minimums.csv` and `place_crosswalk.csv` when needed. Do not copy Indiana values into a new state.
5. Before interpreting the new state's outputs, run the shared tests
   (`Rscript -e 'testthat::test_dir("states/_template/tests")'`) and check known-state validation. A passing Illinois
   replication checks the shared mechanics; it does not establish that Illinois behavioral assumptions transfer.

Missing Middle runs as a first pass with borrowed Illinois price ratios; check `middle_summary.md` sensitivities before quoting it. App integration is intentionally separate from analytical runs; record pending integration
in `docs/APP_PLAN.md` and do not refresh the app snapshot without a request. Disclose AI-assisted work and reused Illinois
logic in `docs/DISCLOSURES.md`.
