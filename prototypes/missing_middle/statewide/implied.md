# Illinois Missing Middle housing, 2027–31

The [six-home case](output/policy_range.csv) adds **14,266 net permits and 5,483 net finished homes**. Planned switches add 3,816 finished homes, vacant sites 968 and redevelopment 700. Totals use unrounded counts. See the [policy comparison](policy.md) for other limits and sensitivities.

## Construction budget

Reserve 10.8% of the detached sale price for soft costs and 11% for profit, then subtract land. Neither design pays a separate fee. Divide the remaining budget by detached floor area to infer cost per square foot. Use 1,500 sq ft per alternative unit, with a 5% premium for three to six units. The geographic [price ratios](profit_values.csv) are unchanged.

- The 2025 Cook County assessor file gives medians of 2,506.5 sq ft in Chicago (1,842 properties) and 3,286 in suburban Cook (3,257). See [the preparation script](prepare_house_sizes.R) for filters.
- Elsewhere use 2,158 sq ft, the median of 2,158, 2,171 and 2,082, the 2022–24 Midwest annual medians for new houses built for sale in the [Census workbook](https://www.census.gov/construction/chars/xls/squarefeet_cust.xls), sheet SFForSaleMedAvgSqFt. This regional proxy cannot capture county differences.

A larger house lowers the inferred cost per square foot at the same price. The estimates measure what construction could cost at the assumed margin. Actual costs, house quality and margins may differ.

## Additional sites

Average positive surplus as a share of the detached price over eligible sites in each market, counting zero when one house wins. Scale half the observed Chicago zoning gap by that average divided by a fixed Chicago six-home reference (29.1% under the zero-fee, 2,000 sq ft comparison). With updated house sizes Chicago scores 62.2%, so the multiplier is 2.14 even in Chicago. Using the new Chicago score as the reference gives 4,596 finished homes statewide. The choice of reference is an assumption.

## Construction evidence and sensitivity

The regional studies below use prototype budgets. I found no matched Illinois construction accounts establishing a cost difference for otherwise comparable houses and duplexes.

- The [August 2025 International Code Council table, p. 2](https://copc-strapi-production.s3.amazonaws.com/ICC_Valuation_table_2025_e7a5a95f2d.pdf#page=2) groups one- and two-family homes together. Type VB multifamily is about 9% cheaper per square foot ($155 versus $171). The table supports permit valuation and covers a broad mix of buildings.
- [Washington Commerce, 2024, p. 119](https://www.cityoflfp.gov/DocumentCenter/View/12104/Middle-Housing-User-Guide-11-07-2024-Update#page=119) budgets $185 per square foot for a western Washington duplex, $196 for a fourplex and $194 for a sixplex. Townhomes in groups of four or six are within about 1% of duplexes.
- [Berkeley Terner Center, 2024, Table 5](https://ternercenter.berkeley.edu/wp-content/uploads/2024/06/Missing-Middle-Development-Math-Final-June-2024.pdf#page=7) estimates condo fourplex costs about 23–26% above for-sale duplexes across four California markets. Rental fourplexes are about 10–13% higher than for-sale duplexes. Tenure, layout, finishes and local requirements limit transferability to Illinois.

The [policy runs](output/policy_summary.csv) give 906 homes with prices 10% lower and a 26% premium, and 15,051 with prices 10% higher and parity. Reproduce with `Rscript prototypes/missing_middle/statewide/run_policy.R` from the repository root. The optional `run_implied.R` produces more detailed comparisons.
