# Suburban response to missing-middle zoning

Use **about 5% of Chicago’s additional homes per planned site** as a provisional suburban duplex scenario. The two treatments of missing price comparisons give 3.2% and 7.3% at half uptake and unchanged prices. Five percent is their rounded midpoint, a modeling choice. The sales data do not identify the fraction of builders who would switch. This calculation covers seven suburban markets, excluding Chicago. It does not estimate new site activation, rentals, or three-to-six-unit projects.

## Five years across 32,337 one-unit permits

| Scenario at $104,000 incremental non-fee cost | Relative to Chicago fixed-site gain | Net permits | Finished |
|---|---:|---:|---:|
| 25% uptake | 1.6–3.6% | 548–1,262 | 264–608 |
| 50% uptake | 3.2–7.3% | 1,097–2,523 | 528–1,216 |
| 100% uptake | 6.3–14.6% | 2,193–5,047 | 1,057–2,431 |
| 50% uptake, 10% lower compact prices | 1.3–3.1% | 454–1,074 | 219–518 |
| 50% uptake, 20% lower compact prices | 0.5–1.2% | 172–415 | 83–200 |

These are sensitivity cases. The first endpoint gives no incremental homes to properties without local comparisons. The second assigns unmatched standard parcels the pass rate of matched standard parcels. Both credit zero to compact and out-of-range parcels. Neither endpoint is a statistical bound. Half uptake means half the financially qualifying opportunities switch once builders reach full pace. The gradual TOD schedule separately determines how much of that pace is reached in five years.

## From sales to additional homes

The [parcel investigation](illinois/collar.md) finds that 74% of Will and 84% of Kane sales are on farms or sparsely developed vacant land, with clusters even among apparent infill. Retain 100% reform eligibility. Evaluate the planned one-unit site as a candidate for two separately sold units on the same land. Each switch adds one home. Baseline demolition losses cancel.

| Market | One-unit permits | All mapped sales | Standard lots | Price matches | Passes | Passes / matches | Passes / all mapped |
|---|---:|---:|---:|---:|---:|---:|---:|
| DuPage | 3,985 | 1,391 | 771 | 397 | 252 | 63% | 18% |
| Kane | 6,610 | 3,412 | 2,613 | 1,309 | 437 | 33% | 13% |
| Will | 7,516 | 4,829 | 3,972 | 1,486 | 649 | 44% | 13% |
| Suburban Cook | 3,928 | 1,707 | 839 | 294 | 43 | 15% | 2.5% |

Apply the [price test](illinois/collar_economics.csv) within each market. For a 6,000–20,000 sq ft lot, require ten 800–3,000 sq ft sales within 5 km and one year, and space for two median compact lots. After reserving 21.8% of incremental sales revenue for soft costs and profit and paying a $50,000 additional fee, require $104,000 remaining for extra site and construction costs. Sales are in 2024 dollars. Comparable sales reflect selected markets, building quality and existing subdivision plans. No actual bids or conversions are observed.

For Cook, apply the same state transfer filter, keep the earliest sale per ten-digit parcel key and link to 2025 assessor geometry. Of 3,082 keys, 2,532 map to a Cook block, including 825 in Chicago. Cook comparisons draw from Cook alone, including city sales. The other three counties share a comparison pool. This difference can reduce Cook coverage near county boundaries. Just 18 Chicago standard lots had matches, too few to use Chicago's pass rate as the denominator.

Multiply each county's one-unit permits by its estimated qualifying fraction and the assumed uptake. The four observed markets cover 22,039 permits. At half uptake the four contribute 728–1,653 net permits and 351–796 finished. For the remaining 10,298 permits in Lake, McHenry and Kendall, borrow the permit-weighted Kane and Will effect per opportunity. This is an extrapolation, especially for established Lake County neighborhoods. The results do not cover Illinois outside these seven suburban markets.

Divide the resulting incremental homes by the [Chicago fixed-site estimate](permit_anchor.md) applied to the same permits. Use [revised prior residential shares](illinois/collar_update.csv) in the three collar counties and the original local shares elsewhere. The reference adds 1.75 per prior residential site and 1.99 elsewhere, or 63,549 homes before timing. Use the ratio only on this incremental fixed-site gain. Applying it to the entire TOD multiplier would also scale baseline activity. The five-year permit and completion factors come from the same Chicago comparison. At exactly 5% the calculation yields about 1,729 permits and 833 finished.

## Reproduction

Run `.venv/bin/python prototypes/missing_middle/suburban.py` from the root after the local permit and collar-county builds, with the Cook PTAXSIM database, state sales extracts, TIGER blocks and Illinois block cache available. [Inputs](suburban_inputs.csv) include alternative radii and costs. [Results](suburban_results.csv) give county rows and overlapping totals for the four measured markets and seven suburbs combined. Do not add the totals to the county rows.
