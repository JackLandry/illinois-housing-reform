# Why Census ACL Housing-Unit Growth Exceeds BPS: The Role of MAF Geocoding and Parcel Address Matching (PAM)

This note documents how the Census Bureau's two-step Master Address File (MAF) pipeline—address ingestion followed by block geocoding—and the **Spring 2023** rollout of automated **Parcel Address Matching (PAM)** can inflate housing-unit growth in the public **Address Count Listing (ACL / ADL)** files relative to the **Building Permits Survey (BPS)**.

---

## 1. Two Separate Steps: MAF Ingestion vs. Block Geocoding

In the Census Bureau's address pipeline, **entering the MAF** and **appearing in block-level Census counts (including ACL)** are two separate steps.

Twice a year, the Census Bureau ingests updates from the USPS Delivery Sequence File (DSF). However, DSF records contain postal addresses and ZIP codes—not census tabulation blocks. Historically, Census geocoded DSF records by matching street addresses against TIGER road address ranges. When a street range is missing or an address is irregular, the record sits in the MAF **ungeocoded** and is excluded from block-level counts until it receives a block geocode.

Verbatim from Census's June 2025 *Geographic Support Program Address Maintenance Strategy* whitepaper ([`data/docs/addcount/Geographic_Support_Program-AMS_whitepaper.pdf`](../data/docs/addcount/Geographic_Support_Program-AMS_whitepaper.pdf)):

> *"The Census Bureau updates the MAF with the most current version of the nation-wide USPS DSF every six months. The DSF is the primary source of address and ZIP Code information for the MAF, **however the Census Bureau must also associate, or geocode, MAF addresses with census blocks for these addresses to be included in the census.**"* (p. 22)

> *"Improved address ranges improve the automated geocoding routines used to geocode addresses provided in the DSF twice a year and **decrease the number of ungeocoded records in the MAF.**"* (p. 14)

Census also observed this exact phenomenon during 2020 In-Field Address Canvassing (IFAC):

> *"668,000, or 57 percent [of the 1.3 million addresses added during IFAC], were **part of the MAF prior to IFAC, but missing an attribute (e.g., census block geocode) required to be part of the 2020 Census enumeration universe.**"* (p. 6)

Because public ACL files only tabulate housing units by census block (`BLOCK_GEOID`), **there is no public way to observe ungeocoded MAF records**—and any operation that assigns block geocodes to existing ungeocoded MAF records will register as "new" housing-unit growth in ACL.

---

## 2. Spring 2023 Rollout of Parcel Address Matching (PAM)

Starting in **Spring 2023**, the Census Bureau began running automated **Parcel Address Matching (PAM)** every six months using commercial nationwide parcel boundaries, building footprints, and address point datasets:

> *"Nation-wide parcel datasets are a valuable new complement to the DSF, because they enable DSF and MAF addresses to be more precisely associated with latitude and longitude coordinates to improve geocoding, and **serve as a secondary source of new addresses.**"* (p. 22)

> *"As a point of comparison, it took three years and an average of 120 clerical staff to geocode 1.8 million addresses prior to the 2020 Census. **Using PAM, it took less than two years, with an average of 20 staff, to geocode 3,171,143 million [sic] addresses.** PAM also added coordinates for 10,957,995 million [sic] addresses that had only a block assignment, making them easier for field staff to locate for enumeration or follow-up."* (pp. 22–23; *"million"* appears as a typo in the PDF alongside the exact integers)

> *"Since Spring 2023, PAM has improved the location of 50,306,105 million [sic] MAF address coordinates and verified the location of 75,012,995 million [sic] MAF address coordinates."* (p. 23)

The whitepaper's Conclusion explicitly confirms that these 3.1+ million records were **previously ungeocoded MAF addresses**:

> *"[PAM] has enabled the Census Bureau to efficiently adjust the location of over 50 million MAF addresses, insert coordinates for nearly 11 million MAF addresses that lacked them, and **geocode and insert MSPs [Master Structure Points] for over 3.1 million previously ungeocoded MAF addresses** in a fraction of the time it took to complete these activities using manual processes."* (p. 37)

---

## 3. Empirical Comparison: U.S. ACL vs. BPS (2023–2026)

Across the 50 states + DC (`data/raw/addcount/` vs. `data/raw/bps/state/`):

| Period | ACL Net Change (50 States + DC) | BPS Permitted Units | Ratio (ACL / BPS) | Excess (ACL − BPS) |
| --- | ---: | ---: | ---: | ---: |
| `Dec 2023 → Dec 2024` | +2,803,861 | 1,478,000 (2024) | 1.90× | +1,325,861 |
| `Dec 2024 → Dec 2025` | +3,230,541 | 1,431,616 (2025) | 2.26× | +1,798,925 |
| `Jul 2023 → Jul 2026` (3 yrs, unlagged) | +7,657,513 | 4,420,718 (2023–2025) | 1.73× | +3,236,795 |
| `Jul 2023 → Jul 2026` (3 yrs, 2-yr lag) | +7,657,513 | 4,928,620 (2021–2023) | 1.55× | +2,728,893 |

Over `Jul 2023 → Jul 2026`, ACL net growth exceeds unlagged BPS in **50 of 51** jurisdictions (median state ratio **1.74×**, IQR **1.57×–2.04×**).

---

## 4. What Is Documented vs. What Is Inferred

Connecting PAM to the ACL-versus-BPS gap is an **inference**—the whitepaper does not mention ACL by name or decompose the 3.17M newly geocoded addresses. Specifically, public data cannot separate:

1. **Residential vs. non-residential share:** The whitepaper reports `3,171,143` *"addresses"*, not strictly *"housing units"* (though residential units make up the vast majority of the MAF).
2. **Pre-2023 backlog vs. faster geocoding of new construction:** Some portion of the 3.17M may be **newly built 2023–2025 homes** (e.g., new subdivisions lacking TIGER road ranges) that PAM simply geocoded *faster* than older clerical workflows, rather than pre-2023 existing stock.

However, **faster geocoding of new construction alone cannot explain the multi-year gap**: pulling 2023–2025 builds forward in time does not create a **+2.73M to +3.24M** 3-year excess over both 2-year-lagged (`2021–2023`) and unlagged (`2023–2025`) BPS. That persistent excess points to a combination of:
* **Pre-2023 ungeocoded MAF backlog** cleared by PAM;
* **Commercial parcel/address-point additions** not captured by BPS (conversions, ADUs, non-permit-issuing areas, manufactured homes);
* **Transitory units** added in later ACL vintages (2023–2024 ACL docs state *"not including transitory units"*, whereas the 2026 doc states *"including transitory units"*); and
* **Asymmetric MAF deletions** (conservative removal of demolished/merged units; see [`docs/BASELINE_TREND_METHODS.md`](BASELINE_TREND_METHODS.md)).
