# Estimated ADU construction from applications and permits

Analysis snapshot: 2026-10-28 (America/Chicago date).
Permit source: Building_Permits_ADU_Candidates_20261028.csv ; latest recorded permit issue date: 2026-10-27 .

The primary estimate follows the user's measurement assumption: once an application is linked to a qualifying ADU construction permit, assume its ADUs were constructed and use the unit count reported in the application. Completion certificates and inspection evidence are supporting checks and do not determine inclusion. The underlying links are based on addresses and timing, so the result is an estimate under this assumption.

## Main estimate using the permitting assumption

| Measure | Count |
| --- | --- |
| Properties assumed to have constructed ADUs after a matching permit | 381 |
| Estimated ADUs using selected application unit counts | 451 |
| Matched application records before removing repeats | 433 |
| Reported ADUs summed across matched applications before removing repeats | 509 |
| Properties with differing unit counts across linked applications | 3 |
| Properties missing a selected application unit count | 0 |
| Properties flagged for a later ADU removal/deconversion permit | 1 |

Count each matched property once. Where repeated applications share an address, choose the latest linked approved application with a positive reported ADU count; if none is available, choose the latest linked application with a reported count. Preserve all other applications and permits for review. This avoids adding duplicate applications or permit revisions as additional units.

Units come from historical NEW_ADUS or current adu_applying_for, as mapped to proposed_units. No completion milestone is required. Missing unit counts are not imputed. Differing application quantities and multiple permit scopes remain flagged. Treating one address as one project can combine distinct phases, so those flagged properties warrant review.

The estimate measures gross assumed ADU construction/program delivery. Existing-unit legalizations remain included and flagged, consistent with using the application quantities. Removal/deconversion-only permits do not trigger assumed construction. A later removal flag does not subtract a previously assumed constructed unit; this is not an estimate of the current net housing stock.

### Estimated units by permit proxy year

| assumed_construction_year | properties_assumed_constructed | assumed_constructed_units | properties_missing_unit_count |
| --- | --- | --- | --- |
| 2021 | 20 | 28 | 0 |
| 2022 | 95 | 118 | 0 |
| 2023 | 62 | 66 | 0 |
| 2024 | 69 | 76 | 0 |
| 2025 | 69 | 88 | 0 |
| 2026 | 66 | 75 | 0 |

The proxy date is the earliest qualifying permit linked to the selected application. It is used to place assumed construction in a year and is not an observed construction completion date.

## Matching results and supporting checks

| Measure | Count |
| --- | --- |
| Application records in combined feeds | 1607 |
| Distinct normalized application addresses | 1440 |
| Applications in historical Issued/current Pre-Certified subset | 1338 |
| Applications with a subsequent exact-address, explicit ADU permit candidate | 433 |
| Distinct permit families associated with those applications | 383 |
| Distinct addresses with subsequent permit candidates | 381 |
| Applications with a one-application/one-permit-family candidate link | 335 |
| Applications associated with a permit marked complete or an occupancy certificate | 81 |
| Distinct linked permit families marked complete or with an occupancy certificate | 70 |
| Approved-subset applications with subsequent permit candidates | 399 |
| Approved-subset applications associated with a completion record | 75 |
| Linked permit families currently expired, suspended, canceled or otherwise inactive | 163 |
| Linked permit families with a legalization reference | 22 |
| Address variations requiring manual review | 11 |

### Rerun of the original matching recipe

| measure | previous_20261016 | refreshed_20261018 |
| --- | --- | --- |
| preapproval_records_for_match | 1325 | 1338 |
| strict_permits | 251 | 254 |
| preapproval_records_with_exact_normalized_address_match | 201 | 204 |
| preapproval_records_matching_exact_within_365_days_issue | 170 | 173 |

The legacy recipe uses 1338 historical Issued/current Pre-Certified records and a narrow text classifier. Its date window runs from 30 days before submission to 365 days after submission. The broader follow-up also includes other application statuses, more explicit ADU scopes, and longer permit delays; it should not be read as the same estimator with only newer data.

### By application vintage and submission year

