# Extending the state model: Indiana example and requirements for another state

Indiana now has a first-pass statewide baseline, ADU, fee, transit-density, parking and Missing Middle model. The first three use the
shared state runner; TOD and parking are separate first-pass estimates with substantial local-law and behavioral
uncertainty. Missing Middle is a first pass that relies heavily on borrowed Illinois inputs. This guide distinguishes what is already implemented from the local evidence
still needed to improve Indiana or start another state.

The Illinois descriptions below draw on repository READMEs and pipeline sections rather than every script.
Indiana legal and ordinance evidence is uneven: see `LOCAL_INPUTS.md`, `PARKING_SURVEY.md` and
`PARKING_ORDINANCE_REREAD.md` for the source and reading level. Do not treat an unverified rule as absent.

## Part 1. Indiana example: implemented modules and remaining work

Each scenario asks how many more homes are **permitted and finished** statewide over five years than in the current-law
baseline, net of replacement demolitions. The Indiana run includes:

- **Baseline, ADUs and fees:** shared state modules are implemented; their main remaining limits are local-law,
  demolition, completion and market inputs.
- **Transit-Oriented Density (TOD):** a national-data footprint and Chicago response produce a first-pass estimate.
- **Parking:** a place-level model and partial Indiana ordinance inventory produce a first-pass estimate.
- **Missing Middle / Gentle Density:** a county-level first pass (`states/_template/R/middle.R`) produces an estimate that borrows Illinois sale-price ratios.

TOD, Parking, Missing Middle and ADUs can affect the same homes or parcels. Their independently estimated results must not
be added without an explicit overlap rule.

### 1. Transit-Oriented Density

**How it works in Illinois.** Allow apartments by right near transit (one home per 400 sq ft of land, floor area up to
twice the lot, roughly 4 to 5 stories). The model:
1. Maps transit areas from GTFS feeds (stops, frequency) and Amtrak, to Census block groups.
2. Measures, **in Chicago only**, how much more building happened on lots with higher allowed density than on lots with
   lower allowed density near transit (Cook County parcels, zoning as of January 2016, 2021-25 permits), including how
   many existing homes were torn down.
3. Applies that difference to Illinois transit-area blocks, assuming the effect outside Chicago is 0.5x to 1.5x
   Chicago's, and ramps it over five years using timing from Auckland and São Paulo upzonings (3%, 35%, 50%, 84%, 100%).
4. Illinois headline: 8,900 extra permits (range 3,700 to 22,700), 4,300 finished.

**Indiana status and what remains.**

| Need | Why it matters | Where from | Effort / status |
|---|---|---|---|
| **Transit footprint** | The first pass uses EPA Smart Location Database v3 and a calibrated Illinois GTFS footprint-share mapping. The 2020-era service data may miss subsequent changes and smaller systems. | Refine with current GTFS feeds and Amtrak only where those sources materially improve local coverage. | First pass implemented; service updates remain. |
| **Current zoning near transit** | Dense zoning already in place is excluded using inferred density, not legal zoning. This can misstate newly eligible land. | Replace `infer_current_band()` with machine-readable zoning where available; otherwise retain the transparent inference and test its assumptions. Indianapolis and other local maps need verification before claiming zoning coverage. | Largest local TOD gap; city by city. |
| **Local density-to-building response** | Chicago building response, demolition shares and ramp are borrowed. A local permit count alone does not identify a causal response to zoning. | If parcel, zoning-change and permit histories can be linked, use them as a local check; otherwise keep the Chicago response explicitly borrowed and retain the tested range. | Medium to hard; not required to run the first pass. |
| **Demolition and statute** | Demolition shares are borrowed. Whether existing state or local rules already allow the benchmark density has not been verified. | Use local demolition permits if they identify replacement projects; read state law and the largest relevant local codes, recording source coverage. | Local-law check required before interpreting results as reform impacts. |

The Indiana first pass estimates about 970 net permits and 470 finished homes under its stronger density option, with a
tested range of about 270–2,900 permits and 130–1,400 finished. These are exploratory outputs, not a forecast or causal
estimate. The SLD footprint, current zoning and transfer of Chicago's response are major uncertainties; see
`states/in/output/tod_summary.md`.

### 2. Parking Requirement Reduction

**Indiana status:** a portable first pass exists (`states/_template/R/parking.R`,
`states/in/output/parking_summary.md`) and reproduces 49 permits against the Illinois estimate of 49 in the
place-level validation. Indiana has a partial rules file and a source inventory, but five places still lack usable local
rates. The enrolled 2026 housing law contains no parking minimum or cap that we could find. Places without exemption data are assumed eligible.

