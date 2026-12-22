# Preapproval-to-construction-permit progression and other Chicago data

Analysis and catalog audit: October 18, 2026. Matched permit issue dates extend through October 16, 2026. No construction estimate or inclusion rule was changed for this summary.

## What share of issued preapprovals has a construction permit?

Here the denominator is application records currently marked historical **Issued** or current **Pre-Certified**, including **Pre-Certified: admin adjust**. It excludes submitted, denied, canceled and other nonapproved statuses. The numerator is those records with at least one subsequent qualifying, exact-normalized-address ADU construction permit family in the existing broader matcher. Count each application once even if it links to several permits. These are application-record rates, not ratios of raw permit counts or ADU-unit totals.

| Application feed | Issued/pre-certified applications | With a matched construction permit | Observed share |
| --- | ---: | ---: | ---: |
| Historical | 816 | 370 | 45.3% |
| Current | 509 | 26 | 5.1% |
| Combined | 1,325 | 396 | 29.9% |

The historical feed is the more useful guide to a mature observed progression rate: **about 45% of issued preapprovals have a matched permit so far**. Current-feed applications have much less time to reach the building-permit stage. The combined 29.9% should not be treated as a final conversion probability or evidence that the newer program has a lower eventual success rate. Feeds also overlap the ordinance transition, so feed and effective ordinance stage are not interchangeable.

Collapsing approved records to normalized addresses gives nearly the same result: historical 351/782 = 44.9%; current 26/502 = 5.2%; combined 377/1,273 = 29.6%. The combined address denominator removes addresses occurring in both feeds.

If the denominator instead includes **all submitted application statuses**, the share is 430/1,591 = 27.0%. That answers a different question because it includes applications that were never approved.

### Equal observation windows after recorded approval

Use the previously prepared `approval_permit_fixed_followup.csv`, which includes only approved applications old enough to observe the entire window. Permit issuance must occur within the nonnegative interval after the recorded approval-status date.

| Feed | Window after recorded approval | Approvals with complete follow-up | Matched permit in window | Share |
| --- | ---: | ---: | ---: | ---: |
| Historical | 365 days | 768 | 294 | 38.3% |
| Historical | 730 days | 632 | 276 | 43.7% |
| Current | 180 days | 113 | 11 | 9.7% |

The one- and two-year denominators are different cohorts; their numerators should not be subtracted. Historical approval dates use last-status-update proxies, and current dates record assignment of the current status. Date inconsistencies remain flagged in the timing analysis. These are observed matches among repeated application records, with incomplete identification of larger projects, address variations, pending permits and differently worded ADU scopes. An unmatched record is not proof that no construction permit exists.

Source files: `construction_application_status.csv`, `construction_by_application_status.csv`, and `approval_permit_fixed_followup.csv`. Related methods: [construction follow-up](construction_followup.md) and [approval-to-permit timing](approval_permit_timing.md).

## Other ADU data on the Chicago portal

The live Socrata catalog was searched within the Chicago domain for **additional dwelling**, **accessory dwelling**, **ADU**, **certificate of occupancy**, and **building inspections**. The exact queries, results, resource descriptions and relevant schemas are preserved in `portal_catalog_audit_20261018.json` and `portal_resource_audit_20261018.json`. This was a metadata/catalog audit; new citywide permit or violation rows were not downloaded.

### ADU-specific resources

