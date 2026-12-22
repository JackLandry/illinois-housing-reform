# Which ADU rules resemble the Illinois Housing Challenge?

**Earlier analysis.** The [screened model](adu_screened_results.md) now excludes Bellevue, Cary and Montgomery County. The original results below document the decision.

The [handbook, scenario 1](../project%20rules/Participant%20Handbook.md) calls for one ADU on a parcel with an existing single-family building, detached and semi-detached options allowing at least 600 square feet, and no extra parking. A smaller completed unit can qualify. The benchmark leaves owner occupancy, fees, review speed, replacement of existing parking and internal conversions unspecified. I use attached additions as the closest proxy for semi-detached units. A basement apartment alone does not establish that a jurisdiction allows an addition.

## Compare the observed windows

Rates are screened permits per 1,000 home-years in the model's level observations. Years below are full training windows. Rates exclude years coded as adoption years one or two in Raleigh, Durham and Tacoma. Other places enter as level observations even during rule changes. The newer donors use broad single-family exposure. Rates describe activity under different market conditions and count some conversions and legalizations. They cannot establish a causal effect of any rule.

| Market | Rate | How its rules compare |
|---|---:|---|
| Chicago North and Northwest, 2022–25 | 0.463 | One detached coach house up to 700 sq ft, no extra parking, preserve required main-house spaces. No owner residence or block quota here. Conversions required a 20-year-old building. A general right to a semi-detached addition is less clear. Geographic reach was narrow. [Pilot ordinance](../chicago-adus/denominator_sources_20261018/pilot_ordinance_2020.pdf), [area rules](../chicago-adus/ordinance_timeline.md). |
| Raleigh, July 2020 onward | 0.251 | Strong rollout comparison. One by right, detached allowed, parking exemption, no owner residence. An 800 sq ft cap on common lots clears 600. Check small lots and later transit exceptions. [Size rules](https://udo.raleighnc.gov/sec-362-accessory-dwelling). |
| Durham, fall 2019 onward | 0.806 | [Expanded pre-existing rights](https://www.durhamnc.gov/3679/Expanding-Housing-Choices). Attached and detached options reported, published size descriptions differ but exceed 600. Parking changed during the window. Treat timing as an expansion. |
| Minneapolis, 2022–25 | 0.096 | Close on forms and parking. Attached and detached units shed the owner-residence condition in 2021. Internal conversions retained restrictions. The low rate is relevant even under a relatively close policy. |
| Bend, 2020–24 | 1.640 | Close on one unit, detached access and no added parking or general owner-residence mandate. Two-unit reform came after this sample. |
| Portland, 2020–25 | 0.671 | Attached and detached, no extra parking, size linked to house size. Conditional fee waiver and two ADUs on qualifying lots from August 2021 go beyond the benchmark. First-site screen limits direct double counting. |
| Tacoma, 2020–24 | 1.218 | One, no added parking, preserve main-house spaces. Detached access depended on lot eligibility. Minimum of 1,000 sq ft, 15% of lot and 85% of house means 600 requires at least 4,000 sq ft of land and about 706 sq ft of house before other constraints. [2019 city guide](https://cms.cityoftacoma.org/planning/DADU/2019_ADU%20Ilustrated%20design%20booklet.pdf). |
| Bellevue, 2021–25 | 0.428 | [Earlier rules](https://bellevuewa.gov/sites/default/files/media/file/2023/FAQs_ADU%20Reform%20LUCA_Updated.pdf) required attached or internal units and parking. [First reform](https://bellevuewa.gov/ADU-reform) eased parking and removed owner residence but did not open detached construction. Separate later changes before pooling. |
| Montgomery County permitting area, 2020–25 | 0.219 | [2019 expansion](https://www2.montgomerycountymd.gov/mcgportalapps/Press_Detail.aspx?Item_ID=23739) opened smaller lots. Detached caps of 10% of lot, 50% of primary footprint and 1,200 sq ft imply at least 6,000 sq ft of land and 1,200 sq ft footprint for 600. Parking relief depends on transit proximity. Permit notes can include existing units. |
| Cary, 2020–25 | 0.039 | Weak match. Large-lot restrictions until [June 2025 reform](https://www.carync.gov/connect-engage/transparency/public-hearings/public-hearing-cases/ldo-amendments-act-items/2024-act-items). Even then one parking space and a cap of half the house up to 800 sq ft. No full post-reform year. |
| Southern California, 2020–25 | 2.496 | Broad statewide access, substantial implementation differences. SCAG uses 2024 land use. Los Angeles is a major contributor. |
| Bay Area, 2020–25 | 1.455 | Same statewide floor. OBI uses zoning and can include lots without a single-family host. |

See the [three-city ordinance history](../prototypes/adu_uptake_benchmarks/ordinance_timelines.md) and [other city policy notes](adu_policy_documentation.md) for dates and source quality.

## California's 296 modeled areas

California protects an 800 sq ft pathway and ministerial processing, restricts owner-residence conditions and exempts smaller units from impact fees. A junior unit may coexist with a standard ADU. Those provisions can make development easier than the minimum Illinois scenario. Parking exemptions are conditional under state law, with local discretion to go further. A blanket zero-parking assumption would overstate comparability. See the [HCD handbook, parking section](https://www.hcd.ca.gov/sites/default/files/docs/policy-and-research/ADU-Handbook-Update.pdf) and [state and local timeline with individual sources](ca_adu_law_timeline.md). The model distinguishes 2020–22, 2023–24 and 2025. The last period may include legalization of older units.

| Documented local overlay | Implication |
|---|---|
| Los Angeles city and San Jose | Both updated local rules near the statewide 2020 change. Their timing cannot separate city and state effects. |
| Los Angeles County and Contra Costa County | County rules cover unincorporated territory. LA County's 2025 update and Contra Costa's 2020 ordinance have different dates. |
| Long Beach and Garden Grove | Earlier local restrictions predate the sample. Do not carry old owner or lot conditions through the state reform without verification. |
| Glendale | Published 800 sq ft pathway clears the size threshold. Historical implementation needs verification. |
| Palo Alto | Two local changes in 2020 complicate year-one interpretation. |
| Oakland | State review identified compliance issues after the 2022 ordinance. Formal statewide access could differ from local processing. |
| Fremont | 2023 update and separate permit records matter for identifying co-built units. |
| San Francisco | Local and statewide pathways coexist. Permit rows do not identify the route. |

The remaining areas have a statewide comparison only. Modeled areas use whole tracts assigned to places or county remainders. They do not correspond exactly to permitting authorities.

## Chicago influence and policy sensitivity

All figures are five-year additional Illinois permits. The shared-slope model includes state and city intercepts, year effects and California periods. The state-varying fit uses the population slope when projecting Illinois. Neither applies Chicago's fitted random effect. Removing Chicago also changes training percentiles and variance estimates.

| Model | With Chicago | Without Chicago |
|---|---:|---:|
| Expanded non-CA | 2,637 | 2,701 |
| Shared slope with CA periods | 7,063 | 7,111 |
| State-varying slope | 4,304 | 4,553 |
| State-balanced varying slope | 3,245 | 3,739 |

The shared slope changes from 0.24572 to 0.24560 without Chicago. Its statewide prediction is largely insensitive to the 28 pilot permits. Removing Cary alone raises it to 8,166 permits, Bellevue alone to 7,091, Montgomery alone to 7,316, and all three to 12,118. The joint omission removes Maryland entirely and leaves Washington represented by Tacoma alone. It changes the estimated pooling across states. The difference is not an estimate of the effect of more permissive law.

I would carry the 7,063-permit shared-slope fit as the California-inclusive candidate alongside the 2,637-permit non-CA comparison. [Validation](adu_expanded_results.md) is similar for withheld states but worse with California for withheld cities. Compare matched periods and eligible sites before selecting the headline. Prioritize Cary's pre-reform exposure, Bellevue's detached eligibility and Montgomery's lot and parking screens. A statewide rollout could support broader contractor participation and awareness, but these data do not measure that channel. The small geographic footprint alone cannot explain a low rate after dividing by exposed homes.

Run [chicago_influence.R](../prototypes/adu_uptake_benchmarks/chicago_influence.R) from the repository root after building the expanded panel. It writes market rates and exclusion fits locally. Source review was partial, covering handbook and pilot provisions, project timelines and selected public guidance and search excerpts. No full historical ordinance audit was conducted. Montgomery's primary pages were partly blocked. Unconfirmed historical details rely on project notes.