**How it works in Illinois.** End minimum parking requirements for new homes. The model:
1. Starts from permits in places **not already covered** by the state law (about 63,600 of 95,900 permits), spread over
   block groups by address growth and the size of recently built homes.
2. Excludes known local repeals and estimates spaces per apartment as 1.25 times ACS renter vehicles per household.
3. Estimates how much parking builders actually drop when a rule goes away, from seven cities (non-driving commuters
   predict how much). Fewer spaces lowers cost and frees land, which raises the number of apartments that pencil.
4. Single-family houses are assumed not to respond (about 97% of new Midwest houses have a 2+ car garage anyway).
5. Illinois result is tiny: 49 permits under current law (range 13 to 162) because most building is in places where
   nearly everyone drives; it is 335 if already-removed minimums are counted.

**What Indiana needs.**

| Need | Why it matters | Where from | Effort / status |
|---|---|---|---|
| **Local parking minimums and state law** | The scenario only affects places and projects where a minimum currently binds. The input file covers many high-permit places, but five Indiana places still have no usable local rate; some ordinance findings remain unresolved. No preemption was found in the 2026 housing law. | Read municipal codes; the ongoing Indiana evidence and its reading level are tracked in `PARKING_SURVEY.md` and `PARKING_ORDINANCE_REREAD.md`. | Partial. Verify the highest-permit places first, then verify eligibility in remaining locations. |
| **Where Indiana permits are issued** | Permits by place weight the effect. | Census BPS **place** files (national; already downloaded in `data/raw/bps`). | Easy. |
| **Share of non-driving commuters by place** | Illinois used it to predict how much parking builders drop. | ACS commuting table B08301 (national; same extraction method as the covariates). | Easy. |
| **Behavioral relationship** | Whether a Chicago-area relationship holds in Indiana suburbs and small cities. | Reuse the seven-city curve (borrowed, label it) with a wider range. | Easy if borrowed. |
| **Costs and demolition** | Cost per space and share of extra apartments that replace existing homes. | Borrow Illinois; Indiana construction costs from the cost-gap data if wanted. | Easy if borrowed. |

Indiana's first pass estimates about 343 net permits and 214 finished homes, with a tested range of 80–711 permits
(770 in the extreme combined case). This is highly sensitive to local minimums, the seven-city behavioral curve and
Illinois project economics; see `states/in/output/parking_summary.md`.

### 3. Missing Middle / Gentle Density

**Illinois status matters here.** Illinois now has a selected statewide Missing Middle model
(`prototypes/missing_middle/statewide/`, `implied.md`). It is Illinois-specific: it uses Illinois place-level permits, Chicago
by-right activity rates scaled by local profitability, and Illinois price and cost inputs. Indiana cannot reuse its numbers or
its Chicago anchor. A state model can reuse the structure (planned-site switching, redevelopment and vacant-lot channels, a
cost-premium range) but needs its own local inputs.

**Indiana status.** The first pass estimates 4,128 net permits and 1,545 finished homes. It reuses Illinois price ratios, lot
fit, site shares and the Chicago activity anchor. Prices of 2-6 unit homes 10% lower or higher give 334 to 7,584 finished, and
only 5 of 91 counties respond. The needs below are what would replace the borrowed inputs.

**What the scenario is.** Allow up to six homes and three stories on lots that are currently single-family only, by right.
Mechanism: on each eligible lot, building 2 to 6 homes may become more profitable than the existing house or a
single new house. The effect depends on (a) how many lots are eligible, (b) how profitable it is, and (c) how often owners
actually redevelop (the frequency).

**What Indiana needs.**

| Need | Why it matters | Where from | Effort |
|---|---|---|---|
| **Which lots are single-family only today, and lot sizes** | The eligible stock. In Illinois the closest equivalent is `sf_homes` plus parcel data. Indiana's ACS gives the *count* of single-family homes (2.28 million) but not lot sizes or zoning. | County assessor/parcel data (county by county in Indiana), zoning by city. Fallback: ACS counts times an assumed share on zones that already allow duplexes. | Hard for lot-level; easy for the count-level fallback. |
| **Existing law** | Many Indiana places already allow duplexes or ADUs. *Check*. | City codes. | Moderate. |
| **Redevelopment frequency** | How many eligible lots convert per year; strongly shapes the number. Evidence is thin even in Illinois (Chicago/Evanston/Portland tests). | A comparison city (Minneapolis 2040, Portland RIP, or Chicago) with the same borrowed-and-labeled logic; a wide range. | Medium; mostly judgment. |
| **Profitability of 2-6 homes versus the existing home** | Without positive margins nothing happens. Indiana's low prices make this the key local factor. | New-construction prices and costs: the same missing inputs as the fee model (see `LOCAL_INPUTS.md`). | Medium. |
| **Overlap rule with TOD and ADUs** | Avoid double-counting. | Define one ordering (e.g. TOD first) and document it. | Easy. |

