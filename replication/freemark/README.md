# Chicago transit zoning and housing permits

This is an independent reconstruction of the permit analysis in [Freemark (2019), "Upzoning Chicago," Table 5](https://yonahfreemark.com/wp-content/uploads/2019/01/Freemark-Upzoning-Chicago.pdf). It has three parts:

1. A closer match to the article's geography and design.
2. An extension of the same comparison through 2025, to test whether the response simply took longer than the article's 2–3 year windows.
3. A review of methodological and conceptual problems, and of what this evidence can and cannot tell the Illinois transit-oriented density scenario.

The outcome is **newly permitted homes** from City of Chicago new-construction permits. Completions and property prices are not analyzed. **No statewide model input was changed.** The Illinois TOD model ([prototypes/tod_il](../../prototypes/tod_il/README.md)) does not use these estimates. The evidence enters only the narrative in [docs/transit_policy_and_evidence.md](../../docs/transit_policy_and_evidence.md) and the timing discussion in [docs/transit_response_timing.md](../../docs/transit_response_timing.md).

**Source status.** The article PDF (32 pages) was read. Its online supplementary appendix (A–G) was **not** read, because it is not on the author's site and the journal copy was not accessed. The appendix contains the ordinance details (Appendix A) and covariate tables. The 2013, 2015, 2019 and 2022 ordinances were **not** reread for this pass. The policy timeline below is taken from the repository's ordinance summary in [docs/chicago_transit_parking_did.md](../../docs/chicago_transit_parking_did.md).

## Background: what Chicago changed

Chicago's 2013 and 2015 transit-served location ordinances applied only to land zoned Business (B), Commercial (C), Downtown (D) or Manufacturing (M) near CTA and Metra rail stations. Land zoned only for residential use (RS, RT, RM) was excluded. Freemark's Table 1 describes two kinds of benefit:

* **Density classes** are B, C and D districts with a floor area ratio (FAR) of 3, written with a "-3" suffix such as B3-3. They gained a small FAR bonus (3 → 3.5 in 2013, up to 4 with affordable units in 2015), 33–50% more allowed homes, and lower parking minimums. About 0.5 square miles of land per ring had this benefit.
* **Parking classes** are all other B/C/D/M land. They gained only lower parking minimums. About 4.5–8 square miles per ring were in this group.

The rings, measured from station entrances, are:

| Ring | Distance rule | Eligible from |
|---|---|---|
| 1 | Within 600 ft, or 1,200 ft on a Pedestrian Street | Sep 11, 2013 |
| 2 | The rest of the land within 1,320 ft, or 2,640 ft on a Pedestrian Street | Sep 24, 2015 |
| 3 | The rest of the eligible land within 2,640 ft ("outside comparison area") | Jul 21, 2022, under the Connected Communities Ordinance (CCO) |

Freemark compares ring 1 with ring 2 around 2013, ending when ring 2 became eligible in September 2015. He compares ring 2 with ring 3 around 2015, ending in June 2018. The data are district-level panels of permitted units.

## Summary of findings

**1. Matching the article.** Measuring distance from station platforms rather than single station points moves the reconstruction closer to Table 5. For example, model 7 (2015, density classes only) is +5.5 units per district-year against the published +6.5. The 2013 models remain noisy and of the wrong sign. The article's sample sizes (616/541 and 774/669 observations) cannot come from a balanced panel and could not be reproduced. The exact unit of observation therefore remains unknown.

**2. A longer window does not reveal a delayed response.** Ring 3 stayed untreated until July 2022. That gives a seven-year comparison for the 2015 expansion and a nine-year comparison for the 2013 rings. Normalized by land area, ring 2 permitted 3.9 times ring 3's rate before 2013 and 3.2 times after its 2015 eligibility. If the 2015 law had a lagged effect, that ratio should have risen in later years. It did not. The proportional estimate over 2015–22 is +43%, with a 95% interval from −68% to +532%. This is no evidence of an effect, but the data cannot rule out a large one either.

Ring 1 (eligible from 2013) did rise strongly relative to ring 3. However, in 2013–14 ring 2 rose by a similar amount while it was not yet eligible. Ring 1 also kept gaining on ring 2 after 2015, when the two had identical rules. Both patterns point to a near-station building boom after the recession rather than to the ordinance.

**3. Relevance.** This evidence answers a narrower question than the Handbook's TOD scenario. It concerns a modest bonus on commercial and industrial land, most of which received parking relief only. The data allow effects from roughly zero to several hundred percent. Positive local differences can reflect development moving between rings rather than net additions. The study supports caution about fast responses to small incentives. It should not calibrate the size or timing of a statewide residential upzoning near transit.

## Part 1. Matching the original article

### What changed in this pass

1. **Distance from platforms, not station points.** The ordinances measure from station *entrances*. The earlier reconstruction used one GTFS point per station. Entrances sit along a platform: CTA platforms are roughly 480–600 ft long, and subway stations often have entrances at both ends. Historical entrance locations were not available. A query of OpenStreetMap entrances failed because the public Overpass servers were overloaded. Each station is now approximated by its GTFS point plus the CTA or Metra track (from GTFS `shapes.txt`) within 300 ft of it (`half_platform` in [build.R](build.R)). This is an assumption calibrated to Table 2. With 0, 200, 300 and 400 ft, ring 1 parking-class land is 2.85, 3.71, 4.10 and 4.49 sq mi, against Table 2's 4.51. The 300-ft value was chosen because it is the midpoint of typical platform length. The 400-ft value overshoots density-class land (0.72 vs 0.53).
2. **Re-issued permits.** Six large projects had the same address and unit count permitted twice, 1.6 to 3 years apart. One example is 287 units at 1221 W Washington Blvd in 2022 and again in 2025. The duplicate window for the same address and unit count was widened from 540 days to four years. This does not change the article-window estimates. It removes about 900 double-counted units from 2018 onward. As a result, 2024–25 parsed units in the eligible sample (1,427 and 1,429) now track the city's own unit-change field (1,493 and 1,432) more closely.
3. **District-level geography check** ([areas_by_district.csv](areas_by_district.csv)). This compares each district's eligible land with Table 2.

Pedestrian-street frontage was also tested. The pedestrian-street layer consists of street right-of-way polygons with a median width of about 65 ft. Most permit points on those streets fall inside the polygon itself: 524 permits lie within 20 ft of it, against 10–22 in each further 20-ft band out to 300 ft. So the 40-ft point buffer captures frontage permits. Widening the area check's frontage strip to a 125–165 ft lot depth changes ring 1 by only 0.1–0.2 sq mi. It was left at 40 ft.

### Table 5 comparison

Units are permitted homes per district per year. Heteroskedasticity-robust standard errors are in parentheses, as in the article.

| Model | Reform and classes | Published | Earlier reconstruction (station points) | This reconstruction (platforms) | Quarterly version |
|---|---|---:|---:|---:|---:|
| 2 | 2013, density + parking | 0.33 (6.80) | −48.7 (39.2) | −21.7 (27.8) | −4.7 (7.7) |
| 3 | 2013, density | −0.92 (0.82) | −3.9 (3.6) | +2.5 (3.7) | +0.7 (0.9) |
| 6 | 2015, density + parking | 24.9 (13.6) | 69.7 (51.0) | 42.5 (43.8) | 11.9 (9.5) |
| 7 | 2015, density | 6.46 (5.55) | 10.2 (11.1) | 5.5 (10.4) | 1.5 (3.7) |

All eight models and the alternative specifications are in [estimates.csv](estimates.csv). Excluding the Central district, the combined models become −11.4 (2013) and +9.4 (2015). Large downtown towers therefore drive most of the gap from the published values. The published standard errors on the combined models (6.8 and 13.6) are much smaller than ours (28–44). The published panel must have been less dominated by single large projects, or more finely divided.

### Why the sample size cannot be matched

Equation 2 describes sums of permitted units by treatment group, district and year. A balanced annual panel of 16 districts and 2 groups has 160 rows over the 2010–15 window and 256 over 2010–18. The article reports 616 and 774 observations for models 1 and 5, and 541 and 669 for the trend models. The following were tested against the reconstructed data:

| Candidate unit | 2013 window | 2015 window |
|---|---:|---:|
| Published | 616 / 541 | 774 / 669 |
| Every new-construction permit, including non-residential | 570 | 1,446 |
| Permits with a positive unit count | 119 | 532 |
| Non-empty district × ring × month cells | 352 | 785 |
| Non-empty district × ring × quarter cells | 224 | 458 |
| Balanced quarterly panel | 608 | 960 |

None fits both windows. Two features of the published table are informative.

* Models 1 and 2 have the same point estimate (0.329) despite different N. Adding district trends leaves a difference-in-differences estimate unchanged only when the panel is balanced. That suggests the 75 dropped rows carried no information, for example empty cells or singletons dropped by the software.
* Models 5 and 6 differ (27.7 vs 24.9), so the second window was not balanced.

In the earlier station-point sample, a permit-level regression in the first window gave standard errors close to the published ones (7.2 and 6.4). Its point estimate did not match, however (−6.3), and the second window does not fit. The unit of observation remains unresolved. The supplementary appendix may settle it.

### Geography check against Table 2

| Class, ring | Reconstruction, polygon sq mi | Table 2, parcel sq mi |
|---|---:|---:|
| Density, 1 / 2 / 3 | 0.67 / 0.75 / 0.91 | 0.53 / 0.53 / 0.61 |
| Parking, 1 / 2 / 3 | 4.12 / 6.00 / 10.70 | 4.51 / 4.75 / 8.20 |

Zoning polygons include alleys and other land outside tax lots. In rings 2 and 3 the published parcel area is a steady 0.67–0.79 of our polygon area. Whole-district totals show the same ratio: Table 2's 177.6 sq mi for the city is about three-quarters of the polygon area. Two gaps remain:

* **Downtown, ring 1.** Table 2 has 1.59 sq mi of eligible land within ring 1 in the Central Area. We have 0.72. The Central Area's rings 2 and 3 match well (0.64 and 0.54 against 0.62 and 0.51). Planned developments (PDs) cover 0.4 sq mi of ring 1 downtown and are excluded here. Freemark may have assigned some PD or downtown land differently, or used more entrances downtown. This cannot be resolved without Appendix A.
* **District grouping.** Freemark used 16 Department of Planning and Development districts. No such map is published on the city portal; the "historical planning districts" file has 7 districts. Our 77-to-16 community-area grouping ([build.R](build.R)) is approximate. Using a parcel-to-polygon ratio of about 0.75 as the yardstick, Far Southwest is much too large (ratio 0.40). Bronzeville (1.16) and Central (1.13) are too small. District groups enter only the fixed effects and clustering, so this mainly affects precision.

## Part 2. Extension through 2025: did the response just take longer?

### Design

[estimate_long.R](estimate_long.R) builds a panel of 16 districts × 3 rings × 15 annual periods. Each period runs from September 15 to September 14, so the 2013 and 2015 votes fall at the start of periods 2013 and 2015. The panel covers September 2010 to September 2025. Eligibility is fixed by the November 2012 zoning map, so later rezonings are treated as outcomes, not as changes in exposure.

* **Comparison group.** Ring 3 stays untreated through period 2021, which ends September 14, 2022, eight weeks after the CCO took effect. Ring 1 therefore has nine treated years and ring 2 has seven. Periods 2022–24 compare rings that are all eligible and are reported separately.
* **Specification.** The event-study regression includes ring-by-period coefficients for rings 1 and 2 relative to period 2012. It has district×ring and **district×period** fixed effects. District×period effects absorb any neighborhood boom, such as the West Loop, so each comparison is between rings within the same district and year. Freemark used separate district and year effects with district trends. Results are given both in levels (OLS) and proportionally (Poisson pseudo-maximum likelihood). The Poisson version handles the fact that ring 3 has about twice ring 2's land. With levels, a citywide boom mechanically adds more units to the bigger ring. Standard errors are clustered by district.
* **Outputs.** Pooled estimates are averages of the yearly coefficients ([long_pooled.csv](long_pooled.csv)). Yearly coefficients are in [long_event.csv](long_event.csv), pre-trend tests in [long_pretrends.csv](long_pretrends.csv), and counts in [long_counts.csv](long_counts.csv).

### The simplest view: permits per square mile of eligible land

From [long_rates.csv](long_rates.csv). Each cell gives permitted homes per square mile per year, with the ratio to ring 3 in parentheses.

| Era | Ring 1 (2013 law) | Ring 2 (2015 law) | Ring 3 (CCO 2022) |
|---|---:|---:|---:|
| 2010–12, nothing eligible | 7 (0.33) | 78 (3.90) | 20 |
| 2013–14, ring 1 only | 74 (2.28) | 175 (5.39) | 32 |
| 2015–21, rings 1–2 | 267 (3.81) | 227 (3.23) | 70 |
| 2022–24, all rings, after CCO | 96 (1.20) | 65 (0.81) | 80 |

Here is how to read the ring 2 column. Before 2013, ring 2 permitted 3.9 times as many homes per square mile as ring 3. If the 2015 law raised building in ring 2, that ratio should have climbed after 2015, and climbed further each year if the effect was lagged. Instead it fell to 3.2 over 2015–21.

The yearly Poisson coefficients for ring 2 tell the same story. They are −0.3 in 2010 and 1.0–1.2 in 2011–14, before eligibility, and between −0.4 and +1.2 in each year from 2015 to 2021. There is no upward drift in years 4–7. The pooled proportional estimate is:

* 2015–22: +43% (95% CI −68% to +532%).
* First five years, 2015–19: +35% (−73% to +567%).

The intervals are very wide because a handful of 100–400 unit buildings decide each district-year.

Ring 1 looks different. Its rate rose from 7 to 267 per square mile, and its ratio to ring 3 from 0.33 to 3.81. In levels, ring 1 gained 54 homes per district-year over ring 3 in 2013–22 (95% CI −1 to 109), about 860 a year citywide. Three checks argue against reading this as the 2013 law's effect:

* **Placebo.** In 2013–14 only ring 1 was eligible. Yet ring 2 rose relative to ring 3 by about as much: +38 per district-year (SE 45) against ring 1's +30 (SE 26).
* **Identical rules after 2015.** From September 2015 rings 1 and 2 were legally the same. Ring 1's rate nevertheless went from 0.42 times ring 2's (2013–14) to 1.18 times (2015–21) and 1.48 times (2022–24). A pure policy effect cannot keep widening a gap between areas with identical rules. Two explanations remain: demand concentrated closest to stations, or a pipeline of projects started under the 2013 law.
* **Tiny base.** Ring 1 permitted only 94 homes in 2010–12 across 4.8 square miles. The Poisson estimate of +1,988% is mostly a ratio against a near-zero recession base.

Pre-trend tests on the main specifications do not reject parallel trends (OLS p = 0.48; Poisson p = 0.44), but they have little power. Poisson versions limited to the density or parking classes alone are unreliable, because many pre-period cells are zero.

### After the 2022 Connected Communities Ordinance

Ring 3 became eligible in July 2022. Its rate went from 70 to 80 per square mile while rings 1 and 2 fell by about 65–70%. That pattern fits a CCO effect on ring 3. It also fits several other changes:

* the 2023 interest-rate shock, which hit high-rise projects in the core hardest;
* the 2021 Affordable Requirements Ordinance changes;
* a few large ring-3 projects, including 384 units at 410 N Elizabeth and 308 at 220 N Ada.

The CCO also capped parking near rail in B, C and D zones in every ring. The 2025 zero-parking ordinance adds a further change. With three years and no untreated ring, these are descriptive only. This is a natural next test, though like the earlier laws it excludes RS and RT land.

### Other confounders over the long window

* **2016 Neighborhood Opportunity Bonus.** Freemark notes it expanded density beyond the ordinances. It applies mostly downtown and in the Near West Side.
* **2019 TOD ordinance.** It added some bus corridors, which can place parts of ring 3 in a transit-served location before 2022.
* **2020–21 pandemic.**
* **Pipeline effects.** Rezonings and planned developments that the incentives may have encouraged appear here as outcomes, located by their 2012 zoning.

## Part 3. Methodological and conceptual issues

### Issues with the design itself

1. **Levels across rings of different size.** Freemark's 2015 comparison sets ring 2 (5.3 sq mi of parcels) against ring 3 (8.8 sq mi). In levels, a citywide boom adds more units to the larger ring even with no policy, which biases the difference-in-differences downward. The 2013 comparison has two rings of similar size (5.0 vs 5.3), so it avoids this. Per-area rates or Poisson models fix it.
2. **Distance-based controls during a transit-proximity boom.** Every comparison uses land farther from a station as the control. The 2013–18 Chicago boom was concentrated near transit and downtown. The placebo above shows the closer ring rising even before it was treated, which violates parallel trends in a way that inflates near-station effects.
3. **Relocation, not net supply.** A positive ring 1 versus ring 2 difference can come from projects moving inward from rings 2 and 3. That would be a gain in location, not in citywide homes. The Handbook asks for statewide stock growth. Even a clean local estimate is an upper bound on the net addition. [Kestelman (2025)](https://www.jchs.harvard.edu/research-areas/working-papers/effects-transit-oriented-incentive-programs-evidence-los-angeles) reports this pattern for Los Angeles (read secondhand via [docs/transit_response_timing.md](../../docs/transit_response_timing.md)).
4. **Very few effective units.** The clusters are 16 districts, but a few dozen large projects drive the result. Downtown alone supplies most units. Cluster-robust standard errors with 16 clusters can be too small, and no wild bootstrap was run because the R package is not installed. The intervals above should be read as optimistic.
5. **Outcome measurement.** Unit counts are parsed from free-text descriptions. Duplicates are removed by address and date rules. Permits are not completions. In 2024–25 the parsed totals track the city's unit-change field within about 5%. Earlier years cannot be validated this way.
6. **Was the treatment as-of-right?** Freemark's Table 1 describes the benefits as as-of-right, with no required parking at all in 2015. The repository's reading of the 2015 and 2019 ordinances ([docs/chicago_transit_parking_did.md](../../docs/chicago_transit_parking_did.md)) is that only a 50% parking reduction was by right. Deeper reductions needed a special use, a Type 1 rezoning or a PD. If the repository reading is right, the effective by-right treatment was smaller than Table 1 implies, and some uptake ran through site rezonings that eligibility by 2012 zoning cannot see. This discrepancy is unresolved, because neither the appendix nor the ordinances were reread.

### Is it informing the Illinois TOD scenario?

The [Handbook's](../../project%20rules/Participant%20Handbook.md) scenario 3 asks for higher allowed residential density near major transit. The repository's proposal allows apartments by right on **low-density residential land**, with a minimum lot area per home of 1,000 or 400 square feet ([docs/transit_policy_and_evidence.md](../../docs/transit_policy_and_evidence.md)). The Chicago reforms differ on every margin that matters:

| | Chicago 2013/2015 | Illinois TOD scenario |
|---|---|---|
| Land | B/C/D/M only; residential-only land excluded | Mainly RS/RT-type residential land |
| Extra legal homes | 33–50%, on about 0.5 sq mi per ring; elsewhere parking only | 2.5–6× on lots now limited to one or two homes |
| Approval path | Partly discretionary (disputed, see issue 6) | By right |
| Market | Post-recession recovery, then a downtown tower boom | Statewide, mostly weaker markets |
| Measured | Local differences between rings | Statewide net additions over five years |

What the evidence can tell policymakers:

* Small FAR and parking incentives on commercial corridors did not produce a detectable, robust rise in permits in Chicago, even seven years out for the 2015 expansion.
* The extension gives no support to a "the response just took longer" reading. It also shows that the data are too noisy to bound the effect.

What it cannot tell them:

* How many homes follow legalizing apartments on single-family home lots near transit.
* Whether local gains are net new homes statewide.
* Anything about completions.

For the current model, this means three things:

1. It is right that [prototypes/tod_il](../../prototypes/tod_il/README.md) does not calibrate to these estimates.
2. [docs/transit_response_timing.md](../../docs/transit_response_timing.md) cites Freemark as "the best local warning about slow uptake." That should be read more narrowly. The long window shows no response arriving late for the 2015 ring. The study is better evidence that small incentives on non-residential land produce little, than evidence about timing.
3. The weak-response sensitivity in the TOD scenario remains appropriate.

## Reconstruction choices

* **Eligibility.** Use November 2012 city zoning at the geocoded permit point. B/C/D districts ending in -3 are density classes; other B/C/D/M districts are parking classes. Planned developments and residential districts are excluded. Later spot rezonings are not used to assign eligibility.
* **Distances.** Measure in Illinois East state plane feet from CTA and Metra stations in the repository's November 2026 GTFS snapshot. Omit CTA Cermak-McCormick and Damen Green, which opened in 2015 and 2024. Each station is approximated by its point plus the track within 300 ft. Station locations and service changed over time.
* **Pedestrian streets.** The current pedestrian-street polygons, buffered by 40 ft, approximate frontage. Pedestrian streets designated after 2013 are included, which may slightly enlarge rings 1 and 2.
* **Rings and windows.** Ring definitions are as in the background table. Compare ring 1 with ring 2 from Dec 16, 2010 through Sep 23, 2015, around Sep 11, 2013. Compare ring 2 with ring 3 from Dec 16, 2010 through June 30, 2018, around Sep 24, 2015.
* **Permits.** Use issue dates and parse new-construction descriptions. Drop revisions and records without a positive unit count. Treat the same address and unit count within four years as a single permit. Suppress adjacent foundation and superstructure stages at the same site within 540 days. This can merge separate buildings at one address.
* **Districts.** Group the 77 community areas into 16 approximate districts in [build.R](build.R). Include zero cells, district and period effects, and district trends except in models 1 and 5. Periods run from the policy anniversary in 365.25-day steps, and fragments shorter than half a period merge with their neighbor. The script checks every coefficient against the direct difference of means.
* **Outputs.** [annual.csv](annual.csv) contains calendar-year counts through 2025 by ring and class.

## Reproduce

From this directory, with R packages sf, data.table, stringr and fixest, curl, unzip, and the CTA and Metra GTFS archives under `data/raw/gtfs/2026-11-11` in the repository, run:

```sh
bash fetch.sh
Rscript -e 'source("build.R"); source("area.R")'
Rscript estimate.R
Rscript estimate_long.R
```

City dataset identifiers and queries are in [fetch.sh](fetch.sh). Downloads and intermediate data stay in the ignored `cache/`. City permit records can change with revisions, so a fresh download may differ slightly. The scripts use data.table, for consistency with the original scripts in this folder.
