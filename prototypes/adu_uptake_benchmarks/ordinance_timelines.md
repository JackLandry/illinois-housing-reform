# Benchmark ADU ordinance timelines and historical data limits

Legal timelines, verbatim primary-source quotes, and permit-history constraints for **Portland, OR**, **Minneapolis, MN**, and **Bend, OR**, explaining why each benchmark window starts where it does in [model_non_ca_adus.R](model_non_ca_adus.R) and [fit_challenge.R](fit_challenge.R) and how far back each city's permit records extend.

---

## Summary: How far back each city can go

| City | Modeled window | Earliest usable open-data year | Hard open-data cutoff | Why earlier years are excluded from the main benchmark |
| :--- | :--- | :--- | :--- | :--- |
| **Portland, OR** | `2018–2025` (or `2020–2025` in [fit_challenge.R](fit_challenge.R)) | **`1995`** (`new_sfd` from `1994-08`; `demo` from `2005-01`) | `1995` in PortlandMaps ADU report | Pre-2010 \$10k–\$19k SDC fees (`2–28/yr`) and the `2010–2018` unconditional SDC-waiver/STR boom (`54–374/yr`) reflect different fee regimes; 2020–2024 ACS covariates drift for 1995–2017 |
| **Minneapolis, MN** | `2022–2025` | **`2017`** (`2016-12-02` partial month) | `CCS_Permits` starts December 2016 | March 6, 2021 ordinance removed owner-occupancy for detached/attached ADUs (and May 2021 repealed parking minimums); pre-2021 rates were higher (`18–25/yr` vs. `7–10/yr`); `2015–Nov 2016` is absent from `CCS_Permits` |
| **Bend, OR** | `2020–2024` | **`2013`** (`2012-09` apps; `2013-02` issued; 0 issued in 2012) | `Permit_Applications_Point` starts 2012 | `ApplicationDescription` is blank before 2020 (`0%` in `2013–2017`, `1/61` in `2018`, `11/70` in `2019`), hiding conversions and disabling text screening; pre-2020 code mandated owner-occupancy and extra parking |

---

## 1. Portland, OR

### Legal and policy timeline

