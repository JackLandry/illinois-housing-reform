# Modeling a $25,000 development fee cut

The challenge benchmark cuts development fees from $50,000 to $25,000 per new housing unit. The Illinois run estimates additional units permitted over the illustrative 2027–2031 window. The fee cut makes new construction more profitable at any given sale price. As additional units enter the market, prices can fall, reducing part of that initial incentive. Existing homes matter because they make up most of the housing stock that clears the market. [Challenge specification](CHALLENGE_SPEC.md)

## Illinois results and scope

For houses, blend the town’s median new-home price with a prediction from local resale prices and region. The median gets weight n/(n+10), where n counts new sales. For apartments, raise the average local rent in older buildings by 40.9% using the statewide premium estimated from Census microdata. Weight both by permit locations. See the [holdout tests](../prototypes/fees_il/value_validation.md).

The linear Census permit model estimates **10,639 net additional units permitted** over 2027–2031. Halving the assumed $50,000 fee generates 11,656 additional permits and an estimated 1,018 replacement demolitions. These include the response ramp [below](#how-fast-builders-respond): builders reach 42% of the full yearly pace in 2027, 96% in 2028 and the full pace after that. At full pace from day one the model gives 12,117. The quadratic specification gives **9,274**. The former land-price model gives **6,743** at fixed prices with elasticity 2.

The [main calculation](../prototypes/fees_il/README.md) applies the full $25,000 with statewide price feedback. The [results](../prototypes/fees_il/output/summary.md) include a 0.169% price decline and 7,558 net homes finished by 2031. The comparison scripts in `prototypes/supply_elasticity/` retain an older 97,250 baseline and report full pace from day one; they are historical comparisons, not the current estimate. The current fee model gives 12,117 net permits and 9,000 finished at full pace. The single-market example below illustrates a separate calibration.

## Policy relevance

Where Illinois municipalities charge less than the challenge’s assumed $50,000 per unit, halving development fees would save builders less than $25,000. A property tax discount on new construction could make up the difference. As [Stein and Doucet (2026)](https://blog.landeconomics.org/p/the-building-tax-is-an-impact-fee) explain, the portion of property taxes levied on buildings acts like a recurring impact fee.

For example, a discount of about $3,240 per unit each year for ten years is worth $25,000 upfront at a 5% discount rate, assuming the first savings arrive one year after the fee would be due. If developers capture the full value of those savings through higher net rental income or sale prices, the model implies a similar housing supply response.

## What the elasticity measures

The relevant parameter is the **price elasticity of new construction**. An elasticity of 2 means that a 1% increase in the expected price of a new home, with development costs and rules held fixed, increases the flow of new units by about 2% near the baseline. The denominator is baseline new production. A model that uses permits should apply the estimate to the number of housing units authorized, then account for when those units are completed.

If a study reports the elasticity of the total housing stock, its estimate can be converted for comparison when the time horizon and source of stock growth match. Divide the stock elasticity by baseline new units as a share of the stock. For example, a stock elasticity of 0.10 corresponds to a construction elasticity of 2 if new construction accounts for the full stock response and baseline additions equal 5% of the stock over the same horizon. This conversion depends on which changes the study counts in addition to new construction, including demolitions and conversions. Stock elasticities such as Saiz's are estimated over decades. Applying one to a five-year window would overstate the construction response many times over.

The [Chicago elasticity review](../prototypes/supply_elasticity/county_svar.md) separates published estimates from reconstructed ones. The [county comparison](../prototypes/supply_elasticity/output/county_svar.md) tests alternative Chicago supply assumptions. These archived comparisons use the former 97,250 baseline and full pace from day one. The [demand check](../prototypes/supply_elasticity/output/demand_check.md) finds a Chicago metro demand elasticity of −0.864 in Wu, Yu and Oueslati’s archive; applied statewide, it gives 12,297 net permits in that older comparison. The current model instead estimates 10,639 net permits under the central ramp.

## Evidence on construction responsiveness

The [independent Census check](../prototypes/supply_elasticity/README.md#independent-construction-counts) gives 10,709–12,277 net permits with the 2001–10 county permit denominator and 8,331–9,704 with occupied homes built in 2000–09. Both include price feedback and the former baseline; these are specification comparisons, not current 2027–2031 outputs.

The [Illinois replication comparison](../prototypes/supply_elasticity/README.md) uses the authors’ original tract construction counts. Two screened specifications give 11,724–12,689 net additional permits at fixed prices with full saving. The total-stock exercise includes changes to existing homes and uses a different horizon. It is a separate stress test.

The original study tables below are background summaries. This update checked Paciorek’s structural estimates and Table 6 in the working paper. It did not independently review the other general elasticity papers. The fee evidence section records the portions read for this update.

| Study | Outcome and method | Estimate and relevance |
|---|---|---|
| Aastveit, Albuquerque, and Anundsen, *Changing Supply Elasticities and Regional Housing Booms* (2023) | Quarterly building permits in 254 U.S. metros. Instruments for house prices and allows the slope to vary with geography and regulation. | The earlier working paper reports a median of **1.75** and 10th and 90th percentiles of **0.38 and 2.74** for 2012–17. The previous boom's median was **2.63**. The estimates provide a direct benchmark for permitted units and show how much the response can vary by market and period. [Published article](https://doi.org/10.1111/jmcb.13009) · [Working paper, Figure 4](https://www.norges-bank.no/contentassets/62a37ca1bbd84d26b839198bea7eac9d/working_paper_8_2019.pdf) |
| Paciorek, *Supply Constraints and Housing Market Dynamics* (2013) | Dynamic U.S. metro model. Uses current and lagged permit counts to approximate new housing investment and uses predicted employment and migration shocks as instruments. | The Fed working paper reports elasticities of **1.71 in New York, 2.19 in Chicago, and 2.83 in Houston**. The model explicitly ties development to expected sale proceeds net of per-unit costs. [Published article](https://www.sciencedirect.com/science/article/abs/pii/S009411901300034X) · [Working paper, Sections 4–5 and Table 6](https://www.federalreserve.gov/pubs/feds/2012/201201/) |
| Caldera and Johansson, *The Price Responsiveness of Housing Supply in OECD Countries* (2013) | National stock–flow model for 21 countries. New supply is measured in real residential investment. | Long-run elasticity of **2.01 in the U.S.**, **1.19 in Canada**, and **0.40 in the UK**. The U.S. result is an independent benchmark. Investment can respond through the value or size of homes as well as the unit count. [Published article](https://doi.org/10.1016/j.jhe.2013.05.002) · [OECD working paper, Table 3](https://www.oecd.org/content/dam/oecd/en/publications/reports/2011/05/the-price-responsiveness-of-housing-supply-in-oecd-countries_g17a1f3a/5kgk9qhrnn33-en.pdf) |
| Topel and Rosen, *Housing Investment in the United States* (1988) | Dynamic model of U.S. housing investment using quarterly starts from 1963–83. | Elasticity of **1 in the short run and 3 after adjustment**, with most of the estimated adjustment occurring within a year. The sample is historical and national. [Article](https://doi.org/10.1086/261560) |
| Blackley, *The Long-Run Elasticity of New Housing Supply in the United States* (1999) | National residential construction data for 1950–94, with alternative treatments of input costs. | Long-run estimates of **1.6 to 3.7** in the main specifications and **about 0.8** using changes in input prices. The spread motivates testing sensitivity to model specification. [Article abstract and citation](https://ideas.repec.org/a/kap/jrefec/v18y1999i1p25-42.html) |
| Banerjee, Gorea, Igan, and Pinter, *Monetary Policy and Housing Markets* (2024) | Time-varying estimates for 21 countries. Divides the immediate percentage permit response by the percentage price response to identified demand shocks. | The cross-country average fell from **roughly 6 in the 1970s to about 4 in the 2000s**. This measures the initial permitting response, which provides context for a high scenario. [BIS article, Box A and Figure 2](https://www.bis.org/publications/qr-202412/monetary-policy-and-housing-markets-insights-using-novel-measure-housing-supply-elasticity) |
| Canada Mortgage and Housing Corporation, *Examining Escalating House Prices in Large Canadian Metropolitan Centres* (2018) | Simultaneous price and starts models in five metros. | Long-run elasticities of **roughly 0.3 in Vancouver, 0.4 in Toronto, and 2 in Edmonton** across the models. Starts can respond weakly even in high-price markets. [Report, Figure 35 and Section 6.5](https://assets.cmhc-schl.gc.ca/sf/project/cmhc/pdfs/content/en/69262.pdf) |
| Pryce, *Construction Elasticities and Land Availability* (1999) | Simultaneous model of house prices and private housing starts across English local authorities. | Average elasticities of **0.58 in the 1988 boom and 1.03 in the 1992 slump**. These provide additional context for a low-response scenario. [Article](https://doi.org/10.1080/0042098992421) |
| Wang, *Negative Capital Shock, Overseas Buyers, and Housing Market* (2024 draft) | Annual new U.S. single-family construction after China tightened foreign exchange controls. | Implied elasticities of **about 5 at the county level and 8.25 at the metro level**. This estimate comes from a decline in demand in a conference draft, so it gets less weight when modeling an increase in construction. [Conference draft, Section 4 and Table 7](https://www.aeaweb.org/conference/2025/program/paper/63h5Ys6z) |
| Mayer and Somerville, *Land Use Regulation and New Construction* (2000) | Quarterly starts in 44 U.S. metros, 1985–96, with regulation measures from the Wharton survey. | Metros with more extensive regulation have **up to 45% fewer starts and starts elasticities more than 20% lower**. Chicago is a large, older metro, so this points toward the lower half of the national range. [Working paper](https://realestate.wharton.upenn.edu/wp-content/uploads/2017/03/331.pdf) |

The remaining studies measure different outcomes. They inform the range, the geography and the cost interpretation, but do not supply the flow elasticity directly.

| Study | Outcome and method | Estimate and relevance |
|---|---|---|
| Saiz, *The Geographic Determinants of Housing Supply* (2010) | Long-run elasticity of the **housing stock** for 95 U.S. metros, 1970–2000, instrumented with immigration and industry-mix demand shocks. | Population-weighted average of **1.75**. **Chicago is 0.81**, the 12th least elastic large metro. **St. Louis**, which includes Metro East, is **2.36**. These are 30-year stock elasticities, so they are not a five-year construction elasticity. They place Chicago below the national average. [Article, Table VI](https://www.almendron.com/tribuna/wp-content/uploads/2017/07/the-quarterly-journal-of-economics-2010-saiz-1253-96.pdf) |
| Baum-Snow and Han, *The Microgeography of Housing Supply* (2024) | Decade-long responses of housing units and floorspace in about 50,000 urban census tracts in 306 metros, instrumented with labor demand shocks at commuting destinations. | Average housing unit elasticity of **about 0.3–0.5** (published and working paper versions), **near 0 at the central business district**, rising with distance and with flat, less regulated land. **20–40% of the unit response comes from redevelopment** of already developed land. Metro figures built up from the tracts are below Saiz's. This motivates a lower response in Chicago's core than at the metro edge, with redevelopment as a real margin. [Published article](https://doi.org/10.1086/728110) · [Working paper](https://conference.nber.org/conf_papers/f138769.pdf) |
| Somerville, *Residential Construction Costs and the Supply of New Housing* (1999) | Single-family starts using hedonic, quality-controlled construction cost series. | Starts are **quite cost elastic** once costs are measured properly. Earlier weak cost effects reflected biased cost indexes and cost endogeneity. This supports evaluating a cost cut on the same supply curve as a price increase. [Article](https://doi.org/10.1023/A:1007785312398) |
| Murphy, *A Dynamic Model of Housing Supply* (2018) | Dynamic model of individual landowners' construction timing in the San Francisco Bay Area, 1988–2004. | Variation in costs across places and over time is central to where and when construction occurs. Landowners time the market, which lowers the short-run elasticity. [Article](https://doi.org/10.1257/pol.20150297) |
| Louie, Mondragon, and Wieland, *Supply Constraints Do Not Explain House Price and Quantity Growth Across U.S. Cities* (2025), and Murphy and Shaheen (2026) | Cross-metro tests of whether measured supply elasticities predict price and quantity growth after income shocks. | Louie et al. find that metros with different measured elasticities show similar price and quantity growth. Murphy and Shaheen dispute this using permits. The debate argues against relying heavily on metro-specific elasticities and supports a single central value with a wide scenario range. [Louie et al.](https://www.nber.org/papers/w33576) · [Murphy and Shaheen](https://www.dallasfed.org/research/papers/2026/wp2635) |

### How much of a fee cut helps construction?

Define $\lambda$ as the fraction of the statutory saving that acts like higher sale proceeds for the marginal project, **holding buyer prices fixed**. The benchmark gives a builder with land under contract, unchanged infrastructure and no replacement charges the full $25,000 incentive. If a new charge uses $10,000 of the saving, the incentive falls to $15,000 and $\lambda=0.60$. If payment dates differ, compare present values at the construction decision date. The parameter measures an incentive, not the share of savings ultimately retained as developer profit.

A change in home prices, a change in land prices and a change in permits answer different questions. A price elasticity estimated in markets where builders already bid for land may embody some land adjustment. Subtracting all subsequent land appreciation again risks counting that adjustment twice. Use lower shares to test *additional* offsets specific to the fee policy. Model changes in buyer prices separately.

| Evidence reviewed | What it shows | Implication for Illinois |
|---|---|---|
| [Skidmore and Peddle (1998)](https://doi.org/10.1111/j.1468-2257.1998.tb00026.x), publisher abstract via search only | Municipalities in DuPage County, 1977–92. The authors estimate a more than 25% decline in the residential development rate with impact fees. | Local evidence that fees can matter. The result does not identify the effect of a $25,000 cut or separate new statewide building from moves between municipalities. |
| [Ihlanfeldt and Shaughnessy, Dade County working paper](https://cosspp.fsu.edu/dmi/wp-content/uploads/sites/8/2020/09/07.2002-An-Empirical-Investigation-of-the-Effects-of-Impact-Fees-on-Housing-and-Land-Markets1.pdf), theory and results sections, plus [published abstract](https://www.sciencedirect.com/science/article/abs/pii/S0166046204000158) | A $1 fee increase coincides with roughly $1 less in land value and $1.60 more in both new and existing home prices. Changes in expected property taxes can affect existing homes too. | Land prices can adjust substantially. These simultaneous price movements cannot be treated as independent deductions from the same dollar. |
| [Burge (2014)](https://sites.create.ou.edu/gregburge1978/wp-content/uploads/sites/1914/2023/03/RSUE-IF-Land-Prices.pdf), abstract and discussion of Table 8 | A 16-year Florida panel implies about $161 less for a quarter-acre residential lot per $1,000 of school fees. The urban estimate is smaller and statistically indistinguishable from zero. Utility fees and other charges behave differently. | A single land-price adjustment for all fee categories would obscure substantial variation. In particular, this estimate does not imply that 83.9% of an Illinois cut induces building. |
| [Burge and Ihlanfeldt (2006)](https://cosspp.fsu.edu/dmc/wp-content/uploads/sites/8/2020/09/06.2006-Impact-Fees-and-Single%25E2%2580%2593Family-Home-Construction1.pdf), abstract, methods, results and conclusion excerpts | Non-utility fees were associated with more single-family completions in inner suburbs and more medium and large homes in outer suburbs. The authors suggest infrastructure funding can improve approvals. They find no clear water and sewer effect. | A cut that delays infrastructure or approvals could even reduce construction. The zero-share case captures no supply response. Negative effects lie outside the model. |
| [Liu and Ward, RAND, December 2026 revision](https://www.rand.org/pubs/research_reports/RRA4698-1.html), summary, fiscal results, limitations and appendix excerpts | Pro formas in four California cities estimate projects moving across a feasibility threshold. A 25% cut produces very different changes in feasible units by city. | Feasible capacity does not establish how many permits follow. Use budgets to check the elasticity results. |

#### What construction studies can identify

A useful test would compare changes in **all units authorized** over five years after an externally imposed fee change, with infrastructure funding held constant. For a common home value $P$, a known net cost saving $D$ and a causal proportional permit gain $g$, the implied elasticity is $\log(1+g)/\log(1+D/P)$. That comparison requires stable expected buyer prices and comparable timing. With varying values, solve for the elasticity that reproduces the total across cells. A direct response to a statutory cut already includes any offsets operating in the study. Applying those offsets again would understate its effect.

The following evidence supplements the fee studies above. The first two examine developer incentives directly. The others test whether incentives to buyers and investors translate to local construction.

| Study and portions reviewed | Design and finding | Use in the model |
|---|---|---|
| [Burge and Ihlanfeldt (2006), multifamily study](https://sites.create.ou.edu/gregburge1978/wp-content/uploads/sites/1914/2023/03/JRS-Impact-Fee-Article.pdf), abstract and results around the elasticity table | Florida county panel. Higher water and sewer fees predict less multifamily construction across metropolitan areas. Other fees predict more multifamily development in inner suburbs. | Closest match on policy and apartments. Fee adoption can respond to growth. The authors measure changes in floor area relative to fees. Neither a unit count nor a price elasticity follows without assumptions about unit size and fees relative to value. Preserve the distinction between a funded fee cut and lost infrastructure. |
| [Baum-Snow and Marion (2009)](https://www.sciencedirect.com/science/article/abs/pii/S0047272709000024), publisher abstract and summary excerpts | Near a tract eligibility threshold for a 30% increase in low-income housing tax credits, qualifying tracts gained about six additional subsidized units on a base of seven during 1994–99. | Stronger local identification through a discontinuity. A 30% credit increase differs from a 30% reduction in total cost. Moving subsidized projects between tracts can raise this count without increasing statewide permits. |
| [Krolage, Bavarian purchase subsidy](https://www.econstor.eu/bitstream/10419/308286/1/s10797-022-09726-0.pdf), permit data and Table 15 discussion | Border comparison within 25 km. No statistically significant permit response overall or by building type. Annual 2018 data mix months before and after the subsidy. | A short, partly treated year gives limited evidence about a five-year response. The counts cover buildings, so a shift toward larger buildings could change units independently. |
| [Daly (2025), French Pinel incentive](https://doi.org/10.21203/rs.3.rs-7859659/v1), preprint abstract only | Spatial difference-in-differences around eligibility changes. The author reports investment shifting toward eligible places and smaller units without a statistically detectable rise in local construction. | Check nearby losses and changes in unit mix before extrapolating local estimates. This investor incentive provides weak evidence on the magnitude of a US developer fee response. |

**Conclusion from the cost evidence.** The DuPage result above is geographically relevant but lacks a comparable dollar shock. The Florida studies show why the service financed by a fee matters. The tax credit discontinuity provides stronger evidence that developers change locations or production when incentives change, but cannot separate the two at statewide scale. None of these results supplies both the numerator and denominator for a credible Illinois elasticity. Keep 2 as a uniform sensitivity anchored to the US permit studies. Treat the equivalence between a dollar saved and a dollar of additional sale proceeds as a separate assumption.

#### Which discounts belong in the calculation?

**Tested range (since 2026-12-18).** The headline range varies only the strength of the market response: 4,300 to 11,000 finished homes ([cases](../prototypes/fees_il/output/summary.md#tested-range)). The lot-adjusted run stays a comparison because it probably counts land prices twice.

**Main specification.** Assume infrastructure and approvals are maintained. Count the full fee saving and let regional elasticities capture ordinary land competition. The lot-adjusted run remains a separate sensitivity.

* **Market response.** A price increase can raise land bids and encounter zoning limits, just as a fee cut can. To the extent both shocks face the same constraints, use the full $25,000 with the market elasticity. Deduct any separate replacement charge first. Full saving is compatible with landowners eventually receiving much of the benefit.
* **Additional constraints.** The former land-price model assumes the entire local discount inferred from lot prices applies on top of the market elasticity. [Gyourko and Krimmel (2021)](https://www.nber.org/papers/w28993) (main text, footnotes and tables reviewed previously, excluding charts and online appendix) study land prices. Their estimates cannot identify this incremental discount. A structural interpretation would require an independently estimated response conditional on land costs and approvals. We lack that estimate.

The [crossed sensitivity test](../prototypes/fees_il/output/elasticity_comparison.md) uses $\lambda_i=s_i+h(1-s_i)$, where $s_i$ is the former local share and $h$ is the assumed fraction of its discount already reflected in the elasticity. For a $250,000 unit with a 25% local share, the three incentives at zero, half and full overlap are $6,250, $15,625 and $25,000. At elasticity 2 the corresponding permit gains are 5.06%, 12.89% and 21%. Statewide the same cases yield **6,743, 10,328 and 14,020** net additional units permitted under the central ramp and fixed buyer prices. The middle case illustrates sensitivity. No study here estimates $h$.

With full saving, an elasticity of **1.014** reproduces the former land-model net estimate of 6,743. The existing test that raises the elasticity until gross permits match the full-saving run answers a different question about where construction occurs given a fixed total. Matching totals cannot establish which elasticity is correct. Avoid combining locally estimated market elasticities with the lot discount absent evidence of a separate local offset.

An empirical improvement would match dated municipal fee schedules to applications and permits by structure, compare similar places with different policy dates and check pre-trends, anticipation, infrastructure funding and neighboring permit losses. Track land sales and rents separately. A causal local permit response would still need a check for regional relocation before extrapolation statewide.

### Does the cut pay for itself?

[Michael Wiebe’s December 10 critique](https://blog.michaelwiebe.com/p/did-rand-show-that-cutting-impact) (read, including footnotes) identifies the crucial counterfactual. Projects created by a cut would have paid zero without it. The revenue sacrificed comes from projects that would have proceeded at the original fee. The [revised RAND report](https://www.rand.org/content/dam/rand/pubs/research_reports/RRA4600/RRA4698-1/RAND_RRA4698-1.pdf) explicitly limits its comparison to marginal projects in its discussion. Its four-to-seven-year comparison for a 25% cut cannot establish a citywide payback period, much less one for Illinois.

Let $B$ be baseline units, $\Delta B$ additional **gross** permitted units, and $f_0,f_1$ the statutory fees. With collection at permitting, the decrease in fee receipts is

$
f_0 B - f_1(B+\Delta B) = (f_0-f_1)B - f_1\Delta B.
$

For the Illinois main estimate, governments forgo $2.399 billion on baseline units and collect $291 million on induced units, leaving a $2.107 billion decline over 2027–2031. The former model loses $2.213 billion. A 50% cut requires twice as many gross permits to preserve fee receipts. Changing $\lambda$ changes the number of extra permits, never the fee schedule. Replacements pay fees too. Divide the loss by net additional homes after demolitions for the per-home figure. Leave it undefined if there are no net additions.

This excludes tax receipts, collection delays, infrastructure costs, other public spending and transfers across governments. A full fiscal assessment needs all of them, including which jurisdiction retains each revenue stream. The illustrative $50,000 starting fee comes from the challenge and does not measure actual Illinois receipts.

### How fast builders respond

*Added 2026-12-17. Code: [`prototypes/completion_timing/timing_lib.R`](../prototypes/completion_timing/timing_lib.R); cases in `prototypes/fees_il/assumptions.yml` (`timing`).*

**What the model does.** The elasticities give a full yearly pace of extra permits. Builders do not reach it at once, so the model gives each year a share of that pace. The central ramp is **42%, 96%, 100%, 100%, 100%**. Each year's permits arrive evenly through the year and finish after Census Midwest build times (9.1 months for single-family homes, 17.2 for apartments), times the share of Chicago permits ever built. The price feedback is solved again with these finished homes.

**Where the central ramp comes from.** [Mayer and Somerville (2000)](https://realestate.wharton.upenn.edu/wp-content/uploads/2017/03/331.pdf) regress quarterly single-family permits in 44 US metros, 1985–96, on the current and five lagged quarterly price changes. A price rise raises construction "spread over the current and the ensuing five quarters". Where land can be readied quickly, "within a year" developers bring new land into development. Where subdivision approval takes 4.5 months or more, the first quarters look the same but the response in lagged quarters three to five is weaker. We read the six quarters as the pace rising evenly to full: 1/6 of the full pace in the first quarter, 2/6 in the second, full from the sixth. The yearly averages are (1/6 + 2/6 + 3/6 + 4/6) ÷ 4 = 42% and (5/6 + 1 + 1 + 1) ÷ 4 = 96%. *The coefficients are estimated in the source; the six-quarter rise is our reading of them.*

**Worked example.** At full pace from day one the model gives 12,117 net permits over 2027–2031 and 9,000 finished by 2031. Under the ramp, permits reach 42% of full pace in 2027, 96% in 2028 and 100% in 2029–2031. The model estimates 10,639 net permits after price feedback and 7,558 net homes finished by 2031.

**Why it is faster than the transit ramp.** A fee cut lowers the cost of projects builders already have in hand. A project that was nearly feasible can file with the land and design it already has. An upzoning needs new sites, new designs and often land assembly, and permit series after upzonings in Auckland and São Paulo show almost nothing in year one ([transit timing](transit_response_timing.md)).

**Other timing evidence and how much was read:**

| Source | What was read | Timing finding | Use |
|---|---|---|---|
| Mayer and Somerville (2000), Wharton working paper, March 2000 | **Full** (10 pages) | Response spread over six quarters; slower where approvals take longer. A metro impact-fee indicator had no statistically significant effect on construction (they suggest measurement error). | Central ramp |
| [Topel and Rosen (1988)](https://nber.org/papers/w1818), *JPE* (NBER WP 1818) | **Abstract only**, via the NBER listing as quoted in a search result. The full text was refused (NBER returned HTTP 403 to automated downloads). | Short-run elasticity 1.0, long-run 3.0, "most of the long-run response occurs within one year" (abstract). | Supports a fast ramp; not used directly |
| [Caldera and Johansson (2011)](https://www.oecd.org/content/dam/oecd/en/publications/reports/2011/05/the-price-responsiveness-of-housing-supply-in-oecd-countries_g17a1f3a/5kgk9qhrnn33-en.pdf), OECD working paper | Part: abstract, introduction, methods, sections 4.2–4.3 and Table 3 | Quarterly error-correction model. US residential investment closes **7.2%** of the gap to its long-run level each quarter (standard error 3.1 points), about 26% in a year. Long-run US elasticity 2.01. | Slow cases |
| [Paciorek (2013)](https://www.federalreserve.gov/pubs/feds/2012/201201/201201pap.pdf), Fed working paper | Part: searched the full text; read the model timing (section 3), estimation (section 5) and simulations (section 8) | Assumes a one-year permit lag. Regulation lowers elasticity mainly by lengthening permit delays; a two-year lag cuts the simulated elasticity from 1.46 to 0.90. The first-year investment response to a demand shock is "much the same" in San Francisco and Atlanta. No year-by-year shares. | Context |
| [Baum-Snow and Han](https://conference.nber.org/conf_papers/f138769.pdf), the elasticity source | Part: the **July 2020** draft (abstract, introduction, section 3 setup, Table 2 discussion). The September 2023 version the repo uses and the 2024 *JPE* article were not read for this. | Shocks from 2000–06, building counted over 2000–10. Construction over 2000–10 exceeds 2000–06, "likely reflecting construction lags". So the elasticity is a decade average of a response still growing. | Rescaled slow case |
| McLaughlin (2012), Oh, Yang and Yoon (2024) | Secondhand, as summarized earlier in this document | Australian multifamily approvals respond 4–8 quarters later than single-family; US developments take about three years from land preparation through construction. | Weakness below |
| Glaeser, Gyourko and Saiz (2008); Gyourko and Molloy (2015) | **Not read.** NBER refused automated downloads. | — | — |
| Murphy (2018), *AEJ: Policy*; DiPasquale and Wheaton (1994), *JUE* | **Not read.** Paywalled. | — | — |

**The cases.** The fee summary reports each, with the price feedback solved again ([fee timing](../prototypes/fees_il/output/summary.md#response-timing)):

| Timing | 2027–2031 (share of full pace) | Net permits | Finished by 2031 |
|---|---|---:|---:|
| **Central: Mayer and Somerville, full pace after six quarters** | 42%, 96%, 100%, 100%, 100% | 10,639 | 7,558 |
| Caldera and Johansson, rescaled to the decade-average elasticity | 24%, 55%, 78%, 95%, 108% | 8,803 | 5,628 |
| Caldera and Johansson, model's pace taken as the mature pace | 17%, 38%, 54%, 66%, 75% | 6,134 | 3,922 |
| Full pace from day one | 100% every year | 12,117 | 9,000 |

The rescaled case works like this. At 7.2% a quarter, a response averages 69% of its mature level over ten years. If Baum-Snow and Han's decade-long estimate is that average, the mature pace is 1 ÷ 0.69 = 1.45 times the model's pace, so year five exceeds 100%.

**Weaknesses.**

- **Burst or lasting pace.** In Mayer and Somerville's model, a one-time price change causes a temporary burst of building; a fee that is fully absorbed stops affecting the construction rate (the argument in the next paragraph). We treat the cut as raising the pace for all five years, consistent with the elasticities we use. If the response were a one-time catch-up, five-year totals could be lower. Not quantified.
- **Apartments may lag.** One ramp is used for both building types. If apartments reached full pace after 10 quarters instead of 6, consistent with McLaughlin's 4–8 quarter lag, net permits would be about 10,000 and finished homes about 6,900. After 14 quarters, about 9,300 and 6,200.
- **Old data.** The central ramp comes from 1985–96. Approval times and builders' land inventories have changed since.
- **Decision deferred.** Whether to replace the central ramp with one derived from other literature remains open. The Caldera and Johansson cases remain timing sensitivities; see [deferred work](DEFERRED.md#reassess-the-central-fee-permit-response-ramp).

### Timing and housing type

Mayer and Somerville estimate that a 10% increase in real prices produces a temporary 60% increase in annual starts spread over four quarters and a 0.8% increase in the housing stock. Their model responds to changes in prices and costs. A lasting improvement in project economics can therefore produce a burst of building followed by a return toward the previous construction rate. [Mayer and Somerville (2000)](https://doi.org/10.1006/juec.1999.2158) *The March 2000 working paper, read on 2026-12-17, reports a different figure: a 1% price rise gives a temporary 15% rise in construction over the current and next five quarters (18% over three quarters in their earlier national estimates). The four-quarter, 10%-to-60% figure above comes from the published article, which was not checked.*

The same authors make this argument for fees directly. In a standard urban model, a fee makes a city smaller than it would otherwise be. Once the city has adjusted, the fee has no further effect on the construction rate, unless the city's growth pattern or depreciation of the existing stock keeps it binding. Cutting a fee would then produce a one-time catch-up in the stock, not a permanently faster pace of building. Demand elasticity helps determine how far prices adjust. Distinguishing a temporary catch-up from a sustained increase also requires a model of project timing. The Illinois calculation applies the incentive to the entire five-year flow, after the ramp above. [Mayer and Somerville, *Land Use Regulation and New Construction*, Section II](https://realestate.wharton.upenn.edu/wp-content/uploads/2017/03/331.pdf)

McLaughlin finds that multifamily approvals in six Australian metros eventually respond more strongly to price changes and take **4–8 quarters longer to respond** than single-family approvals. Oh, Yang, and Yoon find that U.S. residential developments in their sample took **about three years** on average from land and infrastructure preparation through construction, with substantial variation across locations. Both results motivate separate treatment of the time it takes to generate additional permits and the time from permit to completion. The three-year figure covers the full development process. [McLaughlin (2012)](https://doi.org/10.1007/s00168-011-0491-z) · [Oh, Yang, and Yoon (2024)](https://www.federalreserve.gov/econres/feds/land-development-and-frictions-to-housing-supply-over-the-business-cycle.htm)

### Parameter choices

The [linear Census permit calibration](../prototypes/supply_elasticity/README.md#independent-construction-counts) uses 0.970 for Cook, 0.982 for the five collar counties and 2.393 elsewhere. Its linear designation refers to how developed land enters the historical elasticity prediction. The permit response still uses exponentiation. The quadratic version uses 0.936, 0.395 and 2.332. Both apply the same regional coefficient to houses and apartments and use demand elasticity −0.8. The authors’ cost-shock simulation in Section 7 informs this assumption. See the [replication notes and source coverage](../prototypes/supply_elasticity/README.md#what-was-replicated). Uniform elasticity 2 remains a fixed-price comparison.

## Implementation

### 1. Build the baseline

Construct one row per housing market, structure type, and forecast year. Use county-level inputs aggregated to consistently defined housing markets. Count only Illinois units in the statewide result. In a market that crosses the state line, a regional price calculation can include the full market's stock and supply, with the fee cut applied only on the Illinois side.

| Input | Definition and source |
|---|---|
| Baseline permits | Housing **units** that would be authorized each year under current policy, by structure type. Start with a recent multi-year average or a validated baseline forecast. Document major one-off projects and any treatment of incomplete reporting. [Census Building Permits Survey](https://www.census.gov/construction/bps/) |
| Baseline price | Expected sale value of a representative new home in the market, in dollars per unit. Use local new-home sales comps where available. For rental projects, use stabilized property value per apartment, estimated from comparable transactions or net operating income and a capitalization rate. An FHFA price index can update a dollar benchmark through time. [FHFA House Price Index datasets](https://www.fhfa.gov/data/house-price-index) |
| Baseline housing stock | Total end-of-year-five housing stock absent the cut, including existing homes and baseline net additions. Include any completions from pre-policy permits in the baseline. [Census county housing unit estimates](https://www.census.gov/data/tables/time-series/demo/popest/2020s-total-housing-units.html) |
| Completion weights | Fraction of a permit cohort completing in the same calendar year, a year later, and so on. Estimate by structure type using local linked records where available. Use Census national or regional authorization-to-start and start-to-completion data to inform assumptions. Weights may sum to less than one if a share is never completed. [Census construction timing tables](https://www.census.gov/construction/nrc/data/time.html) · [Survey of Construction](https://www.census.gov/construction/soc/about.html) |

### 2. Shift the construction supply curve

The first equation gives the number of units permitted under the policy in each market, housing type, and year. The second calculates the change from baseline.

$$
B^{\mathrm{cut}}_t = B^0_t\left(\frac{P^{\mathrm{cut}}_t+\lambda F}{P^0_t}\right)^{\varepsilon_s},
\qquad \Delta B_t=B^{\mathrm{cut}}_t-B^0_t.
$$

Here, $B^0_t$ is baseline permitted units, $P^0_t$ is the baseline expected sale value per unit, $P^{\mathrm{cut}}_t$ is the policy price paid by buyers, $F=\$25{,}000$ is the statutory fee saving, $\lambda$ is the effective share, and $\varepsilon_s$ is the construction elasticity. The literature estimates responses to the gross house price at prevailing fees. Evaluate that same curve at the equivalent sale price $P^{\mathrm{cut}}_t+\lambda F$. Use a common dollar year for the fee and price.

Holding buyer prices fixed at $350,000, a $25,000 cut is equivalent to a **7.1%** price increase from the developer's perspective. With an elasticity of 2, $(375{,}000/350{,}000)^2-1=14.8\%$. That yields **148 additional permitted units** per 1,000 baseline permits. If the buyer price falls after the cut, the increase in permits shrinks.

This assumes that a dollar saved in fees and a dollar of additional expected proceeds affect the construction decision equally. Use a sensitivity with a smaller effective dollar shock if the timing of fee payments, changes in land bids, or project costs are expected to absorb part of the savings. The benchmark holds zoning and public infrastructure provision fixed.

### 3. Convert permits into completions

Apply completion weights to the incremental permit cohorts. If $w_k$ is the share that completes $k$ calendar years after the permit, the additional completions in year $t$ are

$$
\Delta C_t = \sum_{k=0}^{t-1} w_k\,\Delta B_{t-k}.
$$

Sum the first five years of $\Delta C_t$ for the stock estimate used in price feedback. The headline counts permitted units after replacements. With a two-year lag, year-three permits can yield year-five completions, while permits in years four and five contribute later. Keep the completion lag separate from the assumed timing of the permit response itself. The model now applies a ramp to the permit response ([above](#how-fast-builders-respond)) and reports full pace from day one as a case. A case where an initial surge subsides as projects already in the pipeline are built is not yet tested.

### 4. Solve for price feedback

Start with a single end-of-horizon price adjustment. Approximate the expected price used by builders in every forecast year with that same proportional adjustment to the baseline price path. For a one-price market, solve

$$
H^0_5 + \sum_{t=1}^{5}\Delta C_t(P^{\mathrm{cut}})
= H^0_5 \left(\frac{P^{\mathrm{cut}}}{P^0}\right)^{-\eta_d}.
$$

$H^0_5$ is the baseline end-of-year-five stock and $\eta_d$ is the positive magnitude of the demand elasticity. The left side is the number of homes available after the cut. The right side is the number households demand at the policy price. Use **1** for $\eta_d$ in the worked example, and vary it independently of the supply elasticity. For a market with multiple housing types, a first pass can apply one proportional market price change to all types, with each type's own baseline price, permits, eligibility, and completion weights.

The following base R example implements one market and one structure type, with a flat baseline price. `completion_weights` starts with the same-year share. The equilibrium is bracketed between the baseline price minus the effective saving and the baseline price.

```r
estimate_fee_cut <- function(baseline_permits, baseline_price, baseline_stock,
                             completion_weights, fee_cut = 25000,
                             supply_elasticity = 2, demand_elasticity = 1, effective_share = 1) {
  stopifnot(effective_share >= 0, effective_share <= 1)
  fee_cut <- fee_cut * effective_share
  extra_permits <- function(price) {
    price_ratio <- (price + fee_cut) / baseline_price
    baseline_permits * (price_ratio^supply_elasticity - 1)
  }

  extra_completions <- function(permits) {
    vapply(seq_along(permits), function(year) {
      weights <- seq_len(min(year, length(completion_weights)))
      sum(permits[year - weights + 1L] * completion_weights[weights])
    }, numeric(1))
  }

  excess_supply <- function(price) {
    additional_stock <- sum(extra_completions(extra_permits(price)))
    demanded_stock <- baseline_stock * (price / baseline_price)^(-demand_elasticity)
    baseline_stock + additional_stock - demanded_stock
  }

  price <- baseline_price
  if (fee_cut > 0) {
    price <- uniroot(excess_supply, c(baseline_price - fee_cut, baseline_price))$root
  }
  permits <- extra_permits(price)

  list(price = price, extra_permits = permits,
       extra_completions = extra_completions(permits))
}

illustration <- estimate_fee_cut(
  baseline_permits = rep(1000, 5), baseline_price = 350000,
  baseline_stock = 100000, completion_weights = 1
)
```

The illustration assumes all five years of permits can complete in the same year. It yields **about 740 additional units at unchanged prices**, or **669 additional homes and a $2,325 lower price** with market feedback. The earlier illustrative estimate of about 650 used a linear approximation. With illustrative weights of `c(0.1, 0.6, 0.2)` for same-year, one-year, and two-year completions, respectively, the equilibrium result is **about 482 additional homes completed within five years**.

### 5. Report and test the scenario

- Report baseline and policy permits and completions by year, cumulative additional five-year completions, and the implied price change. Sum Illinois units across markets and show single-family and multifamily results.
- Run construction elasticities of 0.5, 2, and 3. Vary construction response timing, completion rates and lags, and demand elasticity independently so the source of each difference is visible.
- Flag markets where a percentage multiplier is fragile. A one-year zero need not imply a zero baseline if the market builds intermittently. If a sustained zero is the correct baseline, this formula cannot estimate market entry. Model entry separately if there is credible information on potentially viable sites or projects.
- Verify that a zero fee cut reproduces the baseline, lowering prices reduces the modeled permit gain, and delayed completions fall in the correct years. The simple code assumes a positive baseline price greater than the fee cut and a positive demand elasticity.

## Empirical follow-up

To estimate a new slope, pool U.S. markets with consistent annual permits and prices. A demand instrument based on pre-period industry shares and national employment growth outside each metro can isolate some demand-driven price movements. Estimate how permitted units respond over one, three, and five years. Check whether the instrument also predicts construction wages or other building costs, and test whether results differ by housing type and shifts in regulation. The identifying assumption is that the job shocks affect building through housing demand, conditional on the model controls. [Paciorek, Section 5](https://www.federalreserve.gov/pubs/feds/2012/201201/) · [Census permits](https://www.census.gov/construction/bps/) · [FHFA price indexes](https://www.fhfa.gov/data/house-price-index) · [BLS employment by industry](https://www.bls.gov/cew/downloadable-data-files.htm)

## Downstate LIHTC and whether fee relief would add LIHTC homes

Added 2026-12-15. "LIHTC" is the federal Low-Income Housing Tax Credit. The developer sells the credits to an investor, and that cash pays much of the construction cost in exchange for capped rents. This is why a project can be built where market rents would not cover costs. "9%" credits are a fixed annual pot that the Illinois Housing Development Authority (IHDA) awards by competition. "4%" credits come with tax-exempt bonds and are limited by the state's bond cap. "Downstate" here means all counties outside Cook and the five collar counties (DuPage, Kane, Lake, McHenry, Will).

### How much downstate building is LIHTC (observed awards, scaled permits)

IHDA board approvals for new construction, 2021–2025, against the fee model's baseline permits (Census permits for 2021–2025, scaled up 1.4% to the shared baseline). See [the LIHTC summary](../prototypes/fees_il/output/lihtc_summary.md).

- 42 projects and 1,949 units, about 390 units a year.
- 21.8% of the 8,927 permits in 2+ unit buildings.
- 6.6% of all 29,317 downstate permits, single-family included.
- 1,889 units are 9% and 60 are 4%. 846 units (43%) are senior housing.

Both shares are approximate. Approval comes before the permit, townhome projects may be counted by Census as 1-unit buildings, and county permit reporting has gaps (Peoria shows more LIHTC units than 2+ unit permits).

### 9% credits are oversubscribed downstate

Counted from IHDA's application and approval lists for its Non-Metro and Other Metro categories, which are close to but not the same as "downstate" above.

| Round | Applications | Units requested | Approved | Units approved |
|---|---:|---:|---:|---:|
| 2025 | 24 | 1,100 | 9 | 425 |
| 2026 | 23 | 1,119 | 10 | 455 |

About 60% of applications are turned down. Some reapply the next year, so the two rounds should not be added as distinct projects. The 2026 plan expects about $29.8 million in annual 9% credits, with goals of 20% for Non-Metro and 18% for Other Metro, plus a 15% statewide pool.

### What fee relief would do

Relief does not enlarge the credit pot. IHDA awards the smaller of the credit allowed by eligible cost and the credit needed to fill the financing gap (2026 plan, Section III.A). Where the gap is what limits the award, a lower fee shrinks each award and can stretch the pot over more units. Where the eligible-cost limit binds, it adds no units.

An illustrative upper bound, with every saved dollar recycled into new units:

1. Downstate approvals average $29,188 of annual credit per unit (observed).
2. Credits run 10 years. At an **assumed** price of $0.85 per credit dollar, that is about $248,000 of equity per unit.
3. The benchmark $25,000 saving is 10.1% of that, so credits could cover at most 11% more units: about **220 more units over five years** on a base of 1,949.
4. At an **assumed** actual fee of $5,000 cut in half, the figure is about 20 units.

The bound ignores other funding in each project and uses no observed downstate fee level. We have not found one.

### What this means for the fee model

The model applies the fee elasticity to every baseline permit, including LIHTC ones. Downstate it adds 4,194 gross 2+ unit permits. Applying the approximate 21.8% baseline share would assign about 914 to LIHTC projects, well above the illustrative bound of 220. Applying the statewide 14% share to 7,548 extra 2+ unit permits gives about 1,057. These are proportional allocations, not project-level predictions. A sensitivity that holds LIHTC units fixed would remove most of these. **It has not been run, and the published results are unchanged.**

### What could still add units

- 4% deals are not competitive for credits in the same way. Fee relief could close a financing gap on one. Whether Illinois bond cap limits them was not established.
- The 2025 federal tax law raised 9% credits by 12% from 2026 and cut the bond share needed for 4% credits from 50% to 25%. Both would add units with or without fee relief.
- IHDA gives up to 8 of 100 points for outside funding. The 2026 plan text does not mention fee waivers, so we cannot say a waiver earns points.

### Sources and how much was read

- [IHDA 2026 Qualified Allocation Plan](https://www.ihda.org/wp-content/uploads/2025/07/2026-Qualified-Allocation-Plan_7.1.2025.pdf): **part** (credit sizing, set-asides, leveraging points, keyword search). The Underwriting Standards Guide and the 2027–2028 plan were **not read**.
- IHDA application and approval lists, read: [2025 applications](https://www.ihda.org/wp-content/uploads/2025/03/2025-9_-LIHTC-Applications-Received.pdf), [2025 approvals](https://www.ihda.org/wp-content/uploads/2025/06/2025-%E2%80%93-Low-Income-Housing-Tax-Credit-LIHTC-Approved-Allocations-1.pdf), [2026 applications](https://www.ihda.org/wp-content/uploads/2026/03/2026-LIHTC-Round-for-website.pdf), [2026 approvals](https://www.ihda.org/wp-content/uploads/2026/07/2026-LIHTC-Round-Allocations-for-website.pdf).
- Federal law changes: **search summaries only** ([Nixon Peabody](https://www.nixonpeabody.com/insights/alerts/2025/07/16/low-income-housing-and-community-development-tax-credits-in-the-big-beautiful-bill), [EY](https://taxnews.ey.com/news/2025-1421)).
