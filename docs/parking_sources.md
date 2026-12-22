# Parking sources: what was actually read

Updated 2026-12-16. Covers the sources behind the [parking scenario](../prototypes/parking_il/README.md), the [Chicago near-rail notes](chicago_transit_parking_rebuild.md) and the [minimums review](illinois_parking_minimums_review.md). Update it when a source is added or read more fully.

- **Full:** all of the main text and tables were read.
- **Abstract:** only the abstract was read.
- **Secondhand:** the source was not opened. The claim comes from the source named.
- **Search summary:** the source was not opened. The claim comes from a search result. Do not cite without checking.

## Studies of parking reform

| Source | Read | Notes |
|---|---|---|
| [Sohoni & Lee 2024](https://doi.org/10.1080/01944363.2023.2248093), Champaign | Full | Author copy supplied by Jack. Charts read mainly through the text. |
| [Sohoni & Lee 2025](https://doi.org/10.1177/0739456X251343047), nine cities | Full | Author copy supplied by Jack. Text and Tables 1-6 and A1-A3 read; Figures 1-4 not viewed in this reading. Table 3 (difference-in-differences) sets the model's parking curve. Commuting shares came from Figure 4, read by eye in an earlier check. |
| [Schwartz, Manville & Millard-Ball 2026](https://escholarship.org/uc/item/7kp8x4fq), UCLA synthesis | Read | Summary, when minimums bind, results by city (Table 7), housing effects. |
| [Li & Guo 2014](https://www.london.gov.uk/sites/default/files/gla_migrate_files_destination/Li%20%20Guo_Do%20Parking%20Standards%20Matter.pdf), London | Read | Supply table and Inner/Outer London results. Manuscript copy, not the published version. |
| Guo & Ren 2013, London | Secondhand | UCLA synthesis. Source of "98% from the minimum, 2% from the maximum". |
| [Hess & Rehler 2021](https://doi.org/10.1080/01944363.2020.1864225), Buffalo | Secondhand | UCLA synthesis and both Sohoni & Lee papers. Page refused access. |
| Hess & Flowers 2023, Buffalo interviews | Secondhand | Sohoni & Lee 2025. Page refused access. |
| [Gabbe, Pierce & Clowers 2020](https://doi.org/10.1016/j.landusepol.2019.104053), Seattle | Secondhand | The authors' own [magazine summary](https://transfersmagazine.org/magazine-article/issue-6/how-developers-respond-to-parking-reform/), text read through a page-reading tool; its table and figure could not be read. Source of 34% at the exact minimum, and over two-thirds where 1 space was required. |
| [Furman Center 2012](https://wagner.nyu.edu/files/faculty/publications/furman_parking_requirements_policy_brief_3_21_12_final_1.pdf), New York City | Read | Text extracted and searched; the passages on how many projects built at or close to the minimum were read. Covers 2000-2008, 5+ units, outside Manhattan. |
| Manville 2013, Los Angeles | Secondhand | UCLA synthesis. A file supplied under this title on 2026-12-15 is actually Gabbe, Manville & Osman 2021 (next row). |
| [Gabbe, Manville & Osman 2021](https://doi.org/10.5198/jtlu.2021.1758), Silicon Valley | Full | Published article supplied by Jack. Figures (maps and charts) not viewed. |
| [McDonnell, Madar & Been 2011](https://doi.org/10.1080/10511482.2011.534386), New York City | Full | The authors' 2011 conference working paper, supplied by Jack, which updates the published article. The published article was not read. |
| [Jia & Wachs 1998](https://escholarship.org/uc/item/0fm8k169), San Francisco | Full | July 1998 working paper (UCTC No. 380), supplied by Jack. Study-area map not viewed. |
| Gabbe & Pierce 2017, rent for bundled parking | Secondhand | About $1,700 a year (about $142 a month), from both Sohoni & Lee papers. The UCLA synthesis gives $204 a month; the difference was not resolved. |
| [Denver simulation 2025](https://law.du.edu/sites/default/files/2025-07/Examining%20Relationships%20between%20Eliminating%20Parking%20Minimums%20and%20New%20Housing%20Construction%20Using%20a%20Terner%20Housing%20Simulator%20Tool%20-%20August%202025%20r2.pdf) | Read | Parking assumptions and headline result. The assumptions appendix was not read. |
| [CNT, Stalled Out 2016](https://cnt.org/publications/stalled-out-how-empty-parking-spaces-diminish-neighborhood-affordability), Chicago area | Read | Sample, and supply against typical requirements. |
| [Griffith, honors thesis](https://egrove.olemiss.edu/hon_thesis/3478/) | Abstract | Full text refused access. |

### What the December 15 additions change

The checks below were run in a scratch copy of the model that writes no output files. Figures are for the current-law result of 187 homes, the result before houses were set to zero parking response and the room-on-the-lot step was limited to denser tracts (now 69).

- **The parking curve against two other cities.** Gabbe, Manville & Osman (footnote 9) report that builders supplied about 40% less parking than formerly required in Seattle (citing Gabbe, Pierce & Clowers 2020) and in London (citing Guo & Ren 2013). About 37% of Seattle commuters do not drive (ACS 2020-2024, remote workers left out), where the curve predicts a 34% cut. The earlier curve, which ignored the reform study's comparison areas, predicted 64%. This is a rough check: the commuting data are later than the Seattle study, cover the whole city, and the 40% is secondhand.
- **The room-on-the-lot step could be much larger.** Gabbe, Manville & Osman assume each space not built yields 0.75 new homes, and give no source for the figure. The model's average is about 0.08 (about 910 apartment spaces dropped, 75 homes added), after assuming parking limits only half of buildings. Using 0.75 would raise the result from 187 to about 800. It is not adopted: it comes from one dense California county and is itself an assumption.
- **How often the minimum binds.** In McDonnell, Madar & Been's 96 market-rate projects of 20 or more homes (Queens and Brooklyn, 2000-2008), 38 (40%) built exactly the minimum, 18 (19%) less, 18 up to 25% more and 22 over 25% more. Gabbe, Manville & Osman estimate that 62% of Silicon Valley apartment developments supply under 120% of the requirement. Their parking counts are estimated from building footprints and likely miss covered parking, which would overstate that share. Both fit the model's assumption that parking limits the building in half of projects, but building the minimum does not prove that parking capped the number of homes.
- **What a space is worth to residents.** Jia & Wachs estimate that off-street parking added $46,400 to a San Francisco house and $38,800 to a condominium (1996 sales, 232 units, mostly older stock; the house figure is only marginally significant). That is above the model's cost of about $18,600 for an apartment space. It describes the average space in a city where parking is scarce, not the spaces a builder would choose to drop, so the model's "half of cost" is unchanged. It does warn that dropped spaces may be worth more than half their cost in the densest places.

### Cars per household curve (added 2026-12-17)

The exploratory alternative uses ACS 2024 5-year Summary File table B25044
(tenure by vehicles available). `calibrate_curve.R` reads the seven relevant
geographies from the locally stored table: six city places and Honolulu
County, which stands in for the consolidated city-county. The data file was
read programmatically for those rows; the full B25044 table and its source
documentation were not independently reviewed. "5 or more" vehicles is
counted as five, so estimates are lower bounds; ACS margins of error are not
carried into the fit.

The cut outcomes are the same seven differences-in-differences listed above.
An inverse logistic curve (fewer cars predicts a larger parking cut) fits
almost no heterogeneity and performs worse than the commute-share curve. It is
retained only in the model's sensitivity output, not as the central
assumption. See the [worked comparison](parking_model_explained.md#step-5-predict-how-much-parking-builders-drop).

## Laws

| Source | Read | Notes |
|---|---|---|
| Chicago [SO2022-2000](https://occprodstoragev1.blob.core.usgovcloudapi.net/lsmatterattachmentspublic/96c22c3f-9fb6-4a13-8902-593d02faa3f0.pdf) | Read | Parking sections and effective date, from scanned text. |
| Chicago [SO2025-0015577](https://occprodstoragev1.blob.core.usgovcloudapi.net/matterattachmentspublic/d5cbfa2f-bfa3-4c5b-bdc8-5462044a5599.pdf) | Full | Three pages. |
| Chicago SO2015-5334 and SO2018-9304 | Read | Parking reduction section. |
| Chicago O2026-0026265 (pending) | Read | Searched for parking terms only. |
| Current Chicago zoning code | Not read | Page refused access. Whether the parking maximum is still in force is inferred from the ordinances. |
| Public Act 104-0457 (People Over Parking Act) and HB2335 | Secondhand | The state site failed its security check. Parking passages were read in summaries by the [regional transit agency](https://nita.illinois.gov/uploads/files/general/NITA-Act-Summary-June-2026-Update.pdf) and the [Illinois Municipal League](https://www.iml.org/page.cfm?key=34509). |
| City explainer on the 2022 ordinance | Not read in this check | Page refused access. Cited in the pilot note. |
| DLA Piper, Taft and Streetsblog articles | Secondhand | Read through a page-reading tool, which returned excerpts. |
| Illinois municipal zoning codes outside Chicago (44 numeric / 60 tracked places in `prototypes/parking_il/il_municipal_parking_minimums.csv`) | Search summary | Compiled 2026-12-15 from web search summaries of municipal websites, Zoneomics, eCode360, Adurulebook, and Parking Reform Network entries. Full ordinance tables were not opened directly; 16 places yielded only section numbers or cross-state ambiguity and are left `NA`. McHenry, Crystal Lake and Lockport were added 2026-12-16 from Zoneomics copies of their codes (relevant tables read by a fetch tool; official codes not checked). |

## Cost inputs

| Input | Read | Notes |
|---|---|---|
| Surface space, $8,000 | Read | [VTPI 2022](https://vtpi.org/tca/tca0504.pdf), construction cost and typical-cost tables. It gives yearly costs ($436 suburban, $872 urban); about $5,000 and $10,000 follow at 6% over 20 years, which is our assumption. |
| Garage space, $35,000 | Read | [WGI 2024](https://publications.wginc.com/hubfs/WGIs%20Parking%20Structure%20Cost%20Outlook%20for%202024.pdf), cost section and city table: Chicago $35,043, national $29,900, without land or soft costs. |
| 17-city garage figure of about $52,000 | Search summary | UCLA. The page could not be read. Used only in a test. |
| Worth of a dropped space, half its cost | No source | Reasoning: builders drop only spaces worth less than they cost. Replaced an unsupported $50 a month. |

## Single-family garages (added 2026-12-16)

| Source | Read | Notes |
|---|---|---|
| Census Survey of Construction, [parking facility of new single-family homes sold](https://www.census.gov/construction/chars/xls/soldparking_cust.xls) | Read | All four sheets opened; 2015, 2020, 2024 and 2025 rows read, with 2025 standard errors. Copy in `data/raw/census_soc/`. The table for completed homes and the house-level microdata were not opened. |

## CMAP Northeastern Illinois Development Database (added 2026-12-15)

Project records for the seven-county Chicago region: [landing page](https://cmap.illinois.gov/data/land-use/development-database/) (read through a fetch tool's summary), data dictionary PDF (text read by script; it does not define the parking column), January 2025 map layer (all records downloaded to `data/raw/cmap_ndd/`; only multifamily projects analysed). Terms of use not checked. Used in [the suburban project check](parking_suburban_projects.md); it does not feed the model.

The [density-proxy coverage check](parking_density_proxy.md) also uses these records, including components without a recorded parking count. It does not treat the records as evidence that parking limited unit counts.

The density check also read the full text of an [NCTV17 report on the proposed Belvedere](https://www.nctv17.org/news/new-212-unit-apartment-complex-proposed-for-southwest-naperville/). A Schaumburg [approval attachment](https://schaumburg.novusagenda.com/AgendaPublic/AttachmentViewer.ashx?AttachmentID=36339&ItemID=18056) was available only as a search summary because the page failed to load; neither source establishes whether parking capped homes.
