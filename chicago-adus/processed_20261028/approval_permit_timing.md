# Time from ADU preapproval to building permits

Snapshot: 2026-10-28. Uses the existing exact-address ADU permit links and the original permit-family dates.

## Results in plain language

For the selected properties that reached a matched ADU permit, the median forward delay is **76.5 days to the recorded start of the permit application** and **166 days to permit issuance**. That is roughly 2½ months and 5½ months, respectively. The two medians describe different observed subsets and should not be subtracted to estimate review time.

| From recorded approval to… | Observed nonnegative delays | Median days | Middle 50% (days) | 90th percentile (days) |
| --- | --- | --- | --- | --- |
| Permit application start | 310 | 76.5 | 32.2–160.2 | 282.7 |
| Permit issued | 376 | 166.5 | 97.8–269.5 | 445.5 |

The primary sample uses the same selected application per property as the construction estimate. Of its 381 properties, 380 selected records are currently Issued/Pre-Certified and have recorded status dates. **70 have permit application-start dates before recorded approval**, and **4 have issuance dates before recorded approval**. They are kept as timing-review cases and excluded from forward-delay summaries rather than reset to zero. Across all matched selected records, including those signed negative differences, the median application-start difference is 58.0 days and the median issuance difference is 164.5 days.

### By application feed

| Feed | Event | Nonnegative observations | Median days | Before recorded approval |
| --- | --- | --- | --- | --- |
| historical | permit_application | 294 | 79.0 | 58 |
| historical | permit_issue | 349 | 175.0 | 3 |
| current | permit_application | 16 | 30.5 | 12 |
| current | permit_issue | 27 | 112.0 | 1 |

The current feed has only about six months of observation. Only applications that already progressed to an issued, matched permit enter these timing distributions; slower and unfinished projects are absent. The shorter current-feed delays therefore do not establish that the new program is faster. These are descriptive waits among observed matches, not forecasts for every approval or causal estimates of City processing time. Owner preparation, financing, design, and City review can all contribute.

## Could an ADU need no building permit?

For creating a new legal ADU through this program, the official sources do not establish a general permit-free route. The City application dataset explicitly says that a preapproval must be followed by a Department of Buildings permit before construction. The municipal code requires permits for construction, alteration, regulated systems work, and changes in occupancy classification; ADU pre-certification is a prerequisite to permit issuance, not a replacement for it. Minor repair exemptions do not themselves authorize an additional dwelling unit.

An already existing basement, attic, or coach-house apartment can physically exist before a new permit is issued. A legalization may involve little new work, and a permit can be part of a larger renovation/new principal-building project rather than a standalone permit labeled ADU. Thus a missing match can reflect a unit that already exists, unpermitted construction, an unfinished permit application, or imperfect address/permit-text matching. These possibilities do not show that creating or legalizing the ADU is generally exempt from permitting. The available records do not identify a no-work legalization exemption.

For this analysis, keep permits as the proxy for assumed construction/program delivery, without requiring completion evidence. Keep unmatched approved applications as a separate pipeline rather than assuming that the absence of a match means a permit was unnecessary. Existing-unit legalizations should remain flagged because they can increase recognized legal supply without adding a newly built physical unit.

## Method and limits

1. Restrict approval timing to historical `Issued` and current statuses beginning `Pre-Certified`. Historical `STATUS_UPDATED_DATE` is the last status-update date, so it is a proxy for approval rather than a separately audited decision date. Current `action_date` is the date the current status was assigned; an administrative adjustment can postdate the initial approval. Do not substitute submission dates for approval dates.
2. Use the existing subsequent exact-address, explicit-ADU, full-plan permit-family links. The underlying issue-date rule is on/after application submission, not on/after the recorded status date; negative approval-to-permit intervals remain visible for review. Removal-only permits are excluded as construction triggers as before.
3. Use original permit application-start dates as well as original issue dates when a revision references a parent permit. Match counts and application-based ADU quantities are unchanged.
4. Select the earliest linked family application-start and issue dates per application. The primary distribution uses only the selected record for each property in the existing construction estimate; an additional summary retains all approved matched application records, including repeats.
5. The City Building Permits export contains issued permits. A permit application-start date in this analysis is observed retrospectively for a permit that was issued; the file does not provide a complete list of unissued/pending DOB permit applications. Current milestones are not a dated event history, so these data do not measure approval-to-first-inspection or approval-to-construction-start.
6. `approval_permit_fixed_followup.csv` uses all approved application records with the full 90/180/365/730 days since recorded approval and counts matched permit issuance within that window. It retains repeated applications, and measures observed exact matches rather than the true share built. Unmatched records and approvals without a full window are never silently assigned a zero waiting time.

## Files

- `approval_permit_timing_applications.csv`: all approved records, date sources, earliest linked permit dates, signed delays, and property-selection flags.
- `approval_permit_timing_summary.csv`: selected-property and all-approved matched distributions, by feed and permit stage.
- `approval_permit_timing_review.csv`: events that precede the recorded approval date.
- `approval_permit_fixed_followup.csv`: approved applications with equal observation windows.

## Official sources

- [Historical application metadata](https://data.cityofchicago.org/d/xbwc-ntpx), [current application metadata](https://data.cityofchicago.org/d/j4h8-ug9m), and [issued Building Permits data](https://data.cityofchicago.org/d/ydr8-5enu); downloaded source definitions are retained in the dated metadata files.
- [Municipal Code 2-44-106(g): ADU pre-certification before permit issuance](https://codelibrary.amlegal.com/codes/chicago/latest/chicago_il/0-0-0-2599220).
- [Municipal Code 14A-4-401.1: permit requirement](https://codelibrary.amlegal.com/codes/chicago/latest/chicago_il/0-0-0-2660914) and [14A-4-402: exempt work](https://codelibrary.amlegal.com/codes/chicago/latest/chicago_il/0-0-0-2660947).
