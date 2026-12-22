# Assumptions register: sources, status and priority

*A working note, written December 19, 2026. Much of this is already documented in the model pages and folder READMEs; this file gathers it in one place, adds the sources found in a December 19 literature check, and ranks which gaps matter most. Where a model page already covers an item, that page prevails and this file should be trimmed to a link. Cost and pro-forma sources are in their own section near the end.*

**Source read status.** The sources below were checked by an AI assistant, not by a person. Sources were checked in the text, as abstracts, from search summaries, or from the project's own extracted tables. The status is given for each. Figures marked "project table" come from this repository's generated outputs, not from a fresh read of the paper.

**How to read the evidence.** A calibration uses data to calculate the input. A benchmark borrows a result from another setting. A scenario choice sets a value to test. A cross-check can support plausibility without explaining why the value was chosen. The links below trace the project’s reasoning, including earlier versions where the rationale was later removed. The literature read statuses refer to the original review.

## Priority ranking

Importance is judged by how much the assumption moves its reform's headline, using the model's own sensitivity tables. Parking is listed lower because its whole effect is about 49 permits.

| # | Assumption | Effect on result | Source status | What to improve |
|---|---|---|---|---|
| 1 | Regional fee response and the former uniform benchmark | Weak to strong response gives 6,094 to 15,727 net permits (main 10,639). [Former land-price model runs](../prototypes/fees_il/output/sensitivity.csv) give 1,593 at 0.5 and 10,521 at 3. | The headline uses the regional Census permit calibration. The original fee note chose 2 from the literature (details below). | Check how well the regional coefficients transfer across housing types. |
| 2 | Permit-response timing and ramp (fees, transit) | Fees: full pace from day one 12,117; Caldera and Johansson variants 6,134 to 8,803. | [Fee timing](fee_cut_elasticity_and_implementation.md) assumes an even ramp over Mayer and Somerville’s six quarters. [Transit timing](transit_response_timing.md) averages two normalized chart series and carries São Paulo’s fourth year into year five. | Replace chart readings with tabulated values where possible. Show timing as a range. |
| 3 | Transit range multipliers (0.5x to 1.5x outside Chicago; Chicago effect from the 95% low to 2x) (`tod_il/assumptions.yml` `range`) | Sets the whole range on the headline. | The Chicago low comes from the fitted effect. The other multipliers are scenarios. Auckland checks the upper end. | Prioritize evidence on transfer outside Chicago. |
| 4 | Projecting 2022–25 ACS growth | Two years instead gives 82,013 homes | ACS B25001 | Test other historical periods |
| 5 | Cap rate 5.75% and tests of 5% and 7% | -6.1% and +10.4% on net homes (10,639). | 5.75%: Northmarq 4Q 2024 Chicago multifamily average. Not a statewide or new-construction rate. 5% and 7% are scenario brackets. | Cite Northmarq with its scope. Say the brackets are not confidence bounds. |
| 6 | Demand elasticity -0.8 (`fees_il/assumptions.yml` `feedback.demand`; also used by parking) | Small: prices fall 0.169% and about 200 net permits are trimmed. | Adapted from Baum-Snow and Han’s neighborhood unit demand. Applying it statewide over five years is a judgment. | Test 0.4, 0.6, 0.8, 1.0 and a 1.6 stress case. |
| 7 | Apartment tax load 2.2% and non-tax expenses 24% | Using 2.03% and 28% statewide gives 10,869 net fee permits (+230). | Chicago apartment check below. Suburban tax loads are higher. | Check other Illinois markets before changing statewide inputs. |
| 8 | Parking inputs: curve steepness 0.2/0.5/0.1; share where parking limits units 0.5; value share 0.5; density cutoff 2,000 households per sq mi; lot sizes 1,000 and 2,000 sq ft | Steepness 18 to 109 permits; value share (75% to 25%) 28 to 71; density cutoff 44 to 79 (central 49). | Seven-city fit, project counts, lot geometry and scenario choices (below). | Prioritize observations near the curve’s midpoint. |
| 9 | `not_driving_pct` in `parking_il/reform_cities.csv` | Feeds the parking curve fit. | Read by eye from Sohoni and Lee Figure 4. | Replace with tabulated values, for example ACS B08301 for the study areas, or label as approximate. |
| 10 | Transit pro-forma cost parameters (soft cost share, vacancy, operating share, yield on cost, demolition cost, land floor and cap) and cost-gap labor share, new-home premium and regime cut points | The transit headline uses block density effects. The older tract comparison reports feasibility tiers. Fees reuse vacancy and operating expenses. | Mixed provenance (cost section below). | Test shared inputs where they affect results. |
| 11 | Screens and tolerances (60 m link, 30 m tolerance, MIN_ZONED 0.5, 30% zoning cutoff, 500 sq ft lot, demolition windows of 365 and 1,095 days, 0.65 coverage, 25% agreement rule) | Decide which records enter the analysis. | Matching, sample selection and validation rules serve different purposes (below). | Report record losses and sensitivity by stage. |
| 12 | Completion timing: 2010-2024 window and two-year apartment lag (legacy low case) | Low sensitivity only. | The lag aligns annual national series. The main method combines Chicago permit outcomes with Census build times. | Say it is the legacy low case. |
| 13 | Cook County assessment levels (10% residential, 25% commercial) and tax codes 70-77 | Used in the tax inputs (audit scripts and fallback). | Assessor pages (read) support 10% and 25% as current levels. 70-77 as the Chicago prefixes is an inference. | Cite the assessor pages. Say 70-77 is inferred. |

