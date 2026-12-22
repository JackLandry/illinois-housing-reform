# How much extra permitting could occur in five years?

**The headline now follows the measured permit series directly: the average of Auckland's attached homes and São Paulo, which reaches 3%, 35%, 50%, 84% and 100% of the full pace in years one to five, or 54% of the immediate-response permits** (since 2026-12-17; [results](../prototypes/tod_il/output/block_projection_summary.md#timing)). The earlier rounded straight line (0%, 25%, 50%, 75%, 100%), each series alone, and 25%, 75% and 100% cases are shown alongside it. A weak market could see essentially no additional permits. The studies below support testing a delay. They do not identify an Illinois-specific adjustment or establish a lower bound. [Six Illinois scenarios](../prototypes/tod_il/output/transit_scopes.md)

## The denominator matters

The current Illinois calculation applies the observed difference between Chicago zoning groups for five full years starting on day one. Suppose this gives 1,000 extra permits, or 200 per year. At 0%, 25%, 50%, 75% and 100% of that annual pace, the annual increments would be 0, 50, 100, 150 and 200. Their sum is 500. Year five reaches full pace while the five-year total reaches half the immediate result.

That 50% is a timing assumption conditional on the model getting the eventual annual pace right. It does not mean half of eligible sites redevelop or half of the eventual housing stock appears in five years. The model already uses observed rates of development per acre. Applying a separate share of sites that redevelop would count slow turnover twice.

## What the studies measure

