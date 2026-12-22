# Where would Illinois TOD actually change suburban zoning?

The model uses homes per acre to infer what suburban zoning allows. A block of houses might already allow apartments, and a block of older apartments might now prohibit them. We want to measure both errors and their effect on statewide additional homes permitted and finished in 2027–31.

## 1. Rank places by how much they matter

Use the corrected transit footprint. In [the statewide projection](../prototypes/tod_il/project_blocks_il.R), join the suburban block groups used for prediction to Census place codes via [block_places.R](../prototypes/tod_il/block_places.R). Sum expected activity by place and zoning band, then apply the existing net gain calculation and central timing for each policy. Reconcile totals to suburban Cook plus DuPage, Kane, Lake, McHenry and Will. Keep unincorporated land in the denominator under its county. Split towns on county lines before summing.

Publish a ranked CSV with place, county, both permit gains, cumulative share of suburban strong-policy gains, map availability, vintage and review status. Rank by strong-policy gain, checking for large moderate-policy omissions. Include a few low-ranked places with dense older housing to catch land the proxy wrongly excludes.

## 2. Collect maps in waves

- Recheck the [six existing comparisons](../prototypes/tod_il/output/cook_zoning_comparison.md). On matched land, maps reduced the strong estimate by about 13% in the initial audit. Oak Park moved in the other direction and only 70.5% of its transit land was mapped. Resolve that gap first.
- Start the Cook search with Winnetka, Glencoe, Des Plaines, Kenilworth, Glenview and Niles based on the earlier Cook permit screen. Use the new ranking to interleave collar county towns. Include at least one high-contribution collar community in the first wave.
- Aim to verify land accounting for **at least half of projected suburban strong-policy gains**. Count only the gain on reviewed land toward that goal. Report shares separately by county and policy, including unavailable maps.

## 3. Verify what each district allows

Extend [the source register](../prototypes/tod_il/data/cook_zoning_sources.csv) and [district rules](../prototypes/tod_il/data/cook_zoning_bands.csv). Record official GIS and ordinance links, download and effective dates, district names, residential permissions, minimum lot area per home, floor area ratio, height, overlays and approval requirements. Seek zoning in force just before reform. Flag changes since the permit sample. Archive raw files and document reuse terms.

Separate by-right apartments from discretionary approvals. Review planned developments, mixed-use requirements, parking and station overlays individually. Mark ambiguous cases unknown and run alternatives. Preserve more permissive rules. Do not infer a unit cap from height alone.

## 4. Compare the same land twice

Extend [the Cook comparison](../prototypes/tod_il/compare_cook_zoning.R) beyond Cook. Start with all populated transit blocks, including those excluded by the density proxy. Clip to municipal boundaries and districts, resolve overlaps, and report unmapped land separately. Run both methods on identical mapped acreage with the same construction rates, demolition assumptions and timing. For each town, show acres added and removed, permits and completions under both reforms, and the change in the statewide total.

Check for duplicate land, missing district codes and gains on sites already allowed the target density. Inspect the largest changes against official maps. Require mapped plus unmapped acreage to reconcile to the original footprint. Reproduce the six-town results on the old footprint before attributing changes to zoning.

## 5. Decide what enters the forecast

Publish a side-by-side table for the density proxy, verified districts with the proxy elsewhere, and alternative treatments of unknown districts. Replace the proxy only on reviewed land after the checks pass. Never apply the six-town average to all suburbs. Report residual uncertainty separately from the question of whether suburban builders respond like Chicago builders.