## Source notes by assumption

### Demand elasticity (magnitude 0.8, signed -0.8)
The code uses `stock * (1 - p^(-demand))`. It is the statewide stock response to price, not the builders' permit elasticity.

| Source | What it gives | Read status |
|---|---|---|
| Wu, Yu and Oueslati (2023), *JAERE* 10(2) | Chicago metro -0.864; 345-metro mean -0.841 (project table). Long-run metro fits, 1970-2010. | Project's extracted table only |
| Hanushek and Quigley (1980), *REStat* 62(3) | -0.64 (Pittsburgh) and -0.45 (Phoenix); 95% intervals -0.33 to -0.95 and -0.20 to -0.71. Low-income renters. | Read |
| Albouy, Ehrlich and Liu (2016), NBER 22816 | About -2/3 uncompensated own-price elasticity. | Abstract read; table figure from a search extract, not verified |
| Ermisch, Findlay and Gibb (1996), *JHE* 5(1) | About -0.4 (British owner-occupiers). | Search snippet only |
| Baum-Snow and Han (2024), *JPE* 132(6) | The [project review](../prototypes/supply_elasticity/county_svar.md) reconstructs neighborhood unit demand as −0.2 × 3.9 ≈ −0.8 (§7.1 and Table 7). The [fee methods](fee_cut_elasticity_and_implementation.md) identify this simulation as the basis. Floor-space demand is −1.8. | Working paper; the exact -0.8 passage not located |

Saiz (2010) and Green, Malpezzi and Mayo (2005) are supply papers and are not sources for this value.

