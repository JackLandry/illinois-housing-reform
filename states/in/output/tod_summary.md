# Indiana: Transit-Oriented Density (first pass from national data)

- **Headline, about 4-5 stories (one home per 400 sq ft of lot) by right near transit:** 960 net extra homes permitted over five years (tested range 270 to 2,890) and 460 finished (130 to 1,390). That is **0.4%** of projected growth of 125,735 homes.
- **Comparison, about 3-4 stories (one home per 1,000 sq ft):** 460 net permits (140 to 1,380), 220 finished.
- Definitions are the Illinois ones (`prototypes/tod_il`). Missing Middle and Parking are separate scenarios and their results are not included here.

**Status: first pass. Do not publish without the checks under 'What would change this'.** Every input is labeled below as observed (national data), estimated, borrowed from Illinois, or assumed.

## How it works

1. **Footprint (estimated from national data).** Illinois defines the transit area from current GTFS schedules. This run uses the EPA Smart Location Database (SLD) v3 (2020-era GTFS, 2010 block groups). Whole block groups are *not* flagged, because that overstated the Illinois footprint 2.6x. Each block's land is scaled by the share of land the Illinois GTFS footprint covered in block groups with the same SLD peak frequency (D4C) and size.
2. **Result of that step:** 168,004 homes (5.7% of Indiana's 2,923,175) are inside the footprint, on 59,548 acres. Of those, 58,221 acres of land already sparse enough (one home per 2,500 sq ft of lot or more) are treated as newly eligible.
3. **Behavior (borrowed from Illinois, Chicago).** Blocks build at a rate that depends on the density limit. Chicago lots in the same tract with higher density limits permitted 4.3x as many homes (95% range 2.9 to 6.3) at 400-700 sq ft per home and 2.6x (2.0 to 3.3) at 1,000-1,350, relative to the 2,500 sq ft reference. Demolition shares and the response ramp (3%, 35%, 50%, 84%, 100%; Auckland and Sao Paulo) are also Illinois-measured.
4. **Timing.** Permits finish 17.2 months later (Census Midwest, 2+ units), 96.6% ever completed. Both are borrowed.

## Does the national-data footprint work? (tested on Illinois outside Chicago)

- The portable code, fed the Illinois GTFS footprint, returns 141.1% of the published Illinois number. Illinois also trims land outside Chicago using a share learned from mapped suburbs (`prototypes/tod_il/project_blocks_il.R`); this code does not, so the estimate here is likely high.
- With the SLD footprint, calibrated on Illinois itself, it returns 123% of the published number (the SLD footprint covers about the same land, 145,000 vs 143,000 acres).
- Naively flagging whole block groups with D4C >= 4 returns 3.1x the published number.
- Calibrated on Cook and its collar counties only, and tested downstate, the SLD footprint returns 1.5x the answer from the real GTFS footprint for downstate (small places have the weakest SLD coverage). Downstate is about 8% of Illinois' result, so this is a caution about possible error in smaller transit markets, not a typical error.

## Sensitivities (net permits over five years at the central timing, 4-5 stories)

| Case | Net permits | Net finished |
|---|---:|---:|
| Footprint share x0.5 | 480 | 230 |
| Footprint share x1.5 | 1,430 | 690 |
| Whole block groups with D4C >= 4 (upper bound) | 2,290 | 1,100 |
| Raw Chicago demolition shares | 1,030 | 500 |
| Every project replaces existing homes | 930 | 450 |
| Lots are 65% of block land (default 75%) | 960 | 460 |
| Lots are 85% of block land | 960 | 460 |

## Where it comes from (full-pace net homes, 4-5 stories)

| County | Eligible acres | Net homes at full pace |
|---|---:|---:|
| Marion County | 28,938 | 990 |
| Tippecanoe County | 7,445 | 260 |
| Allen County | 4,076 | 100 |
| Lake County | 2,252 | 60 |
| Hamilton County | 630 | 40 |
| St. Joseph County | 1,184 | 30 |

## What would change this

- **Current zoning near transit (CHECK-LOCAL, potentially the largest unknown).** Where a state does not supply local zoning data, the model infers current density from land per existing home and treats blocks already denser than 2,500 sq ft per home as already eligible. Replace `infer_current_band()` with local zoning data when available.
- **Transit service since 2020.** The SLD is a 2020-era snapshot and may miss newer service or have weak coverage in smaller transit markets. Current GTFS feeds can refine the footprint; the x0.5/x1.5 cases show the modeled effect of footprint error.
- **Transfer from Chicago.** The response relationship is measured in Chicago and may not transfer to weaker or differently structured markets. The tested range varies the Chicago response; a feasibility screen with local rents and costs would add evidence.
- **No pro-forma or demand check.** The model measures where builders built under looser limits in Chicago, not whether building at 4-5 stories pays in this state's markets.
- **Overlap.** Do not add to the Missing Middle, Parking or ADU results.

## What this cannot tell policymakers

- It is not a forecast. It applies one city's observed response to a rough estimate of the affected land.
- It does not say which lots or cities would build, or whether homes shift from elsewhere in Indiana.
- A statewide transit-density law may already exist or be partly reflected in local codes; check the current law and local rules for Indiana.

Note: Greenaway-McGrevy and Phillips (2023) and Anagol, Ferreira and Rexer for the timing ramp were not re-read; their numbers are carried from `prototypes/tod_il/assumptions.yml`. D4C's definition is taken from the Illinois README.
