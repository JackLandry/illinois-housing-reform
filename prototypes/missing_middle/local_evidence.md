# Where Chicago is a useful comparison

**Start with where builders already build.** The statewide baseline is 51,404 one-unit permits from 2021–25. Chicago has 1,812, the seven suburban markets have 32,337, and the remainder has 17,255. These are reporting-area counts including Census estimates and qualifying townhouses. We treat each one-unit permit as an opportunity. The exercise assumes full eligibility. Actual single-family-only zoning remains unknown.

Two effects can add homes. A planned house that becomes a triplex adds two. A newly viable triplex on an empty site adds three. If that new project removes a house, it adds two. The following tests keep the two effects separate.

## Which projects do local builders undertake?

The Census Building Permits Survey reports duplex buildings, and both buildings and homes for triplexes and fourplexes together. Fourplexes equal homes minus three times buildings in the combined group. Count buildings once and use all annual place records, including places without one-unit permits.

| Reporting area | Duplexes | Triplexes | Fourplexes | Triplex share of 2–4 unit buildings |
|---|---:|---:|---:|---:|
| Chicago | 296 | 569 | 106 | 59% |
| Suburban Cook | 31 | 31 | 41 | 30% |
| DuPage | 14 | 6 | 18 | 16% |
| Kane and Will | 183 | 15 | 49 | 6% |
| Lake, McHenry and Kendall | 71 | 20 | 67 | 13% |
| Madison and St. Clair | 168 | 24 | 21 | 11% |
| Other Illinois | 498 | 73 | 136 | 10% |

[Historical test](local_validation.csv). Use 2016–20 building shares to predict the mix of 2021–25 buildings, holding later counts fixed. The error is the fraction that would have to change category to match the later mix, averaged across regions outside Chicago and weighted by later building counts. The Chicago mix misses by 51.3%, each region's own mix by 11.3%, and pooled non-Chicago shares by 11.4%. Local and pooled results are close. DuPage has just 38 recent buildings. This tests size under existing zoning, not the effect of changing it.

For the [suburban economics](options.md), replace Chicago's two-to-four-unit weights with each area's 2021–25 shares before testing whether a project fits and earns enough. Keep five and six available. Census groups them with larger properties, so use Chicago's 13.1% combined share as a sensitivity and also test zero. The two sources measure buildings versus original lots. Neither gives the exact post-reform mix.

## Where might additional sites develop?

Use [the Chicago frequency comparisons](frequency_estimates.csv) only where a similar Chicago tract exists. Compare log median home value, log median gross rent and log homes per acre. For each prior use, measure the nearest other Chicago tract in standard deviations of these three characteristics. Of 154 comparison tracts for houses and 90 for vacant lots, 152 and 87 have complete data.

[Coverage](local_support.csv) uses the median, 90th and 95th percentiles of these within-Chicago distances as alternative cutoffs. A tract outside Chicago passes if it is at least as close to a comparison tract as the cutoff. Treat missing data as unsupported. Within reporting areas, allocate existing-house exposure by housing stock and infill exposure by positive address growth, capped at 40 per block. Weight places by one-unit permits for the coverage table. These are approximate locations. Similarity does not prove equal responses.

For the frequency scenario, weight places by estimated residential or vacant infill construction, using updated county shares for DuPage, Kane and Will. Apply the full Chicago increase in the similar tracts and zero elsewhere. This is a stress test for geographic transfer. A more distant market can still respond. No new subdivision activity is inferred. The vacant-lot estimate includes zero within its statistical interval.

## How much does this change the result?

[Seven suburban markets](local_scenarios.csv), five-year additional net permits, separate lots, 50% uptake among financially competitive alternatives, unchanged compact-home prices and the original TOD timing. Retain the Chicago five- and six-home share in this table.

| Comparison rule | Planned projects | Added projects, net homes | Total permits | Finished |
|---|---:|---:|---:|---:|
| No additional activity | 3,308–7,679 | 0 | 3,308–7,679 | 1,594–3,700 |
| Median distance cutoff | 3,308–7,679 | 363–364 | 3,672–8,043 | 1,769–3,875 |
| 90th percentile | 3,308–7,679 | 1,411–1,413 | 4,721–9,091 | 2,274–4,380 |
| 95th percentile | 3,308–7,679 | 1,847–1,849 | 5,157–9,526 | 2,485–4,590 |

The range tests whether unmatched standard lots see no substitutions or the matched rate. These are assumptions, not confidence intervals. At the 90th percentile, omitting five- and six-home projects gives 4,243–8,209 permits. Lake, McHenry and Kendall still borrow the permit-weighted Will and Kane economics, now with their own building mix. Prices and costs for larger projects remain proxies. Uptake remains unmeasured.

For the remaining 17,255 one-unit permits outside Chicago and these suburbs, every percentage point switching to the regional mix adds about 178 net permits over five years after timing, or 136 using only two-to-four-unit projects (see the data column for exact regional values). This is conditional on switching. Blank outcomes mean the local sales comparison is unavailable. No suburban feasibility rate is assigned there.

Run `Rscript prototypes/missing_middle/local_support.R` and then `.venv/bin/python prototypes/missing_middle/local_evidence.py` after the [expanded suburban run](options.md). Both use existing project data. The Python script extracts annual Illinois records from the BPS compiled archive on first use.