### Builder response and cap rate
- **Current fee estimate.** The [permit replication](../prototypes/supply_elasticity/README.md#independent-construction-counts) gives Cook 0.970, collars 0.982 and elsewhere 2.393. “Frozen” means [the configuration](../prototypes/fees_il/assumptions.yml) stores the estimates between rebuilds. The weak case changes the sample and specification. The strong case uses Paciorek’s Chicago 2.19 in Cook and the collars and retains 2.393 elsewhere.
- **Why 2.** The [original recommendation](fee_cut_elasticity_and_implementation.md) chose a round benchmark near Paciorek’s Chicago 2.19 and Aastveit et al.’s 2012–17 median 1.75. It linked 0.5 to urban-core estimates and 3 to upper-end permit estimates of 2.74 and 2.83. These are scenarios. Fees retain 2 for comparison. [Parking](../prototypes/parking_il/assumptions.yml) now uses the regional fee estimates (`response: linear`) instead. This attribution comes from the historical note.
- Northmarq, *Market Insights: Chicago Multifamily, 4Q 2024*, reports a 5.75% average multifamily cap rate for 2024 (first-page highlight and sales passage read).

### Apartment tax and expense check

The [replication script](../prototypes/fees_il/check_apartment_inputs.py) joins [Cook County commercial valuations](https://datacatalog.cookcountyil.gov/Property-Taxation/Assessor-Commercial-Valuation-Data/csik-bsws) to 2024 tax bills in PTAXSIM 2025.0.0. Run `python3 prototypes/fees_il/check_apartment_inputs.py` from the repository root with the local PTAXSIM database. It reads live assessor records and prints pooled ratios. The [2024 valuation method](https://prodassets.cookcountyassessor.com/s3fs-public/reports/2024/2024_CommercialValuations_Template.pdf) includes property taxes in expenses. The [2026 method](https://rpie.cookcountyassessor.com/assessors-cap-rate-policy) changes that convention.

The sample uses Chicago multifamily valuation records with seven or more units, Class 3 parcels, no reported SAP field value, complete parcel matches and positive valuation, bill, assessment, income and NOI. Ending at 2021 reduces exposure to partial construction assessments. The broader sample checks this choice. Expenses are assessor estimates. Actual owner accounts and transaction values are unavailable in this match.

| Built | Properties | Units | Total expenses / effective gross income | Tax / clerk full-value equivalent | Tax / assessor model value | Non-tax share using clerk rate | Non-tax share using bills |
|---|---:|---:|---:|---:|---:|---:|---:|
| 2015–21 | 249 | 31,807 | 47.60% | 2.03% | 1.73% | 27.48% | 30.46% |
| 2015–24 | 376 | 42,723 | 47.65% | 2.03% | 1.63% | 27.89% | 31.76% |

For each column, sum dollars before dividing. Clerk full-value equivalent is final assessed value divided by 10%. To separate taxes, subtract either the clerk-based rate times assessor model value or the actual bills from effective gross income less NOI, then divide by effective gross income. Differences between the assessment and model value move dollars between the two components. These paired estimates share inputs and should be interpreted together.

Across all vintages in classes 315, 318, 391 and 397, bills divided by clerk full-value equivalent average 2.025% in Chicago (10,463 parcels) and 3.039% elsewhere in Cook (3,044 parcels), using tax-code prefixes 70–77 for Chicago. This comparison measures tax loads on assessed values. It does not establish tax as a share of sale price or a statewide new-build rate.

**Five-year fee sensitivity.** In [the fee model](../prototypes/fees_il/run_fees.R), multiply each apartment value by `(1 - expense_share) / 0.76 × 0.0795 / (0.0575 + tax_rate)` and rerun price feedback. Hold vacancy, cap rate, timing and house values fixed. Applying Chicago inputs statewide is a sensitivity exercise.

| Tax | Non-tax expenses / effective income | Net extra permits |
|---:|---:|---:|
| 2.20% | 24% | 10,639 |
| 2.03% | 24% | 10,490 |
| 2.20% | 28% | 11,027 |
| 2.03% | 28% | 10,869 |
| 1.73% | 30.5% | 10,840 |

### Property tax and CPI
- The [valuation scenarios](../prototypes/new_construction_values_il/README.md) pair cap and tax rates of 5.75% and 2.2%, 7% and 3%, or 5% and 1.5%. This documents reuse. The original basis for exactly 2.2% remains unclear. The ACS ratios below cover owners and provide only a comparison for rental property.
- U.S. Census Bureau, ACS 2024 5-year, tables B25077 and B25103: Illinois $5,298 / $263,300 = 2.012%; Cook $6,191 / $324,500 = 1.908%. Read through the Census Reporter API; the official API needed a key.
- Illinois Department of Revenue property tax statistics use equalized assessed value, so they cannot validate a market-value rate. Only the index was read.
- CPI table in `new_construction_values_il/values.R`: BLS CPI-U all items, U.S. city average, not seasonally adjusted (FRED CPIAUCNS), December readings; the 2026 value is November. Base 315.605 is December 2024 (the 2024 annual average is 313.689). 2019-2023 rows were not checked one by one.

### Parking
- [Curve calibration](../prototypes/parking_il/calibrate_curve.R) fits the maximum reduction and midpoint conditional on steepness. Of the tested slopes, 0.5 fits best, but the seven cities leave a gap around the transition. The [model settings](../prototypes/parking_il/assumptions.yml) use 0.2 centrally and 0.1 as a flatter alternative.
- The same settings use 10 of 29 Chicago projects at the minimum before July 2022 as a local reference for the 50% assumption. The model extends it to small buildings. For those buildings, 3,125 sq ft divided by three homes motivates the rounded 1,000 sq ft Chicago allowance. The 2,000 sq ft allowance elsewhere has weaker support.
- The [2,000 households per square mile cutoff](parking_model_explained.md) disables only the extra units from freed land in low-density areas. Cost savings still count. The model tests 0, 1,000 and 4,000.
- Reform outcomes: Sohoni and Lee (2026), *JPER* 46(1), Table 3. Per `docs/parking_sources.md` the text and tables were read from an author copy; figures were not viewed.
- Share of homes where parking limits units (0.5): McDonnell, Madar and Been (2011) found 40% of 96 New York projects exactly at the minimum (working paper read, not the published article). Gabbe, Pierce and Clowers (2020) found 34% in Seattle (secondhand). Gabbe, Manville and Osman (2021) found 62% under 120% of requirements in Silicon Valley (read, figures not viewed). These measure parking relative to code, not whether parking limited unit counts. None estimates 50% directly.
- Value share 0.5 is the midpoint of an assumed zero-to-cost range for spaces builders would drop. The midpoint is unmeasured. Jia and Wachs (1998) report average premiums of $46,400 (house) and $38,800 (condo) for existing spaces; these do not measure the value of spaces that would be dropped.
- Density bands and the 0.5 plateau in `density_proxy.R` are exploratory and do not feed the central model.

### Transit and Cook County
- The [block projection](../prototypes/tod_il/project_blocks_il.R) applies Chicago density comparisons to expected construction by current zoning band and adjusts for removals. The [older tract cross-check](../prototypes/tod_il/README.md) applies one rate across eligible tracts because the by-right calibration failed to support separate feasibility rates. Its 30% apartment-zoning exclusion guards against crediting existing rights. It also excludes restricted lots inside mixed tracts.
- The [range settings](../prototypes/tod_il/assumptions.yml) allow newly upzoned land to respond more strongly than long-zoned land that may already be built out. Auckland’s five-year gross permits gain (4.11% of regional homes) checks scale only. It does not determine the 2× high or the 0.5–1.5× transfer factors.
- [Permit grouping](../prototypes/tod_il/chicago_units.R) allows a 60 m match for equal counts of at least ten homes. [Lot assignment](../prototypes/tod_il/build_chicago_lots.R) allows 30 m. [Demolition matching](../prototypes/tod_il/chicago_demolitions.R) allows three years before or one year after the new permit. These tolerances trade missed links against false matches.
- [Tract calibration](../prototypes/tod_il/calibrate_chicago_tod.R) requires half the tract on the city zoning map to exclude suburban edges. The [lot model](../prototypes/tod_il/fit_lot_model.R) drops parcels below 500 sq ft as noise. The [65% overlay check](../prototypes/tod_il/compare_cook_zoning.R) and [25% assessor agreement screen](../prototypes/tod_il/cook_report.R) concern validation samples.
- Cook County Assessor pages: residential 10% of market value; office, industrial and retail typically 25%; multifamily 10% (read). 2020 class levels were corroborated only through search results about Property Tax Appeal Board decisions, which were not opened.
- Tax-code prefixes 70-77: PTAXSIM and the Cook County Clerk PIN guide make it plausible these are the eight Chicago townships. No official crosswalk was located.
- Ordinance prefixes `A` and `MA` as city-initiated: no source found. Treat as a heuristic.

### Completion timing and market
- Census Survey of Construction Midwest times (9.1 months single-family, 13.3 for 2-4 units, 17.2 for 2+): project-derived from annual tables; worksheets were not reopened.
- [Legacy national calculation](../prototypes/completion_timing/completion_timing.R) compares 2010–22 PERMIT5 with 2012–24 COMPU5MUSA to approximate apartment construction time. The window and exact shift are choices. The main calculation uses 2016–20 Chicago permit outcomes for the share ever built.
- Illinois added an estimated 51,071 homes from 2022 to 2025 (ACS one-year table B25001). Extending that three-year trend for five years gives **85,118 net homes**. The change in stock already reflects losses.
- Market multipliers are Census Building Permits Survey state totals (observed). Using them to scale future reform effects is an assumption.
- California ADU cycle check sample cutoffs (20 and 50 permits; stricter 50 and 200): analyst filters. Raising them cuts jurisdictions from 151 to 52 and moves the estimate from 0.118 to 0.100. Exploratory only.

### Housing growth under different markets

For each market, add the change in projected gross completions relative to the current market to the ACS trend. Other sources of stock change stay fixed. See the [comparison](../prototypes/market_environment/output/comparison_tables.md).

### Cost and pro-forma assumptions (`tod_il`, `cost_gap_il`, `fee_proforma`)

Sources with a close match:

| Assumption | Source | Comparison | Read status |
|---|---|---|---|
| Soft costs 10.8% and profit 11.0% of sale price (`fee_proforma`, `cost_gap_il`) | NAHB, "Cost of Constructing a Home in 2024" (Eye On Housing, Jan 23, 2025) | Exact match to the national single-family survey shares (overhead 5.7 + commission 2.8 + financing 1.5 + marketing 0.8 = 10.8; profit 11.0). Not apartments, not Illinois. | Summary article read; the survey PDF was not readable |
| Land allowance 20% of hard cost (`cost_gap_il`) | Same NAHB article | Implies about 13.0% of price versus NAHB's finished lot at 13.7%. | Same |
| Vacancy 5% (`tod_il`, `fee_proforma`) | Northmarq Chicago Q2 2024 (5.1%); Census via FRED ILRVAC (Illinois 6.5% in 2024); NAA 2024 rent loss 6.2% | Close to Chicago, 1.2 to 1.5 points below the statewide and NAA figures. Moving 5% to 6.5% raises break-even rent about 1.6%. | Articles and series page read; Northmarq report PDF and Census workbook not read |
| Operating expense share 38% (`fee_proforma`) | NAA 2024 same-store: $8,657 expenses on $21,502 rent per unit, 40.3% of rent | Directional only; different denominator and sample. | Methodology and national results read; page truncated after that |
| Unit size 850 sq ft | NAA/RentCafe 2024 national average 908 sq ft | 6.4% smaller; a typology choice. | Short article read; RentCafe data not inspected |

**Cost inputs with mixed support.** The [cost-gap calculation](../prototypes/cost_gap_il/assumptions.yml) derives $104 per sq ft from $156.25 Midwest sale price per sq ft × 64.4% NAHB construction share × roughly 1.03 for inflation. The 20% basic-land allowance follows the Glaeser–Gyourko concept. Its exact magnitude is a choice. The new-home premium adjusts FHFA’s standardized 15-year-old house to new condition. The [validation by price-to-cost bin](../prototypes/cost_gap_il/README.md) checks the regime classification without estimating its thresholds.

Other inputs and remaining uncertainties:
- **`tod_il`:** fees $5,000 per unit; soft-cost factor 0.18; non-tax operating share 0.24 (NAA suggests broad operating costs near 40% of rent, so 24% looks low, though NAA's figure includes taxes and insurance); tax multiplier 1.15; tax floor 1.0%, cap 4.5%, fallback 2.2%; required yield on cost 6.5% (market cap rates are NOI over value, not over development cost, so they are not a source); `near_cost_threshold` 0.85; teardown value share 0.75; demolition $35,000 per quarter-acre; land floor and cap $15,000 and $110,000 per unit; hard costs $195 and $275 per sq ft (YAML says "RSMeans-indexed" with no edition or table, not verified).
- **`tod_il` block model `NET = 0.75`:** share of block land available as lots. A separate parameter from the 0.75 teardown share; tested at 0.65 and 0.85 (lot area about 13% lower or higher).
- **`cost_gap_il`:** labor share 0.40 (a 50% local wage premium raises hard cost 20%, or 15% and 25% at labor shares of 30% and 50%); new-home premium 0.10 (the YAML range is 5% to 20%); regime cut points 0.90 and 1.25; crosswalk minimum coverage 0.5.
- **`fee_proforma`:** hard cost $200 per sq ft, land $30,000 per unit, soft-cost share 0.18, yield on cost 6.5%, reference rent $2,500 per month (illustrative only).
- **`project_feasibility.R` screens:** $50,000 to $1,000,000 cost per home and 600 sq ft per home are data-cleaning rules, not cost estimates. Report how many projects each endpoint removes.

**Fee accounting.** The [pro forma](../prototypes/fee_proforma/assumptions.yml) separates $50,000 already assumed inside hard cost and land so that the baseline reproduces the cost-gap budget. The Challenge supplies the fee amount. NAHB’s inclusion of some fees motivates the treatment but does not establish that the entire amount is embedded. The [fee model](../prototypes/fees_il/README.md) uses this exercise as a budget cross-check. Its headline estimates permit response to the $25,000 saving using home values and regional elasticities.

## Remaining checks

- Seek apartment transactions matched to bills outside Chicago and owner operating statements to check the assessor-derived expense shares.
- For the budget cross-check, vary how much of the $50,000 is already included. For transit, prioritize external checks on the density response and inferred zoning.

## Missing Middle eligibility

We assume 75% of the 51,403 planned one-unit sites gain options, or about 38,552. The [Chicago analysis](../prototypes/missing_middle/chicago_eligibility.R) suggests 67% under standard lot rules. The [Naperville analysis](../prototypes/missing_middle/suburban_eligibility.md) suggests 59% before resolving planned developments. The higher midpoint allows for additional restrictions in suburban plans. Neither city represents the state. Holding other inputs fixed, the 50%, 75% and 100% cases give 3,656, 5,483 and 7,311 extra net homes by 2031. The headline range separately varies construction costs.