| application_vintage | submission_year | applications | addresses | with_permit_candidate | with_completion_recorded | with_inspection_stage | with_unambiguous_link | permit_candidate_share |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| current | 2026 | 569 | 545 | 29 | 1 | 24 | 27 | 5.1% |
| historical | 2021 | 394 | 342 | 104 | 30 | 70 | 77 | 26.4% |
| historical | 2022 | 204 | 187 | 88 | 15 | 69 | 64 | 43.1% |
| historical | 2023 | 140 | 127 | 67 | 11 | 51 | 48 | 47.9% |
| historical | 2024 | 124 | 120 | 72 | 10 | 58 | 61 | 58.1% |
| historical | 2025 | 153 | 146 | 62 | 14 | 45 | 49 | 40.5% |
| historical | 2026 | 23 | 22 | 11 | 0 | 10 | 9 | 47.8% |

### By application status

| application_vintage | status | applications | addresses | with_permit_candidate | with_completion_recorded | with_inspection_stage | with_unambiguous_link | permit_candidate_share |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| current | Canceled | 15 | 12 | 1 | 0 | 1 | 0 | 6.7% |
| current | Denied | 5 | 5 | 0 | 0 | 0 | 0 | 0.0% |
| current | In Review | 1 | 1 | 0 | 0 | 0 | 0 | 0.0% |
| current | Pre-Certified | 512 | 504 | 28 | 1 | 23 | 27 | 5.5% |
| current | Pre-Certified: admin adjust | 10 | 10 | 0 | 0 | 0 | 0 | 0.0% |
| current | Request Additional Docs | 1 | 1 | 0 | 0 | 0 | 0 | 0.0% |
| current | Resubmitted | 1 | 1 | 0 | 0 | 0 | 0 | 0.0% |
| current | Submitted | 18 | 17 | 0 | 0 | 0 | 0 | 0.0% |
| current | Upload affordability receipt | 2 | 2 | 0 | 0 | 0 | 0 | 0.0% |
| current | Upload missing information | 4 | 4 | 0 | 0 | 0 | 0 | 0.0% |
| historical | Affordability docs requested | 6 | 6 | 2 | 0 | 2 | 0 | 33.3% |
| historical | Denied | 82 | 67 | 23 | 6 | 15 | 0 | 28.0% |
| historical | Issued | 816 | 782 | 371 | 74 | 279 | 307 | 45.5% |
| historical | Notification docs requested | 134 | 133 | 8 | 0 | 7 | 1 | 6.0% |

### Fixed follow-up windows

Only applications observed for the entire window enter these denominators. This avoids comparing new 2026 applications with applications that have had years to progress. Permit dates are measured from application submission, not the preapproval decision date.

| application_vintage | window_days | applications_with_full_followup | with_permit_in_window | share |
| --- | --- | --- | --- | --- |
| historical | 365 | 993 | 310 | 31.2% |
| historical | 730 | 845 | 305 | 36.1% |

### Current milestones of linked permit families

| permit_status | permit_milestone | milestone_evidence | permit_projects |
| --- | --- | --- | --- |
|  |  | Permit without construction milestone | 1 |
| ACTIVE | CERTIFICATE OF OCCUPANCY PENDING (TEMPORARY OR PARTIAL OCCUPANCY APPROVED) | Temporary or partial occupancy recorded | 5 |
| ACTIVE | INSPECTIONS | Inspection stage recorded | 112 |
| ACTIVE | INSPECTIONS (CERTIFICATE OF OCCUPANCY REQUIRED) | Inspection stage recorded | 23 |
| ACTIVE | PERMIT ISSUED (FEE DUE) | Permit fee due | 8 |
| CANCELLED | INSPECTIONS | Inspection stage recorded | 1 |
| COMPLETE | CERTIFICATE OF OCCUPANCY ISSUED | Occupancy certificate recorded | 22 |
| COMPLETE | COMPLETE | Permit marked complete | 48 |
| EXPIRED | CERTIFICATE OF OCCUPANCY PENDING (TEMPORARY OR PARTIAL OCCUPANCY APPROVED) | Temporary or partial occupancy recorded | 5 |
| EXPIRED | INSPECTIONS | Inspection stage recorded | 94 |
| EXPIRED | INSPECTIONS (CERTIFICATE OF OCCUPANCY REQUIRED) | Inspection stage recorded | 11 |
| PHASED PERMITTING | INSPECTIONS (CERTIFICATE OF OCCUPANCY REQUIRED) | Inspection stage recorded | 1 |
| SUSPENDED | CERTIFICATE OF OCCUPANCY PENDING (TEMPORARY OR PARTIAL OCCUPANCY APPROVED) | Temporary or partial occupancy recorded | 1 |
| SUSPENDED | INSPECTIONS | Inspection stage recorded | 46 |
| SUSPENDED | INSPECTIONS (CERTIFICATE OF OCCUPANCY REQUIRED) | Inspection stage recorded | 4 |
| SUSPENDED | PERMIT ISSUED (FEE DUE) | Permit fee due | 1 |

