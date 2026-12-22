# ADU model: covariate support and nonlinearity when extrapolating to Illinois

Date: December 20, 2026. Status: diagnostic only. It does not change the live estimate (2,771 additional permits and 1,916 completions over five years) or the app.

Rebuild: `Rscript prototypes/adu_uptake_benchmarks/support_nonlinearity.R` from the repository root, after `challenge_multilevel.R`. Outputs are in `prototypes/adu_uptake_benchmarks/output/`: `support_nonlinearity.md` (generated report), `support_by_covariate.csv`, `nonlinearity_scenarios.csv` and `fig_support_nonlinearity.png`. The script refits the live model, which reproduces 2,771 and 1,916 exactly.

## The question

The live model ([challenge_multilevel.md](../prototypes/adu_uptake_benchmarks/output/challenge_multilevel.md)) learns from six places (Raleigh, Durham, Portland, Bend, Minneapolis and Chicago's North and Northwest pilot area) how the ADU permit rate per eligible single-family home varies with six tract traits: log median home value, owner share, share of homes that are single-family detached, share with a BA, median year built and share of households with no vehicle. It then scores all 3,249 Illinois census tracts. Two assumptions are built in:

1. **Linearity.** Each trait changes the log permit rate by a constant amount per unit, everywhere. A $50k difference in home value means the same percentage change at $150k as at $600k.
2. **Clipping.** Before scoring, each Illinois tract trait is limited to the donors' 1st-99th percentile range. A tract cheaper than the cheapest 1% of donor tracts is treated as if it were exactly that cheap.

The question is whether Illinois tracts lie inside what the donors can teach us (**support**), and whether the answer changes when the straight-line assumption is relaxed (**nonlinearity**).

All tract traits are observed (ACS 2024). Donor permit counts are observed. The Illinois permit rates are modeled extrapolations; the only Illinois check is Chicago's 28 pilot permits, which are also in the training data.

## Finding 1: home value is the one trait with a real support problem

| Trait | Illinois homes below donor 1st percentile | Above donor 99th percentile |
| --- | --- | --- |
| Median home value | **34%** (cut-off about $185,000); 15% are below the donor minimum | 0.3% |
| Share with a BA | 13% | 0.4% |
| Owner share | 0.2% | 6% |
| Share detached | 0.1% | 4% |
| Median year built | 0% | 0% |
| Share no vehicle | 0% | 0.2% |

The home-weighted median Illinois tract is worth about $244,000, against about $468,000 for the donor tracts. Chicago is the cheapest donor, so no donor looks like downstate Illinois.

Looking at all six traits together (a Mahalanobis distance, compared with the 99th percentile of the donors' own distances), 13% of Illinois homes are outside the donor cloud: 5% in Cook County and 17% in the rest of the state. This is a screen, not a test, because bounded shares are not elliptical. 46% of Illinois homes have at least one trait clipped, and those tracts carry 46% of predicted permits.

## Finding 2: how to read the sensitivity table

The table below comes from `nonlinearity_scenarios.csv`. Every row refits the model with **one change** and then predicts Illinois again. Nothing else moves. Columns:

- **Permits** and **finished**: five-year Illinois totals, the same quantities as the headline.
- **Share of main**: permits divided by the main fit's 2,771. Below 1.00 means the alternative gives a lower estimate.
- **AIC**: how well the model fits the donor data, penalized for flexibility. Lower is a better in-sample fit. Differences of 10 or more are conventionally treated as meaningful. It says nothing about Illinois.
- **LOCO error** (leave-one-city-out): refit without one city, predict that city, and report the typical factor by which the prediction misses its actual permits. 2.07 means misses of about 2x. This is the better guide to whether a version transfers to a place it has not seen. Lower is better.

| Row | What changed | Permits | Share of main | AIC | LOCO error |
| --- | --- | --- | --- | --- | --- |
| Main | Linear, clip to donor 1st-99th percentile | 2,771 | 1.00 | 3842 | 2.07 |
| No clipping | Let the straight lines run past the donors' range | 2,411 | 0.87 | 3842 | 2.07 |
| Clip to min-max | Allow the full donor range | 2,497 | 0.90 | 3842 | 2.07 |
| Clip to 5-95% | Tighter bounds | 3,158 | 1.14 | 3842 | 2.08 |
| Quadratic in value and age | Add squared terms to two traits | 2,334 | 0.84 | 3796 | 2.15 |
| Splines, clipped | Let each trait bend (penalized, k=4) | 2,446 | 0.88 | 3782 | 2.21 |
| Splines, unclipped | Bend and no clipping | 2,138 | 0.77 | 3782 | 2.21 |
| Drop housing age | Remove the age trait | 2,472 | 0.89 | 3894 | 1.80 |
| Drop home value | Remove the value trait | 3,939 | 1.42 | 3882 | 2.42 |
| Hold value at donor median | Treat every Illinois tract as a median donor-priced tract | 5,288 | 1.91 | 3842 | 2.35 |

**Worked example of why clipping matters.** The fitted value effect is positive: higher-priced tracts have more ADUs. A tract worth $120,000 is below the donor 1st percentile, so the main fit scores it as a $185,000 tract and gives it the rate of that tract. If instead the straight line continues, the $120,000 tract gets a lower rate. The "No clipping" row does this for every tract and the Illinois total falls 13%. A spline, which also lets the line bend downward faster at low values, falls 23% (2,138).

**The three families of rows:**

1. *Clipping choices (rows 2-4).* Total moves between 2,411 and 3,158 (0.87-1.14). The fit to the donor data (AIC) is identical, because clipping only changes how Illinois is scored. Which bound is right cannot be learned from the donors.
2. *Shape choices (rows 5-7).* Letting traits bend lowers the total by 12-23%. The bent models fit the donors better (AIC down 46-60), but predict held-out cities slightly worse (LOCO 2.15-2.21 vs 2.07). So the evidence for nonlinearity is in-sample only. I treat it as a plausible downside, not a replacement for the main fit.
3. *Dropping or freezing a trait (rows 8-10).* These are not alternative forecasts; they show how much the estimate depends on each trait. Dropping or freezing home value raises the estimate, because Illinois is cheaper than the donors and the value trait is what pulls cheaper places down. Those versions also predict held-out cities worse (2.42, 2.35), so ignoring value is not supported by the data. Dropping housing age lowers the total modestly and gives the best LOCO error (1.80), suggesting the age slope, estimated mostly on newer Sun Belt tracts, transfers least well.

## Clipping, explained step by step

**What the model does.** The fitted model is a Poisson regression on the log of the permit rate. Each trait enters as `coefficient x trait value`, so the predicted rate is the product of one multiplier per trait. For the main fit the coefficients are, per unit of the trait: log home value **+1.14**, owner share **-3.29**, share detached **+2.02**, share with a BA **+0.03**, median year built **-0.013** (per year), share no vehicle **+0.83**. Taking the exponent turns each into a multiplier: a tract with 10% higher home value has a rate about `exp(1.14 x ln 1.10)` = 1.11 times as high, and one with owner share 0.10 higher has a rate `exp(-0.329)` = 0.72 times as high.

**What clipping does.** Before scoring an Illinois tract, each trait is forced into a range taken from the donor tract-years (their 1st and 99th percentile; the main fit's bounds are below). A value outside the range is replaced by the nearest bound. Clipping touches only how Illinois is scored; the fit to the donors is unchanged, which is why AIC is identical in the first six rows of the sensitivity table.

| Trait | 1st pct | 99th pct | 5th pct | 95th pct | Minimum | Maximum |
| --- | --- | --- | --- | --- | --- | --- |
| Home value | $187k | $1.11M | $243k | $882k | $122k | $1.16M |
| Owner share | 0.076 | 0.963 | 0.166 | 0.904 | 0.018 | 0.989 |
| Share detached | 0.010 | 0.991 | 0.041 | 0.930 | 0 | 1 |
| Share with a BA | 0.151 | 0.895 | 0.217 | 0.843 | 0.072 | 0.938 |
| Median year built | 1938 | 2012 | 1938 | 2006 | 1938 | 2014 |
| Share no vehicle | 0 | 0.515 | 0.005 | 0.354 | 0 | 0.611 |

**Worked example, home value.** Take a tract with median home value $120,000, below every cutoff except the minimum.

- Clipped at the 1st percentile: scored as if worth $187,000, so it gets the rate of a $187,000 tract.
- Unclipped: the line keeps going. Relative to the $187,000 tract the multiplier is `exp(1.14 x ln(120/187))` = **0.60**, so the rate is 40% lower.
- At $60,000 the unclipped multiplier is 0.27; at $100,000 it is 0.49.

Illinois has 34% of its homes below the $187,000 cut-off, so this effect applies to a third of the state. The cap on owner share works the same way in the other direction. A tract with owner share 1.00 is capped at 0.963, and unclipped it gets `exp(-3.29 x 0.037)` = 0.89 times that rate.

**Why clipping is a judgment call.** With no clipping the straight line is assumed to hold far beyond the data, which is an assumption we cannot check with six cities. With clipping, we assume the effect stops at the edge and stays flat. Both are assumptions. Clipping avoids absurd predictions, but a flat floor is generous for low-value tracts if the real effect keeps falling, which the spline results suggest.

## Every row of the sensitivity table, in detail

All rows use the same training data and the same permit-to-completion lags. Only the item named changes. "Gross" is annual permits at the full later pace before deducting places that already allow ADUs; the permits and finished columns are the five-year totals after all steps.

1. **Main (2,771 permits, 1,916 finished).** Straight-line effect for every trait, each trait clipped at the donor 1st-99th percentile when scoring Illinois. This is the live estimate. AIC 3842 and LOCO error 2.07 are the baselines for comparison.

2. **No clipping (2,411; 0.87).** Same fitted model, but Illinois tract values are used as they are. The total falls 13% because the lines extend past the clip bounds for the cheapest tracts (value multiplier below 1, as in the example) and for the most owner-occupied tracts. The model is identical, so AIC and LOCO error equal the main fit. LOCO error is essentially unchanged (2.07), because held-out cities are mostly inside the training range.

3. **Clip to 5-95% (3,158; 1.14).** Tighter bounds. Two effects raise the total: the value floor rises from $187k to $243k, giving every tract worth less than that a multiplier of up to `exp(1.14 x ln(243/187))` = 1.35 relative to the main fit, and the owner-share cap falls from 0.963 to 0.904, which multiplies a 100% owner-occupied tract's rate by up to `exp(3.29 x 0.059)` = 1.21. This is a deliberately flattering assumption. It shows the estimate can move 14% upward from the bounds alone.

4. **Clip to min-max (2,497; 0.90).** Bounds are the lowest and highest donor tract values, so the value floor falls to $122k and the owner cap rises to 0.989. This is close to no clipping because the donors' own extremes are almost as far out as most Illinois tracts.

5. **Home value held at donor median (5,288; 1.91).** Every Illinois tract is assigned the donor median home value ($467k) while other traits keep their Illinois values. The multiplier for a $244k tract is `exp(1.14 x ln(467/244))` = 2.1. This is a thought experiment, "if Illinois homes were as expensive as the donors'", not a forecast. It shows how much the model is holding the estimate down because Illinois is cheaper. LOCO is worse (2.35) because pretending value does not vary also hurts predictions for held-out cities.

6. **Home value held at donor median, no clipping elsewhere (5,286; 1.91).** Same as row 5, but other traits are not clipped either. The result differs from row 5 by about two permits, which tells us the other clips matter little once value is handled. Most of the 13% drop in row 2 therefore comes from home value.

7. **Drop home value (3,939; 1.42).** The model is refit without the value trait. Correlated traits such as owner share and housing age absorb some of its effect, and Illinois is no longer penalized for being cheap. AIC rises 40 (3882 vs 3842) and LOCO error rises to 2.42, so the data prefer a model that includes value.

8. **Drop housing age (2,472; 0.89).** Refit without median year built. The fit to donors worsens (AIC 3894), but predictions for held-out cities improve (LOCO 1.80, the best of any row). The age slope is estimated mainly on newer Sun Belt tracts and may not transfer to older Illinois housing stock, so its removal helps out-of-city prediction.

9. **Drop home value and housing age (3,637; 1.31).** Both traits removed. Included to show the combined dependence on the two traits; AIC 3944 is the worst of all rows.

10. **Quadratic in home value and age (2,334; 0.84).** Adds squared terms for value and age so each can curve. The fit improves (AIC 3796) and the total falls 16%, because the curvature in value implies a faster decline in low-value tracts. LOCO is slightly worse (2.15), and some refits did not converge, so treat it as indicative.

11. **Penalized splines, clipped (2,446; 0.88).** Each of the six traits is allowed to bend freely (up to about three bends, with a penalty that flattens unneeded wiggles and can remove a trait entirely, as it does for BA share). Illinois is still clipped at 1-99%. AIC 3782 is the best fit, LOCO 2.21.

12. **Penalized splines, unclipped (2,138; 0.77).** Same spline model with no clipping, so the fitted curve is continued past the donor range. This is the lowest total and the harshest reading, because value curves downward fastest in the cheap tracts where there are no donor data. It is the downside end of the 2,100-2,800 range.

**How to use these rows.** Rows 2 to 4 vary the assumption about the edges; rows 10 to 12 vary the shape; rows 5 to 9 are diagnostics about how much each trait matters. A reasonable support-aware range is from row 12 to row 1 (2,138 to 2,771). Row 3 (3,158) is an upside check.

## Finding 3: where the possible overstatement sits

Gross annual permits per 10,000 eligible homes by Illinois tract home value, main fit versus unclipped splines:

| Tract median value | Share of Illinois homes | Main | Unclipped spline | Spline / main |
| --- | --- | --- | --- | --- |
| Under $100k | 8.4% | 2.49 | 0.26 | 0.10 |
| $100-150k | 13.8% | 1.68 | 0.52 | 0.31 |
| $150-200k | 15.5% | 1.40 | 0.81 | 0.57 |
| $200-300k | 26.4% | 1.49 | 1.21 | 0.81 |
| Over $300k | 35.5% | 2.40 | 2.68 | 1.12 |
| Missing value (imputed) | 0.4% | 4.07 | 3.54 | 0.87 |

The main fit gives the cheapest tracts a rate similar to $200-300k tracts, because their value term is frozen at the clip bound while other traits (probably lower owner share and older housing; not isolated here) raise the rate. The spline says tracts under $150k, about a fifth of Illinois homes, are far less likely to see ADUs. Tracts above $300k are not much affected. This is the main place the headline could be too high.

## What we conclude

- The statewide estimate is more sensitive to how the model treats low home values than to any other extrapolation choice tested. Keeping home value in the model, plausible alternatives run from about **2,100 to 2,800 permits** (0.77-1.00 of main), with a 5-95% clip as a 3,158 upside case. This is a sensitivity range, not a confidence interval.
- Clipping avoids absurd extrapolation but is not neutral; it is generous to low-value tracts.
- The variation from nonlinearity and clipping is smaller than the variation from which donor city Illinois is assumed to resemble (about 670 to 7,975 permits in the main report), so these checks refine the range rather than overturn it.
- The results say nothing about small cities and rural counties. No donor resembles them, and Minneapolis and Chicago supply only 35 and 28 permits.

## Weaknesses and limits

- Home value, housing age and owner share are correlated, so the separate slopes are associations, not causal effects.
- Six donor places cannot identify the curve below the donor value range. The splines are a plausible shape, not an estimate.
- The quadratic row reported non-convergence in some refits (`loco_converged` is FALSE); read it as indicative.
- Tract median value comes from the ACS and does not capture lot size, construction cost or financing, which are what plausibly limit cheap-tract uptake.
- Tract median value is imputed for 50 Illinois tracts (0.4% of homes).
- Sources: the diagnostics use only the repository's cached ACS and permit panels; no new external source was read.

## Follow-up: is uptake about land scarcity, density or value dispersion?

The question: high-uptake areas may simply be places with little land left to build on, and low-value tracts should have lower uptake. This section tests that. It is a diagnostic only; the headline (2,771 permits / 1,916 completions) and the app are unchanged.

### What was added (all observed from public data, then estimated in the model)

| Trait | How built | Source / status |
|---|---|---|
| Developed share | Share of non-water 30 m cells in the tract that are NLCD classes 21-24 (2024) | NLCD 2024 raster in `data/raw/nlcd`, read by `terra`; observed |
| Open (undeveloped) share | Share of non-water cells that are forest, shrub, grass, pasture or crops (41-43, 52, 71, 81, 82), i.e. land that could still be built on | NLCD 2024; observed. It is land cover, not zoning or ownership, so a cropland cell may be unbuildable and a "developed open space" cell (lawn) may be infill-able |
| Developed growth 2014-24 | Developed share 2024 minus 2014 | NLCD 2014 and 2024; observed. A "recently built-out" proxy |
| Housing-unit density | ACS housing units / tract land area, logged | ACS 2024 5-year and TIGER land area; observed |
| Value dispersion | Standard deviation of log home value within the tract, from the ACS value brackets (table B25075), using bracket midpoints | ACS 2024 5-year; estimated from brackets (coarse; the top bracket is $2M+ and the bottom is under $10k). Eight Illinois tracts had no brackets and were filled with the donor median |

Built by `land_features.R`, modeled by `land_dispersion_models.R` (outputs `land_dispersion_models.{md,csv}`, `land_dispersion_bands.csv`). Sources read: the APIs and rasters were used programmatically; no paper was read for this section.

### Result 1: the donor cities are almost entirely built out

Median open share by donor city: Portland 0, Minneapolis 0, Chicago 0, Raleigh 0.08, Durham 0.14, Bend 0.08. Median Illinois tract: 0.8% open, but the 90th percentile is 87%, and 29% of Illinois single-family homes sit in tracts that are more than 50% open land. The donor 99th percentile is 64%. So the model has learned almost entirely from places with no land left, and Illinois contains many places the donors cannot speak to. This is the land version of the home-value support problem.

### Result 2: the model comparison (gross mature annual Illinois permits, main = 674)

| Variant | Gross | vs main | AIC | Leave-one-city-out error |
|---|---|---|---|---|
| Main (6 traits) | 674 | 1.00 | 3842 | 2.07 |
| + developed share | 626 | 0.93 | 3838 | 2.11 |
| + open share | 621 | 0.92 | 3836 | 2.12 |
| + developed growth | 693 | 1.03 | 3834 | 2.15 |
| + log density | 663 | 0.98 | 3844 | 2.06 |
| + value dispersion | 684 | 1.02 | 3838 | 2.06 |
| + open share and density | 645 | 0.96 | 3837 | 2.06 |
| + all five | 676 | 1.00 | 3832 | 2.12 |
| + open share and density, drop home value | 941 | 1.40 | 3876 | 2.43 |

AIC lower is better (differences under about 2 are noise). Leave-one-city-out error 2.07 means held-out city totals are typically off by a factor of 2.

Coefficients (log scale per unit, z in brackets):
- **Open share: negative** (about -0.9 to -1.2, z about -2.7 to -3.0). Moving from 0% to 50% open land lowers the expected ADU rate by about 40% (exp(-1.17 x 0.5) = 0.56). This matches your hypothesis in sign, and it is moderately significant.
- **Developed growth: negative** (-5.1, z -3.1): tracts that were recently built up have fewer ADUs, again consistent with "ADUs go where there is no new-lot alternative", but it rests on a few Bend/Raleigh/Durham tracts.
- **Density: roughly zero** once land is in the model (0.02 alone; -0.10 with open share). Density is not what matters.
- **Value dispersion: positive** (+0.36, z 2.6). A tract with a wider spread of home values (e.g., a standard deviation of log value of 0.8 versus 0.5) has about 11% higher uptake (exp(0.36 x 0.3)). Plausibly mixed-value tracts hold both cheap and expensive homes, the latter being capable of supporting a rebuild or a detached unit. It is statistically weak and the brackets are coarse.
- **Home value stays positive and almost unchanged** (1.13 without, 1.12 to 1.19 with any land term). So the low-value-tract result is not an artifact of land scarcity: expensive tracts have more ADUs even after controlling for open land, density and dispersion. This supports your intuition that low-value tracts should be lower, and says that intuition is not simply a land story.

### Result 3: what it does to Illinois

Adding land terms changes the Illinois gross by -8% to +3%, because the model's land coefficient is applied only up to the donor 99th percentile of open share (64%) and most Illinois tracts are already low-open. Where it matters:

| Illinois tracts by open share | Share of homes | Share of main permits | Alt (open share + density) vs main |
|---|---|---|---|
| under 5% | 46% | 59% | 1.06 |
| 5-20% | 12% | 11% | 1.04 |
| 20-50% | 13% | 10% | 0.85 |
| over 50% | 29% | 20% | 0.66 |

The open-land correction removes about a third of the permits in the most rural tracts, which is the direction you expected. The honest caveat is that these tracts are outside the donor evidence, so even the corrected number is an extrapolation of a coefficient identified on a sliver of semi-built Raleigh, Durham and Bend tracts. Dropping home value while keeping land terms raises the total by 40% (941), which shows value and land are not substitutes.

### What this does not show

- It does not prove land scarcity is the cause; open share is correlated with city type, and with six donor cities the effect is partly city-level (the random city effect absorbs some of it).
- Land cover is not buildability or zoning. A tract in Chicago with 0% "open" land still has teardown and alley lots.
- The raw uptake by open-share quartile is not usable: more than half of donor tracts have exactly 0% open land, so quartiles of ties are meaningless.
- None of these models improves held-out prediction (leave-one-city-out error 2.06 to 2.15 versus 2.07). They fit slightly better in sample.

### Suggested treatment

A land-aware sensitivity row of about 0.92 to 0.96 of the main estimate, and a plain caveat that 29% of Illinois homes are in tracts with more than 50% open land, where donor evidence is essentially absent. The decision on whether to include it is pending as below.

## How much of Illinois has no donor equivalent?

Shares of Illinois eligible single-family homes, and of the main model's predicted gross permits (674 per mature year before the legal-place deduction), in tracts outside donor support. "Unclipped" is the share if the model were extrapolated with no clipping. Computed ad hoc from the cached panels (not a saved script), with open land and density added from `tract_land_features.csv`.

| Tract group | Share of homes | Share of predicted permits | Share, unclipped |
|---|---|---|---|
| Any of the 6 traits outside donor 1st-99th percentile | 46% | 46% | 38% |
| Home value below donor 1st percentile (<$187k) | 34% | 32% | 22% |
| Open land above 50% or above donor 99th percentile | 29% | 20% | 18% |
| Density below donor 1st percentile | 23% | 15% | 14% |
| Outside joint support (6 traits plus open land) | 31% | 25% | 19% |
| Any of the above | 58% | 53% | 47% |
| Inside donor support on everything | 42% | 47% | 53% |

Cook County is 29% of homes and 39% of predicted permits; the rest of the state is 71% of homes and 61% of permits. Outside Cook, 68% of predicted permits come from flagged tracts.

## Out-of-sample check against Thurston County WA and Medford OR

Script: `prototypes/adu_uptake_benchmarks/pnw_validation.R` (outputs `output/pnw_validation.md`, `pnw_validation_tracts.csv`, `pnw_validation_bands.csv`); downloader: `collect_pnw_donors.R`.

**What we did.** We downloaded open building-permit layers for Thurston County WA (Olympia area, county-wide including rural land) and Medford OR (observed, but only 2020 onward). We kept ADU permits issued 2021-2025, dropped any ADU issued within 365 days of a new single-family house on the same parcel (the same screen as the donor panel), placed each permit in its 2024 Census tract, and divided by ACS single-family homes (Medford: scaled by the share of the tract inside city limits). We then asked what the live Illinois model, trained on the six donors only, would have predicted for those tracts (mature-year rate, traits clipped to the donor 1-99% range). The comparison is observed (permits counted) vs predicted (model). Caveat: the prediction uses the mature rate for all five years, but the first years of a program run lower, so it slightly favours over-prediction. Washington HB 1337 (2025) may also have changed the rules. Source reading: layers were downloaded and field-checked by us; legalization dates for these places were not verified.

| Place | Existing-home ADU permits, 2021-25 | Model predicted | Observed / predicted |
|---|---|---|---|
| Thurston County | 126 (of 182; 56 screened as paired with a new house) | 131 | 0.96 |
| Medford (city) | 156 (155 placed in tracts) | 40 | 3.9 |

**Plain reading.**
- Thurston is the closest analogue we have to Illinois's mix of suburbs, small cities and rural land. The model, never shown this county, lands within 4% of the actual total (about 2.8 permits per 10,000 homes per year). That is evidence the overall Illinois magnitude is reasonable.
- Medford is a small city with much higher actual uptake (15 per 10,000 per year). The model is 4x too low there. Medford has a sizeable ADU incentive history, so it shows that individual places can far exceed the model; it is one city and we did not research its rules.
- **Land scarcity is supported.** In Thurston, observed/predicted falls steadily as tracts become more open land: 1.26 for under 5% open land, 1.34 for 5-20%, 0.69 for 20-50%, and 0.34 for over 50% (10 permits observed vs 29 predicted across 19 tracts holding 27k homes). The live model has no open-land term, so it over-predicts in the open-land tracts by about 3x. This matches the idea that ADUs concentrate where land is built out. In Illinois, 29% of homes sit in tracts over 50% open, which is the group the predictions are weakest for.
- **Home value, by itself, is not testable here.** Only one Thurston tract has a median value below $250k (126 homes, zero permits), and the pooled value table is dominated by Medford (see CSV). Value and open land are also mixed together in rural tracts.

**Collected but not modeled.** Pierce County WA only covers unincorporated areas and flags ADUs only from late 2024 (134 permits), so it gives no rate. Jackson County is analyzed below with an approximate denominator.

### Jackson County OR (unincorporated), added later

Script: `jackson_validation.R` (output `output/jackson_validation.md`). The layer has lat/lon and a tax-lot id, so I could screen and place permits, but has no ADU permit type: ADUs are found by searching the permit description (observed text, possibly incomplete). I kept only points outside incorporated places and set exposure to ACS single-family homes times each tract's share outside incorporated places (an approximation that assumes homes are spread evenly over a tract). Source reading: layer downloaded and field-checked by us; legalization dates and whether the county layer covers every unincorporated permit were not verified.

- 44 ADU projects in 2021-25 (after collapsing trade sub-permits to one per tax lot and year); 24 were inside cities (dropped), none were paired with a new house, leaving 20, of which 18 landed in modeled tracts.
- Model predicted 47; observed 18 (0.38 of prediction; about 1.05 per 10,000 homes per year). 24 of 32 tracts, holding 29k of 34k homes, are over 50% open land: 13 observed vs 40 predicted (0.33). This matches Thurston's 0.34 for the same band.
- Counts are tiny, the value bands are not informative (nearly all tracts are over $450k or rural), and the ADU count climbs from 4-8 per year to 20 in 2025 and 33 in 2026 (a ramp or a change in how descriptions are written), so the ratio is rough.

Two independent counties in the open-land band both come in near one third of the prediction. That strengthens, but does not prove, the case for a capped open-land discount.



**Implication for the decision below.** This is the first external evidence for the capped open-land term (option 3): in the only rural-heavy county we have, high-open-land tracts produced about one third of the predicted rate. Applying the Thurston ratios as a discount band (open 20-50%: about 0.7; over 50%: about 0.35) would remove roughly 11% of Illinois permits (flagged tracts are 29% of homes and 20% of permits; this is an estimate we did not run in the model). Thurston is one county and a modest sample (10 permits in the highest band), so treat as a range, not a point.

## Four more candidate donors: Greensboro, Wake County, Boise, Albuquerque

Scripts: `collect_more_donors.R` (downloads), `more_donors_validation.R` (screen and comparison); outputs `output/more_donors_validation.md`, `more_donors_tracts.csv`, `more_donors_bands.csv`. Not in the training panel; the live model and app are unchanged. These were chosen because their tracts are lower-value or more open than our six donors.

**Method (same as the Thurston check).** Count ADU permits issued 2021-2024, drop any ADU with a new-house permit on the same parcel (Greensboro, Wake) or same normalised address (Boise, Albuquerque) within 365 days, place each in a 2024 tract, divide by ACS single-family homes times the tract's area share inside the permitting area, and compare with the live model's mature-year prediction. Window ends 2024 because Albuquerque's layer stops in January 2025.

**How ADUs were identified (observed vs searched).**
- Boise: an explicit "ADU" field (observed, cleanest).
- Greensboro, Wake, Albuquerque: a text search of the permit description for ADU / accessory dwelling / casita wording (so counts can be missed or contaminated). Wake only counts accessory-building, addition and alteration permits; Albuquerque only new, addition and alteration work.
- Wake's county layer covers the county's own permitting area (unincorporated land, not every town); I approximated that as land outside incorporated places, and homes are assumed spread evenly in a tract.
- Source reading: layers were downloaded and field-checked by us. Legalization dates and reuse licenses were not checked by me; the research pass only read Tucson, Albuquerque, Wake, Austin and Seattle policy pages in full and took Boise and Greensboro dates from search excerpts (Greensboro's standard changed in April 2024; Albuquerque expanded casitas in 2023).

| Place | Existing-home ADUs 2021-24 | Model predicted | Observed ÷ predicted | Observed per 10k homes per year |
|---|---|---|---|---|
| Boise ID | 212 | 114 | 1.9 | 7.6 |
| Wake County NC (outside cities) | 58 | 90 | 0.64 | 1.3 |
| Albuquerque NM | 35 | 146 | 0.24 | 0.5 |
| Greensboro NC | 15 | 71 | 0.21 | 0.5 |

**Plain reading.** Results are all over the place, because each city's rules and enforcement differ. Boise (strong ADU culture, an explicit flag) beats the model almost 2x; Greensboro and Albuquerque, which only recently relaxed their rules, come in at about a fifth to a quarter; Wake is in between. The live model's six donors are the places with the friendliest rules, so applying them to a typical place with newer or tighter rules likely overshoots. That is a rules effect more than a value or land effect.

**Value, setting Boise aside** (so the strong-culture city does not dominate): observed ÷ predicted is 0.16 for tracts under $200k (6 vs 36 permits), 0.30 for $200-300k, 0.24 for $300-400k and 0.55 for over $400k. This supports your belief that real uptake in low-value tracts falls below the model, but the three places are also the ones with the newest rules, so value and rules are mixed. Including Boise, the over-$400k ratio is 1.2.

**Open land does not replicate here.** Excluding Boise, observed ÷ predicted by open-land band is 0.23 (under 5%), 0.20 (5-20%), 0.52 (20-50%) and 0.80 (over 50%), which is the opposite of Thurston and Jackson. The over-50% band is mostly exurban Wake with few cases (28 permits), so I would not call open land settled: Thurston and Jackson say lower, this says not lower.

**What this means for the decision below.**
- The evidence for any single adjustment is now mixed. What is consistent is that the live model's level is high for places that are not like the six donors: three of four new places and Thurston/Jackson come in at 0.2-0.6 of prediction (Boise and Medford are the exceptions at about 2-4x).
- The most defensible adjustment is a wider reported range with a lower bound reflecting about 0.3-0.6 of the model in less-supportive places, rather than a specific open-land term. Adding these cities as training donors would likely lower the headline, but I have not run that yet.

## ADU rules in the donor places (research pass, partly unread)

Sources: official city/county pages and the WA statute (RCW 36.70A.681). **Read:** WA session law and RCW; Boise quick-guide PDF; Wake requirements, FAQ and 2022 checklist; Albuquerque page (first ~7,000 characters only); Thurston ADU page; Medford SDC page and 2023 brochure; Jackson application slip sheet. **Not read (blocked or snippet only):** Greensboro's official page (403; snippets and a third-party site), Medford's code (snippet), Jackson's news summary, every codified ordinance, and the Idaho 2027 state-law claim. "Not found" means I did not find it, not that no rule exists.

| Place | Legalization / changes | Owner-occupancy | Extra parking | Size, other limits | Other frictions |
|---|---|---|---|---|---|
| Boise | Year not found; third-party says 2023 code dropped owner-occupancy and parking | None in city guide | Not in guide; third-party says none | 900 sq ft or 70% of house; 2 units per lot; many zones | Planning review, design match, sidewalk to street |
| Wake (unincorporated) | Dates not found; 2022 checklist implies already allowed | Not required | 1 space in 2022; none now | 50% of house; 1 per lot; manufactured only on 10+ acres | Septic design-flow permits |
| Albuquerque | 2018 code (third-party); 2023 casitas allowed in R-1 citywide | None found | 1 space | Detached only, 750 sq ft, 1 per lot | Site plan, posted sign, neighborhood notice |
| Greensboro | Standards loosened 16 Apr 2024; original year not found | None (since 2024) | None (since 2024) | 50% of house | Third-party says STR needs a permit |
| Thurston (rural) | Rules rewritten Dec 2025; earlier history not found | Not stated | Not found | 1 per lot; 1,000-1,200 sq ft detached, within 100 ft of house | Water availability certificate, approved septic |
| Medford | Revised about 2019; first year not found | Not found | None if house has 2 spaces | 75% of house, detached 900 sq ft | 50% SDC cut to mid-2027 requires a 10-year no-short-term-rental covenant |
| Jackson (rural) | Ordinance 2024-06, effective Nov 2024 (newspaper) | Not found | Not found | Rural Residential zones only, 2-acre minimum, 900 sq ft, within 100 ft | Short-term-rental ban on house and ADU; fire access plan |
| WA cities (HB 1337) | Law 2023; binds each city six months after its plan update, so 2025+ | Banned | None near transit, else 1-2 | 2 per lot, 1,000 sq ft floor | Impact fee at most 50% of house; urban growth areas only |

**Why this matters for the comparison.**
- Greensboro (0.21 of model) changed its rules only in April 2024, so 2021-23 permits mostly predate the loosening; that probably explains part of the low ratio.
- Albuquerque (0.24) requires a parking space, detached only, 750 sq ft and neighborhood notice, and casitas in R-1 are only from 2023, so the 2021-24 window is mostly pre-reform.
- Thurston and Jackson are rural: septic/water gates, 2-acre and 100-ft limits, and (Jackson) the short-term-rental ban plausibly depress uptake on open land. That is a rules explanation for the low open-land ratios, not necessarily a land-supply one.
- Boise has no owner-occupancy or parking burden and is the only high result.
- The six training donors are among the most permissive places, so their rates are a ceiling for Illinois unless Illinois law matches them.
- Gaps: legalization years, setbacks, impact fees and short-term-rental rules are mostly unfound.

## Refining Wake County and Boise for use as donors

Script: `wake_boise_donors.R`; outputs `output/wake_boise_donors.md` and `wake_boise_panel.csv` (a tract-year panel in the live model's format). Exploratory; the live model and app are unchanged.

**What was refined.**
- **Years 2021-2025** (all full years; 2026 is partial and dropped). Both places are treated as established (phase 3), an assumption: Wake's rules date from before 2021 but its permits ramp up over the window (below).
- **Wake's permitting area now comes from the data.** The permit layer's DISTRICT field shows the county permits for itself plus Wendell, Knightdale, Rolesville and Zebulon; 80 of 87 ADUs are in the unincorporated area. Exposure is single-family homes times the tract share outside *other* towns (Raleigh, Cary, etc.). This replaces "outside all towns".
- **Wake ADU text rule: only explicit wording is used (your decision after review).** The main series counts permits whose description says ADU, accessory dwelling, accessory apartment, granny or casita (87 ADUs, 80 of them in the unincorporated area). A wider rule that adds in-law, garage-apartment, guest-house and carriage-house wording would give 100; I read the 21 added-wording descriptions and several were marginal (an in-law mention in a detached shop, a kitchen enlargement, a bedroom conversion), and an in-law suite is not always a separate dwelling, so it is a sensitivity only. Explicit-wording counts are a lower bound, since some ADUs are not described that way.
- **Boise** uses the city's explicit ADU flag; one project per address per year; ADUs with a new house permit at the same address within a year are dropped.

**Result against the live six-donor model (observed ÷ predicted, 2021-25).**

| Place | Observed | Predicted | Ratio | Per 10k homes per year (obs / pred) |
|---|---|---|---|---|
| Wake | 87 | 120 | 0.73 | 1.4 / 1.9 |
| Boise | 289 | 142 | 2.03 | 8.2 / 4.1 |

- **Wake ramps up.** Ratio by year: 0.17 (2021), 0.54, 0.75, 1.08, 1.08 (2025). Counts are 4, 13, 18, 26, 26. By 2024-25 Wake matches the live model, so the earlier 0.64 reflected a still-ramping market. Wake ADUs sit in tracts that are 20%+ open (49 and 38 permits in the 20-50% and over-50% bands, ratios 0.74 and 0.92), so open land alone does not cut its uptake.
- **Boise runs about double the model every year** (1.3-2.7). Its value-band ratios are high everywhere (3.0 for $300-400k, 1.95 above $400k).

**Effect on Illinois of adding them as training donors** (same clipping and scoring as the live model; headline reproduces 2,771 permits and 1,916 completions).

| Training set | Permits, 5 years | Completions | Rate per 10k homes per year |
|---|---|---|---|
| Live six donors | 2,771 | 1,916 | 1.92 |
| + Boise | 3,345 | 2,313 | 2.32 |
| + Wake | 2,703 | 1,869 | 1.87 |
| + Wake + Boise | 3,258 | 2,253 | 2.26 |
| + Wake (wider text rule) + Boise, sensitivity | 3,293 | 2,277 | 2.29 |

**Plain reading.** Wake barely changes the Illinois answer (-2.5%). Boise raises it about 21% by itself, because it is a high-uptake city and the model treats each city as a draw from a pool of city rates (random effect 0.69, meaning about 2x typical). Together they raise it 18%. Adding Wake raises the value coefficient (1.27 versus 1.14 with six donors), which makes the model more value-sensitive, while Boise lowers it (0.95); together 1.07. So adding Boise makes the model less sensitive to home value. This works against the earlier finding that low-value tracts are over-predicted.

**Caveats.** Boise is an unusually ADU-friendly, high-value market, so it speaks little to Illinois's low-value, open tracts; Wake's 2021-22 years are a ramp, so averaging all five years understates its mature rate while treating them as mature in the fit. ACS traits are 2024 values for all years. Legalization dates for both are unverified (the Boise code details were mostly unread; Wake's ordinance date was not found).

## Does adding Wake fill the Illinois gap?

Script: `support_with_wake.R`; output `output/support_with_wake.md`. Percent of Illinois single-family homes (and of the live model's predicted permits) in tracts with no donor equivalent, three ways. "Clipped" = any of the six traits outside the donors' 1st-99th percentile (the live clip rule); "joint" = Mahalanobis distance above the donors' own 99th percentile; "no equivalent" = the nearest donor tract is farther than a fixed yardstick (90th percentile of how far a six-donor tract sits from the nearest tract of a different donor city, standardised traits).

| Donor set | Clipped, homes / permits | Joint, homes / permits | No equivalent, homes / permits |
|---|---|---|---|
| Six live donors | 45.7% / 45.6% | 13.2% / 14.7% | 27.7% / 26.2% |
| + Wake | 42.3% / 42.8% | 9.2% / 12.0% | 26.3% / 25.8% |
| + Wake + Boise | 43.3% / 43.6% | 9.4% / 12.1% | 26.3% / 25.8% |

**By Illinois home-value band, share of homes with no equivalent (six donors to + Wake):** under $150k 92.3% to 92.0%; $150-187k 43.9% to 36.6%; $187-250k 7.4% to 5.7%; above $250k under 1% either way.

**Plain reading.** Wake helps only a little: it moves about 1.4 points of Illinois homes (and 0.4 of predicted permits) into "has an equivalent" and trims the clipped share by about 3 points. It does not fill the real gap, because the gap is low-value tracts (under $150k, about 28% of Illinois homes, 92% of them still unmatched) and Wake's cheapest tract is about $220k ($12.3 in logs, versus Illinois's 5th-percentile tract at about $83k). Boise adds nothing on this measure. Filling the gap needs donors with median home values under about $180k, which is the ADU-legal place profile we have the least of (Greensboro, Albuquerque and Thurston are the nearest, but they have rule or ramp problems).

## Candidate main model: pooled hierarchical fit

Script `hierarchical_model.R`; outputs `output/hierarchical_model.md`, `hierarchical_estimates.csv`, `hierarchical_holdouts.csv`. Exploratory; the live model and app are unchanged.

**Specification.** Negative binomial count of ADU permits per tract-year, offset log(eligible single-family homes); the six live traits; a random intercept per city (sd about 0.79); a random intercept per state (sd about 0.74); a state-varying home-value slope (sd about 0.70 around a pooled slope of about 1.09); California limited to its mature 2020-22 years and capped at 50% of the total likelihood weight (tract-year rows); no regime dummies. Data: about 300 California cities (SCAG and Bay Area extracts), Portland, Bend, Tacoma plus suburban Washington, Raleigh, Durham, Minneapolis, Chicago, and in the last variants Wake (explicit-ADU rule) and Boise. Bellevue, Cary NC and Montgomery Co. MD stay excluded, as in `compare_expanded.R`.

**Illinois 5-year permits (net of legal places, with ramp).** "Average state" scores Illinois at the typical state and city; the range samples Illinois's unknown state intercept and value slope from the fitted spread (2,000 draws).

| Training data | Average state | 5th-95th percentile (state draw) |
|---|---|---|
| Non-California only (7 cities) | 3,209 | 1,474 - 8,613 |
| + California, all years | 4,902 | 1,143 - 29,316 |
| + California mature 2020-22 | 4,760 | 1,420 - 22,096 |
| + Wake | 4,565 | 1,371 - 21,486 |
| + Wake + Boise | 4,949 | 1,561 - 19,284 |
| **+ Wake, home value not clipped (chosen)** | **3,982** | **1,185 - 16,539** |

**Reading it.** (1) The central estimate (about 4,600-4,900) is higher than the live 2,771 but within the range; California mainly raises the typical level and widens the uncertainty, because only seven states anchor the state effect. (2) The 5-95% range is very wide (roughly 1,400 to 22,000): that spread measures state variation conditional on the fitted parameters. (3) The pooled value slope stays about 1.1, so California does not flatten it once states have their own slopes. (4) Not clipping home value lowers the estimate by 13%, so clipping was inflating low-value tracts, consistent with your concern. (5) Wake improves holdout error versus the same model without it.

**Decision (2026-12-20): do not clip home value.** The other five traits are still clipped to the donor 1st-99th percentile. Not clipping lets the fitted log-linear value slope (about 1.09) carry low-value tracts below the donor range, which extrapolates a relationship no donor has observed there; the state-slope spread and the wide range are how that is shown rather than hidden.

**Holdout error** (permits per 1,000 homes, lower is better, mean over held-out non-California cities): six-city live model 0.43 (leave-state-out) and 0.44 (leave-city-out); pooled model 0.55 and 0.77; with Wake 0.47 and 0.63. The six-city model still predicts held-out places best; the pooled model's case is the honest range, not accuracy. Leave-state-out ratios (observed / predicted, pooled model without Wake): Raleigh 0.68, Durham 2.10, Portland 0.78, Bend 2.95, Minneapolis 0.08, Chicago 0.47, Tacoma 1.65.

**Not done yet.** Open-land share is not in this model because it has been computed only for the six-city and Illinois tracts; adding it needs NLCD extraction for the California and Washington tracts. California's mature window (2020-22) is a judgement; the all-years variant is shown above.

### Open land and the other clipping decisions (added to `hierarchical_model.R`)

**Open land.** NLCD 2024 open-land share (forest, shrub, grass, pasture and crop cells over land cells) was computed for the 5,800-odd California and Washington tracts by `open_land_expanded.R` (about 6 minutes), the same definition as `land_features.R`. Wake and Boise come from their own panels. Legal places (the deduction term) use the Illinois home-weighted mean because they are not tracts. Observed, from a raster; not estimated.

| Model (Wake main data, value unclipped) | Open-land coefficient (per unit share) | Illinois permits, average state | Range, 5th-95th (state draw) | Leave-state-out error |
|---|---|---|---|---|
| No open land (chosen so far) | n/a | 3,982 | 1,213 - 15,897 | 0.51 / 0.47 |
| Open land, one pooled slope | -0.54 (se 0.07) | 3,804 | 1,261 - 13,893 | 0.52 / 0.46 |
| Open land, state-varying slope | -0.32 (se 0.29) | 3,881 | 1,225 - 15,674 | 0.51 / 0.46 |

(Errors are six-city mean / all-non-California mean, permits per 1,000 homes.) With the pooled slope, a tract that is 100% open has about 42% fewer ADUs per home than a fully built-up one (exp(-0.54) = 0.58), a 50%-open tract about 24% fewer. When states may have different open-land slopes the pooled value shrinks to -0.32 with a standard error nearly as large, i.e. states disagree (the same Thurston-versus-Wake disagreement seen earlier). It lowers Illinois by only 3-4% and does not improve holdout error, so it is supported weakly; the value slope stays about 1.1. Open land is not a strong basis for cutting rural predictions on this evidence.

**Clipping, trait by trait.** Share of Illinois homes outside the donors' 1st-99th percentile, and the effect of leaving each trait unclipped (everything else clipped), main data:

| Trait | Donor p1 - p99 | Illinois homes outside | Permits if only value is unclipped | Also unclipping this trait |
|---|---|---|---|---|
| Home value (log) | 12.2 - 14.5 ($200k - $2.0M) | 37.5% below, 0% above | 3,982 | (chosen) |
| Owner share | 0.06 - 0.97 | 4.7% above | | 3,980 |
| Single-family-detached share | 0.01 - 1.00 | about 0% | | 3,982 |
| College (BA+) share | 0.05 - 0.87 | 0.8% below, 1.0% above | | 3,981 |
| Median year built | 1938 - 2011 | 0% | | 3,982 |
| Share without a vehicle | 0.00 - 0.43 | 0.5% above | | 3,982 |
| All six unclipped | | | | 3,977 |

Clipping all six traits gives 4,565, so essentially the whole 13% effect of clipping comes from home value; the other five clips touch under 5% of homes each and move the estimate by under 0.1%. Because donors now include 300 California cities, the other traits' donor ranges already cover nearly all of Illinois. Recommendation: unclip home value (done) and leave the other five clipped as a harmless guard against absurd values; the choice between clipping and not does not matter for them. Unclipping home value matters because 37.5% of Illinois homes (by the clip table above, using this model's donor range) sit below the first donor percentile, so the clip was silently treating them as if they were at the $200k edge.

**Open question this raises.** The home-value coefficient (about 1.1) is learned mostly where values are $200k-$2M. Unclipped, it carries Illinois tracts at $60-150k down a log-linear line with sparse data below $200k. The current pooled sample has 44 permits below $200k and a minimum of $44,400. Only 0.35% of eligible Illinois homes fall below that minimum. The state draws do not isolate uncertainty in the low-value curve. Source note: all numbers computed in `hierarchical_model.R`; nothing here was taken from papers.

> Self-contained description of the candidate model: [adu_pooled_model.md](adu_pooled_model.md). **Update:** Boise was added to the main data after this section was written, so the covariate-table numbers below are for the Wake-only data; the Boise-inclusive numbers (A: 4,323; B: 4,509; C: 4,659; D: 4,423; E: 4,622) are in that doc.

## Covariate changes: drop two traits, value spline, multigenerational proxy

Scripts: `multigen_features.R` (fetches the proxy) and `hierarchical_covariates.R` (fits, writes `output/hierarchical_covariates.md`). All fits use the main data (California 2020-22 plus Wake, California capped at 50% weight), home value unclipped, the same state-varying value slope and city/state random effects. Exploratory; the live model and app are unchanged.

| Spec | IL 5-year permits (average state) | 5th-95th pct of state draws | Holdout error, leave-state-out | Leave-city-out |
|---|---|---|---|---|
| A. Six traits (current candidate) | 3,982 | 1,191-15,650 | 0.47 | 0.63 |
| B. Drop college and no-vehicle share | 4,173 | 1,023-20,975 | 0.50 | 0.69 |
| C. B + spline for home value | 4,317 | 1,218-19,728 | 0.50 | 0.69 |
| D. B + multigenerational proxy | 4,074 | 1,092-19,345 | 0.49 | 0.68 |
| E. C + multigenerational proxy | 4,264 | 1,171-17,960 | 0.49 | 0.68 |

Holdout error is mean absolute error in permits per 1,000 homes on held-out non-California places (lower is better).

**What each result means**
- **Dropping the two traits** moves Illinois by +5% (3,982 to 4,173). In the pooled data they were significant, but with the opposite signs from the six-city fit (college share -0.47, no-vehicle share -0.43), which supports dropping them. Holdout error gets slightly worse (0.47 to 0.50), so the dropped traits did carry a little predictive signal; the pooled coefficients are observed-data estimates, not causal.
- **Spline for home value** (cubic regression spline, 5 knots, about 3.7 effective degrees of freedom): the curve is close to the straight line between $200k and $900k. Below $200k it is flatter than the line: a $100k tract gets 0.44 of a $400k tract's uptake, versus 0.29 for the line. Illinois moves from 4,173 to 4,317 (+3%). Beyond the donor range mgcv extrapolates the spline linearly, so the sub-$200k part (37.6% of IL homes) is still an extrapolation with no donor data. The spline neither helps nor hurts holdouts (0.495 vs 0.495).
- **Multigenerational proxy** (observed): the ACS tract table for multigenerational households (B11017) is not published for tracts, so the proxy is the share of adults living as a householder's child or other relative (ACS B09021, 2024 5-year). Its coefficient is +0.32 (se 0.13, z 2.5): +0.1 in share raises uptake about 3%. It moves Illinois by -2% and slightly improves holdouts (0.495 to 0.491). Weak but plausible. Illinois (24.4% of adults) sits between donor states, so no extrapolation concern; California is 31%. Note that California dominates the variation; that this holds outside California is untested.
- **Renter share** is the complement of owner share, which is already in the model (coefficient about -0.8: more renters, more ADUs). It adds no new information.

**Year-since-legalization / local rules: not run.** The model has no such column. Donor legalization dates are partly unfound (several came from search snippets), and the city random effect absorbs this today. Illinois has no observed city effect, so the pooled model scores IL at the average rules environment. Adding the variable needs one legalization year and a few rule flags per donor place (about 300 California cities are the hard part: state law, AB 68/AB 881/SB 13, applies to all of them since 2020, so within California it barely varies). I recommend using it only for the non-California donors and as a sensitivity; confirm scope before I build it.

**Lot-size proxy: not built.** Would need a satellite-derived measure (e.g. building footprint share of parcel or open land around homes) computed for all tracts in all states, using the `open_land_expanded.R` approach. Open land was only weakly supportive earlier, so I'd not expect a big change.

## Decision pending


Whether to add a support-aware range, or the clipped-spline row, to the main report and app is undecided. It is recorded in [APP_PLAN.md](APP_PLAN.md) and the app stays at its current snapshot.
