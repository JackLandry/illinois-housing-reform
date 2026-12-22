#!/usr/bin/env python3
"""Describe recorded ADU approval-to-permit delays without changing construction counts."""

import argparse
import collections
import csv
import datetime as dt
import os
import statistics
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read_csv(path):
    with path.open(newline="") as stream:
        return list(csv.DictReader(stream))


def write_csv(path, rows):
    fields = list(dict.fromkeys(k for row in rows for k in row))
    with path.open("w", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=fields)
        writer.writeheader()
        writer.writerows(rows)


def date(value):
    return dt.date.fromisoformat(value[:10]) if value else None


def quantile(values, share):
    values = sorted(values)
    position = (len(values)-1)*share
    lower = int(position)
    return values[lower] + (values[min(lower+1, len(values)-1)]-values[lower])*(position-lower)


def summarize(rows, stage):
    values = [r[stage + "_days"] for r in rows if r[stage + "_days"] is not None]
    forward = [v for v in values if v >= 0]
    return {"matched_approved_applications": len(rows), "with_recorded_event": len(values),
        "event_before_recorded_approval": sum(v < 0 for v in values),
        "nonnegative_delay_records": len(forward),
        "median_signed_days": statistics.median(values) if values else None,
        "median_days": statistics.median(forward) if forward else None,
        "p25_days": quantile(forward, .25) if forward else None,
        "p75_days": quantile(forward, .75) if forward else None,
        "p90_days": quantile(forward, .9) if forward else None,
        "mean_days": statistics.mean(forward) if forward else None,
        "share_within_90_days_among_observed_events": sum(v <= 90 for v in forward)/len(forward) if forward else None,
        "share_within_180_days_among_observed_events": sum(v <= 180 for v in forward)/len(forward) if forward else None,
        "share_within_365_days_among_observed_events": sum(v <= 365 for v in forward)/len(forward) if forward else None}


