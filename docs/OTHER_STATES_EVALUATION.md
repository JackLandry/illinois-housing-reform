# Applying the Illinois housing model to other states

*Written December 17, 2026 and updated December 21. This is a portability
assessment and research plan, not a 50-state legal survey or legal advice.*

**Update.** Indiana has since been run as a first pass: a baseline and all five
reforms, using the portable code in [`states/`](../states/README.md). Missing
Middle there borrows Illinois sale-price ratios and is very sensitive to them. See
the [Indiana results](../states/in/output/summary.md)
and [what is still borrowed](../states/in/LOCAL_INPUTS.md). The rest of this page
describes the main Illinois code and what a further state would need.

## Bottom line

The **framework can travel; the current code and estimates cannot simply be
pointed at another state**. A credible run needs three different kinds of work:

1. **Establish the actual starting rules.** A reform cannot produce a *new*
   effect where it is already in force. State statutes, local ordinances,
   effective dates, exemptions, and implementation all matter. A city may
   already allow more than a proposed state law.
2. **Replace Illinois data.** Much of the Census, FHFA and BLS backbone is
   national. Illinois property transfers, Chicago permit and zoning records,
   transit feeds, local parking rules, and several derived tables are not.
   Transaction prices are particularly uneven across states.
3. **Test whether the behavior travels.** A data replacement does not make
   Chicago's relationship between zoning and building causal, or make it
   representative of another state's metros and rural areas. Demolition,
   construction timing, developer parking decisions, land constraints and
   prices all need state-specific checks or conspicuous uncertainty ranges.

The most plausible first expansion is **one carefully chosen pilot state**,
not an all-state switch. Start with baseline and ADUs; evaluate the fee model
if usable prices and elasticity coverage exist; add parking and transit only
with enough law and validation data to interpret their results. Missing Middle
now has an Illinois model, but it relies on Illinois prices, lots and Chicago
building activity, so another state needs those inputs before it can be used.
If the evidence is insufficient, report the scenario as unavailable rather
than silently borrowing Illinois assumptions.

This work should not displace the Illinois challenge submission or alter the
app snapshot without a separate decision. The [Handbook](../project%20rules/Participant%20Handbook.md)
requires statewide, five-year impacts relative to current law, a defined outcome,
drivers, sensitivity and limitations. The existing submission is scoped to
Illinois. This document evaluates what a later expansion would entail.

## What exists today

The shared headline is **additional homes finished by year five, net of
replacement demolitions**, with net permits alongside. The current Illinois
baseline projects 85,118 net homes using the 2022–2025 ACS trend. See
[outcomes](../prototypes/outcomes_il/output/summary.md) and
[Model & Assumptions](MODEL_AND_ASSUMPTIONS.md).

| Component | Current mechanism | What travels, and what does not |
|---|---|---|
| Baseline and market | Recent Illinois permits by building type, Midwest construction times, Chicago shares ever built, ACS housing stock growth and Illinois historical-market presets | Census data and cohort arithmetic travel; the levels, regional times, buildout, losses, historical windows and current-law baseline must be rebuilt or justified. |
| ADUs | Permit-rate model of 305 markets in seven states, ACS characteristics, deduction for existing Illinois ADU permissions, two early adoption years and four-city closeout timing | The fitted relationship is already multi-city, but is not a nationwide causal estimate. New state eligible homes, rules, existing production, donor fit, timing and completion checks are needed. |
| Transit density | Chicago lot-level differences in construction by zoning density, projected to transit-area blocks; Chicago demolitions; an assumed response ramp | Neither the Chicago comparison nor inferred zoning is automatically valid elsewhere. Transit feeds, legally relevant stops and current density rights must be rebuilt. |
| Parking | Place-level permits allocated to smaller areas; local parking rules; seven-city relationship between non-driving commuters and parking reductions; cost and space calculations | The relationship is portable only as a hypothesis. State/local laws, where building happens, developer demand, costs and replacement demolitions need checking. |
| Fees | County/type permits, new-home sale estimates, rental values, regional construction elasticities, demolition rates and price feedback; a $25,000 cut | Rebuild prices, permit weights, elasticity coverage, removals and demand assumptions. The $50,000 starting fee is a **challenge convention**, not an observation of local fees. |
| Missing Middle | Compares profit from two to six homes with a single-family home on planned sites, plus extra redevelopment and vacant-lot building based on Chicago | The structure travels. Sale prices, lot sizes, construction costs and building activity must be replaced. A 10% change in sale prices moves the Illinois result from about 2,600 to 18,800 homes, so borrowed prices would not be credible. |

