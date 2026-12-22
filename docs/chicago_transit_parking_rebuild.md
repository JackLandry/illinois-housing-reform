# Chicago near-rail parking, 2019–2026: rebuilt data and rerun comparison

Checked 2026-12-14. This replaces the 2019–2023 half of [the earlier assessment](chicago_transit_parking_did.md) and reruns its before/after comparison. Code is in `prototypes/parking_demand/chicago_rail_permits/`.

## Main finding

**The rebuilt data does not support "declined in lockstep", but it does not clearly show a difference either.** Projects that kept their zoning appear to have cut parking more than rezoned ones, but the range now includes zero:

| Permit issued | No zoning change: mean spaces/unit (n) | Zoning change or Planned Development (n) | Adjusted gap (95% range) |
|---|---:|---:|---:|
| Before Jul 21, 2022 | 0.83 (30) | 0.59 (93) | -0.13 (-0.30 to +0.03) |
| Jul 21, 2022 to Jul 15, 2025 | 0.62 (45) | 0.49 (61) | -0.02 (-0.13 to +0.08) |
| From Jul 16, 2025 | 0.44 (18) | 0.50 (23) | +0.17 (-0.01 to +0.34) |

Projects without a zoning change cut parking a lot after 2022. Rezoned projects were already lower and changed less. The change in the gap is **+0.18 spaces per unit** (95% range -0.01 to +0.36), against +0.02 in the assessment.

**This replaces an earlier +0.21 (+0.005 to +0.41).** Two corrections on 2026-12-14 moved it:

| Version | Estimate | 95% range | Projects with a count |
|---|---:|---:|---:|
| First rebuild | +0.21 | +0.005 to +0.41 | 239 |
| Plus six more sourced parking counts and three condo flags | +0.16 | -0.03 to +0.36 | 245 |
| Plus 26 projects the permit filter had dropped (current) | +0.18 | -0.01 to +0.36 | 270 |

The new counts, not the missing projects, took the range across zero. The missing projects alone would have moved +0.21 to +0.22.

**The 2022 reform was not a clean relaxation of minimums.** It loosened the minimum and added a *maximum* at the same level, half the normal requirement (see the next section). So the drop in parking after 2022 cannot be credited to lower minimums alone. July 2025 is the closer test, but it rests on 18 no-change projects.

## What the rules were

Read from the ordinances on 2026-12-14: the 2025 one in full, the others in their parking sections only. Law-firm and news sources were read as excerpts, and the current zoning code could not be opened. See [what was read](parking_sources.md). Rules are for new homes near rail.