## Matching method

- Include every application status from both feeds, with source-qualified identifiers. Also retain a flag for the historical Issued/current Pre-Certified subset used by the older exercise.
- Normalize street abbreviations, punctuation, case, street number, and direction. Headline links require an exact normalized address and a permit issue date on or after application submission. There is no upper time limit in the main result; 365- and 730-day results are also exported.
- Identify explicit ADU references using word boundaries and spelled-out Additional/Accessory Dwelling Unit terms. Require a new-construction or renovation/alteration permit in the permit family. Ancillary permits and coach houses without an explicit ADU reference are retained for review and excluded from headline links.
- Exclude descriptions that directly state the ADU is under a separate permit from the headline scope; preserve them in the candidate inventory for review. The older classifier also rejected any description containing terms such as demolition, remove, replace, or roof deck, which can occur in genuine ADU projects. The new classifier retains those candidate scopes for inspection rather than treating every such term as disqualifying.
- Exclude ADU removal/deconversion-only scopes from construction matches. A description that also expressly adds a new ADU remains a candidate. Preserve later removal permits as a separate flag.
- Group revisions with their referenced original permit, including multi-step revision chains. Prefer the original permit's issue date, description, and current milestone when it exists at the same address. Preserve the individual permit numbers and source descriptions for review.
- A later revision can add an ADU to an older permit. Such a family can fail the subsequent-original-issue-date rule; these associations remain in the full candidate export for review.
- Retain all qualifying associations; do not force a one-to-one allocation when repeated applications or multiple permits share an address. Report application records, addresses, and permit families separately. The unambiguous subset has exactly one candidate application and one candidate permit family.
- Save near street-name/coordinate matches with the same street number and direction as a manual review queue. They are excluded from headline results. Permits up to 30 days before submission remain visible in the full candidate export but are excluded from the subsequent-permit result.

## What the construction indicators establish

The primary estimate assumes construction at the permitting stage. The following indicators are descriptive checks; missing completion evidence does not exclude a matched property or reduce its application-based unit count.

- An issue date usually means the permit was ready to issue, subject to fee payment. It does not establish that work began. Positive fee payments also do not establish a construction start.
- INSPECTION ELIGIBLE and INSPECTIONS are permit workflow stages. Do not treat the label as a dated inspection event or proof that work occurred. Inspection results or signoffs would be stronger evidence.
- COMPLETE status/milestone is a recorded permit completion signal, not independent observation of construction or occupancy. CERTIFICATE OF OCCUPANCY ISSUED is a stronger administrative occupancy signal where applicable. Missing completion labels do not establish that a project was never built.
- Milestones are current states, without completion dates in this export. They cannot establish when work was completed or support a historical completion hazard without additional dated records.
- Some permits legalize existing units. They remain in the assumed construction/program-delivery estimate with a legalization flag. The reported unit count therefore includes units brought into the legal housing supply and does not exclusively measure newly created physical dwellings.
- Canceled or denied applications can still share an address with a subsequent permit or another application. The association does not override the source application status. Voided or revoked permits can also disappear from the published permit dataset.
- Inspection-stage labels can coexist with an expired or suspended permit status. Inspect both raw fields and the inactive_or_adverse flag; do not interpret the workflow stage as evidence that the permit is currently active.

## Source extraction and validation