These are analytical models under development; the app is a separate generated
snapshot and can lag them. Read the current scenario READMEs and
[rebuild guide](REBUILD.md) before relying on an exact result. The guide
reports roughly 230 Illinois-specific lines in 63 model files, a prior count,
not a completed code audit. The scripts use Illinois names, paths, FIPS codes,
regional groupings and Chicago inputs. Changing `17` to another FIPS code is
not a safe port: some uses are geography identifiers, others embed Illinois
behavior or source schemas.

## 1. Determine what the reform actually changes

### The distinction that drives the answer

For each place, compare **effective current permissions** with **the proposed
benchmark**, rather than assuming the reform starts from a uniform statewide
ban. A state may already require ADUs but leave parking restrictions in place;
a city may have no parking minimum in its downtown but retain one elsewhere;
and a transit-area district may already allow four stories but not six.
Rules, practice and market response are different things: a permission does
not guarantee construction, and a permit observed after a law cannot
automatically be attributed to it.

The inventory needs, at minimum:

- State and local jurisdiction and area; applicable building/lot types;
  passage, effective and compliance dates; and the policy date used for the
  five-year baseline.
- By-right versus discretionary approval; unit count, size and height;
  parking, setbacks, lot coverage, fees, owner occupancy and other barriers.
  Record geographic and population thresholds, infrastructure, historic and
  environmental exceptions, local opt-outs, litigation and enforcement where
  relevant.
- Whether a state floor overrides a more restrictive local rule and whether a
  local rule already exceeds it. Keep **state minimum**, **local rule** and
  **best-supported effective rule** separate. An adopted but not effective
  law is not the same as an effective rule; future implementation may need
  its own baseline scenario.
- Original law or ordinance, section and link, date checked, effective period,
  exact provision, reviewer, uncertainty and evidence quality. Use
  `unknown`, not `no restriction`, when the evidence is missing. Check
  enacted amendments and local implementation rather than relying solely on
  a summary or proposed bill.