| Ordinance | Automatic | To go below half the normal minimum | To go above half |
|---|---|---|---|
| [SO2015-5334](https://occprodstoragev1.blob.core.usgovcloudapi.net/lsmatterattachmentspublic/f8ccbb3b-d79a-46a1-967c-2354279743c7.pdf), in force Nov 1, 2015; extended to some bus corridors by [SO2018-9304](https://occprodstoragev1.blob.core.usgovcloudapi.net/lsmatterattachmentspublic/e0fe1274-7f94-4b98-a879-ad0a3769fdc6.pdf), passed Jan 23, 2019 | Cut to half, in B, C and D zones, within 1/4 mile of a station (1/2 mile on pedestrian streets) | ZBA special use, Type 1 rezoning or Planned Development | No limit found in the parking section |
| [SO2022-2000](https://occprodstoragev1.blob.core.usgovcloudapi.net/lsmatterattachmentspublic/96c22c3f-9fb6-4a13-8902-593d02faa3f0.pdf), passed July 20, 2022 | Cut to half, within 1/2 mile of a station, in B, C, D, M, RM-5 and denser R zones | Administrative adjustment, with 10 days' notice to the alderman. No ZBA hearing. Automatic if at least half the homes are affordable | **In B, C and D zones, also needs an administrative adjustment** (sections 17-3-0308, 17-4-0301, 17-13-1003-EE) |
| [SO2025-0015577](https://occprodstoragev1.blob.core.usgovcloudapi.net/matterattachmentspublic/d5cbfa2f-bfa3-4c5b-bdc8-5462044a5599.pdf), passed July 16, 2025 | Cut to zero near CTA rail, in all zones except D. D zones and sites near only Metra stay at half | Administrative adjustment, in those two exceptions | The ordinance does not change the 2022 maximum |

- **The maximum did not cover R zones.**
- **It probably still applies.** A [pending June 2026 ordinance](https://occprodstoragev1.blob.core.usgovcloudapi.net/matterattachmentspublic/c828dbc0-9623-4de9-bb5e-b398033a284e.pdf) still refers to it. The current code was not checked directly.
- **Adjustments were not onerous on paper:** [Streetsblog](https://chi.streetsblog.org/2025/07/18/chicagos-vote-to-totally-eliminate-parking-mandates-near-train-stations-is-great-news-creating-transit-friendly-housing) reports a $500 fee and several weeks, plus staff time. No approval rates were found for adjustments or ZBA cases.

### What the data shows

| Permit issued | Projects without a zoning change | Below half a space per unit | Exactly half | Above half |
|---|---:|---:|---:|---:|
| Before Jul 21, 2022 | 30 | 27% | 7% | 67% |
| Jul 21, 2022 to Jul 15, 2025 | 45 | 22% | 33% | 44% |
| From Jul 16, 2025 | 18 | 61% | 17% | 22% |

After 2022 the share below half did not rise. Projects moved from above half to exactly half, which is what a maximum would do. Wider access to the automatic cut could also explain part of it. Of the 15 projects at exactly half, 14 are in B or C zones, where the maximum applied. Rezoned projects barely moved: 53%, 57% and 52% were below half. These shares use half a space per *unit*; the legal line differs where the normal minimum is not one per unit, as in much of downtown.

This replaces an earlier reading that the old minimums were what held up parking in no-change projects. That may be true before 2022, but the 2022 change does not test it.

## Reading the comparison

**On concessions:** the positive gap after July 2025 is the direction the concession hypothesis predicts. It rests on 41 projects and its range includes zero, so it is a lead, not a finding.

## What changed in the data

| | Earlier assessment | Rebuild |
|---|---:|---:|
| 2019–2023 projects identified | 116 | 190 |
| With a parking count | 69 (59%) | 173 (91%) |

1. **Permit phases are linked.** Large projects have separate caisson, foundation and full-building permits, and the count is often in only one of them.
2. **Outside sources fill gaps.** 31 counts come from outside sources. For 22, the cited page was opened and states the number; 9 rest on a search summary or an earlier note and are marked `search_only`. Every value and source is in `manual_checks.R`.
3. **One zoning rule covers both periods.** It uses the project's location on the city zoning map (with ordinance dates), plus City Council titles. On the 2024–2026 rows it found all 51 passed or web-identified changes, including the 8 that address matching missed. City-initiated corridor rezonings are not counted as project rezonings.
4. **Non-comparable rows are dropped:** a hotel, a dormitory, a shelter, care homes, a senior care facility and a condo remodel.
5. **Cook County assessor records add four counts and 15 condo flags.** See the next section.
6. **3340 W Carroll is added.** It was missing from the 2024–2026 screen table.
7. **26 dropped projects (3,771 homes) are restored.** See the next section.

**The "0% zero-parking before 2022" figure was a measurement artifact.** No project in any period shows zero parking from permit text alone. With outside sources, three projects permitted before July 2022 have none.

## The projects the permit filter had dropped

The first rebuild lost 26 projects, 7 permitted in 2019–2020 and 19 in 2021–2023. All but one have a parking count. Seventeen were permitted before July 2022 (14 rezoned) and 9 after (6 rezoned). There were three causes:

- **A full permit that cites an earlier phase was read as that phase.** "CAISSONS ONLY PERMITTED UNDER ..." dropped 14 projects, including 160 N Elizabeth (375 homes), 225 N Elizabeth (350), 1475 N Kingsbury (327), 1101 W Van Buren (298), 513 S Damen (283) and 160 N Morgan (282).
- **An original permit that cites a later revision was read as the revision.** "[SEE REVISION #...]" dropped 5: 3763 N Sheffield, 1701 W Webster, 1404 W Monroe, 123 S Peoria and 4410 N Clark.
- **A later permit absorbed the building.** Seven were linked to a permit from 2025 or 2026, then dropped by the date filter. It was a tenant build-out at 411 W Chicago and 21 N May, and a neighboring building at 2212 W Lawrence, 868 N Wells and three on S Archer.

The script now ignores cited permits when judging a permit, skips build-outs, and does not link different addresses more than three years apart. Each restored row was checked against its permit text.

- **Two existing projects now use their full permit.** 633 S LaSalle moves from 2019 to June 2023, when its 132-home, 6-space plan was permitted. That crosses the 2022 reform; with the old date the estimate is +0.16. 1723 S Michigan moves by three weeks.
- **Left out on purpose:** 6027 N Kenmore (15 homes, 2021), because a 2026 permit for a different 24-home building at the same address is already counted; and 4706 S St Lawrence, which has 6 homes.

## What the assessor records could and could not do

The assessor lists condo parking only where spaces are deeded separately, and its records have no usable parking counts for Chicago rentals.

- **Zeros are not informative.** 305 S Racine has 0 deeded spaces, but its permit says 76. Counts under 5 are ignored.
- **Larger counts are mostly right, on a tiny test.** Of four projects with both sources, two match exactly (1648 W Division, 40; 4537 N Clark, 20) and one is off by one (21 N May, 79 deeded, 78 on the permit). 211 N Harbor does not match (369 deeded, 240 on the permit).
- **Four gaps filled:** 2350 N Orchard (56 spaces for 32 homes) and three 24-home buildings at 3176, 3210 and 3218 S Archer (32, 28 and 28 spaces). The other 17 are still missing.
- **Condo status:** 15 more 2019–2023 projects are flagged as condos. This matters: without the assessor's counts and flags the estimate is +0.24 (+0.05 to +0.43).

## How sturdy is the +0.18?

| Test | Estimate | 95% range |
|---|---:|---:|
| Drop the assessor counts | +0.20 | +0.01 to +0.38 |
| Drop condos | +0.26 | +0.05 to +0.46 |
| Permit-text counts only | +0.21 | +0.01 to +0.41 |
| Drop counts from search summaries | +0.19 | 0.00 to +0.38 |
| Period set by decision date, not permit date | +0.16 | -0.01 to +0.34 |
| Rezoning counted only within 5 years of the permit | +0.22 | +0.04 to +0.40 |
| Drop Planned Developments | +0.15 | -0.05 to +0.36 |
| Drop Planned Developments and downtown | +0.21 | -0.02 to +0.43 |
| Buildings of 10–60 units | +0.22 | -0.02 to +0.45 |
| Change = zoning class differs from the 2016 map | +0.18 | +0.04 to +0.33 |
| Permits issued 2019–2023 only | +0.17 | -0.04 to +0.39 |
| Within 1/4 mile of rail | +0.18 | -0.07 to +0.43 |
| Drop 2755 N Milwaukee (disputed zero) | +0.20 | +0.01 to +0.39 |
| Three condos with no total set to one space per home | +0.17 | -0.01 to +0.35 |
| Missing = 0 where the permit mentions no parking | +0.11 | -0.09 to +0.31 |
| All missing counts = 0 | +0.03 | -0.18 to +0.24 |
| All missing counts = 1 per unit | +0.16 | 0.00 to +0.32 |

Every estimate is positive, and dropping any single project leaves it between +0.15 and +0.20. Whether the range excludes zero depends on the test, so do not cite this as a statistically clear result.

**The weak point is missing counts.** 17 projects still have none, and 9 of them are among the 39 no-change projects before July 2022. If those were mostly zero-parking buildings, the result would disappear. Five of the 9 permits mention parking or a garage, so not all of them are, but the rest are unknown.

## Other limits

- **Not a causal estimate.** Both groups were affected by the reforms and there is no comparison group outside the transit areas. Which projects seek rezoning may also have changed.
- **Zoning status for 2019–2023 was not checked project by project.** Two no-change rows look doubtful: 2411 N Lincoln and 1606 S Ashland.
- **Rental or condo status is mostly unknown for 2019–2023.** Condos are flagged from permits, sale listings and assessor records; the rest are unconfirmed.
- **ZBA relief is still grouped with by-right,** as in the assessment. The rebuild does not identify ZBA cases.
- **Counts mix resident, retail and public spaces,** and reflect plans rather than finished buildings.
- **Reform dates are the assessment's.** Periods use the passage dates. The 2025 ordinance took effect on publication, possibly in September, but only three no-change projects fall in that gap and moving them changes little.
- **Required parking was not looked up project by project,** and neither were administrative adjustments.
- Several tests were run after seeing the data, so treat the ranges as descriptive.

## Reproduce

All inputs are in the repo, in [`chicago_rail_permits/data/`](../prototypes/parking_demand/chicago_rail_permits/data/README.md) and the screen table. Running these in an empty folder holding only those files reproduced both project files exactly. Run from the repo root:

```
Rscript prototypes/parking_demand/chicago_rail_permits/01_build_projects.R
Rscript prototypes/parking_demand/chicago_rail_permits/03_compare.R
Rscript prototypes/parking_demand/chicago_rail_permits/04_robustness.R
Rscript prototypes/parking_demand/chicago_rail_permits/05_validate_zoning.R
```

`00_get_data.R` is needed only to refresh the extracts from the city and county.
