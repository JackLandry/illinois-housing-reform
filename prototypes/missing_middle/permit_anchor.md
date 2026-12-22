# Missing middle with a local permit baseline

**The direct TOD transfer produces 68,053 additional net permits and 32,787 finished homes over five years.** The baseline is now tied to observed local construction. The response is still a Chicago zoning association applied statewide. Treat this as a full-transfer scenario. In particular, 33,175 of those net permits come from Kane, Kendall, Lake, McHenry and Will counties, where the applicability of Chicago's response is uncertain.

## What is held fixed

Use all 51,404 one-unit permits in the 716 Illinois reporting areas with positive counts in the [2021–25 place file](illinois/places.csv). These are Census Building Permits Survey counts including estimates, qualifying attached townhouses and unincorporated areas. They are a five-year baseline at historical pace. No acreage multiplier or additional multifamily baseline enters. A jurisdiction with zero one-unit permits contributes zero. Retain 100% eligibility across these opportunities as requested, even though legal zoning and the number of distinct lots are unknown. The 2–6 home, three-story policy is approximated with Chicago size and density comparisons.

Use TOD's five-year response schedule and multifamily completion timing to keep results comparable to [the statewide acreage runs](statewide_tod.md). Immediate net gains are multiplied by 0.54412 for permits and about 0.262 for completions. These scenarios overlap TOD. Do not sum reforms.

## Transfer the Chicago density ratios

The six-home calibration compares by-right homes per acre within Chicago tracts. It caps the calibration data at six per matched original lot. It cannot enforce a parcel limit statewide. In each place, apply the ratio to one-unit baseline volume. This assumes the relative change in all homes per acre carries over to a baseline of one-unit permits and allows both site activity and project size to change. The ratios do not measure the share of builders switching.

| Current density analogue | Ratio | Five-year net permits if applied everywhere |
|---|---:|---:|
| 2,500 sq ft per home | 2.07 | 30,755 |
| 5,000+ sq ft per home | 4.11 | 70,826 |
| Local mix | varies | 68,053 |

For Chicago weight by estimated baseline one-unit activity in mapped zoning bands. Elsewhere use blocks with positive address growth weighted by gains up to 40 and the tract share of recent one-unit construction, as in the [site analysis](illinois/README.md). Divide 75% of block land by 2020 housing units, substituting address gains on empty blocks. Interpolate between bands and clamp to endpoints to keep every permit. Places without weights (39 permits) split evenly. Density is a proxy for existing permissions. Most permits get the large-lot response, which explains why the local result approaches the upper endpoint.

For each band, net gain per permit equals the ratio times the fraction remaining after reform demolitions, less the fraction remaining after baseline demolitions. The direct TOD mix uses the same demolition shares as standard TOD. Applying zero losses to vacant infill and greenfield, Chicago's residential shares to prior housing and the TOD mix to unresolved sites gives **77,264 net permits and 37,225 finished**. This changes only the demolition calculation. It still assumes the Chicago activity response on vacant land.

## Hold site activity fixed instead

Among Chicago lots with positive 2021–25 by-right construction, compare RT lots allowing at least two homes with RS lots allowing one, separately by prior use. Regress capped homes on the RT indicator and log lot area with tract fixed effects, retaining only tracts with both groups. [Tract-clustered intervals](anchor_sizes.csv) describe the local fit only.

| Prior use | RS lots | RT lots | Tracts | Extra homes per active site |
|---|---:|---:|---:|---:|
| Detached home | 61 | 31 | 17 | 1.75 |
| Vacant | 30 | 24 | 8 | 1.99 |

Apply these differences to the [estimated site mix](illinois/regions.csv) within each place, treating one permit as one opportunity. Existing demolition losses cancel because the same sites develop on both sides. Prior residential use is a proxy for replacement. Conditioning on active sites can select different types of projects under each zoning regime.

| Where the size change applies | Net permits | Finished |
|---|---:|---:|
| Prior residential only | 9,634 | 4,642 |
| Also vacant infill | 27,067 | 13,040 |
| Also half the vacant response on greenfield | 37,376 | 18,007 |
| Full vacant response on greenfield | 47,686 | 22,974 |
| Also apply vacant response to unresolved sites | 54,442 | 26,230 |
| All sites, half response outside Cook | 30,200 | 14,550 |
| All sites in Cook only | 5,958 | 2,871 |

These are alternative assumptions about response, not confidence bounds. The subdivision and unresolved-site effects are unmeasured. Neither design establishes causality, three-story feasibility, or displacement elsewhere. The most important validation would measure actual switching on suburban sites, especially subdivisions, before selecting an app default.

## Reproduction

After building the TOD lots, completion rates, Illinois site estimates and statewide TOD comparison, run `Rscript prototypes/missing_middle/permit_anchor.R` from the repository root. It checks place keys and counts against the source, site allocation totals, regional reconciliation, size limits and completion ordering.

[Regional and statewide results](anchor_summary.csv) give the historical baseline (one), immediate additional gross and net permits (gross and net), and additional gradual net permits and completions (permits and finished). [Place results](anchor_places.csv) give the corresponding gradual outcomes and large-lot weights. Fractional values are expectations, with especially limited precision in small places.
