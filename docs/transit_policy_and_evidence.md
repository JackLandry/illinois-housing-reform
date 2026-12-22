# What the Illinois transit scenario would change

The [Participant Handbook, scenario 3](../project%20rules/Participant%20Handbook.md#the-five-scenarios) calls for additional residential capacity near major transit through greater height or floor area ratio (FAR). Teams choose the transit definition and justify distances. Parking relief is optional. The two-to-six-home rule and three-story language belong to the separate missing-middle scenario.

## Proposed policy language

Illinois would allow apartments by right on eligible low-density residential land near transit. A compliant project could proceed without a site-specific rezoning. Retain more permissive local rules. Increase both allowable floor area and the number of legal homes, since loosening just one can leave the other binding. Keep existing parking rules in the baseline and add no separate parking effect.

| State minimum allowance | Moderate | Stronger |
|---|---:|---:|
| Floor area ratio | 1.2 | 2.0 |
| Lot area required per home | 1,000 sq ft | 400 sq ft |
| Maximum floor area on a 3,125 sq ft lot under these allowances | 3,750 sq ft | 6,250 sq ft |
| Whole homes under the lot-area rule on that lot | 3 | 7 |

These are proposed policy packages anchored to RT-4 and RM-5 in the [Chicago calibration table](../prototypes/tod_il/data/chicago_density_limits.csv). FAR is total counted floor area divided by lot area. The stronger example leaves about 893 gross square feet per home if all seven fit. Circulation, setbacks, height and construction costs can change feasibility. The story labels are illustrations. The policy uses the handbook’s FAR option without specifying a statewide story count.

**What was actually estimated.** The [statewide results](../prototypes/tod_il/output/block_projection_summary.md) use observed Chicago building rates grouped by lot area per home. The moderate comparison pools 1,000–1,350 and the stronger pools 400–700. The model does not isolate the effect of raising FAR, simulate a building envelope or verify that all allowed homes fit. Attaching these FAR values clarifies the intended policy without adding a second production effect.

Chicago uses 2016 RS and RT zoning. The stronger case also raises capacity on RT sites already in the moderate group. Outside Chicago the model screens populated blocks using 75% of land divided by existing homes and excludes values below 2,500 square feet per home in both cases. This misses some moderately dense sites that could benefit from the stronger policy. The [six maps](../prototypes/tod_il/output/cook_zoning_comparison.md) are validation only.

**Transit.** The current [GTFS screen](../prototypes/parking_demand/README.md#people-over-parking-act-coverage-rebuilt-from-gtfs-2026-11-13) approximates Illinois parking-policy geography. It gives rail stations including Amtrak and qualifying bus-route crossings a half mile, and frequent bus corridors an eighth mile. This gives a larger walking area to stations and potential transfer points and a narrower one along continuous routes. Distances are straight-line. Four departures in one direction in one peak clock hour can qualify. This does not guarantee regular service. A route crossing need not be a usable transfer. A narrower station-and-verified-transfer case would test how much the result depends on this definition.

## Why the boundary correction mattered

Run `Rscript prototypes/tod_il/audit_boundary.R` after the block fit. It writes the local tract breakdown in `prototypes/tod_il/output/boundary_tracts.csv`. A tract used to be classified as Chicago if any qualifying Chicago zoning piece exceeded 50 square meters there. The old screen applied that decision to every block in the tract. The audit groups tracts by all 2020 Census blocks, then counts only eligible blocks that changed classification. It holds the fitted rates fixed.

| Tract composition | Tracts | Eligible blocks affected | Net moderate gain with former density cutoff | With interpolation |
|---|---:|---:|---:|---:|
| No Chicago blocks | 13 | 656 | +130.3 | +116.4 |
| Mixed | 4 | 205 | +30.6 | +29.7 |
| Entirely Chicago | 2 | 13 | −6.6 | −5.9 |
| Total | 19 | 874 | +154.4 | +140.2 |

In Oak Park tract 17031812200 the Chicago zoning layer overlapped about 1,206 square meters, roughly 0.30 acre. None of its 123 blocks was in Chicago. That overlap excluded 274 eligible acres across 101 blocks. Restoring them adds 20.5 modeled net permits under the former cutoff. The audit establishes the scale of the overlap, without resolving why the two geographic files disagree.

## What Chicago’s historical evidence can tell us

[Freemark (2019), Tables 1 and 5](https://yonahfreemark.com/wp-content/uploads/2019/01/Freemark-Upzoning-Chicago.pdf) examined the 2013 and 2015 reforms. Residential-only zones were outside the analysis. Some eligible properties received parking relief alone. Density-eligible sites already permitted relatively intensive development. Property transaction prices rose on affected land. The density-specific permit comparisons were inconclusive. The author reports weak positive evidence pooling parking and density classes in 2015. The first comparison ends in September 2015 when the comparison group gained eligibility. The second ends in June 2018. Neither is a clean five-year estimate of opening residential streets to apartments.

[Our reconstruction](../replication/freemark/README.md) extends the comparison through 2025. The outer ring stayed ineligible until the July 2022 Connected Communities Ordinance, so the 2015 expansion can be followed for seven years. Its permit rate per square mile did not rise relative to the untreated ring: 3.9 times that ring's rate before 2013 and 3.2 times after 2015. The proportional estimate is +43%, with a 95% interval of −68% to +532%, so a large effect cannot be ruled out. The 2013 ring did rise sharply. In 2013–14, however, the not-yet-eligible 2015 ring rose about as much. That points to a near-station boom rather than the ordinance. The reconstruction could not reproduce the article's sample sizes, and its geography only approximates the article's Table 2. The evidence does not calibrate the Illinois scenario. It supports caution that small incentives on commercial land produce little within five years.

[The UCLA Lewis Center review, pp. 13–14](https://escholarship.org/content/qt5d00z61m/qt5d00z61m_noSplash_2f9309175eb6c1375a544dc12b3ae1e6.pdf?t=qookug#page=13) cautions against treating higher property values as evidence that completed homes raised rents. For our question the bigger limits are the affected districts, short follow-up, and difficulty distinguishing additional permits from the timing or location of development.

[Chicago’s equitable TOD plan, Appendix](https://elevatedchicago.org/wp-content/uploads/2022/05/ETOD-Full-Policy-Plan-with-Appendices-6-15-21.pdf) identifies 150 projects approved to use incentives from January 2016 to February 2019. These approvals give evidence of uptake. Comparing users to nonusers would select projects already likely to build. A useful first test is to reconstruct eligibility from pre-reform districts and station entrances, count independent treated sites and projects, and test pre-reform trends before estimating an effect. Do not use project-specific rezonings as independent policy shocks. Keep a weak-response sensitivity until the five-year response is better identified.

## Evidence from large upzonings elsewhere

Chicago's ordinances were small incentives on land that already allowed apartments. Three larger reforms show how big upzonings play out over time. None is a transit-only state law, so they speak to the size and timing of a response more than to its level in Illinois. The [timing note](transit_response_timing.md) turns them into the ramp used for five-year totals.

- **Auckland, 2016 Unitary Plan.** [Greenaway-McGrevy and Phillips (2023)](https://economics.yale.edu/sites/default/files/2024-02/p1863.pdf#page=9) compare upzoned with non-upzoned areas. Permits for attached homes rose about a year after implementation and kept rising through 2021, the end of the series. The reform was citywide and placed its densest zones partly by access to centres and rapid transit. Auckland's demand was much stronger than most of Illinois. *Read: figure 6, read visually for the timing note. The repo does not record a full read of the paper.*
- **São Paulo, 2016 zoning law.** [Anagol, Ferreira and Rexer, NBER w29440](https://www.nber.org/papers/w29440) compare blocks on either side of boundaries where allowed density changed. Developers filed more multifamily permit applications in blocks allowed more density. The response was near zero in the first year and grew through year four. Over the medium run, housing supply rose and prices fell in neighborhoods allowed to densify. The authors' equilibrium model puts the long-run effect at a 1.9% increase in the housing stock and a 0.5% fall in prices. Comparing neighboring blocks can overstate the citywide gain if projects simply moved. *Read: the abstract and figure 4 as reposted in a [Michael Wiebe thread](https://x.com/michael_wiebe/status/2049889536147415341). The paper was not read.*
- **New York City, neighborhood rezonings 2004–2022.** [Rollet (2025)](https://vrollet.github.io/files/city_structure.pdf) compares parcels upzoned earlier with those upzoned later. On average, the maximum allowed FAR rose by about 1, but built FAR, including buildings under construction, rose by only 0.09 over ten years. Little happened in the first two years. Nearly all of the effect came from expensive neighborhoods and parcels with small existing buildings, because the fixed costs of tearing down and rebuilding are large. The author's model says only 23% of the long-run construction effect appears within ten years. This supports the model's use of Chicago building rates grouped by market strength. It also cautions that cheap Illinois markets may barely respond. *Read: introduction and section 2, pp. 1–12, October 2025 version. The model sections were not read.*
- **British Columbia, Bill 47 (2024).** According to the same thread, BC's transit-oriented-areas law has produced little building, because rezonings are still required and cities can block projects on other grounds. This supports making the Illinois policy by-right. *Secondhand: the thread's claim, with no source given. Not checked.*