def table(headers, rows):
    return "\n".join(["| " + " | ".join(headers) + " |", "| " + " | ".join("---" for _ in headers) + " |"] +
        ["| " + " | ".join(str(v) for v in row) + " |" for row in rows])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output-dir", type=Path)
    args = parser.parse_args()
    configured = os.environ.get("ADU_OUTPUT_DIR")
    output = args.output_dir or (Path(configured) if configured else sorted(ROOT.glob("processed_*/applications_clean.csv"))[-1].parent)
    if not output.is_absolute():
        output = ROOT / output
    as_of = dt.datetime.strptime(output.name.removeprefix("processed_"), "%Y%m%d").date()
    apps = read_csv(output / "applications_clean.csv")
    approved = [a for a in apps if a["status"] == "Issued" or a["status"].startswith("Pre-Certified")]
    selected = {r["application_key"] for r in read_csv(output / "construction_assumed_projects.csv")}
    links_by_key = collections.defaultdict(list)
    for link in read_csv(output / "construction_subsequent_candidates.csv"):
        links_by_key[link["application_key"]].append(link)
    rows = []
    for app in approved:
        key = app["source_dataset_id"] + ":" + app["id"]
        approval = date(app["status_updated_date"])
        links = links_by_key[key]
        first_start = min((date(l["permit_app_date"]) for l in links if l["permit_app_date"]), default=None)
        first_issue = min((date(l["issue_date"]) for l in links if l["issue_date"]), default=None)
        row = {"application_key": key, "application_vintage": app["application_vintage"],
            "address": app["address"], "status": app["status"], "submission_date": app["submission_date"],
            "recorded_approval_date": approval,
            "approval_source_field": "STATUS_UPDATED_DATE" if app["application_vintage"] == "historical" else "action_date",
            "approval_date_precision": "Last status update; proxy for Issued decision" if app["application_vintage"] == "historical" else "Date current Pre-Certified status was assigned; may be an administrative adjustment",
            "selected_construction_property": key in selected,
            "matched_permit_families": len({l["root_permit"] for l in links}),
            "root_permit_numbers": "; ".join(sorted({l["root_permit"] for l in links})),
            "first_permit_application_date": first_start, "first_permit_issue_date": first_issue,
            "permit_application_days": (first_start - approval).days if first_start and approval else None,
            "permit_issue_days": (first_issue - approval).days if first_issue and approval else None,
            "approval_followup_days": (as_of - approval).days if approval else None}
        rows.append(row)
    write_csv(output / "approval_permit_timing_applications.csv", rows)
    matched = [r for r in rows if r["matched_permit_families"]]
    primary = [r for r in matched if r["selected_construction_property"]]
    summaries = []
    for population, cohort in [("Selected construction property", primary), ("All approved matched applications; repeats retained", matched)]:
        for vintage in ["all", "historical", "current"]:
            subset = [r for r in cohort if vintage == "all" or r["application_vintage"] == vintage]
            for stage in ["permit_application", "permit_issue"]:
                summaries.append({"population": population, "application_vintage": vintage, "event": stage,
                    **summarize(subset, stage)})
    write_csv(output / "approval_permit_timing_summary.csv", summaries)
    anomalies = [r for r in rows if any(r[s + "_days"] is not None and r[s + "_days"] < 0 for s in ["permit_application", "permit_issue"])]
    write_csv(output / "approval_permit_timing_review.csv", anomalies)
    followup = []
    for vintage in ["historical", "current"]:
        for window in [90, 180, 365, 730]:
            cohort = [r for r in rows if r["application_vintage"] == vintage and r["approval_followup_days"] is not None and r["approval_followup_days"] >= window]
            count = sum(any(0 <= (date(l["issue_date"]) - r["recorded_approval_date"]).days <= window
                for l in links_by_key[r["application_key"]]) for r in cohort)
            followup.append({"application_vintage": vintage, "window_days": window,
                "approved_applications_with_full_followup": len(cohort),
                "with_matched_permit_issued_in_window": count,
                "share_with_matched_permit_in_window": count/len(cohort) if cohort else None})
    write_csv(output / "approval_permit_fixed_followup.csv", followup)
    main_stats = [r for r in summaries if r["population"] == "Selected construction property" and r["application_vintage"] == "all"]
    larger_summaries = [r for r in summaries if r["population"] == "Selected construction property"]
    issue_stats = next(r for r in main_stats if r["event"] == "permit_issue")
    start_stats = next(r for r in main_stats if r["event"] == "permit_application")
    lines = ["# Time from ADU preapproval to building permits", "", f"Snapshot: {as_of.isoformat()}. Uses the existing exact-address ADU permit links and the original permit-family dates.", "",
        "## Results in plain language", "",
        f"For the selected properties that reached a matched ADU permit, the median forward delay is **{start_stats['median_days']:.1f} days to the recorded start of the permit application** and **{issue_stats['median_days']:.0f} days to permit issuance**. That is roughly 2½ months and 5½ months, respectively. The two medians describe different observed subsets and should not be subtracted to estimate review time.", "",
        table(["From recorded approval to…", "Observed nonnegative delays", "Median days", "Middle 50% (days)", "90th percentile (days)"],
            [["Permit application start" if r["event"] == "permit_application" else "Permit issued", r["nonnegative_delay_records"], f"{r['median_days']:.1f}", f"{r['p25_days']:.1f}–{r['p75_days']:.1f}", f"{r['p90_days']:.1f}"] for r in main_stats]), "",
        f"The primary sample uses the same selected application per property as the construction estimate. Of its {len(selected)} properties, {len(primary)} selected records are currently Issued/Pre-Certified and have recorded status dates. **{start_stats['event_before_recorded_approval']} have permit application-start dates before recorded approval**, and **{issue_stats['event_before_recorded_approval']} have issuance dates before recorded approval**. They are kept as timing-review cases and excluded from forward-delay summaries rather than reset to zero. Across all matched selected records, including those signed negative differences, the median application-start difference is {start_stats['median_signed_days']:.1f} days and the median issuance difference is {issue_stats['median_signed_days']:.1f} days.", "",
        "### By application feed", "",
        table(["Feed", "Event", "Nonnegative observations", "Median days", "Before recorded approval"],
            [[r["application_vintage"], r["event"], r["nonnegative_delay_records"], f"{r['median_days']:.1f}" if r["median_days"] is not None else "", r["event_before_recorded_approval"]]
                for r in larger_summaries if r["application_vintage"] != "all"]), "",
        "The current feed has only about six months of observation. Only applications that already progressed to an issued, matched permit enter these timing distributions; slower and unfinished projects are absent. The shorter current-feed delays therefore do not establish that the new program is faster. These are descriptive waits among observed matches, not forecasts for every approval or causal estimates of City processing time. Owner preparation, financing, design, and City review can all contribute.", "",
        "## Could an ADU need no building permit?", "",
        "For creating a new legal ADU through this program, the official sources do not establish a general permit-free route. The City application dataset explicitly says that a preapproval must be followed by a Department of Buildings permit before construction. The municipal code requires permits for construction, alteration, regulated systems work, and changes in occupancy classification; ADU pre-certification is a prerequisite to permit issuance, not a replacement for it. Minor repair exemptions do not themselves authorize an additional dwelling unit.", "",
        "An already existing basement, attic, or coach-house apartment can physically exist before a new permit is issued. A legalization may involve little new work, and a permit can be part of a larger renovation/new principal-building project rather than a standalone permit labeled ADU. Thus a missing match can reflect a unit that already exists, unpermitted construction, an unfinished permit application, or imperfect address/permit-text matching. These possibilities do not show that creating or legalizing the ADU is generally exempt from permitting. The available records do not identify a no-work legalization exemption.", "",
        "For this analysis, keep permits as the proxy for assumed construction/program delivery, without requiring completion evidence. Keep unmatched approved applications as a separate pipeline rather than assuming that the absence of a match means a permit was unnecessary. Existing-unit legalizations should remain flagged because they can increase recognized legal supply without adding a newly built physical unit.", "",
        "## Method and limits", "",
        "1. Restrict approval timing to historical `Issued` and current statuses beginning `Pre-Certified`. Historical `STATUS_UPDATED_DATE` is the last status-update date, so it is a proxy for approval rather than a separately audited decision date. Current `action_date` is the date the current status was assigned; an administrative adjustment can postdate the initial approval. Do not substitute submission dates for approval dates.",
        "2. Use the existing subsequent exact-address, explicit-ADU, full-plan permit-family links. The underlying issue-date rule is on/after application submission, not on/after the recorded status date; negative approval-to-permit intervals remain visible for review. Removal-only permits are excluded as construction triggers as before.",
        "3. Use original permit application-start dates as well as original issue dates when a revision references a parent permit. Match counts and application-based ADU quantities are unchanged.",
        "4. Select the earliest linked family application-start and issue dates per application. The primary distribution uses only the selected record for each property in the existing construction estimate; an additional summary retains all approved matched application records, including repeats.",
        "5. The City Building Permits export contains issued permits. A permit application-start date in this analysis is observed retrospectively for a permit that was issued; the file does not provide a complete list of unissued/pending DOB permit applications. Current milestones are not a dated event history, so these data do not measure approval-to-first-inspection or approval-to-construction-start.",
        "6. `approval_permit_fixed_followup.csv` uses all approved application records with the full 90/180/365/730 days since recorded approval and counts matched permit issuance within that window. It retains repeated applications, and measures observed exact matches rather than the true share built. Unmatched records and approvals without a full window are never silently assigned a zero waiting time.", "",
        "## Files", "",
        "- `approval_permit_timing_applications.csv`: all approved records, date sources, earliest linked permit dates, signed delays, and property-selection flags.",
        "- `approval_permit_timing_summary.csv`: selected-property and all-approved matched distributions, by feed and permit stage.",
        "- `approval_permit_timing_review.csv`: events that precede the recorded approval date.",
        "- `approval_permit_fixed_followup.csv`: approved applications with equal observation windows.", "",
        "## Official sources", "",
        "- [Historical application metadata](https://data.cityofchicago.org/d/xbwc-ntpx), [current application metadata](https://data.cityofchicago.org/d/j4h8-ug9m), and [issued Building Permits data](https://data.cityofchicago.org/d/ydr8-5enu); downloaded source definitions are retained in the dated metadata files.",
        "- [Municipal Code 2-44-106(g): ADU pre-certification before permit issuance](https://codelibrary.amlegal.com/codes/chicago/latest/chicago_il/0-0-0-2599220).",
        "- [Municipal Code 14A-4-401.1: permit requirement](https://codelibrary.amlegal.com/codes/chicago/latest/chicago_il/0-0-0-2660914) and [14A-4-402: exempt work](https://codelibrary.amlegal.com/codes/chicago/latest/chicago_il/0-0-0-2660947).", ""]
    (output / "approval_permit_timing.md").write_text("\n".join(lines))
    for r in main_stats:
        print(r["event"], {k: r[k] for k in ["nonnegative_delay_records", "median_days", "p25_days", "p75_days", "p90_days", "event_before_recorded_approval"]})
    print("Report:", output / "approval_permit_timing.md")


if __name__ == "__main__":
    main()