| Effective date | Ordinance / Code | Key rule change |
| :--- | :--- | :--- |
| **1991** | Zoning Code Rewrite | Consolidated Accessory Rental Units (ARUs); allowed **internal conversions only** (living area, basement, or attic; no garage conversions or detached units) with **owner-occupancy required** during and after conversion. |
| **1993 & 1996** | Albina Plan (`'a'` overlay) & Outer SE Plan | Expanded `'a'` overlay to allow additions and, in 1996, selected mapped detached units; kept owner-occupancy covenant. |
| **Feb 2, 1998** | Ord. No. 171879 (1997/98 ADU Code Expansion) | Allowed ADUs citywide (internal, additions, or **detached structures**); capped at 33% of primary house up to 800 sq ft; **dropped owner-occupancy** requirement. |
| **Mar–Dec 2004** | Ord. Nos. 178172, 178509, 178927 (Policy Pkg #2 & Code Maint.) | Standardized ADU rules citywide, removed remaining `'a'` overlay owner-occupancy rules, and allowed pre-existing garages in setbacks to convert to ADUs. |
| **Apr 24, 2010** | SDC Waiver & RICAP 5 (Ord. No. 183598) | **Waived System Development Charges (SDCs)** for ADUs (initially through June 30, 2013; repeatedly extended through **July 31, 2018**) and expanded ADU size cap from 33% to **75% of primary house** (keeping 800 sq ft max). |
| **Jan 1, 2016** | Ord. No. 187471 (Accessory Structures Update) | Updated detached accessory structure siting, setbacks, height, and lot coverage (15% covered detached structure cap, later raised to 20%). |
| **Aug 1, 2018** | Portland City Code § 17.14.070.F | Made ADU SDC waiver permanent **only for permits with intake date ≥ August 1, 2018 that record a 10-year covenant prohibiting any accessory short-term rental (ASTR)** on the property (150% repayment penalty if violated). |
| **Aug 1, 2021** | Ord. No. 190093 (Residential Infill Project, adopted Aug 12, 2020) | Amended Ch. 33.205 to allow **up to two ADUs** on qualifying R20–R2.5 single-dwelling lots (at least one detached) and **one detached ADU with a duplex**, adding visitability standards for 3+ unit sites; no extra on-site parking required. |

### Primary sources and quotes

1. **1991–2016 regulatory and permit history — [Portland BPS, *Accessory Structures Zoning Code Update: As Adopted Report* (Jan. 2016, Ord. No. 187471)](https://www.portland.gov/sites/default/files/2020-02/accessory_structures_adopted_report.pdf):**
   - **Pre-1998 internal-only era & 1998 expansion (App. A, pp. 92–95):**
     > "With the zoning code rewrite in 1991, regulations for accessory rental units (the precursor to ADUs) were consolidated into a single code chapter. At that time, an accessory rental unit could only be created through an internal conversion within the house, not as a detached structure, nor as a house expansion. During the 1990’s, the implementation of the ‘a’ overlay in 1993 and the ADU code expansion project in 1997/98 expanded the situations where ADUs are allowed."
   - **1997/98 Code Expansion (App. A, p. 95):**
     > "This project expanded the situations where ADUs were allowed and was effective Feb ‘98. (Note that document research stated only 50 ARUs legally created between 1981 and 1996.) Specific changes included: • An ADU can be created through expanding floor area, including a detached structure. • Size limits created (33% of primary dwelling up to 800 sq ft) • Owner occupancy provisions dropped."
   - **2004 Citywide Standardization (App. A, p. 95):**
     > "Removed ADU standards from the ‘a’ overlay. • Removed any owner-occupancy requirements as these were not effective. Expanded/merged ADU regulations to apply to all ADUs citywide."
   - **2010 SDC Waiver & RICAP 5 size limit increase (App. A, p. 96):**
     > "Waived the SDC charges applied to ADUs effective immediately, through June, 30 2013. Later resolutions extended this waiver through July 31, 2016." ... "Expanding the maximum size of an ADU to 75% of house while keeping 800 sq. ft. limit."
   - **Effect of the 2010 SDC waiver (App. A, p. 96):**
     > "Although increasing interest and financing opportunities for ADUs have partially led to this upsurge, the biggest reason for the increase may be due to the wavier of System Development Charges (SDC) for ADUs that went into effect in April of 2010... The ADU waiver for these fees resulted in an immediate increase of permits in 2010 over 2009, and that number has been steadily increasing since."

2. **August 1, 2018 permanent SDC waiver and 10-year short-term rental covenant — [Portland City Code § 17.14.070.F](https://www.portland.gov/code/17/14/070) and [Portland ADU SDC Waiver Program](https://www.portland.gov/bds/adu-sdc-waiver):**
   - **PCC § 17.14.070.F.1–2:**
     > "1. The building permit application for the accessory dwelling unit must have an intake date of August 1, 2018, or later.
     > 2. Prior to issuance of a building permit for the accessory dwelling unit, the applicant must submit a recorded covenant on a form provided by the revenue service and program of the City Administrator. The covenant will prohibit the use of the accessory dwelling unit or any other structure on the property as an accessory short-term rental, as that term is defined in Chapter 33.207 of Portland City Code, for a period of 10 years from the date of permit final inspection. The covenant must be recorded in the deed records for the property before the City will issue the building permit."
   - **PCC § 17.14.070.F.4.a (violation/revocation penalty):**
     > "The exemption will be terminated and all previously exempt portions of system development charges will become immediately due and payable by the then-owner of the property. The amount owing will be 150 percent of the rates in effect at the time the violation is identified or the covenant is terminated, whichever is later."
   - **Portland ADU SDC Waiver Program guidance:**
     > "This waiver program is for new ADUs that are owner-occupied or rented on a month-to-month basis or longer. It does not include ADUs built to be accessory short-term rentals or rented on a less-than-monthly basis."

3. **August 1, 2021 Residential Infill Project (two-ADU allowance) — [Portland RIP Project Page](https://www.portland.gov/bps/planning/rip), [Portland Zoning Code Chapter 33.205](https://www.portland.gov/sites/default/files/code/205-acc-dwelling-unit_1.pdf), and [ADU Zoning Overview](https://www.portland.gov/ppd/zoning-land-use/zoning-code-overview/adu-zoning):**
   - **RIP effective dates ([Portland.gov RIP page](https://www.portland.gov/bps/planning/rip)):**
     > "City Council adopted RIP, including the deeper affordability bonus and the historic resource demolition disincentive amendments, on Aug. 12, 2020. Most changes — including rezones, new overlay zones, increased options for housing, and limits on building scale — went into effect on Aug. 1, 2021."
   - **Two-ADU rule (`PCC § 33.205.020.B.2.a`):**
     > "two accessory dwelling units are allowed on a site with a house, attached house or manufactured home in the R20 through R2.5 zones when the lot meets the minimum lot area requirement stated in Table 205-2. If there are two accessory dwelling units on the site, at least one must be detached from the primary structure."
   - **Amendment history (`PCC § 33.205` footer):**
     > "(Amended by: Ord. No. 171879, effective 2/2/98; ... Ord. No. 183598, effective 4/24/10; ... Ord. No. 187471, effective 1/1/16; Ord. No. 190093, effective 8/1/21; ...)"
   - **Parking ([ADU Zoning Overview](https://www.portland.gov/ppd/zoning-land-use/zoning-code-overview/adu-zoning)):**
     > "No extra on-site parking is needed for an ADU."

### Challenge estimation window

The [five-city analysis](output/challenge_multilevel.md) uses 2020–2025. Of the 135 screened Portland permits issued in 2019, 31 records were created before the August 2018 waiver change. That fell to 3 of 105 in 2020. Record creation approximates intake. We keep the earlier years for detecting previous ADUs on the same site and test alternative start dates in the report.

### Permit-history check (`1995–2025`)

- `data/raw/adu_benchmarks/portland/portland_adu_permits.csv` has 4,953 records from January 1995 onward, and `data/raw/adu_benchmarks/portland/portland_new_sfd_permits_199408_20261215.csv` begins August 1994. `FOLDER_DESCRIPTION` is 100% populated across 1995–2017 and coordinates (`OR_STP_X`, `OR_STP_Y`) are nearly complete (`0` unresolved in 1995–2005 and 2007–2015, `1` in 2006, `6` in 2016, `18` in 2017).
- Running the same single-dwelling (`R2.5`, `R5`, `R7`, `R10`, `R20`, `RF`) tract and new-SFD (±365d) screens across `1995–2025` yields existing-SF ADU counts of:
  - `1995–2009`: `7, 2, 2, 15, 14, 12, 13, 11, 20, 25, 21, 22, 28, 16, 11` (pre-waiver era)
  - `2010–2017`: `54, 76, 107, 105, 137, 213, 374, 271` (unconditional SDC waiver boom)
  - `2018–2025`: `252, 135, 105, 112, 105, 101, 76, 74` (compared with `253, 135, 105, 113, 108, 101, 77, 76` = `968` when parcel-deduplicating only within `2018–2025`).

---

## 2. Minneapolis, MN

### Legal and policy timeline

| Effective / adopted date | Ordinance / Code | Key rule change |
| :--- | :--- | :--- |
| **Dec 5, 2014** | Ord. Nos. 2014-Or-116 through -122 | Legalized **internal, attached, and detached ADUs** citywide accessory to single- and two-family dwellings; **required owner-occupancy (homesteaded property)** for all ADU types. |
| **Mar 6, 2021** | Ord. No. 2021-009 (`2019-01207`) | **Eliminated owner-occupancy** for **detached and attached ADUs**; **retained** owner-occupancy and recorded deed covenant (`MCO § 550.1440(5)`) for **internal ADUs**. |
| **May 22, 2021** | Ord. No. 2021-023 (`2020-00704`, adopted May 17, 2021) | Implemented Minneapolis 2040 comprehensive parking reform, **eliminating minimum off-street parking requirements** citywide (including for principal homes and ADUs). |

### Primary sources and quotes

1. **December 5, 2014 legalization — [Minneapolis City Planning Commission, *2014 Annual Report* (p. 17)](https://www.minneapolismn.gov/media/-www-content-assets/documents/2014-City-Planning-Commission-Annual-Report.pdf):**
   > "Ordinance No. 2014-Or-116, -117, -118, -119, -120, -121, -122 (adopted 12/5/2014). This amendment establishes regulations for accessory dwelling units (ADUs) and authorizes ADUs accessory to single- and two-family dwellings citywide. (Chapters 520, 521, 525, 535, 537, 541 and 551)."

2. **March 6, 2021 owner-occupancy amendment — [2021 City Planning Commission Annual Report](https://www.minneapolismn.gov/media/-www-content-assets/documents/2021-City-Planning-Commission-Annual-Report.pdf) and [2021 Zoning Board of Adjustment Annual Report](https://www.minneapolismn.gov/media/-www-content-assets/documents/2021-Zoning-Board-of-Adjustment-Annual-Report.pdf) (see also [Ordinance No. 2021-009](https://lims.minneapolismn.gov/Download/MetaData/20559/Council%20Acts%20-%20Ordinance%20No.%202021-009_Id_20559.pdf) and [Ordinance file 23290](https://lims.minneapolismn.gov/Download/FileV2/23290/Owner-Occupancy-Accessory-Dwelling-Units-Ordinance.pdf), note `lims.minneapolismn.gov` returned HTTP 403 to curl):**
   - **2021 CPC Annual Report (Owner-occupancy requirement for accessory dwelling units):**
     > "This amendment allowed the establishment of accessory dwelling units (ADUs) accessory to both owner-occupied and non-owner-occupied single- and two-family dwellings. Since ADUs were legalized in Minneapolis in 2014, they have only been permitted on homesteaded properties (CPC January 25, 2021, 2019-01207)."
   - **2021 ZBA Annual Report:**
     > "Striking the owner-occupancy requirement pertaining to accessory dwelling units: This amendment removed the owner-occupancy requirement pertaining to detached and attached accessory dwelling units, allowing their establishment accessory to non-owner-occupied single- and two-family dwellings. The amendment was adopted on 3/6/2021."

3. **Retained internal-ADU owner-occupancy covenant & parking repeal — [Minneapolis *Accessory Dwelling Unit Application* (Rev. July 2024, pp. 1–2)](https://www.minneapolismn.gov/media/-www-content-assets/documents/planning-and-zoning/Accessory-Dwelling-Unit-Application.pdf) and [*Covenant for Accessory Dwelling Unit*](https://www.minneapolismn.gov/media/-www-content-assets/documents/planning-and-zoning/Recording-ADU-Covenants.pdf):**
   - **ADU Application Packet (p. 1 & Table p. 2):**
     > "For internal ADUs, the property owner must reside in one of the units as their primary residence and this restriction must be recorded on the deed."
     >
     > Table row **OWNER-OCCUPANCY**: Internal: *"The property owner must reside in either the main house or in the ADU as their primary residence. This restriction must be recorded on the deed."* | Attached: *"Not applicable."* | Detached: *"Not applicable."*
     >
     > Table row **PARKING**: *"There is not a minimum or maximum parking requirement for the principal structure or for the accessory dwelling unit."*
   - **Recording ADU Covenants (`MCO § 550.1440(5)`):**
     > "Section 550.1440 (5) requires the owner of property to record a Covenant in the real estate records, before a building permit for an accessory use structure can be obtained." ... "The restrictions include that an owner of the property shall occupy at least one dwelling unit on the zoning lot as their primary place of residence, or, the owner shall remove those features of the accessory dwelling unit that make it a dwelling unit, as determined by the City of Minneapolis."

4. **May 2021 parking minimum elimination — [2021 ZBA Annual Report](https://www.minneapolismn.gov/media/-www-content-assets/documents/2021-Zoning-Board-of-Adjustment-Annual-Report.pdf) (see also [Ordinance No. 2021-023](https://lims.minneapolismn.gov/Download/MetaData/21592/Council%20Acts%20-%20Ordinance%20No.%202021-023_Id_21592.pdf)):**
   > "Amending regulations related to off-street parking and loading as well as travel demand management: These amendments eliminated minimum parking requirements, introduced maximum parking requirements, increased bicycle parking requirements, and created a more consistent and robust travel demand management ordinance. These amendments directly addressed key goals of the Minneapolis 2040 Plan. The amendments were adopted on 5/17/2021 and went into effect on 5/22/2021."

### Permit-history check (`2016–2025`)

- Although [prepare_inputs.py](prepare_inputs.py) queried `CCS_Permits` from `2015-01-01`, **every extract from `CCS_Permits` begins in December 2016**: `2016-12-02` in `data/raw/adu_benchmarks/minneapolis/minneapolis_adu_permits.csv`, `2016-12-05` in `data/raw/adu_benchmarks/minneapolis/minneapolis_new_sfd_permits_201501_20261215.csv`, and `2016-12-08` in `data/raw/adu_benchmarks/minneapolis/minneapolis_sfd_demo_permits_201501_20261215.csv`.
- Thus `2016` contains only December (8 raw candidates, 3 qualifying existing-SF ADUs), **`2017` is the earliest full calendar year**, and `2015–Nov 2016` permits following the December 2014 legalization are absent from `CCS_Permits`.
- Under the identical screening rules in [benchmark_helpers.R](benchmark_helpers.R), qualifying existing-SF ADUs were `25, 22, 25, 18` in `2017–2020` and `9` in `2021`, before dropping to `10, 7, 10, 8` in `2022–2025` (driven largely by internal conversions falling from `11–12/yr` in `2017–2019` to `1–3/yr` in `2022–2025`). Also note that early-2017 permits lack a full 365-day prior new-SFD lookback (`new_sfd` begins `2016-12-05`), though all five `workType == "New"` qualifying ADUs in 2017 were verified as detached garage/backyard ADUs on existing lots.

---

## 3. Bend, OR (and Oregon State Statutes)

### Legal and policy timeline

| Operative / effective date | Statute / Ordinance | Key rule change |
| :--- | :--- | :--- |
| **Pre-2018** | Bend Development Code (BDC § 3.6.200) | Allowed one ADU subject to local **off-street parking**, **owner-occupancy**, and sidewalk frontage requirements. |
| **June 2018** | Bend Ord. No. NS-2308 (PZ-18-0193) | Removed mandatory sidewalk requirement for ADUs (via search summary; `bendoregon.gov` returned HTTP 403 to direct fetch). |
| **July 1, 2018** | Oregon SB 1051 (2017) & HB 4031 (2018) (`ORS 197.312(5)`) | Required Oregon cities >2,500 population to allow at least one ADU per detached single-family dwelling within UGBs, "subject to reasonable local regulations relating to siting and design." |
| **Jan 1, 2020** (local code Ord. NS-2389 in Oct 2020) | Oregon HB 2001 (`Or. Laws 2019, ch. 639, § 7`, signed Aug 8, 2019; now `ORS 197A.425`) | Barred local governments from requiring **owner-occupancy** or **additional off-street parking** for ADUs (except vacation occupancies under ORS 90.100). |
| **July 18, 2025** | Bend Ord. No. NS-2532 (adopted June 18, 2025) | Amended BDC 3.6.200(B) to legalize **two ADUs per single-unit lot** (`800` sq ft max first ADU, `500` sq ft max second ADU, no parking requirement, sewer-capacity screen, excluding middle-housing land divisions and cottage developments). |

### Primary sources and quotes

1. **Oregon SB 1051 (2017, operative July 1, 2018) — [Enrolled SB 1051 (§ 6, § 12)](https://olis.oregonlegislature.gov/liz/2017R1/Downloads/MeasureDocument/SB1051/Enrolled):**
   > "(5)(a) A city with a population greater than 2,500 or a county with a population greater than 15,000 shall allow in areas zoned for detached single-family dwellings the development of at least one accessory dwelling unit for each detached single-family dwelling, subject to reasonable local regulations relating to siting and design.
   > (b) As used in this subsection, 'accessory dwelling unit' means an interior, attached or detached residential structure that is used in connection with or that is accessory to a single-family dwelling."
   >
   > "SECTION 12. The amendments to ORS 197.312, 215.416 and 227.175 by sections 2, 3 and 6 of this 2017 Act become operative on July 1, 2018."

2. **Oregon HB 2001 (2019, operative Jan. 1, 2020) — [Enrolled HB 2001 (§ 7, § 14)](https://olis.oregonlegislature.gov/liz/2019R1/Downloads/MeasureDocument/HB2001/Enrolled) and codified [ORS 197A.425](https://www.oregonlegislature.gov/bills_laws/ors/ors197A.html):**
   > "(B) 'Reasonable local regulations relating to siting and design' does not include owner-occupancy requirements of either the primary or accessory structure or requirements to construct additional off-street parking.
   > (6) Subsection (5) of this section does not prohibit local governments from regulating vacation occupancies, as defined in ORS 90.100, to require owner-occupancy or off-street parking."
   >
   > "SECTION 14. (1) Sections 2, 12 and 13 of this 2019 Act and the amendments to ORS 197.296, 197.303, 197.312 and 455.610 and section 1, chapter 47, Oregon Laws 2018, by sections 5 to 9 of this 2019 Act become operative on January 1, 2020."

3. **Oregon DLCD implementation guidance — [DLCD, *Guidance on Implementing the Accessory Dwelling Units (ADU) Requirement Under Oregon Senate Bill 1051, Updated to Include HB 2001 (2019)* (Sept. 2019, pp. 2–3)](https://www.oregon.gov/lcd/Publications/ADU_Guidance_updatedSept2019.pdf):**
   > "On August 8, 2019, Governor Brown signed HB 2001, which established that off-street parking and owner-occupancy requirements are not 'reasonable local regulations relating to siting and design.' This means that, even if a local development code requires off-street parking and owner-occupancy, as of January 1, 2020, local jurisdictions may not mandate off-street parking spaces for ADUs nor require a property owner to live in either a primary or accessory dwelling. The law provides an exception for ADUs that are used as vacation rentals, which may be mandated to provide off-street parking or have owner-occupancy requirements."

4. **Bend local ordinances (`NS-2308`, `NS-2389`, `NS-2532`):**
   - [Ordinance No. NS-2532](https://bendoregon.gov/wp-content/uploads/2025/12/NS-2532-Ordinance.pdf) (adopted June 18, 2025; effective July 18, 2025; previously inspected in full pp. 1–40 for [README.md](README.md) and [non_ca_adu_summary.md](output/non_ca_adu_summary.md); direct `curl` returned HTTP 403 in this session): legalized two ADUs per single-unit lot (`800` sq ft max first ADU, `500` sq ft max second ADU, no parking requirement, sewer-capacity screen, excluding middle-housing land divisions and cottage developments), and includes a `2000–2023` historical ADU chart on p. 30.
   - Ordinance No. NS-2308 (PZ-18-0193, 2018) removed mandatory ADU sidewalk requirements, and Ordinance No. NS-2389 (adopted Oct. 2020) updated Bend's comprehensive plan and development code for HB 2001 (via search summary; `bendoregon.gov` and `bend.municipal.codes` returned HTTP 403).

### Permit-history check (`2012–2025`)

- `Permit_Applications_Point` begins in **2012**: `data/raw/adu_benchmarks/bend/bend_new_sfd_permits_201201_20261215.csv` starts `2012-01-04`, and `data/raw/adu_benchmarks/bend/bend_adu_permits_20261215.csv` has applications starting `2012-09-18` and issued ADUs starting `2013-02-22` (0 issued in 2012).
- **Pre-2020 schema gap:** `ApplicationDescription` in `data/raw/adu_benchmarks/bend/bend_adu_permits_20261215.csv` is blank for `0/13, 0/15, 0/25, 0/45, 0/48` rows in `2013–2017`, `1/61` in `2018`, and `11/70` in `2019` (versus `67/80` in `2020` and `100%` in `2021–2025`); `data/raw/adu_benchmarks/bend/bend_non_sf_permits_201201_20261215.csv` likewise has `0` descriptions in `2012–2017`, `5/133` in `2018`, and `76/186` in `2019`, and `TypeDesc` has `0` `Renovation/Alteration` or `Addition` rows in `2013–2020`.
- Consequently, pre-2020 queries can only capture permits explicitly coded `UseDesc = 'Accessory Dwelling Unit'` (`TypeDesc = 'New Construction/Installation'`: `6, 11, 20, 32, 39, 46, 47` existing-SF ADUs in modeled tracts across `2013–2019`), missing interior/garage conversions (`0` detected in `2013–2018` and `1` in `2019–2020`, vs. `12, 18, 6, 14` in `2021–2024`) and losing text-based screening for negated mentions, legalizations, and non-SF hosts.