- [Historical applications — xbwc-ntpx](https://data.cityofchicago.org/d/xbwc-ntpx) and [current applications — j4h8-ug9m](https://data.cityofchicago.org/d/j4h8-ug9m) are the two underlying application datasets already used. The current schema does not contain a DOB building-permit number or a dated construction-completion field.
- [Preapprovals Issued – Historical — pzvt-tadb](https://data.cityofchicago.org/d/pzvt-tadb) is a filtered view of historical applications with Issued status. It is not another construction-permit dataset.
- [Additional Dwelling Unit Areas — ttjb-ayff](https://data.cityofchicago.org/d/ttjb-ayff) contains the original five pilot-area polygons, last updated July 2021. It is not the current expansion boundary inventory. Its [map — n8dk-kjjn](https://data.cityofchicago.org/d/n8dk-kjjn) and the [application map by community area — smqg-b5t3](https://data.cityofchicago.org/d/smqg-b5t3) are derived geographic views, rather than independent construction records. The expansion analysis uses the current City GIS zoning and RS-area layers documented in the denominator report.

**No separate ADU construction/completion register, comprehensive citywide final-inspection table, standalone occupancy-certificate table, or official DOH-preapproval-to-DOB-permit crosswalk was located in this catalog search.** This describes what the search found, rather than proving that the City holds no such internal data.

### Useful general datasets

1. **[Building Permits — ydr8-5enu](https://data.cityofchicago.org/d/ydr8-5enu).** Already used for the construction matching. Includes permit numbers, application-start and issue dates, work descriptions, property PINs, fees, reported project costs, current permit status and current milestone; some fields are unavailable for some permits. Milestones can record completion or occupancy-certificate status, but these are current labels rather than a full dated milestone history. The catalog description covers issued permits from 2006 onward, excluding voided or revoked permits. For most permit types, ISSUE_DATE means ready to issue subject to fee payment, rather than confirmation that the owner paid and began work. REPORTED_COST is an applicant's estimate for the whole permitted scope, which can include more than the ADU. This is the main public source beyond preapproval records.
2. **[Building Violations — 22u3-xenr](https://data.cityofchicago.org/d/22u3-xenr).** Contains inspection identifiers, inspection category/status, dates, violation descriptions, inspector comments and property-group keys. It may help identify unauthorized apartments and legalization cases. It is a violations dataset and does not supply a comprehensive inventory of successful construction inspections or completed ADUs. Multiple violations can belong to one inspection; several addresses can share a property-group key.
3. **[Micro-Market Recovery Program – Permits — 4dpw-9rts](https://data.cityofchicago.org/d/4dpw-9rts)** and **[Violations and Inspections — ujwc-724r](https://data.cityofchicago.org/d/ujwc-724r).** Potential supplemental links for properties inside MMRP zones. The tables provide permit/case primary keys, address-group identifiers, permit status/activity dates and inspection details. Coverage is restricted to those program geographies. The inspection dataset explicitly includes inspections **only when at least one violation was written**, so it cannot measure all final approvals. Both tables had October 17, 2026 row updates at this audit.

The catalog also returned [Lending Equity – Residential Lending — b77m-uuhb](https://data.cityofchicago.org/d/b77m-uuhb). Its schema has census tract and total dwelling units, but no identified ADU-specific flag or property address; it does not provide a direct ADU financing-to-construction crosswalk.

### Records available through another City interface

The City's [Building Permit and Inspection Records](https://webapps1.chicago.gov/buildingrecords/) address lookup provides additional permit and inspection detail outside the bulk data portal. The prior [inspection sample](../inspection_audit_20261018.md) documents its use. It is useful for targeted review; it is not the same as finding a new downloadable citywide ADU outcome dataset.

The most useful additional administrative extract would be an official DOH application ID → DOB permit/application number crosswalk, with approved quantities, legalization indicators and dated project activity. It would improve identification of permits even under the existing assumption that permitting implies construction. No records request has been submitted.

## Does an official crosswalk actually exist?

**Its existence has not been confirmed.** The recommendation above identifies data worth asking the City about; it does not establish that either department maintains a ready-made linked table. The public schemas contain no direct application-to-permit join field, and the catalog/search audit did not locate a published official crosswalk. A DOB permit identifier might be retained in internal application fields or attachments, but that remains unverified. The City's documented sequence of DOH pre-certification followed by DOB permitting establishes a workflow, not a structured database link. See the [City ADU program](https://chicago.gov/ADU).

A follow-up search did identify a relevant third-party feature: Chicago Cityscape's [September 17, 2026 update](https://help.chicagocityscape.com/help/whatsnew) says its permit pages display the preapproval's ordinance era and date. This establishes that Cityscape presents links between preapprovals and permits. The public update does not establish whether Cityscape obtained an official crosswalk, matched addresses itself, or uses another method; that provenance and export availability remain unconfirmed.

The appropriate next inquiry to the City's ADU team, listed at **ADU@cityofchicago.org**, is whether DOH or DOB retains both identifiers in existing records, whether those identifiers can be exported, and what dates/projects are covered. A request could also ask about permit references in application attachments if a structured field does not exist. No inquiry or FOIA request has been sent.

## Existing units legalized through an ADU permit

Chicago's [ADU grant program guidance](https://nhschicago.org/additional-dwelling-unit-manual/) describes a path to legalize units built without the required approvals. That differs from grandfathering a unit that was lawful when established and later became nonconforming under changed zoning. See [Chicago Zoning Ordinance §17-15-0100](https://codelibrary.amlegal.com/codes/chicago/latest/chicago_il/0-0-0-2684444). An existing unpermitted unit does not automatically become lawful merely because the zoning now allows an ADU.

For example, [City permit 100956958](https://data.cityofchicago.org/resource/ydr8-5enu.json?permit_=100956958), retained in the October 18 permit extract, describes legalizing an existing basement apartment as a third dwelling. The scope specifies electrical and HVAC work without a change to the floor layout. This is a permit for work on an apartment that already physically existed. It does not establish that the work was done or that a new physical unit was created. The audit did not establish a general exemption from permits for legalizations or identify a verified zero-work path for unpermitted units.

The October 18 selected project file has **22 of 448 permit-linked units** at addresses with a text-based legalization flag (`any_legalization` in `construction_assumed_projects.csv`). This is a screening flag, not a confirmed count of all previously existing units or a measure of how much work each required. Keep these units in the gross permit-linked total; present legalization flags separately when discussing newly created physical housing. A preapproval without a matched permit should not be classified as a legalization on that basis alone.

Suggested addition to the City inquiry: “Do your records distinguish newly created ADUs from legalizations of units that already existed, including cases where no new construction was needed?”
