# Data Provenance

Every dataset the tool uses or is considering, what it contains, how we use it, and what to watch out for. The code license does **not** relicense data; each dataset keeps its own terms.

- **How to get the data:** `python scripts/download_data.py <source>` retrieves
  many, but not all, inputs (see [data/README.md](../data/README.md)).
  Scenario READMEs describe additional downloads and processing. The app
  snapshot runs without a download; a full automated model rebuild is not
  yet available.
- **Access log:** `scripts/download_data.py` records its downloads in
  `data/raw/_download_log.csv` with URL, path, size and UTC timestamp. Other
  acquisition scripts have separate records or none; the log is not a
  complete inventory of all downloads.
- **Status key:**
  - **Used**: feeds a current estimate.
  - **Check**: validation, sensitivity, comparison or experiment. It does not set a headline number.
  - **Deprecated**: feeds only superseded estimates.
  - **Unused**: downloaded, but no current analysis depends on it.
- **Accessed** dates come from the modification dates of the local files (or this file's earlier entries), in the project's calendar. Files downloaded again keep only the latest date.
- **Licenses** marked "Not recorded; to verify" have not been checked. Do not read a blank as permission to redistribute.
- **Source review:** several entries below inherit descriptions and access
  dates from earlier project notes; those notes do not consistently say how
  much of each source was read. The dataset metadata spot-checks on December
  16, 2026 are identified below. Unspecified reading coverage is unknown,
  not a claim that the full source or its terms were reviewed.

# Main Sources by Reform

Start here to see what each estimate rests on. This lists the main sources only; the [inventory](#dataset-inventory) below has versions, access dates, licenses and every other dataset.

| Estimate | Main data | How it is used |
|---|---|---|
| No-reform baseline | [ACS one-year B25001](https://www.census.gov/programs-surveys/acs/data/summary-file.html), [Census Building Permits Survey](https://www.census.gov/construction/bps/), [Census construction times](https://www.census.gov/construction/nrc/data/time.html), [Chicago permits](https://data.cityofchicago.org/d/ydr8-5enu) | Project 2022–25 net stock growth. Permit cohorts measure changes in construction across markets. |
| ADUs on single-family lots | [American Community Survey](https://www.census.gov/programs-surveys/acs), 2020–24; ADU permits from Chicago, seven other cities, Wake County and California ([links](#city-permits-used-for-adus)) | Neighborhood traits and eligible homes; how often owners add an ADU where it is legal |
| More homes near transit | Transit agency schedules, through the [Mobility Database](https://mobilitydatabase.org/); [Chicago building permits](https://data.cityofchicago.org/d/ydr8-5enu); [Chicago zoning, 2016](https://data.cityofchicago.org/d/xfyf-x4kx); [2020 Census blocks](https://www2.census.gov/geo/tiger/); American Community Survey, including table B08301 (how people get to work) | Which areas have frequent service; how building varies with zoning limits; where the results apply |
| Remove parking minimums | [Census Building Permits Survey](https://www.census.gov/construction/bps/); American Community Survey (commuting and renters’ vehicles); [Sohoni and Lee (2025)](https://doi.org/10.1177/0739456X251343047); our [table of local parking minimums](../prototypes/parking_il/il_municipal_parking_minimums.csv) | Where apartments are built; how much parking builders drop when it is optional; what towns require. Reading coverage is in [parking sources](parking_sources.md) |
| Lower development fees | [Census Building Permits Survey](https://www.census.gov/construction/bps/); [Illinois property transfer declarations (MyDec)](https://data.illinois.gov/d/it54-y4c6); [ACS housing microdata](https://www.census.gov/programs-surveys/acs/microdata.html), 2022–24; [Baum-Snow and Han elasticities](https://sites.google.com/site/baumsnow/research) | Homes affected; sale prices; rents in newer apartments; how building responds to prices. Other studies, and how much of each was read, are in the [fee evidence review](fee_cut_elasticity_and_implementation.md) |
| Duplexes and small apartment buildings | [Census Building Permits Survey](https://www.census.gov/construction/bps/); [MyDec](https://data.illinois.gov/d/it54-y4c6) sales and [FHFA land prices](https://www.fhfa.gov/research/papers/wp1901); [Chicago permits](https://data.cityofchicago.org/d/ydr8-5enu) and zoning; suburban lot records; construction cost guides ([listed below](#published-parameters-not-datasets)) | Homes planned; value and land cost; how much more is built where several homes are legal; what fits on a lot; added cost per square foot |

# Dataset Inventory

**Category** identifies how we obtained the data. Public includes direct government releases at all levels. Third-party covers research archives, private publishers and intermediaries. Team-created marks our compilations. We reserve State-provided for files supplied specifically through the Challenge. Category does not establish reuse rights.

## Census

| Dataset | Source | Version / vintage | Access date | License / terms | Category | Used for | Status |
|---|---|---|---|---|---|---|---|
| ACS 5-year Summary File | [Census](https://www.census.gov/programs-surveys/acs) | 2020–24 | 2026-10-01 | Public domain | Public | Tract and place inputs to most models; Indiana B25107/B25111 new-build value and rent comparisons | Used |
| Census 2000–2010 tract relationship file (`il17trf.txt`, Illinois) | [Census](https://www2.census.gov/geo/relfiles/) | 2000–2010 | see script run | Public domain | Public | Chains 2020 to 2010 to 2000 tracts in `prototypes/fees_il/elasticity_geography/` (research only) | Used |
| ACS 1-year table B25001 | [Census](https://www2.census.gov/programs-surveys/acs/summary_file/) | 2022–25 | 2026-12-10 | Public domain | Public | Baseline comparison | Check |
| ACS 1-year housing microdata (PUMS), Illinois | [Census](https://www.census.gov/programs-surveys/acs/microdata.html) | 2022–24 | 2026-12-15 | Public domain | Public | New-building rental values in the current fee model; exploratory Missing Middle owner-reported value comparison | Used |
| 2020 Census redistricting file (PL 94-171), Illinois | [Census](https://www2.census.gov/programs-surveys/decennial/2020/data/01-Redistricting_File--PL_94-171/Illinois/) | 2020 | 2026-12-14 | Public domain | Public | Block population for parking and transit areas | Used |
| Building Permits Survey (BPS) | [Census](https://www.census.gov/construction/bps/) | All years; 2024–25 state files for starting baseline cohorts | 2026-10-01 | Public domain | Public | Baseline pipeline and permit counts; annual Illinois rows inspected, not the full survey methodology | Used |
| Address Count Listing Files | [Census](https://www.census.gov/geographies/reference-files/time-series/geo/addcountlisting.html) | 2020, 2023–Jul 2026 | 2026-10-01 | Public domain | Public | Stock growth, permit placement, fee demolition rates | Used |
| National permit and completion series | [FRED](https://fred.stlouisfed.org/) (Census data): PERMIT1, PERMIT5, COMPU1USA, COMPU5MUSA | 2010–24 used | 2026-12-15 | Public domain (Census series) | Public | Former share of permits ever built; now a low sensitivity | Used |
| Construction timing, Midwest averages | [Census](https://www.census.gov/construction/nrc/data/time.html), `avg_authtostart_cust.xlsx`, `avg_starttocomp_cust.xlsx` | 2021–25 used | 2026-12-15 | Public domain | Public | [Five-year completion rates](../prototypes/completion_timing/output/summary.md) | Used |
| Cartographic tracts and block groups | [Census](https://www2.census.gov/geo/tiger/) | 2010, 2020, 2024 | 2026-10-15 to 11-11 | Public domain | Public | Geography | Used |
| TIGER/Line 2020 blocks, Illinois | [Census](https://www2.census.gov/geo/tiger/) | 2020 | 2026-12-14 | Public domain | Public | Transit block model, fee demolition rates | Used |
| 2020↔2010 tract relationship file | [Census](https://www2.census.gov/geo/docs/maps-data/data/rel2020/tract/) | 2020 | 2026-10-15 | Public domain | Public | Geography | Used |
| TIGER/Line 2024 roads; 2024 PUMA boundaries | [Census](https://www2.census.gov/geo/tiger/TIGER2024/) | 2024 | 2026-12-15 | Public domain | Public | Footprint experiment; microdata regions, including Missing Middle PUMA crosswalk | Check |

## Prices, wages and costs

| Dataset | Source | Version / vintage | Access date | License / terms | Category | Used for | Status |
|---|---|---|---|---|---|---|---|
| House Price Index | [FHFA](https://www.fhfa.gov/data/hpi/datasets) | Annual tract and county through 2025 | 2026-10-01 | Public domain | Public | Price updates | Used |
| Land prices and land share | [FHFA WP 19-01](https://www.fhfa.gov/research/papers/wp1901) | v4.0, 2012–22 | 2026-10-15 | Public domain; labelled experimental | Public | Cost gap, transit screen | Used |
| QCEW annual | [BLS](https://www.bls.gov/cew/) | 2022–24 | 2026-10-01 | Public domain | Public | Local construction wages | Used |
| CES, PPI, OEWS | [BLS](https://www.bls.gov/) | OEWS May 2024; others latest | 2026-10-01 | Public domain | Public | Nothing yet | Unused |
| NAHB *Cost of Constructing a Home* | [NAHB](https://eyeonhousing.org/2025/01/cost-of-constructing-a-home-in-2024/) | 2024 | 2026-10-15 | Published figures, cited | Third-party | Cost shares | Used |
| Midwest price per square foot | [Census story](https://census.gov/library/stories/2024/06/national-housing-month.html) | 2023 | 2026-10-15 | Public domain | Public | Construction cost | Used |
| County prices and permit-based stocks | [Miller, Orlando and Redfearn archive](https://doi.org/10.15456/jae.2026033.1923947095), CSV and readme | 1980–2016 | 2026-12-17 | Raw files excluded | Third-party | [Independent reconstruction](../prototypes/supply_elasticity/county_svar.md) | Check |
| Metro demand and stock supply | [Wu, Yu and Oueslati archive](https://doi.org/10.7910/DVN/4YYUCG), elasticities and metro names | 1970–2010 | 2026-12-17 | Raw files excluded | Third-party | [Illinois metro estimates](../prototypes/supply_elasticity/output/demand_check.md) | Check |
| Historical Illinois construction checks | [Census county permits](https://www2.census.gov/econ/bps/County/), [county housing base](https://www2.census.gov/programs-surveys/popest/datasets/2000-2010/intercensal/housing/hu-est00int-tot.csv), occupied homes built 2000–09 from replication ACS extract | 2000 base, 2001–10 permits, 2008–12 ACS | 2026-12-16 | Public Census data, replication inputs excluded | Public | [Permit calibration and ACS sensitivity](../prototypes/supply_elasticity/output/census_check.md) | Used |
| Historical stock and construction counts | [Baum-Snow and Han replication extract](https://drive.google.com/file/d/1esFLfT3Sr0LIvvkhF9AJ09RW5sn_8IDT/view?usp=sharing), hs_data_analyze.dta, selected variables and code reviewed | 2000–2010 | 2026-12-16 | Raw files excluded | Third-party | [Fee model comparison](../prototypes/supply_elasticity/README.md) | Check |
| Tract housing supply elasticities | [Baum-Snow and Han](https://sites.google.com/site/baumsnow/research), `gamma_estimates_sep2023.zip` | Sept 2023; data 2000–2010 | 2026-12-15 | Not stated; not redistributed | Third-party | [Regional fee elasticities](../prototypes/supply_elasticity/README.md) | Used |
| Chicago multifamily capitalization rate | [Northmarq](https://www.northmarq.com/sites/default/files/docs/NMMarketInsights_2024Q4_Chicago.pdf) | Q4 2024 | See [fee review](fee_cut_elasticity_and_implementation.md) | Published figure, cited | Third-party | Apartment values in fee model | Used |
| Indianapolis multifamily capitalization rate | [Berkadia 2025 Forecast](https://www.berkadia.com/wp-content/uploads/2024/12/Berkadia-2025-Forecast-Indianapolis.pdf) | 2024 average reported as a forecast | 2026-12-20 | Publisher terms not reviewed; cite the figure, do not redistribute the report | Third-party | Indiana apartment-value ratio; 5.6% metro proxy, not statewide measurement | Check |

## Indiana

| Dataset / source | Source | Vintage | Access date | License / terms | Category | Used for | Status |
|---|---|---|---|---|---|---|---|
| Indiana ACS new-construction values and rents | [ACS B25107](https://data.census.gov/table/ACSDT5Y2024.B25107), [B25111](https://data.census.gov/table/ACSDT5Y2024.B25111), B25077 and B25064, 2020-24 Summary File | 2020-24 | 2026-12-20 | Public domain | Public | County medians for homes and rents in homes built 2020 or later, permit-weighted in the Indiana fee model; statewide ACS premiums fill suppressed county cells | Used |
| Indiana residential property-tax cap | [Indiana Constitution, Article 10, Section 1](https://codes.findlaw.com/in/constitution-of-the-state-of-indiana/in-const-art-10-sect-1/) | Current text located Dec 2026 | 2026-12-20 | Constitutional text; primary-source URL not verified in this review | Public | 2% upper-bound tax-load assumption for rental property, not an observed effective rate | Check |
| HEA 1001 ADU, parking and housing-report provisions | [Enrolled act](https://billtexts.s3.amazonaws.com/_data/in/https-iga-in-gov-pdf-documents-124-2026-house-bills-HB1001-HB1001-06-ENRS-pdf.pdf); [Indiana IHCDA Housing Progress and Status Reports](https://www.in.gov/ihcda/housing-progress-report) | 2026 | 2026-12-21 | Third-party copy of a public law; full text searched by keyword; zoning, fee, permitting and housing-hearing sections read; third-party copy of the enrolled act | Public | Shows no by-right ADU rule, opt-out or parking cap to deduct; 2027 permit/completion reporting | Used |

## Illinois

| Dataset | Source | Version / vintage | Access date | License / terms | Category | Used for | Status |
|---|---|---|---|---|---|---|---|
| MyDec property transfer declarations | [Illinois Open Data `it54-y4c6`](https://data.illinois.gov/d/it54-y4c6) | Recorded 2019–26 (subsets) | 2026-12-20 | Public domain, per portal metadata; filings are unverified by the state | Public | New-home values, vacant lot prices, and a Cook County Missing Middle sales-linkage check | Used; Missing Middle check |
| IHDA LIHTC awards (4% and 9%) | [IHDA](https://www.ihda.org/developers/tax-credits/low-income-tax-credit/) | 1985–2026 | 2026-12-15 | State agency public data | Public | Subsidized share of baseline | Check |
| IHDA Permanent Supportive Housing approvals | IHDA approval lists (PDF): [2021](https://www.ihda.org/wp-content/uploads/2022/01/Permanent-Sup-Hsng-Dev-Program-PSHDP-2021-Approvals.pdf), [2022](https://www.ihda.org/wp-content/uploads/2023/03/Permanent-Sup-Hsng-Dev-Program-PSHDP-2022-Approvals-Round-IX.pdf), [2023](https://www.ihda.org/wp-content/uploads/2025/07/2023-Permanent-Sup-Hsng-Dev-Program-PSHDP-Round-X-Approvals-FIN.pdf), [2025](https://www.ihda.org/wp-content/uploads/2025/05/Permanent-Sup-Hsng-Dev-Program-PSHDP-2025-Approvals-Round-XI_.pdf), [2026](https://www.ihda.org/wp-content/uploads/2026/08/2026_PSH_Awardees-for-website.pdf) | 2021–26 rounds | 2026-12-15 | Not recorded; to verify | Public | Subsidized share of baseline | Check |
| HUD LIHTC, HOME, multifamily and USDA rural layers | [HUD ArcGIS](https://services.arcgis.com/VTyQ9soqVukalItT/arcgis/rest/services) | Current at access | 2026-12-15 | U.S. government work | Public | Subsidized share of baseline | Check |
| GTFS schedules, Illinois and border agencies | Agency feeds and [Mobility Database](https://mobilitydatabase.org/) | Dated source feeds; selected file hashes in the [transit-frequency summary](../prototypes/transit_frequency_il/output/summary.md) | 2026-11-11, refreshed 12-14 | Agency terms; to verify per agency | Third-party | Transit frequency and Act areas | Used |
| Chicago Water Taxi GTFS | [Trillium feed](https://data.trilliumtransit.com/gtfs/chicagowatertaxi-il-us/chicagowatertaxi-il-us.zip); [Transitland metadata](https://www.transit.land/data/feeds/f-chicagowatertaxi~il~us/) | Selected feed service date, which may be seasonal | 2026-12-16 | Transitland metadata says use without attribution and derived products are permitted; publisher's full terms not checked | Third-party | Previously explored for ferry hubs; excluded from current footprint | Not used |
| IDOT Waterway Ferries | [IDOT ArcGIS service](https://gis-idot.opendata.arcgis.com/datasets/idot-waterway-ferries) | Current at access; service status often unspecified | 2026-12-16 | IDOT warns coordinates are not suitable for site-specific use; broader reuse terms not recorded | Public | Previously explored for ferry hubs; excluded from current footprint | Not used |
| RTA People Over Parking Act layers | [RTA impact-area layer](https://services5.arcgis.com/NIHJ1cAxHq972sDH/arcgis/rest/services/People_Over_Parking_Impact_Area/FeatureServer/0) and [transit services](https://gis.rtams.org/arcgis/rest/services/Transit_Services/Transit_Services/MapServer) ([details](../prototypes/parking_demand/README.md)) | Current at access | 2026-11-13 | Not recorded; to verify | Public | Validating transit areas | Check |
| Municipal parking minimums, 44 places | Our compilation, [il_municipal_parking_minimums.csv](../prototypes/parking_il/il_municipal_parking_minimums.csv), from search summaries; McHenry, Crystal Lake and Lockport from [Zoneomics](https://www.zoneomics.com) code copies ([review](illinois_parking_minimums_review.md), [code links](parking_unresolved.md)) | Rules before June 2026 | 2026 | Facts from public codes | Team-created | Parking scenario: read only to find places with no minimum (none of the 44), so it does not change the result | Used |
| CMAP Northeastern Illinois Development Database | [CMAP](https://cmap.illinois.gov/data/land-use/development-database/), [January 2025 map layer](https://services5.arcgis.com/LcMXE3TFhi1BSaCY/arcgis/rest/services/NDD_Developments_and_Components_012025/FeatureServer/1) | Records with varying project dates | 2026-12-15 | Terms not checked; raw records excluded | Public | Suburban parking project and [density coverage](parking_density_proxy.md) checks | Check |
| Seven parking reform cities | [Sohoni & Lee 2025](https://doi.org/10.1177/0739456X251343047) | Published study | See [parking sources](parking_sources.md) | Published figures, cited | Third-party | Parking curve | Used |

## Chicago and Cook County

| Dataset | Source | Version / vintage | Access date | License / terms | Category | Used for | Status |
|---|---|---|---|---|---|---|---|
| Suburban Cook transfer check | [Assessor permits](https://datacatalog.cookcountyil.gov/d/6yjf-dfxs), [parcel locations](https://datacatalog.cookcountyil.gov/d/nj4t-kc8j), [residential characteristics](https://datacatalog.cookcountyil.gov/d/x54s-btds) | 2021–25 activity, 2026 assessment | 2026-12-16 | County terms to verify | Public | Transit validation only | Used |
| Six suburban Cook zoning maps | [Municipal GIS services](../prototypes/tod_il/data/cook_zoning_sources.csv) and [district references](../prototypes/tod_il/README.md#six-suburban-zoning-maps) | Current districts | 2026-12-16 | Municipal terms to verify | Public | Transit sensitivity only | Used |
| Evanston zoning | [City GIS layer 11](https://maps.cityofevanston.org/arcgis/rest/services/OpenData/ArcGISOpenData2Administrative/MapServer/11) | Current districts | 2026-12-16 | City terms to verify | Public | Transit validation only | Used |
| Building permits | [Chicago `ydr8-5enu`](https://data.cityofchicago.org/d/ydr8-5enu) | 2017–Dec 2026 | 2026-12-14 | Portal metadata says "See Terms of Use"; the terms themselves were not read | Public | Transit rates, demolitions, parking | Used |
| Building permit status, new construction | [Chicago `ydr8-5enu`](https://data.cityofchicago.org/d/ydr8-5enu), `permit_status` and `permit_milestone` (`download_data.py chicago_permit_status`) | Issued 2015–2023, status as of Dec 2026 | 2026-12-17 | As above | Public | [Share of permitted homes ever built](../prototypes/completion_timing/output/chicago_ever_built.md) | Used |
| Zoning districts, current and January 2016 | [Chicago `dj47-wfun`](https://data.cityofchicago.org/d/dj47-wfun) (current), [`xfyf-x4kx`](https://data.cityofchicago.org/d/xfyf-x4kx) (2016; the portal titles it "deprecated October 2016") | 2016 and current | 2026-12-14 | Portal metadata says "See Terms of Use"; the terms themselves were not read | Public | Transit and parking calibration | Used |
| Council zoning reclassifications | [City Clerk API](https://api.chicityclerkelms.chicago.gov/), `matter` records | 2010–26 | 2026-12-14 | Not recorded; to verify | Public | Separating by-right projects | Used |
| ADU permits, applications, area maps | Chicago [current applications `j4h8-ug9m`](https://data.cityofchicago.org/d/j4h8-ug9m), [historical applications `xbwc-ntpx`](https://data.cityofchicago.org/d/xbwc-ntpx), [ADU areas `ttjb-ayff`](https://data.cityofchicago.org/d/ttjb-ayff), [building permits `ydr8-5enu`](https://data.cityofchicago.org/d/ydr8-5enu) and the [city zoning map service](https://gisapps.chicago.gov/arcgis/rest/services/ExternalApps/Zoning/MapServer) ([notes](../chicago-adus/README.md)) | 2021–26 | 2026-10-16 to 10-28 | Portal metadata says "See Terms of Use"; the terms themselves were not read | Public | Chicago pilot permits in the pooled ADU estimate; pilot validation | Used |
| Affordable rental developments | [Chicago `s6ha-ppgi`](https://data.cityofchicago.org/d/s6ha-ppgi) | Current at access | 2026-12-15 | Portal metadata lists no license; to verify | Public | Subsidized share of baseline | Check |
| Density limits by zoning class | [Zoneomics copy of the Chicago zoning ordinance](https://www.zoneomics.com/code/chicago-IL), chapters 2–4, saved as [chicago_density_limits.csv](../prototypes/tod_il/data/chicago_density_limits.csv); the [official text](https://codelibrary.amlegal.com/codes/chicago/latest/overview) has not been compared | Not recorded | Not recorded | Not the official text | Third-party | Transit model | Used |
| Assessor residential characteristics | [Cook `x54s-btds`](https://datacatalog.cookcountyil.gov/d/x54s-btds) | 2026 extract; 2025 tax year | 2026-10-28, 12-15 | Portal metadata lists no license; to verify | Public | Eligible ADU homes; new-home values | Used |
| Assessor parcel universe and parcel polygons, 2020 | Cook [`nj4t-kc8j`](https://datacatalog.cookcountyil.gov/d/nj4t-kc8j) (parcel universe), [`2yvh-uwrw`](https://datacatalog.cookcountyil.gov/d/2yvh-uwrw) (2020 polygons) | 2020 | 2026-12-14 | Polygons: public domain, per portal metadata. Parcel universe: no license listed; to verify | Public | Chicago transit rates only | Used |
| Cook residential characteristics, recent build-year subset | [Cook `x54s-btds`](https://datacatalog.cookcountyil.gov/d/x54s-btds) | Tax year 2025; reported build year 2020–25 | 2026-12-20 | Portal metadata lists no license; to verify | Public | Candidate PIN linkage and assessor-class inventory for Missing Middle sales; no unit-side classification accepted without manual evidence | Check |
| Cook assessor parcel universe | [Cook `nj4t-kc8j`](https://datacatalog.cookcountyil.gov/d/nj4t-kc8j) | Tax year 2025 location extract | 2026-12-20 | Portal metadata lists no license; to verify | Public | Local location and school-district checks for candidate sales | Check |
| Cook Assessor permits | [Cook `6yjf-dfxs`](https://datacatalog.cookcountyil.gov/d/6yjf-dfxs) | Permit years 2020–25 for all 2025 class 2-11/2-12 PINs with reported build years 2020–25 | 2026-12-20 | Portal metadata lists no license; to verify | Public | All-cohort keyword lead scan and local review of candidate sales; text is not treated as proof of building form, completion, deed scope, or a verified unit sale | Check |
| Cook residential classification descriptions | [Cook Assessor classification examples](https://www.cookcountyassessoril.gov/residential-examples) | Current page; accessed 2026-12-20 | 2026-12-20 | Not applicable to page descriptions; underlying data terms separate | Public documentation | Interpret classes 2-11, 2-12, and single-residence categories; does not establish building form or what a deed transferred | Check |
| DuPage and Kane parcel layers (legal descriptions, class) | [DuPage ParcelsWithRealEstateCC](https://gis.dupageco.org/arcgis/rest/services/DuPage_County_IL/ParcelsWithRealEstateCC/MapServer/0), [Kane KanePINList](https://gistech.countyofkane.org/arcgis/rest/services/KanePINList/MapServer/0) | Current layers; accessed 2026-12-20 | 2026-12-20 | County terms to verify | Public; local cache only | Duplex-label lead list linked to MyDec sales; no floor area or year built available; Will's parcel layer has only PIN and geometry | Check |
| Kane County building footprints | [Kane County GIS FeatureServer](https://services1.arcgis.com/oRKmdBXD6EbdmVgJ/ArcGIS/rest/services/KaneCo_IL_BuildingFootprints/FeatureServer/0) | Current layer; accessed 2026-12-20 | 2026-12-20 | County says informational / “as is”; no explicit downstream reuse license found; verify before redistribution | Public; parcel-level cache only | Exploratory Lincoln Valley footprint-to-parcel and sale-link screening; aggregate counts only are published; 14 two-parcel candidate transactions across 11 footprints remain local leads, not verified duplex sales; `FirstYear`/`LastYear` semantics and garage classification are undocumented | Check |
| Assessor addresses and condo characteristics | Cook [`3723-97qp`](https://datacatalog.cookcountyil.gov/d/3723-97qp) (addresses), [`3r7i-mrz4`](https://datacatalog.cookcountyil.gov/d/3r7i-mrz4) (condo characteristics) | Current at access | 2026-12-14 | Portal metadata lists no license; to verify | Public | Checking project parking | Check |
| Assessor commercial valuations | [Cook `csik-bsws`](https://datacatalog.cookcountyil.gov/d/csik-bsws) | 2021–25 | 2026-12-15 | Portal metadata lists no license; to verify | Public | Apartment values | Check |
| PTAXSIM property tax database | Cook County Assessor, [database file](https://ccao-data-public-us-east-1.s3.amazonaws.com/ptaxsim/ptaxsim-2025.0.0.db.bz2) and [project page](https://github.com/ccao-data/ptaxsim) | 2025.0.0 | 2026-12-14 | Not recorded; to verify | Public | Tract tax rates, lot model | Used |

## City permits used for ADUs

| Dataset | Source | Version / vintage | Access date | License / terms | Category | Used for | Status |
|---|---|---|---|---|---|---|---|
| Raleigh permits and zoning | [Permits](https://services.arcgis.com/v400IkDOw1ad7Yad/arcgis/rest/services/Building_Permits/FeatureServer/0), [zoning](https://maps.raleighnc.gov/arcgis/rest/services/Planning/Zoning/MapServer/0) | Through Dec 2026 | 2026-12-15 | Not recorded; to verify | Public | ADU estimate | Used |
| Durham permits and zoning | [City GIS](https://webgis.durhamnc.gov/server/rest/services/PublicServices/) | Through Dec 2026 | 2026-12-15 | Not recorded; to verify | Public | ADU estimate | Used |
| Portland permits, demolitions, zoning | [PortlandMaps](https://portlandmaps.com/arcgis/rest/services/Public/) | Through Dec 2026 | 2026-12-15 | Not recorded; to verify | Public | ADU estimate | Used |
| Minneapolis permits | [CCS_Permits](https://services.arcgis.com/afSMGVsC7QlRK1kZ/arcgis/rest/services/CCS_Permits/FeatureServer/0) | Through Dec 2026 | 2026-12-15 | Not recorded; to verify | Public | ADU estimate | Used |
| Bend permits | [Permit_Applications_Point](https://services5.arcgis.com/JisFYcK2mIVg9ueP/ArcGIS/rest/services/Permit_Applications_Point/FeatureServer/0) | Through Dec 2026 | 2026-12-15 | Not recorded; to verify | Public | ADU estimate | Used |
| Tacoma ADU permits | [City Accela permit layer](https://services3.arcgis.com/SCwJH1pD8WSn5T5y/arcgis/rest/services/Accela_Permit_Data_%28Tacoma%29_DEV/FeatureServer/0) | May 2019–April 2024 used | 2026-12-20 | Service lists no copyright or terms; to verify | Public | ADU estimate | Used |
| Boise new residential permits | [City Housing_OpenData layer](https://services1.arcgis.com/WHM6qC35aMtyAAlN/arcgis/rest/services/Housing_OpenData/FeatureServer/0) | 2021–25 used | 2026-12-20 | Service lists no copyright or terms; to verify | Public | ADU estimate | Used |
| Wake County, NC building permits | [County BuildingPermits layer](https://services1.arcgis.com/a7CWfuGP5ZnLYE7I/arcgis/rest/services/BuildingPermits/FeatureServer/0) | 2021–25 used | 2026-12-20 | Service lists no copyright or terms; to verify | Public | ADU estimate | Used |
| Seattle ADU and residential permits | [Attached ADUs](https://www.arcgis.com/home/item.html?id=b64a1cf17e0a4223a408e411a15029ae), [detached ADUs](https://www.arcgis.com/home/item.html?id=f59b69f4089448a68a0dedbd7dcf98a9), [other residential permits](https://services.arcgis.com/ZOyb2t4B0UYuYNYH/arcgis/rest/services/) | Through Dec 2026 | 2026-12-15 | ADU files: PDDL (public domain), per item page metadata. Others: to verify | Public | Completion timing in the ADU estimate; comparisons and new-home rates; not the existing-home buildout-rate fit | Used |
| Tempe ADU and building permits | [City ArcGIS](https://services.arcgis.com/lQySeXwbBg53XWDi/arcgis/rest/services/ADUPermits/FeatureServer/0) | 2025–26 | 2026-12-15 | Not recorded; to verify | Public | Descriptive comparison | Check |
| Austin ADU permits | [Austin `qsf3-fhnv`](https://data.austintexas.gov/d/qsf3-fhnv), "Accessory Dwelling Unit Building Permits Issued". Identified on December 21, 2026: the live dataset and the local file both have 3,244 rows | Through Dec 2026 | 2026-12-15 | Public domain, per portal metadata | Public | Completion timing in the ADU estimate; not the buildout-rate fit because ADU tagging changes after HOME Phase 1 | Used |
| Evanston ADU records | [Accela portal](https://aca-prod.accela.com/EVANSTON/Default.aspx) | 2021–26 | 2026-12-15 | Not recorded; to verify | Public | Descriptive only | Check |

## Missing Middle

| Dataset | Source | Version / vintage | Access date | License / terms | Category | Used for | Status |
|---|---|---|---|---|---|---|---|
| Portland demolition-linked site-years | [PortlandMaps demolitions](https://www.portlandmaps.com/od/rest/services/COP_OpenData_PlanningDevelopment/MapServer/126) and [permit processing](../prototypes/missing_middle/longitudinal.md) | Aug 2019–July 2026 comparison | Not recorded | Underlying city terms to verify | Team-created | Homes per replacement site in the earlier Illinois illustration; the statewide model does not read it | Check |
| Illinois statewide Missing Middle scenario inputs | Existing aggregate Illinois BPS/place, project-mix, feasibility, activity and completion files; selected files and fingerprints recorded in [`input_manifest.csv`](../prototypes/missing_middle/statewide/output/input_manifest.csv) | Mixed vintages; see manifest and source notes | Existing repository snapshots | Inherited from source datasets; review remains open | Team-created calculation | Conditional five-year permit and net-stock changes relative to the shared baseline | Used; underlying records and reuse terms not independently re-verified |

**Missing Middle in the market presets.** The market stage scales the selected model's central and range results by the observed Census BPS single-family multiplier (assumed to apply to all three channels). It reads only the committed `implied_scaled_summary.csv` and `policy_range.csv` and adds no new data source.

## California and historical

| Dataset | Source | Version / vintage | Access date | License / terms | Category | Used for | Status |
|---|---|---|---|---|---|---|---|
| HCD Annual Progress Report, Table A2 | [data.ca.gov](https://data.ca.gov/dataset/housing-element-annual-progress-report-apr-data-by-jurisdiction-and-year) | 2018– reporting years | 2026-10-18 | CC0, per portal metadata (checked December 21, 2026; an earlier note said not specified) | Public | Removing ADUs built with new homes from the California permits in the ADU estimate; completion checks, new-home ADU rate, older ADU models | Used |
| Southern California parcels and land use (SCAG) | [SCAG map service](https://maps.scag.ca.gov/scaggis/rest/services/LDX) | Current at access | 2026-11-11 | Not recorded; to verify | Public | Southern California permits in the pooled ADU estimate (2020–22); older California models | Used |
| Bay Area zoning | [Othering & Belonging Institute](https://github.com/OtheringBelonging/BayAreaZoning) | Repository at access | 2026-11-11 | MIT | Third-party | Bay Area permits in the pooled ADU estimate (2020–22); older California models | Used |
| Los Angeles permit counts | [LA `pi9x-tg5x`](https://data.lacity.org/d/pi9x-tg5x) | Current at access | Queried at run time | CC BY 4.0, per portal metadata | Public | Checking the APR ADU counts | Check |
| 1990 sewage disposal by tract | [IPUMS NHGIS](https://www.nhgis.org/) extract 28 (free account needed) | 1990 | 2026-11-13 | NHGIS terms; not redistributable | Third-party | Septic-tank test | Check |

## Other national

| Dataset | Source | Version / vintage | Access date | License / terms | Category | Used for | Status |
|---|---|---|---|---|---|---|---|
| Global ML Building Footprints | [Microsoft](https://github.com/microsoft/GlobalMLBuildingFootprints) | 2026-02-03 | 2026-10-01 | CDLA Permissive 2.0 | Third-party | Lot-size experiment, older CA features | Check |
| Smart Location Database v3 | [EPA](https://www.epa.gov/smartgrowth/smart-location-mapping) | Jan 2021 | 2026-11-11 | Public domain | Public | Checking the GTFS frequency build | Check |
| National Transit Database | [FTA](https://data.transportation.gov/) | 2022–24 | 2026-10-01 | Public domain | Public | Nothing beyond locating GTFS feeds | Unused |
| Annual NLCD land cover | [USGS](https://www.mrlc.gov/) | 2014, 2024 | 2026-10-01 | Public domain | Public | Open-land share in the fee model's demolition rates (land cover) | Used |

# Dataset Details

## Metadata and terms spot-check, December 16, 2026

Only the identifying, description and license fields of the following
metadata were examined, not the full metadata documents or underlying
records. The web-rendered portal pages did not expose usable terms text.

- [Illinois MyDec metadata](https://data.illinois.gov/api/views/it54-y4c6.json)
  labels the dataset `PUBLIC_DOMAIN`. This is the portal's label, not a
  separate legal determination or review of every downstream use condition.
- [Chicago building permit metadata](https://data.cityofchicago.org/api/views/ydr8-5enu.json)
  labels the license `SEE_TERMS_OF_USE`; the governing terms were not
  confirmed, so rights to reuse and redistribute are not established.
- [Cook residential characteristics metadata](https://datacatalog.cookcountyil.gov/api/views/x54s-btds.json)
  describes building-level records and notes that current-year records can be
  incomplete. No dataset-specific license was established from the portion
  inspected. Verify terms rather than assuming that a public portal grants
  unrestricted reuse.

These checks do not clear other datasets from the same providers. In
particular, terms for city permit and zoning services, GTFS feeds, the City
Clerk API, PTAXSIM and sources of committed extracts remain open.

## License metadata check, December 21, 2026

Only the name, license and attribution fields in each open-data portal's
metadata were read, not the terms of use. Chicago's zoning, permit and ADU
datasets point to "See Terms of Use". Most Cook County Assessor datasets list
no license; the 2020 parcel polygons are labeled public domain. Austin's ADU
permits are labeled public domain and Los Angeles permits CC BY 4.0. The Tacoma, Boise, Wake
County, Raleigh, Minneapolis, Bend, CMAP and RTA map layers list no copyright text. A
blank field is not permission to reuse the data.

## Cook Missing Middle source check, December 20, 2026

The Cook Assessor's [Residential Classification Examples page](https://www.cookcountyassessoril.gov/residential-examples)
was read for its displayed class descriptions. It describes class
2-11 as two to six residential apartments and class 2-12 as two to six
mixed-use apartments. The linked full classification schedule was not reviewed
in full. Selected field names and dataset descriptions were checked in the
Cook and Illinois portal metadata; only candidate-linked permit records were
queried, not the complete permit or transaction files. Complete data
dictionaries and governing reuse terms were not reviewed. MyDec identifies
the declarations as public-domain data in its portal metadata, while the Cook
portal's specific reuse terms remain unverified. These sources are used only
to produce a local verification queue and aggregate coverage tables in this
exploratory pass; they do not prove a side-by-side duplex or individual-unit
sale.

## ACS 5-year Summary File (2020–2024)

- **What it is:** Census Bureau survey estimates, pooled over five years, for every geography down to block group. Each estimate comes with a margin of error.
- **Format:** one pipe-delimited `.dat` file per table inside `5YRData.zip`, keyed by `GEO_ID` (tracts look like `1400000US17031010100`). Labels are in `data/docs/acs/ACS20245YR_Table_Shells.txt`.
- **Geography:** 2020 census tracts (3,265 in Illinois).
- **Tables used:**

| Table | Contents | Variables used | Use |
|---|---|---|---|
| B25024 | Units in structure | `_E001` total units; `_E002` 1-unit detached | Single-family stock, weights |
| B25034 | Year structure built | `_E001` total; `_E002` built 2020+; `_E003` 2010–19 | Weights for the ACS-new price; share built 2020+ |
| B25107 | Median value by year built (owner-occupied) | `_E002` built 2020+; `_E003` 2010–19 | Price tier 2 ("ACS new") |
| B25077 | Median value (owner-occupied) | `_E001` | Price tier 3 ("ACS all") |
| B25127 | Tenure × year built × units in structure | 1-unit cells for owners and renters, all vintages | Single-family stock; share of single-family built 2020+ and 2000–19 (validation) |
| B25044 | Tenure by vehicles available | `_E001`, `_E003`–`_E008`, `_E009`–`_E015` | Cars per household and renter household for the parking model; seven-city curve sensitivity |
| B25046 | Aggregate vehicles available by tenure | `_E001` all, `_E002` owner, `_E003` renter | Separate Indiana and Illinois household-vehicle parking explorations, divided by corresponding B25003 occupied households |

**Indiana household-vehicle exploration, December 19, 2026:** uses the existing
public Census ACS 2020-2024 table-based files, extracting B25003 and B25046 at
place and county levels. B25046 avoids the B25044 5+ category truncation.
Field labels and the numeric extracts were inspected, not the full ACS
methodology or questionnaire instructions. Public Census data are U.S.
government works; no new service or dependency is used. Household means are
not new-apartment parking-demand estimates, and no margins of error are
propagated. County fallbacks are labeled; unincorporated BPS areas use
whole-county means including incorporated places. See
[the exploration](../states/in/output/parking_vehicle_summary.md) and
[ordinance read levels](../states/PARKING_ORDINANCE_REREAD.md). No central model
or app reads the exploratory outputs.

**Illinois extension, December 20, 2026:** the same tables are extracted at
tract and county levels for `prototypes/parking_il/explore_vehicle_gap.R`.
It uses the native Illinois prepared inputs, retaining current-law exemptions
and economics; only 5+ buildings in tracts with <=10% non-driver commute share
receive a possible additional cut. About 10,608 of 10,628 eligible projected
homes use tract vehicle estimates; about 20 use county fallbacks. Numeric
extracts and repository descriptions were inspected, not the broader ACS
methodology/questionnaire or original constrained-builder studies.
[Results and limitations](../prototypes/parking_il/output/vehicle_gap_summary.md)
remain exploratory; the central model and app are unchanged.

- **Planned for ADUs:** B25032 (tenure × units in structure: owner vs. renter single-family homes), B25064 (median gross rent), B25075 (value brackets, i.e., the distribution of values within a tract).
- **Cleaning:** values below zero are Census sentinel codes for "not available" (for example `-666666666`) and become missing. Values at `2000001` are top-coded and kept as is.
- **Limitations:**
  - Margins of error are large in small tracts and are not yet carried through.
  - Home values are owner-reported.
  - Medians for recent vintages are often suppressed where few new homes exist.
  - Five-year pooling blurs timing: a "2024" estimate covers 2020–24.
  - For the parking curve check, "5 or more vehicles" is coded as five, and ACS margins of error are not propagated. Six reform cities use place geographies; Honolulu uses Honolulu County.

## Development fee estimates

The [fee pipeline](../prototypes/fees_il/README.md) weights values by 2021–25 building permits across 98 Illinois counties. Illinois transfer records supply 28,036 new sales and 713,814 resales after screening and county matching. The 2022–24 ACS public use files supply 412 recent and 24,000 older rentals. Census tract and PUMA boundaries link estimated apartment permit sites to local rents. The separate budget screen retains tract FHFA and ACS proxies. See [validation](../prototypes/fees_il/value_validation.md).

The 5.75% capitalization assumption comes from [Northmarq’s Chicago fourth quarter 2024 report](https://www.northmarq.com/sites/default/files/docs/NMMarketInsights_2024Q4_Chicago.pdf), reviewed in the highlights and investment sales section only. This is a published annual average for Chicago multifamily transactions, used statewide as a proxy. No transaction data are redistributed. The [evidence review](fee_cut_elasticity_and_implementation.md) records which sources were reviewed in full or in part. The fee schedule is hypothetical.

The former land-price sensitivity uses 4,909 vacant lot sales from the Illinois transfer records (2021–25), FHFA ZIP code house values and lot-size coefficients, FHFA price indexes, Census ZIP code median home values where FHFA has none, and the [Census ZIP code gazetteer](https://www.census.gov/geographies/reference-files/time-series/geo/gazetteer-files.html) (2024, public domain) for distances. `download_lots.R` requests no names, addresses or parcel numbers. Only area averages are published. See the [screens and limits](../prototypes/fees_il/README.md#pass-through-by-area).

## Building Permits Survey (BPS)

- **What it is:** monthly survey of local permit offices, reporting buildings, units, and construction value by structure size (1, 2, 3–4, 5+ units). Annual files impute for offices that didn't respond.
- **Files used:** `raw/bps/county/co{YYYY}a.txt` for 2020–2024. The header spans two rows plus a blank row. We read the units columns for 1, 2, 3–4, and 5+ (the imputed totals, not the "reported only" block).
- **Use:** county permits per 1,000 housing units per year, checked against county price-to-cost ratios.
- **State annual files (`raw/bps/state/st{YYYY}a.txt`, 1980–2025):** Illinois rows (state name is upper case before 1987), imputed unit totals for 1, 2, 3–4 and 5+ units. Used by the [market-environment presets](../prototypes/market_environment/README.md) to measure five-year building swings by type. Read; observed.
- **Limitations:**
  - It counts permits, not completions.
  - ADUs are not reported separately; they are usually folded into 1-unit permits or missing.
  - Imputation matters most for small rural places.
  - Place and county coverage depends on which permit offices exist.

## Census Address Count Listing Files

- **What it is:** housing-unit and group-quarters counts per census block, from the Census Bureau's Master Address File, released in periodic snapshots.
- **Format:** pipe-delimited, one file per state per snapshot: `STATE|COUNTY|TRACT|BLOCK|BLOCK_GEOID|TOTAL HOUSING UNITS|TOTAL GROUP QUARTERS`. The housing-unit column name uses a space in older files and an underscore in newer ones; the code handles both.
- **Use:** tract housing-unit change from the 2020-vintage file (June 2022 snapshot) to July 2026, summing blocks by the first 11 digits of `BLOCK_GEOID`.
- **Limitations:**
  - Counts change when an address enters the Master Address File, which reflects address-list maintenance and conversions, not just completions. Changes are about 2% even in tracts with almost no new construction.
  - The Illinois block count rises from 369,979 (2020 file) to 375,456 (2026 file), so some block geography changes after 2020. Summing to tracts is robust; block-level comparisons need care.
  - **Potential ADU use:** units added in blocks with no new single-family permits roughly indicate ADUs and conversions, including informal ones.

## FHFA land prices and land share (Davis, Larson, Oliner & Shui)

- **What it is:** residential land value and land's share of property value for single-family homes, by tract, ZIP code, county, metro, state, and nation.
  - Version 4.0 (June 2024). Underlying paper: FHFA Working Paper 19-01, published in the *Journal of Monetary Economics* (2021).
- **How FHFA built it:**
  - Source: about 21.4 million single-family appraisals submitted to Fannie Mae and Freddie Mac (Uniform Appraisal Dataset, Form 1004), 2012–2019, later extended through 2022.
  - **Land value = appraised home value − the appraiser's depreciated replacement cost of the structure** (the appraisal's "cost approach").
  - Only homes with an effective age of 15 years or less are used, where the cost approach is most reliable. Appraisals that look anchored to assessor values are dropped. Only appraisals whose cost source is Marshall & Swift or RSMeans are kept (about 6.7 million).
  - Values are standardized by regression to a fixed house, then **spatially interpolated by kriging** to all single-family parcels in CoreLogic's assessor file.
- **Workbook tabs:** a balanced annual panel (2012–2022) and a pooled cross-section (2012–2022 in **2015 dollars**) for each geography, plus standardization parameters by county.
- **Variables:**

| Variable | Meaning | Used? |
|---|---|---|
| Land value, ¼-acre lot, standardized | Land value adjusted to a quarter-acre lot | Carried along, for a later zoning-tax check |
| Land value per acre, as-is | Actual lots, no adjustment | No |
| **Land share of property value** | Total land value ÷ total property value in the area | Carried along (for teardown and redevelopment analysis) |
| **Lot size; interior sq ft** | Average actual lot and house size (cross-section only) | Lot-size analysis for ADU fit |
| **Property value, standardized** | Value of a **2,000 sq ft house, effective age 15, on a ¼-acre lot** | **Price tier 1 ("FHFA")** |
| Property value, as-is | Average actual property value | No |

- **Illinois coverage:** cross-section values for 2,124 of 3,123 Illinois tracts (2010 boundaries); 209 tracts in the balanced panel. After moving to 2020 tracts: 2,170 of 3,265.
  - Gaps concentrate in the city of Chicago and in rural tracts, where there are few conforming mortgages or appraisals.
- **Our processing:**
  1. Read the "Cross-Section Census Tracts" tab for Illinois. Zero-pad tract IDs to 11 digits. Treat zero or negative values as missing (one tract reports $0).
  2. Inflate 2015 dollars to 2024 with FHFA's annual **tract** price index (available for 1,693 of the 2,124 tracts). Fall back to the **county** index, then to the statewide median county appreciation (Jasper County has no county index).
  3. Move from 2010 to 2020 tracts with the relationship file, weighting by **land area**. Each variable is averaged only over pieces with data. A 2020 tract is kept only if at least 50% of its land area has data.
- **Limitations:**
  - **Experimental:** FHFA notes results are subject to change.
  - The "cost approach" depends on appraisers' structure-cost estimates.
  - Coverage favors mortgaged, conforming-loan homes, so it is weaker in low-value, cash-sale, and rural areas, which are exactly the data-poor places.
  - Kriging smooths across nearby tracts.
  - The 2015-dollar base plus HPI inflation assumes tract appreciation applies to the standardized house.
  - Area weighting is crude where a tract mixes residential and non-residential land.

## FHFA House Price Index

- **What it is:** repeat-sales house price indexes from Fannie Mae and Freddie Mac mortgage transactions; all-transactions and purchase-only versions; monthly, quarterly, and annual.
- **Files used:**
  - `annual/hpi_at_tract.csv`: columns `tract, state_abbr, year, annual_change, hpi, hpi1990, hpi2000`; `.` means missing. Tract IDs match the 2010-vintage FHFA land tracts.
  - `annual/hpi_at_county.xlsx`: header on row 6; columns `State, County, FIPS code, Year, Annual Change (%), HPI, …`.
- **Use:** the 2024/2015 ratio, to inflate FHFA land-price values.
- **Limitations:** tract indexes are missing where sales are thin (Illinois 2024: 2,112 of 2,637 tracts have a value). The all-transactions index includes refinance appraisals.

## QCEW (Quarterly Census of Employment and Wages)

- **What it is:** employment and wages from unemployment-insurance records, covering nearly all jobs, by county, industry, and ownership.
- **File used:** `2024_annual_singlefile.zip` (520 MB CSV, read in chunks).
- **Rows used:**
  - Industry `23` (construction), private ownership (`own_code 5`).
  - County rows (aggregation level 74) for Illinois.
  - State rows (aggregation level 54) for the 12 Midwest states.
- **Use:** county construction pay relative to the Midwest average scales the **labor share** (40%) of construction cost: `factor = 1 + 0.40 × (county pay / Midwest pay − 1)`.
- **Limitations:**
  - Suppressed counties show zero employment; we treat them as missing and use the Midwest average.
  - NAICS 23 includes non-residential and heavy construction, so it is a proxy for residential construction labor cost.
  - Workplace-based: wages are counted where people work, not where they live.

## Census geography

- **Cartographic tract boundaries (`cb_2024_us_tract_500k.zip`):** generalized 2024 tract polygons, used only for maps, projected to Illinois East State Plane (EPSG:3435).
- **2020↔2010 tract relationship file (`tab20_tract20_tract10_natl.txt`):** one row per piece where a 2020 tract and a 2010 tract overlap, with land and water area for each piece. Pipe-delimited, with a UTF-8 byte-order mark. We use `GEOID_TRACT_20`, `GEOID_TRACT_10`, `AREALAND_PART`, `AREALAND_TRACT_20`.

## Published parameters (not datasets)

These are single figures taken from publications. Except for the Missing Middle premium, they live in [`prototypes/cost_gap_il/assumptions.yml`](../prototypes/cost_gap_il/assumptions.yml) with ranges for sensitivity testing.

| Parameter | Value | Source |
|---|---|---|
| Midwest new single-family price per sq ft | $156.25 (2023 median) | Census Characteristics of New Housing, via Census June 2024 story |
| Construction share of sales price | 64.4% | NAHB Cost of Constructing a Home 2024 |
| Builder profit share | 11.0% | NAHB 2024 |
| Soft costs (overhead 5.7%, commission 2.8%, financing 1.5%, marketing 0.8%) | 10.8% of price | NAHB 2024 |
| Hard construction cost (derived) | $104/sq ft, 2024$ | 156.25 × 0.644, inflated ~3% |
| Extra cost per square foot, three to six homes (Missing Middle) | 5%, assumed; tested from 0% to 26% | A judgment informed by [Washington Commerce, 2024, p. 119](https://www.cityoflfp.gov/DocumentCenter/View/12104/Middle-Housing-User-Guide-11-07-2024-Update#page=119). [Berkeley’s Terner Center, 2024, Table 5](https://ternercenter.berkeley.edu/wp-content/uploads/2024/06/Missing-Middle-Development-Math-Final-June-2024.pdf#page=7) reports larger premiums. See the [evidence](../prototypes/missing_middle/statewide/implied.md#construction-evidence-and-sensitivity) |
| Average Midwest new-home size | 2,281 sq ft (2024) | LendingTree analysis of Census data (secondary source; replace with the Census table) |

**Caveat:** NAHB's survey covers a subset of its member builders and is not a representative sample. NAHB is also an industry group.

## Other downloaded data and exploratory use

- **Microsoft building footprints:** machine-learned building outlines, 2,415 US tiles keyed by quadkey in the 2026-02-03 snapshot. Geometry is GeoJSON inside CSV. The [ADU experiment](../prototypes/adu_uptake_benchmarks/output/footprint_challenge.md) combines these outlines with buffered 2024 TIGER road centerlines to estimate tract-level lot size and open space; it does not use Illinois parcel data for those predictors. Outlines may include ADUs built during the permit sample, individual imagery capture dates are unavailable, some attached structures are merged, and small garages are missed. Microsoft describes the data license as CDLA Permissive 2.0; the README's description, format, imagery and license sections were read, not the full documentation. The current download manifest can differ from the saved 2026 snapshot.
- **NLCD:** 30 m land cover (2014, 2024) and impervious surface (2024). Possible use: land conversion and developable area.
- **NTD:** transit stations, service, and ridership. Downloaded for the transit scenarios, but current transit areas are built from GTFS instead.
- **EPA Smart Location Database v3:** originally the transit-density measure; now only a check on the GTFS build. Unit is the 2010-vintage census block group. Key fields:
  - `D4C`: total transit trips per hour in the weekday evening peak (4–7 pm) on routes stopping within ¼ mile of the block-group boundary. `D4D` is `D4C` per square mile.
  - `D4A`: walking distance from the population-weighted centroid to the nearest stop. `D4B025` / `D4B050`: share of the block group within ¼ / ½ mile of a rail or BRT station.
  - **Handling rules:**
    - Build the GEOID from `STATEFP`+`COUNTYFP`+`TRACTCE`+`BLKGRPCE`. The CSV's `GEOID10`/`GEOID20` are written in scientific notation and have lost digits.
    - `-99999` means either no stop within the threshold or no usable GTFS feed. Read it as 0 only where an agency in the SLD's Appendix B covers the area.
    - Block groups are 2010 geography, so moving them to 2020 tracts needs a crosswalk.
  - **Illinois coverage:** usable D4C feeds for CTA, Pace, Metra, Champaign-Urbana MTD, Connect Transit (Bloomington-Normal), and Metro St. Louis (St. Clair County). Peoria County also has values, though no Peoria agency appears in Appendix B.
    - 56% of Illinois residents live in a block group with D4C > 0. In Cook County it is 90%.
    - No usable frequency data for 88 of 102 counties, including Springfield (Sangamon, which is listed in Appendix B but has no D4C values), Rockford (Winnebago, 1% of residents), Quad Cities (Rock Island), Madison County, Kendall, Kankakee, LaSalle, Decatur, and DeKalb. About 2.9 million people live in those 88 counties; Winnebago and Madison add more. Their frequency is unknown, not zero.
  - **Superseded for frequency** by current GTFS ([`prototypes/transit_frequency_il`](../prototypes/transit_frequency_il/README.md)). That build's `d4c_route_maxdir` reproduces SLD D4C (median ratio 1.00, log correlation 0.95), which shows the SLD counts each route in one direction. GTFS finds peak service for 1.1 million Illinois residents whose SLD D4C is missing. The SLD remains the source for its other measures (density, job access, walkability).
- **BLS CES, PPI, OEWS:** construction employment, material prices (lumber, metals), and occupational wages by metro. Possible use: cost trends and an alternative labor-cost index.
- **HUD–USPS vacancy:** requires a free HUD USER account, so it is a manual step (see `data/docs/usps_vacancy/MANUAL_STEP.md`).

## City permit extracts (ADUs)

- **Use.** The [pooled ADU model](adu_pooled_model.md) combines the original Bend, Durham, Minneapolis, Portland, Raleigh and Chicago pilot panels with Tacoma, Wake County, Boise and 296 California markets.
- **Frozen additions.** [pooled_donors.tsv.gz](../prototypes/adu_uptake_benchmarks/pooled_donors.tsv.gz) contains 18,541 tract-year rows with eligible homes, screened counts, phase, market and six ACS traits. OBI and SCAG identify the California regional screens (2020–22), Suburban identifies Tacoma, and Wake and Boise use 2021–25. Tacoma's snapshot uses five half-open policy-anniversary periods from May 1, 2019 through May 1, 2024; it contributes 341 screened permit events across 51 tracts (40 in phase 1, 62 in phase 2 and 239 in mature phases). The effective date was checked in an official-source search excerpt, not from a full reading of Ordinance 28576. The [benchmark guide](../prototypes/adu_uptake_benchmarks/README.md) describes the refresh process. No parcel IDs or individual permit records are in the snapshot.
- **Fetch:** [`prepare_inputs.py`](../prototypes/adu_uptake_benchmarks/prepare_inputs.py) pages through each service and checks the row count. Query metadata, including counts, is saved beside the extracts in `data/raw/adu_benchmarks/`.
- **Cleaning:** first observed ADU per site; projects paired with new houses are removed from the training counts. See the [benchmark notes](../prototypes/adu_uptake_benchmarks/README.md).
- **Limitations:** cities define ADU fields differently; some ADUs are found by searching permit descriptions; portals change over time, so a later download can differ.

## MyDec, Census microdata and assessor valuations (new-home values)

- **Use:** what recently built homes and apartments are worth. See the [analysis notes](../prototypes/new_construction_values_il/README.md), which give the screens in full.
- **Cleaning:** keep single-parcel, arm's-length sales; exclude related parties, partial interests, distressed and auction sales; only needed fields are requested, with no names.
- **Limitations:** filings are unverified; few large apartment sales are flagged as new; every regional 2–4 and 5–19 unit rent sample has fewer than 30 records.

## Chicago permits and zoning

- **Use:** transit building rates, demolition shares and parking built without a requirement.
- **Cleaning:** unit counts are read from permit text for 2021–23, when the city's unit field is empty. See the [transit notes](../prototypes/tod_il/README.md).
- **Limitations:** text-parsed counts are imperfect; smaller rezonings can be missed; Chicago behavior may not carry to other places.

## Other Illinois layers

- **GTFS, RTA layers:** [transit frequency](../prototypes/transit_frequency_il/README.md) and [Act coverage](../prototypes/parking_demand/README.md). Some feeds are stale.
- **Subsidized housing:** [fee notes](../prototypes/fees_il/README.md). Programs overlap, and coverage ends at different dates.

# Reproducibility gaps

Sources that the current download commands do not fetch in full. The Challenge asks for automated data acquisition, so these need a script or a documented manual step.

| Source | Gap |
|---|---|
| PTAXSIM database | Now automated (`download_data.py ptaxsim`, version 2025.0.0, read from the local database's metadata table). |
| California HCD Table A2 | Now automated (`download_data.py hcd_apr`, about 300 MB). The state updates this file. The December 18, 2026 version gave the same California ADU screen as the October 18 copy used for the estimate. |
| Portland ADU permits | Frozen copy of the city report, saved 2026-12-15 and trimmed to 11 columns, because the city's download needs an API key. Reuse terms not established. See [Rebuilding the estimates](REBUILD.md). |
| Austin and Seattle ADU permits | Now automated (`download_data.py austin_adu seattle_adu`). The Austin request leaves out applicant and contractor details. On December 21, 2026, fresh downloads reproduced the committed [completion timing file](../prototypes/adu_uptake_il/completion_cohorts.json) byte for byte, together with the saved Minneapolis and Portland files. |
| Baum-Snow and Han elasticities | Manual download from a Google Drive link on the author's page. |
| NHGIS 1990 extract | Needs an IPUMS account. Only the septic test uses it. |
| Evanston records | Portal has no bulk export. Descriptive use only. |
| `scripts/run.sh` | Starts the app snapshot. The ordered rebuild is `scripts/rebuild.sh`; see [Rebuilding the estimates](REBUILD.md). |
| RTA layers, FHFA land prices, extra TIGER files | Now automated (`rta_pop`, `fhfa_land`, `tiger_extra`). FHFA and TIGER downloads match the files used byte for byte; RTA layers are live services. |

# Candidates and rejected sources

| Source | State |
|---|---|
| HUD–USPS vacancy | Needs a free HUD USER login, so it is a manual step. Not fetched. |
| Wharton Residential Land Use Regulatory Index 2018 | Not downloaded. License to verify; Illinois coverage unchecked. |
| Lake and Peoria County parcels | Not downloaded. Would only be test counties. |
| National Zoning Atlas | No downloadable Illinois data found (2026-12-15; the atlas page refused the request). Website terms restrict reuse. |
| CMAP Land Use Inventory | Not downloaded. Existing land use, not zoning. |

# Cleaning and Preparation

**Portland replacement sites.** Group permits by lot and August–July year. Keep demolition-linked single-family sites with one to six primary homes. Compare 162 homes on 89 site-years before August 2021 with 603 on 199 afterward. The [Illinois illustration](../prototypes/missing_middle/illinois.md) transfers half the difference in homes per site. A lot active in two years can appear twice. The comparison cannot separate reform from changes in which sites redeveloped.

**Illinois statewide Missing Middle calculation.** The standalone workflow in
[`prototypes/missing_middle/statewide/`](../prototypes/missing_middle/statewide/README.md)
uses committed aggregate inputs and records their exact paths, sizes, row
counts, coverage notes and MD5 fingerprints in its generated manifest. It
reconciles one-unit permit opportunities to the shared baseline and applies
county site-category revisions before calculating planned-site switches and
additional projects. The local plan, selected project notes, aggregate input
rows, shared completion helper and baseline documentation were inspected for
this implementation; underlying public source records and all linked source
documents were not independently re-verified. Source provenance,
coverage conventions and downstream reuse terms remain subject to the source
notes above and human review.

The primary [Option B preparation](../prototypes/missing_middle/statewide/prepare_profit.R) uses the same local 2022–24 ACS microdata, 2021–25 sales, cached Chicago planned lots and the tract cost-gap output. It produces aggregate hedonic ratios, Chicago price points, Chicago lot capacity shares and county inputs for land and labor. The [Chicago cost curve](../prototypes/missing_middle/profitability/revised/cost_curve.csv) uses previously assembled permit reports. Only selected records, columns and notes were inspected. No new records were collected. See the [method](../prototypes/missing_middle/statewide/README.md) and [input fingerprints](../prototypes/missing_middle/statewide/output/profit_inputs.csv).

The earlier simplified calculation uses [three aggregate inputs](../prototypes/missing_middle/statewide/prepare_simple.R) rebuilt from existing local records. The ACS price ratio uses 2022–24 Illinois housing microdata, owner-occupied homes built since 2010 outside Chicago and household weights. The sales distribution uses 2021–25 screened class B Illinois filings in approximate December 2024 dollars. Lot fit uses the 9,632 mapped records with known land use in the existing Will, Kane and DuPage cache. See [primary input fingerprints](../prototypes/missing_middle/statewide/output/simple_inputs.csv). Only selected fields and existing project documentation were reviewed. No new data were collected.

The detailed model links the existing new-construction sales table to place reporting counties with [county_names.csv](../prototypes/missing_middle/statewide/county_names.csv). This lookup uses GEOID and NAME for STATEFP 17 from the local Census archive `data/raw/tiger/cb_2024_us_county_500k.zip`. The reader reconciles LaSalle and De Witt spellings against the sales table. Only selected fields were used. The [price transfer notes](../prototypes/missing_middle/statewide/README.md#how-county-prices-affect-switching) describe the minimum sample, pooled fallback and cost interpolation.

The step-by-step processing for each dataset is under its entry in "Dataset Details" above. Cross-cutting choices:

- **Geography:** the model unit is the 2020 census tract. Data on 2010 tracts is moved over by land-area weighting.
- **Dollars:** 2024 dollars. FHFA 2015-dollar values are inflated with FHFA's house price index.
- **Missing data:** price tiers are used in order (FHFA → ACS new → ACS all); the source for each tract is recorded in `price_source`. 59 Illinois tracts (0.4% of single-family homes) have no price.
- **Aggregation:** shares across tracts are aggregated (weighted by single-family stock), not averaged as tract-level percentages.

# Known Limitations

- Several sources are not aligned in time: ACS 2020–24, FHFA land 2012–22 inflated to 2024, QCEW 2024, Address Counts 2022–2026.
- FHFA land coverage is thinnest in the city of Chicago and rural downstate, so those tracts use the ACS tiers. The ACS-all tier agrees with FHFA at r = 0.83 (log price-to-cost ratio) and puts tracts in the same regime 70% of the time.
- Construction cost is a single Midwest figure adjusted only for local labor costs. The model's regime shares are sensitive to it (see the prototype README).
- ADUs are not separately visible in BPS or ACS. Permit-based and address-based measures each miss some informal units.

# Restricted, Sensitive, or Personal Data

- **Published aggregates:** ACS summary tables, BPS, FHFA, QCEW and Address
  Counts are published in aggregate form. FHFA land data and the house price
  index are tract-level aggregates; no individual appraisals are accessed.
  QCEW suppresses some cells. Address Counts are block counts, not address
  lists. Aggregation does not by itself establish zero small-cell or
  re-identification risk.
- **Public property-level records:** permits, sales and assessor records can
  contain addresses, parcel numbers or other identifying details. The
  new-construction values download selects parcel IDs and, for Cook commercial
  properties, addresses; the vacant-lot download does not request names,
  addresses or parcel numbers. Census PUMS is de-identified by Census, but
  residual disclosure risks and its applicable rules still require review.
- **Tracked extracts are exceptions to the raw-data exclusion.**
  `prototypes/parking_demand/chicago_rail_permits/data/` includes permit
  addresses and coordinates, parcel numbers and assessor addresses.
  `prototypes/fees_il/data/` includes project-level LIHTC addresses,
  coordinates and sponsor fields. These are small source-derived extracts,
  not the full datasets. `prototypes/tod_il/data/cook_ptaxsim_tract_tax_2025.csv`
  is an aggregate derived from PTAXSIM.
- **Not reviewed before publication:** the retained fields, small cells and
  possible links to individuals in these extracts, and whether their terms
  permit public redistribution. Do not treat all inputs as unrestricted. The
  analysis uses NHGIS under its own terms for an exploratory test; it is not
  redistributed. See [what was not checked](DISCLOSURES.md#what-was-not-checked).

## Suburban ADU donor screens (exploratory)

- Montgomery County, MD: [Residential Permit dataset `m88u-pqki`](https://data.montgomerycountymd.gov/d/m88u-pqki). Downloaded by `collect_suburb_donors.R` into gitignored `data/raw/adu_benchmarks/montgomery_md/`.
- Cary, NC: [Permit applications](https://data.townofcary.org/explore/dataset/permit-applications/), same script, `data/raw/adu_benchmarks/cary/`.
- Bellevue, WA: [city ADU permit layer](https://services1.arcgis.com/EYzEZbDhXZjURPbP/arcgis/rest/services/Bellevue_Permit_Data_ADU/FeatureServer/0), `collect_wa_suburbs.R`. Screened but not used in the estimate. Tacoma, from the same script, is used and is listed in the inventory.
- Denominators: ACS 2024 5-year B25024 (1-unit homes), bulk zip.
- Policy dates: see `docs/adu_policy_documentation.md`; many are from partial or secondary reads and are flagged there.

## Missing Middle eligibility checks

The [Chicago check](../prototypes/missing_middle/chicago_eligibility.R) reuses the Chicago permit, lot and zoning inputs from the transit analysis. The [Naperville check](../prototypes/missing_middle/naperville_eligibility.py) queries city [building permits](https://services1.arcgis.com/rXJ6QApc2sOtl1Pd/arcgis/rest/services/Building_Permits_View/FeatureServer/0) and [parcel and address data](https://services1.arcgis.com/rXJ6QApc2sOtl1Pd/arcgis/rest/services/YourPlace_Parcels/FeatureServer) for permits issued in 2021–25, matched to current zoning. The live records can change. No individual address records ship with the app. See [assumptions and limitations](../prototypes/missing_middle/suburban_eligibility.md). These checks inform the 75% assumption and are optional for rebuilding the model.
