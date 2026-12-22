# Cook County Missing Middle sales: first data check

Generated from public records on 2026-12-20. Transaction-level data and review logs remain local.

## First decision

The records identify assessor parcels in the county's two-to-six-apartment classes, but do not by themselves establish a side-by-side duplex or whether a deed sold one dwelling rather than the whole property. Among the sampled candidate filings meeting the assessor build-year window, 0 currently meet the manual evidence rule for a verified individual side. This first-stage script does not estimate a duplex-versus-detached price difference.

A checked suburban candidate outside the assessor build-year window has Cook permit descriptions `NEW 3/4 FAMILY` and a single-family demolition, while its MyDec filing is use B on one parcel. This is evidence of a permitted small-multifamily project, not proof of completion, a duplex, or an individual-side sale; the timing mismatch excludes it from price matching.

The Cook Assessor's public residential classification page, read, describes class 2-11 as two to six residential apartments and class 2-12 as two to six mixed-use apartments. The linked full classification schedule has not been read. These broad classes are not building-form or deed-scope fields; MyDec use, unit-count and parcel-count fields are retained separately and none is treated as proof that a side of a duplex sold.

Across 664 recent-build class 2-11/2-12 PINs, the permit extract returned 1112 records for 491 PINs. 35 permit descriptions across 33 PINs contain a duplex/two-family/2-unit keyword. Those PINs link to basic in-window MyDec use-B sale candidates as follows: Suburban Cook: 0; Chicago: 10. A keyword match is not a building-form or sale-scope verification; for example, one description refers to a four-unit building whose units are duplexed vertically.

## Coverage and linkage

- Assessor records: 9213 2025 characteristics cards for 8965 PINs with reported build years 2020-25.
- Cook transfer inventory: 388770 filings in use codes B, D or E recorded 2021-25. This is a selected residential-use inventory, not all Cook transfers.
- PIN-linked sale records: 5807; assessor class linked for 5796 (99.8%). Market split by reported city field: Suburban Cook: 3264; Chicago: 2543.
- Linked single-parcel filings: 5396; positive-price class 2-11 / transfer-use-B candidate filings without a reported exception by market: Suburban Cook: 0 candidate filings, 0 one-card assessor area fields; Chicago: 148 candidate filings, 138 one-card assessor area fields.
- Manual review sample: 161 filings stratified by Chicago/suburban Cook and assessor/use group; matching class 2-11/2-12 permit records: 98; verified individual sides: 0. Review evidence is recorded locally in `data/cache/missing_middle_cook/cook_manual_reviews.csv`.

## Interpretation and next step

A one-card assessor building area is not assumed to be the area of one dwelling. Multi-card PINs, missing cards, class/use disagreements, whole-building transfers, and later assessment dates remain explicit review issues. This first check does not estimate a price premium or discount, does not identify a causal effect, and does not change the app.

Review the local queue against public permits, plats, condominium declarations or property cards, recording the source and what the evidence establishes. Only after an individual dwelling sale, building form and unit-level area are all verified should nearby detached sales be matched on sale year, interior area and neighborhood. Cook County source reuse terms remain unverified.