The refreshed permit snapshot is a scoped extract from the City's API, including every permit that satisfies any text flag used by the legacy matcher or broader inventory, plus recursively referenced parent permits. Its query, row count, retrieval time, and SHA-256 hash are saved in permit_candidate_metadata_20261028.json. The all-city export from October 16 is retained separately.
The extraction reconciles the API candidate count to downloaded unique permit numbers and records unavailable revision parents. The analysis checks source parsing, unique application keys and permit numbers, unique candidate pairs, and the subsequent-date rule. A manual address-level inspection sample, when available, is reproduced below. It does not replace a permit-specific inspection/signoff crosswalk.

## Inspection sample

No manual inspection sample is recorded for this snapshot.

## Stronger confirmation and alternative approaches

1. **Permit-specific inspection/signoff review.** Use the matched DOB permit numbers to inspect public Building Permit and Inspection Records. Capture dated final structural, electrical, plumbing, and other required signoffs, the permitted unit count and scope, and the building concerned. This can distinguish a main building from a coach house sharing the address. A status label alone is insufficient.
2. **DOH–DOB crosswalk and dated completion records.** Request an official application-to-permit crosswalk containing the ADU application ID, DOB permit/application number, address/PIN, coach-house versus conversion type, approved unit count, legalization indicator, final inspection/signoff dates and outcomes, completion/occupancy dates where applicable, and withdrawn/canceled project flags. This would reduce both missed links and address ambiguity. No request has been submitted.
3. **Parcel and address-range matching.** The permit export includes PIN_LIST, while the ADU feeds do not supply a parcel identifier. Geocode applications to parcels and check PIN overlap, corner addresses, ranges, and rear-building aliases. Retain ambiguous links for review rather than automatically accepting nearest parcels.
4. **Cityscape comparison.** Cityscape's ADU portal inventories issued ADU permits and has quarterly charts and geographic summaries. Its permit browser exposes DOB status/milestone filters. Compare permit numbers and scope classifications to find misses in the keyword-based inventory; it is an additional classification source, not an independent observation that construction finished. Filters/data access may require membership.
5. **Physical and administrative corroboration.** Dated aerial/Street View imagery can corroborate new coach houses, while assessor building/unit histories can offer lagged supporting evidence. Indoor conversions, existing-unit legalizations, and assessment timing limit those approaches. A targeted manual sample should compare the evidence sources before estimating a completion rate.

## Reproduction and files

Run Rscript scripts/prepare_adu_analysis.R, then Rscript scripts/match_strict_permits_to_preapprovals.R for the legacy comparison, and Rscript scripts/track_application_construction.R for this follow-up. Outputs use the newest dated permit snapshot and the selected processed directory.

- construction_application_status.csv: every application with observed candidate links and milestones.
- construction_assumed_projects.csv: one counted property and selected application, its assumed constructed units, source quantity field, permit date, duplicate/conflict flags, and full linked identifiers.
- construction_assumed_summary.csv and construction_assumed_units_by_permit_year.csv: the primary estimate and its permit proxy year breakdown. construction_assumed_units_by_application_year.csv groups it by the selected application's vintage/year.
- construction_subsequent_candidates.csv: qualifying subsequent candidate associations, including ambiguity and legalization flags.
- construction_permit_projects.csv and construction_exact_candidates.csv: permit inventory and all exact-address candidates, including excluded timing and scope classes.
- construction_address_review.csv: address variations requiring review.
- construction_by_submission_year.csv, construction_fixed_followup.csv, construction_milestones.csv: summary tables.

## Sources

- [Chicago Building Permits dataset and field descriptions](https://data.cityofchicago.org/Buildings/Building-Permits/ydr8-5enu)
- [Historical ADU applications](https://data.cityofchicago.org/Buildings/Additional-Dwelling-Unit-Preapproval-Applications-/xbwc-ntpx)
- [Current ADU applications](https://data.cityofchicago.org/Buildings/Additional-Dwelling-Unit-Preapproval-Applications/j4h8-ug9m)
- [Chicago Building Permit and Inspection Records](https://webapps1.chicago.gov/buildingrecords/)
- [Cityscape ADU portal](https://www.chicagocityscape.com/adu/index.php)
- [Cityscape permit browser and limitations](https://www.chicagocityscape.com/permits.php)
- [Cityscape permit browser documentation](https://publish.obsidian.md/chicagocityscape/buildingpermitsbrowser)
