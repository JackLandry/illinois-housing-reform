# Illinois valuation holdouts

Run from the repository root with the normal fee inputs and recent-construction files present.

```
Rscript prototypes/fees_il/download_resales.R
Rscript prototypes/fees_il/validate_values.R
```

The scripts write output/value_holdouts.csv and output/value_scenarios.csv and refresh the production inputs and fee report. The resale downloader uses the same Illinois transfer dataset as the new-home analysis (it54-y4c6), filtered quarterly for non-new residential transfers. The valuation script checks the row cap, applies the existing sale screens and excludes identifiable Cook condos. Of 28,037 screened new sales, 28,036 matched counties. The comparison stock is 713,814 screened resale transactions, not the entire housing stock. Outside Cook the data cannot reliably distinguish condos. Apartment inputs are 412 recent and 24,000 older occupied rentals in structures with at least two units from the 2022–24 ACS public use files. Prices and contract rents are in December 2024 dollars.

The time test trains through 2023 and predicts 2024–25 town-by-county medians and 2024 PUMA mean rents. Geography uses five folds of places within regions, retaining older-stock records in held-out locations. Chicago stays in single-family training because it forms its own region. Weights are held-out sales counts or ACS household weights. MAE measures absolute errors of local estimates. Fee error measures the absolute difference in $25,000 divided by predicted versus observed value in percentage points. The apartment conversion uses 5.75% capitalization, 2.2% tax, 95% occupancy and 24% operating expenses. These tests evaluate local price estimates, not causal effects or the accuracy of the permit forecast.

Stock uses the local resale median or older mean rent, falling back to the region below ten records. Uniform multiplies stock by the training sample's mean new value divided by mean local stock at those same observations. Linear fits an intercept and slope. Adjusted adds regional intercepts. Blend gives the observed new local estimate weight n/(n+10) and adjusted the balance. Hybrid switches to the local estimate at ten observations. Ten is a modeling choice, not an optimized threshold.

The apartment holdout benchmark is the previous model’s regional survey mean component. The previous model also differentiates counties within each broader area. Public survey records identify PUMAs, so the holdout does not directly test that county adjustment. In the scenarios, the CSV label `current` refers to the complete pre-change model. The production combination is now `blend` for houses and `uniform` for apartments. Apartment alternatives assign permit tracts to PUMAs using interior points and average predicted values by county using estimated permit locations. Thus differences include geography as well as rent estimation. Single-family alternatives average town estimates by county using permit weights. The code verifies that current town estimates reproduce the cached county prices. All scenarios rerun the linear model including statewide price feedback and demolition.

## Findings

| Method | Later-year MAE | Unseen-area MAE | Later-year fee error | Unseen-area fee error |
|---|---:|---:|---:|---:|
| Houses, previous | $79,620 | $128,760 | 0.745 pp | 1.27 pp |
| Houses, blend | $79,290 | $104,125 | 0.735 pp | 1.00 pp |
| Apartments, regional | $792 | $667 | 4.84 pp | 4.78 pp |
| Apartments, uniform | $528 | $375 | 3.56 pp | 3.21 pp |
| Apartments, linear | $533 | $424 | 3.57 pp | 3.16 pp |

A second time split forecasting 2023 from earlier records also favors the blend over the previous method for houses ($47,599 vs $51,311) and uniform over regional for apartments ($483 vs $732). The apartment sample is small and area means can represent a single household. The uniform and linear methods are effectively tied on fee error. The final-year rent predictions from uniform were $325 low on average. The tests do not establish a precise premium or isolate the causal effect of building age.

Full-sample multipliers are about 1.61 for houses and 1.41 for apartments. Net additional permits over five years rise from 11,136 to 11,955 with the house blend alone, 11,458 with uniform rent adjustment alone, and 12,277 with both. Substituting linear rents with blended houses yields 12,435. A $200,000 illustrative minimum affects 1,354 single-family permit weights outside Cook and the collar counties and reduces the house-only blend result to 11,906. The main shift survives that check. Changes use unrounded totals.