| Setting | Evidence | Relevance to Illinois |
|---|---|---|
| [Chicago, Freemark (2019), tables 1 and 5](https://yonahfreemark.com/wp-content/uploads/2019/01/Freemark-Upzoning-Chicago.pdf) | No clear density-specific increase in permits in the first two to three years of the main comparisons. Some evidence of an increase when pooling the 2015 parking and density groups. | A warning that small incentives on non-residential land produced little, more than evidence about delay. The [replication](../replication/freemark/README.md#part-2-extension-through-2025-did-the-response-just-take-longer) extends the 2015 comparison to seven years (through September 2022). No late-arriving response appears: the 2015 ring's permit rate per square mile was 3.9 times the untreated ring's before 2013 and 3.2 times after 2015, an estimated +43% with a 95% interval of −68% to +532%. The earlier laws largely offered smaller bonuses on sites that already allowed multifamily use. |
| [Auckland, Greenaway-McGrevy and Phillips (2023), figure 6](https://economics.yale.edu/sites/default/files/2024-02/p1863.pdf#page=9) | Estimated annual permit gains rose substantially across the first five full calendar years after implementation in November 2016. Attached homes gained more slowly at first. | A useful example of a broad reform opening low-density areas. Local differences may include displaced projects. A [separate synthetic-control study](https://ideas.repec.org/a/eee/ecmode/v160y2026ics0264999326001215.html) also found a large citywide change by year five. |
| [Philadelphia and New York City, Su, Curran-Groome and Freemark (2026), especially figure 8](https://www.urban.org/research/publication/how-big-upzonings-affect-housing-supply) | Philadelphia permit application differences were small and statistically insignificant in years one through five. They grew later, following additional changes. Seven New York rezonings together generated an estimated 4,000-plus additional homes within four years. | A delay can be substantial, but an early response is possible. The New York outcome is housing stock and Philadelphia measures applications. Later policy changes make a pure timing effect difficult to isolate. |
| [Los Angeles, Kestelman (2025)](https://www.jchs.harvard.edu/research-areas/working-papers/effects-transit-oriented-incentive-programs-evidence-los-angeles) | Transit incentives increased applications without a comparable rise in aggregate housing supply. | Some local gains can reflect relocation. Waiting longer may not turn application gains into additional statewide homes. |
| [Zurich, Büchler and Lutz (2024)](https://spur.ethz.ch/spur-news-channel/2024/0311111/upzoning.html) | Local housing stock increased over five to ten years after FAR increases. | Useful evidence that the built stock adjusts over time. Part of that delay occurs after permitting. |
| [São Paulo, Anagol, Ferreira and Rexer, NBER w29440, figure 4](https://www.nber.org/papers/w29440) | Compares city blocks on either side of boundaries where the 2016 zoning law changed allowed density. Multifamily permit applications show no gain in the first year, then rise through year four. Our chart readings appear [below](#other-timing-series). | A second permit-stage series with nearly the same shape as Auckland. Comparing neighboring blocks can count projects that merely moved across the street. *Read: the NBER abstract and figure 4 as reposted in a [Michael Wiebe thread](https://x.com/michael_wiebe/status/2049889536147415341) (April 2026). The paper itself was not read.* |
| [New York City, Rollet (2025), figure 3(b)](https://vrollet.github.io/files/city_structure.pdf) | Compares parcels in neighborhood rezonings from 2004–2022 that were upzoned earlier with those upzoned later. Built floor area, including buildings under construction, does not move for two years, rises mostly in years three and four, and is still rising at year ten. On average, the maximum allowed FAR rose by about 1 but built FAR rose by only 0.09 over ten years. The author's model puts only 23% of the long-run construction effect within ten years. Effects come almost entirely from expensive neighborhoods and parcels with small existing buildings. | The strongest evidence of delay, measured at a later stage (construction) than permits. The finding that cheap neighborhoods barely respond matters for Illinois markets outside Chicago. *Read: introduction and section 2, pp. 1–12, October 2025 version. The model sections were not read.* |
| British Columbia, Bill 47 (2024 transit-oriented areas) | According to the Wiebe thread, little building has followed. The thread attributes this to the law not upzoning directly: rezonings are still required, and cities can still block projects on other grounds. | Supports making the Illinois policy by-right. *Secondhand: the thread's claim, with no source given. Not checked.* |

## Deriving a timing benchmark

I approximated the annual differences in permits per statistical area from figure 6 of the Auckland paper. The published graph uses 2015 as its reference year. The first five full calendar years after the plan became operational were 2017–21. These are visual readings, not replication data.

| Series | 2017 | 2018 | 2019 | 2020 | 2021 | Five-year mean / 2021 |
|---|---:|---:|---:|---:|---:|---:|
| Attached homes | 1.2 | 5.1 | 7.8 | 12.2 | 18.0 | 49% |
| All homes | 4.6 | 11.5 | 15.5 | 18.3 | 23.1 | 63% |

For attached homes the sum is about 44.3 versus 90 if every year had matched 2021. The attached series is more relevant to apartment legalization. It motivated the earlier rounded 50% case and is half of the current central ramp. The choice of denominator matters. If 2021 was still below the eventual pace, 49% would overstate the fraction of a mature five-year response. If it was a peak, it could understate it. A local event study also cannot establish the fraction of a statewide cross-sectional model that is causal.

## Other timing series

**São Paulo.** These are visual readings of the regression-discontinuity estimates in figure 4, by half-year after the first half of 2016. Each year averages two half-years.

| Year after the law | Half-year estimates | Year average | Share of year-four level |
|---|---|---:|---:|
| 1 | −0.003, 0.000 | ≈0 | 0% |
| 2 | 0.005, 0.0035 | 0.0043 | 41% |
| 3 | 0.0045, 0.0073 | 0.0059 | 57% |
| 4 | 0.0104, 0.0104 | 0.0104 | 100% |

Over these four years the average is about 50% of the final year, close to Auckland's 49% for attached homes and to the linear 0–100% ramp. The confidence intervals are wide, and years two and three cannot be told apart. The negative first half-year could mean builders filed under the old rules just before the change. That is our guess, not the authors' explanation.

**New York.** These are visual readings of figure 3(b). Built FAR, including planned floor area of buildings under construction, changes by about 0 in years 0–1, then about 0.005 in year 2, 0.03 in year 3, 0.05 in year 4, 0.056 in year 5 and 0.09 in year 10. The series is cumulative and measured at construction, so it is not directly comparable to annual permits. Still, it shows that even the stage just after permitting barely moves until year three.

**What the series agree on.** Auckland, São Paulo and New York all show essentially no response in year one and a rising response through years two to five. None levels off by year five. That supports starting the ramp near zero, with permits around half to 60% of the immediate response. Two cautions apply:

- **The 100% pace may be optimistic.** The model's full annual pace comes from settled differences between Chicago zoning groups. A response that is still rising at year five, as all three are, may not have reached that pace. This argues for keeping the 25% case.
- **None is a transit-only state law.** Two are city rezonings, and the third is a citywide plan.

## The central ramp

The model now uses the two permit series' own shapes rather than a rounded line. Each series is divided by its last year, and the two are averaged year by year:

| Year | Auckland attached homes (share of 2021) | São Paulo (share of year four) | **Central: average** | Earlier straight line | **Assumed: full pace by year three** |
|---:|---:|---:|---:|---:|---:|
| 1 | 7% | 0% | **3%** | 0% | 50% |
| 2 | 28% | 41% | **35%** | 25% | 75% |
| 3 | 43% | 57% | **50%** | 50% | 100% |
| 4 | 68% | 100% | **84%** | 75% | 100% |
| 5 | 100% | 100% (assumed) | **100%** | 100% | 100% |
| Five-year average | 49% | 60% | **54%** | 50% | 85% |

- **São Paulo's year five is assumed.** The chart ends at year four, so year five is set equal to it. If the response kept rising after year four, as Auckland's did, the São Paulo average would be lower than 60%.
- **The year-three option is an assumption, not an observed trajectory.** It starts at half pace, reaches three-quarters in year two and full pace in year three, then stays there. Its 85% five-year average puts it between the existing fast case (75%) and immediate response (100%).
- **Both series are chart readings**, not replication data. São Paulo's figure was seen only as reposted in the Wiebe thread; the paper itself was not read.
- **Neither series is a mature pace.** Each is divided by its own last year, as if that year matched the Chicago-based full pace. If the last year was still below it, the ramp overstates the five-year share. That is what the slow case covers.
- **What it changes.** For about 3–4 stories, 3,794 net permits and 1,828 finished, against 3,486 and 1,583 under the straight line. The central ramp finishes more because it puts more permits in years two and four, early enough to finish by month 60.

## How to use the numbers

- Keep the original immediate-response projection visible so users can separate model assumptions from implementation timing. The 25% and 75% cases illustrate sensitivity. They are not statistical bounds. The density-only intervals omit uncertainty about timing, current zoning, local demand and relocation.
- Apply the timing factor to incremental net permits, assuming associated demolitions follow the same schedule. Leave baseline permits unchanged.
- Do not apply the existing completion fraction (now 69% for apartment buildings) automatically to the delayed cases. A larger share of permits now arrives near the end of year five. Estimating completions requires weighting each year's permits by the remaining construction time. Here is a rough check that assumes a fixed 17-month build time and permits spread evenly within each year. Only permits issued by about month 43 finish by month 60. Under the 0–100% ramp, that is 0 + 0.25 + 0.5 full years, plus 7 months of year four at 0.75, about 1.18 full years of permits. An immediate response finishes about 3.58 full years of permits by month 60. So the ramp leaves about a third of the immediate finished homes (1.18 / 3.58 = 33%), not half. Applied to the current 4,811, that is roughly 1,600. The model does this calculation month by month and gives 1,583 for the straight line and 1,828 for the central ramp (`project_blocks_il.R`, using `prototypes/completion_timing/timing_lib.R`; cases set in `prototypes/tod_il/assumptions.yml`).
- The proposed Illinois reform is broader than the historical Chicago ordinance. [Policy details and local evidence](transit_policy_and_evidence.md) explain the differences.