The [NYU Furman Center Land Use Reform Tracker](https://www.furmancenter.org/data-tool/land-use-reform-tracker/)
is a useful **discovery index** of enacted state bills, not proof of what
applies to each site today. The [National Zoning Atlas](https://www.zoningatlas.org/)
is a useful local-code discovery and mapping source, but coverage, vintage,
access, underlying data terms, overlays and implementation must be checked
for the selected state. Neither replaces official text.

### Concrete examples of why this is not a checkbox

These are illustrations, **not an exhaustive or current legal determination**.
The relevant portions identified below were read; the complete legal history,
implementing rules, litigation and all local codes were not reviewed.

- **Washington, ADUs:** [RCW 36.70A.681](https://app.leg.wa.gov/RCW/default.aspx?cite=36.70A.681)
  provides for at least two ADUs in specified single-family zones within
  urban growth areas, bars some parking requirements near major transit and
  allows larger parking requirements elsewhere, subject to exceptions.
  This may already exceed the benchmark's unit count in some places while
  falling short of its no-extra-parking condition elsewhere. The section was
  read; applicability, deadlines and other sections were not fully reviewed.
- **Oregon, Missing Middle:** the [2019 enrolled HB 2001](https://www.oregon.gov/lcd/Commission/Documents/2021-03_Item-4_HB-2001_Attach-A_Enrolled-HB-2001.pdf)
  distinguishes medium cities, larger cities and metropolitan areas. The
  [Portland residential infill guidance](https://www.portland.gov/ppd/zoning-land-use/zoning-code-overview/residential-infill)
  identifies local allowances and exceptions. Relevant provisions appeared in
  search summaries only; the full bill, subsequent amendments and city code
  were not read. A statewide 2–6-unit benchmark would be incremental in
  different ways across places, not a clean yes/no statewide switch.
- **Massachusetts, transit:** [760 CMR 72](https://www.mass.gov/doc/760-cmr-72-multi-family-zoning-requirement-for-mbta-communities/download)
  describes multifamily zoning requirements for MBTA communities and a
  district-wide gross density standard. The searched regulatory excerpts
  distinguish zoning capacity from required production; the full regulation,
  current compliance and litigation were not reviewed. Those districts are
  not automatically identical to this model's transit footprint or target
  density.
- **Seattle, local ADUs:** the [city's ADU guide](https://www.seattle.gov/construction-and-inspections/permits/common-projects/accessory-dwelling-units)
  describes local permissions, restrictions and permitting of existing units.
  Only a search summary was read, not the code or full guide. It illustrates
  why a major city must be checked separately, including whether a permitted
  unit is actually a new home.

### Build the baseline without inventing causal effects

The historical permit years may predate a reform that is already effective at
the start of the modeled horizon. Simply keeping the old permit trend ignores
the reform; adding its entire estimated effect assumes it has not yet had any
effect. Use the best available *current-law* permit history; where the law is
recent, show explicit alternative assumptions for delayed adoption and
remaining effect. An alternative **pre-reform counterfactual** can be useful,
but label it separately and never add its historical gain to the new-law gain.

For ADUs, estimate a baseline **rate**, not merely the percentage of homes
where an ADU is legal. Existing permissions may be partial, older permits
continue after legalization, and some existing units are legalizations rather
than additions. For parking and density, distinguish already-allowed rights
from the incremental change at the relevant project type and location.

**Illustrative arithmetic, not a forecast:** Suppose the new ADU policy would
be associated with 1,000 five-year permits if applied everywhere, and 300
permits would occur under current law in the same places and period. The
increment is 1,000 − 300 = **700 permits**, before completion and the share
that adds a real home. Deducting 30% of homes instead of 300 expected permits
would equal 700 only by coincidence: legal places can have different home
values, rules, adoption timing and production rates.

### Practical coverage strategy

Rank jurisdictions by **their share of relevant activity**, not just
population: single-family homes for ADUs; recent multifamily permits for
parking; housing or development near qualifying transit for TOD. First review
the largest contributors and state law, then a stratified sample of suburbs,
smaller cities and unincorporated counties. Report shares of state exposure
and permits in verified, partially verified and unknown categories, and
low/high treatments of the unknowns. Do not equate, for example, 80% of
population reviewed with 80% of affected projects reviewed. Update this
inventory on a schedule and before each public release.

## 2. Assemble state-specific data

### What national datasets do and do not supply

| Need | Starting point | Key limitation and state work |
|---|---|---|
| Recent permits and historical markets | [Census BPS](https://www.census.gov/construction/bps/) state, county and place files, by structure size | Permits are not completions; some observations are imputed, and places with no authorization requirement are excluded. Audit reporting coverage, zero versus missing, boundaries and annual revisions. ADU conversions may not be included. |
| Housing stock, tenure, values, rents, commuting | [ACS](https://www.census.gov/programs-surveys/acs), including PUMS | Estimates, not transactions; margins of error and five-year pooling matter, especially for small areas and new rentals. Match geography/vintage and avoid treating overlapping samples as independent. |
| Addresses and geography | [Census address counts](https://www.census.gov/geographies/reference-files/time-series/geo/addcountlisting.html), TIGER and decennial blocks | Address-list growth is not identical to completed construction; corrections and changes in definitions can look like new units or losses. Reconcile cross-county places, unincorporated areas and vintage changes. |
| Prices over time and land | [FHFA HPI](https://www.fhfa.gov/data/hpi/datasets) and [land-price data](https://www.fhfa.gov/research/papers/wp1901) | HPI is a price **index**, not a new-home price in dollars or transaction file. Geographic and property coverage vary; land estimates are not equivalent to observed multifamily site prices. |
| Construction inputs | [BLS QCEW](https://www.bls.gov/cew/), Census construction timing and state/local costs | County wages are not a full construction-cost index. Labor, materials, insurance, energy codes, taxes, financing and natural hazards can differ materially. Census timing is regional, not a state-specific completion guarantee. |
| Transit | Agency GTFS feeds, agency maps and [National Transit Database](https://data.transportation.gov/) | NTD is not a substitute for stop-level schedules. Check feed terms, service date, frequency, agency and cross-border coverage, stale feeds and modes missing from GTFS. |
| Land and exposure | [USGS NLCD](https://www.mrlc.gov/), Census blocks and local GIS | Land-cover change and address change are proxies, not parcel-confirmed demolition, developability or zoning. Water, hazard, terrain, tribal and protected lands need appropriate treatment. |

The relevant **survey-design and nonresponse sections** of the
[BPS methodology](https://www.census.gov/construction/bps/methodology.html)
were read, not the entire methodology. The overview and methodology portions
of the [FHFA HPI FAQ](https://www.fhfa.gov/fhfa-house-price-index-frequently-asked-questions)
were read, not the entire FAQ or technical paper.

### Sale prices: the important hard case

The current fee model uses Illinois [MyDec transfer declarations](https://data.illinois.gov/d/it54-y4c6)
to estimate new-home values using local new sales blended with resale-based
predictions. For apartments, it estimates values from PUMS rents for recent
versus older buildings, permit locations, vacancy, operating expense,
capitalization and property-tax assumptions. **It does not observe every
new apartment's sale price.** In Illinois holdouts, the house blend's
unseen-area mean absolute error was about $104,125; the apartment uniform
method's was $375 in monthly rent. These measure input prediction error, not
the error of the policy forecast. See [valuation validation](../prototypes/fees_il/value_validation.md).

For a new state, search in this order and verify each source:

1. **State transfer-tax or real-estate reporting data:** Does it include
   transaction date, consideration, property type, municipality/county,
   address or parcel key, new construction or year built, land size and
   arm's-length or related-party flags? Can it be downloaded in bulk, and
   does it cover the whole state and all years? Taxable transfers are not
   necessarily all sales, and reporting does not ensure accuracy.
2. **County assessor, recorder and city portals:** join deed transactions to
   parcel/assessment characteristics and permits where legally and technically
   possible. Deeds, assessments and sales are different datasets. Account for
   multiple parcels per sale, missing new-build flags, incomplete addresses,
   data lags and non-arm's-length transfers.
3. **If sales are missing or sparse:** use local or regional reported resale
   data where available and a separately estimated new-home premium, with
   external holdouts. If neither is available, ACS owner-reported stock values
   with an explicitly assumed premium and broad sensitivity is a **last-resort
   experimental proxy**, not a verified replacement for MyDec. Consider
   reporting fee results as unavailable if the price input cannot be checked.
4. **For rentals:** build a state-specific new/older rental comparison using
   PUMS where sample size permits; otherwise pool nearby areas or use a
   transparent sensitivity. Document whether prices represent new apartments,
   existing rentals, subsidized buildings or a mixture. Revisit cap rates,
   tax rates, operating costs and location weights.

Examples show why “statewide public sales data” requires investigation:

- New York's [Sales Web](https://www.tax.ny.gov/pit/property/munidataportal.htm)
  reports ten years of transfers **except New York City**; the state points to
  [NYC ACRIS](https://www.tax.ny.gov/pit/property/new-homebuyers/transfer-reporting.htm)
  separately. The relevant official descriptions were seen only in search
  summaries. Coverage, download access, Staten Island handling, fields,
  matching and terms have not been tested; NYC cannot be silently omitted.
- King County, Washington's [GIS metadata](https://www5.kingcounty.gov/sdc/Metadata.aspx?Layer=rpsale_extr&XMLAvail=True)
  says a sale can have multiple parcel records and labels that particular
  GIS-derived table **not public**, while pointing to an assessor download.
  The metadata summary and access label were read, not the full metadata or
  the assessor download terms. County coverage does not establish a
  Washington statewide source.
- Some jurisdictions restrict disclosure or practical bulk access. Do not
  assume an entire “nondisclosure state” has no usable data without checking
  the relevant jurisdiction, transaction types and access rules.

Check fee-model sensitivity to price rather than just price accuracy.
**Illustrative fixed-price example:** for 1,000 baseline homes, a $25,000
per-unit saving and elasticity 1, the current multiplicative formula gives
1,000 × 25,000 / 250,000 = **100 extra gross permits** at a $250,000 value,
but **50** at $500,000, before price feedback and demolitions. Using an
existing-home median as if it were the new-home value can therefore materially
change the estimate. Actual model elasticities, prices and feedback vary.

Publicly viewable does not mean reproducibly downloadable or redistributable.
Record source, vintage, access date, API limits, licenses and field coverage;
store raw records outside the repository. Avoid retaining names and precise
addresses where not needed, suppress risky small cells, and comply with the
Handbook's prohibition on sensitive or restricted-use data. A paid database
is not a clean replacement unless continued free access for end users is
demonstrated and disclosed.

## 3. Scenario-by-scenario transfer risks

### Baseline, completion and removals

Rebuild recent state permits and structure mix, prior-year permit cohorts,
and market presets from that state's history. Match regional construction
timing to location and structure type. The current 97.7% single-family and
96.6% multifamily ever-built shares are **Chicago estimates**, not national
facts. Seek a target-state permit-to-occupancy or completion cohort, and
otherwise show plausible alternatives rather than claiming Chicago applies.
Separately estimate baseline losses and reform-related replacement losses:
address-list declines are a proxy, not measured demolitions. Avoid subtracting
the same loss twice. Cohort timing, unpermitted building, conversions, major
disasters and different local permitting coverage can change the answer.

### ADUs

Rebuild tract eligible-home counts and the six ACS predictors, inventory
existing permissions and baseline activity, and check new and older units
separately. The current six-city model clips predictors to donor support;
report the **share of target homes and predictions clipped**, so the model
does not silently hide extrapolation. Compare at least the median-city
prediction and donor-city sensitivities. Its first two years are identified
by Raleigh and Durham only, and the four-city closeout schedule may not fit
the target state. If using a target city's permits to calibrate, hold out other
places or years; do not call the calibration city an independent validation.
Distinguish legalizations, conversions, paired new-house ADUs, unfinished
permits, guest accommodation and actual added housing.

### Transit-oriented density

Define qualifying modes, service frequencies and proximity for the **new
scenario**, separately from any existing state law's definition. Map the
actual stations and service period, including agencies across state lines.
Use spatial allocation without counting overlap twice. Rebuild baseline rights
near stops, ideally with local zoning for the largest transit markets; observed
housing density is not zoning, and legal capacity is not construction.

The headline Illinois relationship compares Chicago lots within tracts with
different zoning; it is **associational, not a measured upzoning effect**.
The statewide projection extrapolates outside Chicago and estimates
demolitions from Chicago permits. Find target-state project, zoning and
demolition evidence where available, validate at least one large and one
smaller market, and run wider transfer sensitivities. Markets with little
transit need not produce a large effect, and a missing GTFS feed must not be
treated as no service. Separately test response timing, site capacity, market
feasibility and construction shifted from elsewhere in the state.

### Parking

Map state and local rules by geography, use and size; identify existing
removals and exemptions. The current seven-city relationship estimates how
parking provision changes with a non-driving commute proxy, **not directly
how many homes parking reform causes**. Illinois's documentation says about
91% of in-scope homes lie below the donor cities' non-driver range; a new
state may extrapolate even more. Report weighted support and compare a
flat-cut and alternative demand assumptions. Builders can keep parking after
mandates end. Rebuild surface and structured costs, land, value of parking to
residents and the share of projects constrained by site capacity. The current
zero house response and density threshold are assumptions, not universal
findings. Validate place-to-neighborhood permit allocation and replacement
demolitions where independent project data exist.

### Fees

Retain the challenge benchmark of **$50,000 before and $25,000 after** for
comparisons, even where local observed fees differ. An actual policy analysis
should be a clearly labeled separate scenario, with a fee inventory by
category, development type and jurisdiction; the benchmark does not establish
what a state actually charges. Check who receives the fee, infrastructure
funding, capacity and whether a cut changes services. The current formula
assumes the saving improves project economics and holds approvals and
infrastructure available; elasticity is inferred from historical price
responses, not a causal fee-reform estimate.

The Illinois elasticities are *derived* from historical national-study inputs
but the three stored coefficients and geographic groupings are
Illinois-specific. Recompute target-state groups from the underlying study
where coverage and permissions permit; quantify the covered share of state
permits and stock, including rural gaps. Use explicit alternative values and
show sensitivity to the conversion denominator, value inputs, price feedback,
tax and replacement demolitions. The current model also cannot generate
additional permits in a county/type cell with zero baseline permits: assess
whether that is a material missing entry channel.

### Missing Middle and interactions

The Illinois model's structure can transfer, but its inputs cannot. Another state needs its own eligible
single-family-only exposure, local current rights, 2–6-unit response and
replacements, timing, validation and uncertainty. Existing local/other-state
reforms may inform research but do not by themselves establish causal
effects. The current four scenario estimates are separate counterfactuals:
**do not add them**. A project may benefit from an ADU rule, parking relief,
density and lower fees at once; shared exposure, complementarity, land
competition, displacement and price feedback require an explicit joint model.

## 4. Engineering and reproducibility

1. **Separate shared mechanics from state inputs.** Introduce explicit state
   identifiers, region, baseline year, county/place crosswalks, source
   versions and scenario assumptions. Preserve separate paths and caches per
   state and data vintage. Replace hardcoded Illinois/Chicago branches only
   after identifying whether each is a data filter, a calibrated coefficient,
   a legal rule or a reporting label. Do not silently substitute a generic
   assumption for missing required data.
2. **Define state data contracts.** Standardize units, dollars and price year,
   structure types, geographic IDs, missing-versus-zero, dates, source
   provenance, confidence and legal applicability. Track coverage and
   suppression. Validate joins and keep raw, cleaned, derived and output
   datasets distinct.
3. **Break hidden stage dependencies deliberately.** The current rebuild
   uses Chicago projects and Illinois parking outputs in multiple stages.
   Decide which shared components really require them, which can accept a
   target-state input, and which remain an explicitly labeled external
   calibration. A missing city dataset should not silently turn into zeros.
4. **Keep the Illinois run as a regression reference.** Compare stage-level
   aggregates and scenario outcomes before and after refactoring, with
   identical vintages and assumptions. This is a target for future work, not
   a claim that the full Illinois rebuild already reproduces on a clean
   machine. The [rebuild guide](REBUILD.md) lists live feeds, frozen inputs
   and unverified clean-checkout reproduction.
5. **Validate the new state end to end.** Check state totals against
   independent state/local sources; inspect geographic allocation against
   actual permits; hold out places and time for prices and ADU rates; compare
   scenario sensitivity and outcomes against the same units and time horizon.
   Test no policy change, already-reformed areas, missing inputs, boundary
   overlaps, zero-baseline cells, cohort lag and no double-counted
   demolitions. A model can pass arithmetic checks and still be a poor
   causal estimate.
6. **Expose uncertainty and unavailable scenarios.** Each result should
   carry its current-law date, coverage, donor sources, baseline and
   counterfactual, input status (observed/estimated/assumed), sensitivities
   and material omissions. The existing ranges cover different uncertainties
   and are not directly comparable confidence intervals.
7. **Only then consider an app refresh.** The app currently consumes generated
   Illinois snapshots, contains Illinois-specific explanations and represents
   specific precomputed choices. Multiple states need reviewed state-specific
   data files, labels, legal dates, warnings, selectors, accessible outputs and
   tests; a dropdown alone would imply support the analysis does not have.

## 5. Choose a first state and estimate the work

This is a **decision screen**, not a ranking of all states. A good pilot has
accessible statewide transaction data or a credible replacement; public
permit and zoning data in at least one major and one different market;
tract-level national data; clear law sources; manageable transit feeds; and
an opportunity to validate actual project locations and outcomes. Also
consider state laws already in effect: a state with extensive reforms may be
excellent for validation but have little remaining benchmark effect.

| Candidate | Why investigate | Known complication / unresolved question |
|---|---|---|
| Washington | State ADU provisions and Seattle-area data make legal and local validation questions concrete. | State and local permissions differ; statewide sale-data availability and terms remain unverified. King County alone is not the state. |
| Oregon | Portland is already an ADU donor and a local middle-housing example. | State and local reform history is complex. In-sample Portland is not independent validation; statewide sale and permit coverage is unverified. |
| New York | State transfer-data documentation gives a concrete starting point for the price pipeline. | State Sales Web excludes NYC, so a separate city pipeline and matching are required; actual completeness, access and terms remain untested. |
| A nearby Midwest state | Chicago may be a more plausible sensitivity donor than for a very different market, and national regional timing may be closer. | Similarity is a hypothesis, not validation. No candidate's laws, prices or local data were checked for this document. |

Before choosing, perform a **time-boxed intake for two states**: identify the
largest permit-producing jurisdictions; check official current state law and
three consequential local codes; inspect a sample of transfer records and
terms; identify a source for one large-city project/permit file; check transit
feed availability and BPS reporting; and estimate shares of exposure covered.
Record what is unknown. A choice based only on cheapest data may sacrifice
policy relevance; a choice based only on a major city can miss most of the
state.

### Rough effort, not a commitment

These are **unmeasured planning judgments** for one person already familiar
with this repository, after data access is granted; they are not timed runs or
guarantees. They depend heavily on local code complexity, public-data quality
and whether Chicago relationships are accepted as broad sensitivities.

| Stage | Illustrative active effort | Deliverable / stop condition |
|---|---:|---|
| Intake for two states | 3–7 working days | Choose or reject a pilot with documented law and data gaps; do not promise estimates yet. |
| One-state exploratory baseline + ADU | 2–4 additional weeks | Isolated prototype, current-law inventory for major exposure, coverage report and transfer sensitivities. Not a validated forecast. |
| Add a defensible fee analysis | 2–5 additional weeks | Usable/validated price pipeline, state elasticity coverage and fee sensitivities; stop if data cannot support it. |
| Parking and transit | 4–10 additional weeks combined | Law and transit maps, local allocation and transfer checks; local zoning and permit access can make this much longer. |
| Reusable multi-state pipeline and app | Additional weeks to months, after pilot | Refactor, independent validation, reproducible acquisition, tests, documentation and reviewed state-specific app exports. No reliable estimate until the pilot exposes the actual work. |

Stages overlap in data acquisition but the ranges should **not** be summed as
a project schedule. Legal review, permissions, source availability, staff
capacity and remediation can dominate. A quick mechanically generated state
number could take less time and be misleading; the larger effort is making the
number interpretable and checking whether it deserves publication.

## 6. Minimum evidence before publishing a state result

- A dated state/local legal inventory, exposure coverage and explicit unknowns;
  current law and pre-reform comparisons kept separate.
- A statewide baseline with observed versus assumed inputs, permit coverage,
  pipeline, consistent outcome and plausible removal and completion checks.
- State-specific prices or a tested and clearly labeled alternative; source
  access and terms documented, with no confidential data shipped.
- Scenario-specific evidence that donor models and geographies are at least
  plausible, support/extrapolation diagnostics, independent holdouts where
  feasible, and honest low/high assumptions.
- One-state totals that reconcile to geography and structure-type components;
  all assumptions, code and acquisition steps reproducible without relying on
  private machine caches. Document any necessary manual public-source step
  until it is automated.
- Clear warnings on timing, uncertain causality, geographic displacement,
  equity/distribution, price changes, interactions and outcomes the model
  does not measure. Do not claim parcel-level precision.

## Source-review note

Repository methods and working files were read for this assessment;
linked scenario READMEs and provenance contain further details. External
sources were read only to the extent described above: the Washington section,
the NYU tracker overview, the Zoning Atlas overview, selected Census/FHFA
methodology and the King County metadata summary; Oregon, Massachusetts,
Seattle and New York legal/data examples rely on identified search summaries.
No full 50-state law review, external dataset download, terms review, pilot
run or legal validation was performed. Recheck all current laws and data before
implementation; a search summary is not a substitute for the underlying text.
