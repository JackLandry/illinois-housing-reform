# How much does local supply elasticity change the Illinois fee estimate?

**Status — proposed analysis only.** Keep the regional model as the published benchmark while testing two alternatives. The primary outcome is the change in statewide net additional units permitted in 2027–2031. Also check whether a similar statewide total masks shifts between counties or between houses and apartments.

## Three models

| Model | Elasticity applied to each baseline permit | What the comparison measures |
|---|---|---|
| 1. Regional | Current frozen Cook, collar and Other Illinois coefficients | Reproduction of the published estimate |
| 2. County | County construction elasticity where supported, otherwise Model 1 | Effect of variation between counties within each region |
| 3. Tract | Local construction elasticity partially pooled toward Model 2, with Model 2 for unmatched locations | Additional effect of variation within counties |

Cook is already a one-county region. Its elasticity should stay unchanged in Model 2. Its simulated permits can still change through statewide price feedback. Model 3 is the first test of differences within Cook.

## 1. Reproduce the current run

Build a separate comparison script under `prototypes/fees_il/` using the current [fee model](../prototypes/fees_il/run_fees.R) and [assumptions](../prototypes/fees_il/assumptions.yml). Use the older [Census check](../prototypes/supply_elasticity/check_census.R) for calibration only. Its simulation uses a different baseline and timing.

- Match the 95,947 baseline units permitted in 2021–2025, including each county and structure type. Verify the linear result of 10,639 net additional permits and 7,558 completions by 2031 against the [current output](../prototypes/fees_il/output/summary.md). Compare unrounded components before presentation.
- Keep the $25,000 saving, county-by-type values, replacement rates, response ramp, completion assumptions and demand parameters fixed. Use the same elasticity for houses and apartments at a given location.
- Run each model once at fixed prices and once solving again for a single statewide price ratio. Keep local prices out of the initial comparison so the difference isolates elasticity geography.

## 2. Recover county elasticities

Extract the calibration from the Census check into a standalone research step. Confirm availability of the manual Baum-Snow and Han files, 2000 Census housing stock and 2001–2010 BPS authorizations. Preserve the existing sample and split-metro weights.

1. Average the linear new-unit coefficient within county using occupied units in 2000 times the authors' split weight. Multiply by total county housing units in 2000 and divide by county units authorized over the decade.
2. Weight these county elasticities by historical authorizations to recover the regional coefficients. Check against the frozen values at their stored precision. Investigate any discrepancy before proceeding.
3. Audit the 26 counties with predictions. Record historical authorizations, tract count and represented occupied units relative to county stock. Require complete years, positive denominators and finite estimates. Flag extreme values and inspect their influence. Use the regional rate for invalid or uncovered counties, including the 76 without predictions.
4. Repeat with the existing 80% stock coverage screen as a sensitivity. Report the share of today's permits affected by fallback. Keep this separate from the unrestricted county comparison.

## 3. Estimate and locate tract responses

**Historical calibration.** County BPS totals do not identify tract construction rates. Use the authors' tract ACS construction counts as a proxy for the relative distribution of historical construction. First verify vintages, units, missing values and split weights. Allocate each covered county's historical authorizations across usable tracts in proportion to those counts, reserving a share for missing geography based on initial stock. Allocate county stock by occupied-unit weights on the same basis. Document both approximations.

For a usable tract, let S be allocated initial stock, B allocated historical authorizations, g the tract new-unit coefficient and E the county elasticity. Start with a pooled estimate

    tract elasticity = (S × g + k × E) / (B + k)

Here k is the number of historical permits given to the county prior. Select a provisional k from the median positive B across usable tracts before examining policy results. Test half and twice that value. Use E directly for missing or zero construction, missing coefficients or unusable stock. Inspect small positive denominators and flag negative or extreme estimates before using them.

Rescale usable rates within each county so their historical permit-weighted mean, including fallback, matches E. Keep fallback rates fixed. If the calibration is infeasible or unstable, use E for that county and report why. Check the distribution before and after rescaling. This preserves the county benchmark while allowing today's construction mix to differ.

**Current permit locations.** Crosswalk 2000 tract IDs to the geography of current site inputs using housing-unit weights where available. Preserve split and merged tracts, county boundaries and unmatched shares. Combine split-metro records only once. Prefer mapping current permit weights back to historical tracts so the response is calculated before averaging.

- For apartments, audit the existing [site allocation](../prototypes/fees_il/build_apartment_sites.R) and retain its estimated shares.
- For houses, check for geocoded new construction or new sales with adequate coverage. Otherwise use municipal permit totals distributed by recent residential growth where defensible. Keep unlocatable permits at the county rate. Report observed and imputed shares separately.
- Reconcile to every county-by-type baseline. Never redistribute unmatched permits solely across matched tracts. Do not use current location weights to construct the historical denominator.

Apply the existing nonlinear response separately to each location, then sum to county and structure type inside each price-solver iteration. Averaging elasticities first would lose part of the effect being tested.

## 4. Validate and decide

- Verify that assigning every tract its county rate reproduces Model 2 and assigning every county its regional rate reproduces Model 1. Check baseline conservation, a zero response to a zero cut at unchanged prices, and statewide market clearing.
- Report gross permits, replacements, net permits, completions and price change for all three runs. Show changes from 1 to 2, 2 to 3 and 1 to 3 in units and percentages. Break out Cook, collar counties, Other Illinois, structure type and the counties driving the largest changes.
- Separate the effect of today's construction locations from nonlinear averaging by repeating Model 3 with historical permit shares within each county and type. Repeat the comparison with quadratic coefficients, alternative pooling strengths and less reliance on imputed locations.
- As a separate extension, vary local values while preserving county-by-type means. Compare regional and tract elasticities under both value assumptions to measure their interaction.
- Treat a 5% statewide change (about 530 net permits) as a proposed threshold for further investigation. Check for substantial local shifts even below that threshold. These are sensitivity comparisons and do not establish statistical significance or causal accuracy.

**Decision rule.** Prefer the simplest model that captures stable, consequential differences. If results depend heavily on sparse tracts, uncertain location weights or a few outliers, retain the coarser benchmark and report the finer estimate as a sensitivity. If local results are robust but statewide totals barely move, consider using the finer estimates for geographic reporting only.

**Planned outputs.** Write a comparison report, county-by-type results and a coverage and fallback audit to a separate research output directory. Keep raw tract data local. Leave production assumptions, published results and app exports unchanged pending review.