**Next step:** replace the borrowed sale-price ratios with Indiana new-home sales by building type; they move the result most.

## Part 2. What any state needs (updated from what the Indiana pass showed)

### A. Mechanics (copy the template; nothing new to build)
1. `states/<abbr>/state.yml` from `_template/state.template.yml` (FIPS, BPS years, ACS years).
2. National downloads (already supported by `scripts/download_data.py`, no new state-specific code):
   `bps`, `acs` (ACS 5-year table zip, 12 GB, shared by all states), `acs_b25001`.
   Indiana did need `acs_b25001`, which was not previously downloaded.
3. `Rscript states/run_state.R <abbr>` and the tests (`Rscript -e 'testthat::test_dir("states/_template/tests")'`).

### B. National inputs and portable modules
- Baseline permits (BPS), tract covariates (ACS), housing stock (ACS 1-year),
  and metro elasticity coefficients (Baum-Snow & Han; coverage differs by state and excludes rural areas).
- Baseline and ADU code are checked against published Illinois results; TOD and parking have separate Illinois
  validations. These checks test the ported mechanics, not whether Illinois behavior transfers to another state.

### C. Gotchas found while porting
- **Suppressed ACS cells.** A few tracts have missing covariates; the Illinois code fills them with the state median. The
  template does the same; leaving them out understates the ADU rate by about 1%.
- **Fixed-width and header quirks:** BPS state files are matched by FIPS in column 2, not by state name; county FIPS must be
  joined as character (`"18001"`), not numeric.
- **Net growth:** use four consecutive ACS one-year B25001 levels for a three-year trend. Housing losses are included.
- **Elasticity coverage:** the authors' tracts are metropolitan only; no strict estimation-sample tracts exist for Indiana, so
  the low end of the range is the borrowed Illinois weak case.
- **Tract-level numbers must be validated against a known state** (Illinois here) before trusting a new one.

### D. Local inputs that move the answer most (ranked by what Indiana's sensitivities showed)
1. **ADU:** state-to-state uptake (1,185–9,226 permits in Indiana's current range) and whether the state already allows ADUs. Need: ADU permit
   data from any nearby comparison and a list of places that already allow ADUs and their counts.
2. **Fees:** pass-through (50% pass-through reduces finished homes from 16,072 to 7,808) and the new-construction
   value assumptions (tested cases produce 15,265–20,122 finished). Indiana county ACS estimates for homes and rents in
   newer buildings cover 96.7% of single-family and 93.4% of multifamily baseline permits; using them instead of uniform
   statewide ratios changes the central result by about 1,371 finished homes. These are survey values, not transaction-
   level project prices; demolition remains borrowed. The $50,000 starting fee is the Challenge convention, not an
   observed Indiana fee. Actual local fee schedules and project-level sale/rent evidence would improve interpretation.
3. **Parking and TOD:** local rules, the affected footprint and the behavior/economics borrowed from Illinois dominate
   interpretation. For Indiana, begin with the existing surveys and replace uncertain local inputs.
4. **Missing Middle:** a first pass exists. Local sale prices by building type matter most, then eligible stock, current
   zoning and conversion rates.

### E. Law and "current rules" research
Do this only where it changes the result: statewide preemption (e.g. a state ADU law), already-legal places (the ADU
deduction), parking minima in the largest permit-issuing places, and transit-zoning. Record every source as read in
full, by section, or secondhand, as the repository's rules require.

### F. Decision per module (my recommended gate)
| Module | Do if | Otherwise |
|---|---|---|
| Baseline, ADUs, Fees | national data are available (always) | n/a |
| Parking | local rules cover the material permit locations, with state law and exemptions checked | keep as exploratory or report "unavailable" if rules cannot be bounded |
| TOD | the SLD footprint is credible for the state and current zoning/law are checked, or clearly labeled approximations are acceptable | report "unavailable" or an assumption-only range |
| Missing Middle | the eligible stock, existing law and redevelopment frequency can be bounded, even with an explicit assumption-only first pass | report "unavailable" |

### G. Housekeeping
- Add a `LOCAL_INPUTS.md` (see `states/in/`) listing every borrowed/unverified input with its measured effect.
- Add the new work to `docs/DISCLOSURES.md` (AI-assisted, reuses Illinois logic) and `docs/DATA_PROVENANCE.md`.
- No raw data is committed; `data/raw` and `data/cache` stay ignored.
