# Housing outcome: review and plan to unify

**Historical plan.** The adopted [method](MODEL_AND_ASSUMPTIONS.md#what-we-count) projects ACS housing stock growth for the baseline and reports permit effects as counts only.
*Written 2026-12-17. A review of what each scenario counted, and a plan to put every scenario, the baseline and the app on one clearly defined outcome.*

## Status (2026-12-17)

**Decided:** the headline is **net homes finished by the end of year five**, with net permits beside it.

**Done:** steps 1, 2 and 4 (with the current completion shares) and most of 6.
- The definition is in [What we count](MODEL_AND_ASSUMPTIONS.md#what-we-count).
- [`prototypes/outcomes_il/outcomes.R`](../prototypes/outcomes_il/outcomes.R) computes the baseline in matching units, 81,996 net homes finished and 85,275 net permits, using explicit historical and future permit cohorts, and puts all four modeled scenarios on both measures ([summary](../prototypes/outcomes_il/output/summary.md)).
- The README, [Policy Scenario Comparison](POLICY_SCENARIO_COMPARISON.md), [scenarios explained](scenarios_explained.md) and `APP_PLAN.md` decision 1 now lead with finished homes.

- Step 3 (2026-12-17): every non-ADU scenario now uses one shared calculation, [`prototypes/completion_timing/timing_lib.R`](../prototypes/completion_timing/timing_lib.R), with a ramp chosen per reform (decision 2 below).

**Not done:**
- Step 5, how ADU legalizations count. They count as homes at the 100% central estimate.
- The wording in each prototype README and summary, which still leads with permits.

**App (step 7) done 2026-12-17**, except that transit, parking and fees still show their December 16 model snapshot (see `APP_PLAN.md`).

Open decision 3 below is still open.

## Why this matters

The [Participant Handbook](../project%20rules/Participant%20Handbook.md) lets each team pick its housing outcome (permits, starts, completions or housing-stock growth) but requires that the choice be "clearly define[d] and justif[ied]". Today the project counts several slightly different things, under several names, and compares them with a baseline measured in yet another way. Each piece is documented somewhere, but a reader of the app cannot tell which outcome a number is.

## What each scenario counted at the initial review

This table and the following diagnosis preserve the initial review, not current analytical outputs. See the [outcome summary](../prototypes/outcomes_il/output/summary.md) for current estimates.

| Scenario | Headline (5 years) | What the headline is | Finished by year 5 | How "finished" is estimated |
|---|---:|---|---:|---|
| Baseline | 97,250 | **Gross** permits: BPS 2024–25 average, 19,450 a year, times 5. No demolitions subtracted. | not computed | — |
| ADUs | 2,771 | Additional ADU permits, net of places already legal. No demolitions (ADUs add to existing lots). Includes permits that only legalize an existing unit. | 1,916 (69%) | Year-by-year permit cohorts, ramped up in years 1–2, times a municipal **closeout** schedule from Austin, Minneapolis, Portland and Seattle ([validation](permit_to_completion_validation.md)) |
| Transit-oriented density | 6,972 | Extra permits **minus** extra demolitions on the same sites | ~4,200 (60%) | One flat share: Census Midwest permit-to-completion months, with permits assumed to arrive evenly from day one, times the national share of permits ever built ([completion rates](../prototypes/completion_timing/output/summary.md)) |
| Parking reduction | 68 | Extra permits minus demolitions | 41 (60%) | Same flat share, by building size |
| Development fees | 11,153 | 12,180 extra permits minus 1,027 demolitions | 7,628 (68%) | Same flat share: 7,251 apartments × 60% + 3,902 single-family homes × 84%. The fee summary calls this "additions to the stock". |
| Missing Middle | placeholder | — | — | — |

### Problems found

1. **The headline is a hybrid.** "Net additional permits" (permits minus demolitions) is neither a permit count nor a stock count. It is what most scenarios report, so it needs a name and a definition, or it should be replaced.

2. **Numerator and denominator don't match.** Every reform's "% above no reform" divides a **net** figure by a **gross** baseline (97,250 permits). Chicago data suggest demolitions offset roughly 6–19% of gross additions (`BASELINE_TREND_METHODS.md`), so the baseline is overstated relative to the reforms in net terms, and the percentages are understated by a similar share.

3. **Two completion methods with different timing assumptions.**
   - ADUs model a ramp-up (42.5% and 89.5% of full pace in years 1 and 2) and follow each year's permits through their own lag.
   - *Resolved 2026-12-17.* Transit, parking and fees now ramp up and follow each year's permits to completion through one shared calculation ([permits to finished homes](permits_completions_demolitions.md)). The ramps differ by reform, on purpose: a cost cut is used faster than a zoning change.
   - Result: ADU completions and the others are not on the same footing. If transit ramped up like ADUs, both its permits and its completions would be lower, and completions would fall proportionally more because late permits have less time to finish.

4. **Different completion data, for defensible reasons.** ADUs use municipal closeouts (an administrative proxy for completion, observed in four non-Illinois cities); the rest use Census Survey of Construction timing (estimated, Midwest) and FRED completions-to-permits ratios (estimated, national). Using ADU-specific data for ADUs is reasonable, but the reader is never told the two differ.

5. **Only ADUs ask whether a unit becomes a home.** The ADU "adds a home" share (central estimate 100%, slider 75–100%) has no counterpart elsewhere. For apartments, single-family homes and missing middle, a completed unit is almost always a home, so this is fine, but ADU permits also include legalizations of existing units, which add no new stock. Under a stock-growth outcome that difference matters more.

6. **The baseline has no completion or stock version.** The app shows "16,400 to 37,400 homes a year" of net stock growth (ACS and Census address counts) as context next to 19,450 gross permits, which reads as if they were the same measure.

7. **Words vary.** Docs and app use "permits", "homes permitted", "housing units permitted", "net extra homes", "net additions", "additions to the stock", "finished homes", "completed", "closeouts" and "new homes" for overlapping ideas. "Below 100% the page says 'new homes' instead of 'permits'" (ADU slider) changes the unit mid-page.

8. **The app leads with permits.** The headline sentence ("on track to permit about 97,250 homes"), the comparison cards and the percent all use permits. "Finished by year five" is a secondary table column and a sentence on each scenario page; only ADUs show a year-by-year table. A `limits` item explains that permits are not finished homes, after the fact. `APP_PLAN.md` decision 1 recorded "Compare permits across reforms".

## Recommended definition

Report **two measures, both net of demolitions**, and pick one as the headline:

| Measure | Definition | Role | Why |
|---|---|---|---|
| **Net new homes finished by the end of year 5** (= additional housing-stock growth) | Extra homes completed within five years because of the reform, minus existing homes demolished because of it | **Headline** | It is what a policymaker means by "more housing": places people can live in by year 5. It counts slow apartment pipelines honestly instead of crediting permits that finish in year 7. It matches the price-feedback step in the fee model, which already uses five-year completions. |
| **Net additional permits over 5 years** | Extra units authorized, minus extra demolitions on the same sites | Leading indicator, shown beside the headline | Permits are the best-recorded step and what most of the evidence measures, so they are the closest thing to an observed outcome. They also show the eventual size of the effect, including homes that finish after year 5. |

Starts are not modeled: no Illinois start data exist at this level, and starts add nothing a reader needs between permits and completions.

**What makes "finished homes" stock growth.** Stock growth over five years = homes completed − homes removed (+ conversions). Each reform already subtracts the demolitions it causes, so net completions within five years is the reform's addition to stock. Two gaps remain and should be stated: (a) conversions and informal units are outside every model; (b) demolitions are assumed to happen when the replacement is finished, while in practice they come first, so the stock dips before it rises. (b) slightly overstates stock in year 5 for projects still under construction.

**Original baseline proposal (superseded).** The initial plan used a steady-state conversion so homes finished over five years ≈ permits × share ever built. The implemented method now follows historical and future cohorts explicitly ([current baseline](MODEL_AND_ASSUMPTIONS.md#what-we-count)).

- 52,101 single-family permits × 99% + 45,149 permits in 2+ unit buildings × 84% ≈ **89,500 completions** over five years.
- Removals: tract-level losses in Census address counts run about 2,200–2,600 a year, a rough estimate that could be above or below true removals (`BASELINE_TREND_METHODS.md`), so subtract roughly 12,000 over five years.
- **Baseline net stock growth ≈ 77,500 homes over five years (about 15,500 a year).** This is a rough, estimated figure. As a check, the ACS shows about 16,400 a year; Census address counts show about 37,400, likely inflated by address-list catch-up. Show 82,000 (ACS) to 187,000 (address counts) as the baseline range.

Worked example, transit at about 3–4 stories: today the app says 7,000 net permits, +7.2% over 97,250 gross permits. Under the new definition it would say about 4,200 net new homes finished by year 5, +5.4% over 77,500, with "7,000 permitted over five years" beside it. Fees would read about 7,600 finished (+9.8%), ADUs about 1,900 (+2.5%), parking about 41 (+0.05%).

*Whether to keep permits as the headline instead is the main open decision; see the end.*

## Plan

### 1. Write one outcome definition (docs)

- Add a short **"What we count"** section to [MODEL_AND_ASSUMPTIONS.md](MODEL_AND_ASSUMPTIONS.md), linked from the README and every scenario README: the two measures above, the word for each, what "net" removes, why starts are out, and which inputs are observed, estimated or assumed.
- Fixed vocabulary, used everywhere:
  - **permits** = units authorized (gross unless "net" is said);
  - **net permits** = permits minus demolitions the reform causes;
  - **finished homes** (app) / **completions** (technical docs) = homes completed by end of year 5, always net;
  - **stock growth** only for the baseline comparison and the definition.
  - Retire "additions to the stock", "units" and "new homes" as headline terms.

### 2. Put the baseline in the same units

- Add a small R step (in `prototypes/completion_timing/` or a new `prototypes/baseline_il/` R script, replacing nothing in the Python yet) that computes baseline completions and net stock growth by structure type from the 97,250 permits, the completion shares and the removal estimate. Output: gross permits, completions, removals, net stock growth, and the ACS and address-count range.
- Report every "% above no reform" as net completions ÷ baseline net stock growth, and net permits ÷ baseline **net** permits (gross permits less estimated removals), so numerator and denominator always match.

### 3. One completion function for every scenario

- Write a shared R helper (e.g. `R/completions.R`) that takes **annual** net permits by structure type and returns completions by year, using annual lag shares. Census timing becomes lag shares by type; the ADU closeout schedule plugs in as its own lag shares.
- This replaces `1 − months/60`, which only holds if permits arrive evenly from day one.
- For each scenario, state its **response timing**: ADUs keep their observed ramp. For transit, parking and fees, choose between immediate response (current) and a shared ramp (for example transit's 50% planning case), and show the other as a sensitivity. Whatever is chosen, use the same rule across the three so the comparison is fair.

### 4. Standard outputs per scenario

Each scenario's summary and the app export carry the same columns, central plus low and high:

`gross_permits, demolitions, net_permits, completions_yr5, net_stock_growth_yr5, baseline_net_stock_growth, pct_above_baseline`

plus a year-by-year table (years 1–5: net permits, finished homes). Update `fees_il`, `parking_il`, `tod_il`, ADU and (if built) missing middle. Sensitivity ranges must be reported on the headline measure, not only on permits.

### 5. ADU-specific clean-up

- Under a stock headline, decide how legalizations count. Today they count as new homes at the 100% "adds a home" central estimate. State it, or test 75–100% as sensitivity.
- Keep the closeout schedule, but say on the page that it is a different source from the others and why.

### 6. Documentation sweep

Update [POLICY_SCENARIO_COMPARISON.md](POLICY_SCENARIO_COMPARISON.md) (its table already has permit and completion columns; add the stock-growth baseline and swap the emphasis), [scenarios_explained.md](scenarios_explained.md), `MODEL_AND_ASSUMPTIONS.md`, each prototype README and summary, and change `APP_PLAN.md` decision 1. Search for the retired terms.

### 7. The app (only when a refresh is requested)

Per project rules the app stays at its snapshot until you ask; this is the change list for that refresh.

- **Headline sentence:** "With no reform, Illinois would finish about 77,500 more homes than it loses over the next five years (on track to permit about 97,250)."
- **Comparison cards:** big number = net finished homes by year 5; small line = "X permitted over five years; the rest finish later"; percent against the matching baseline.
- **A "What we count" box** near the top and in Methods: one paragraph defining finished homes, permits and "net of demolitions", with the baseline in both measures and its range.
- **Optional switch** "Show: finished homes | permits" that changes cards, percent and table together, so a reader can never mix measures.
- **Every scenario page:** the same year-by-year table ADUs have (permitted, finished), and the calculation steps end in "Net homes finished by year five", after "Net homes permitted".
- **ADU "adds a home" slider:** keep the unit label constant ("finished homes"); describe the slider as removing ADUs that are not homes.
- **Results table and CSV:** both measures, clearly labeled, with the baseline row in both.
- **Limits:** replace "Permits are not finished homes" with what the headline does not count (conversions, informal units, homes finished after year 5, timing of demolitions).
- Refresh the stale numbers at the same time (ADU 2,977 → 2,771, fees 7,164 → 11,153, parking 69 → 68), as already listed in `APP_PLAN.md`.

### Order and size

Steps 1–2 are a few hours and settle the definitions. Step 3 is the only real modeling change and touches three scenarios. Steps 4–6 are mostly reporting. Step 7 is a half-day app refresh. With the December 21 deadline, steps 1, 2, 4 (with the current flat completion shares, labeled as such) and 7 are enough for a consistent submission; step 3 can follow if time allows, with the timing mismatch disclosed.

## Open decisions

1. ~~**Headline measure.**~~ Decided 2026-12-17: net finished homes by year 5.
2. ~~**Response timing for transit, parking and fees.**~~ Decided 2026-12-17: a ramp for each, chosen by how the reform works, not one shared ramp. Fees (and parking's cost savings): full pace after six quarters, from [Mayer and Somerville (2000)](fee_cut_elasticity_and_implementation.md#how-fast-builders-respond). Transit (and parking's extra homes per site): the average of the Auckland and São Paulo permit series after upzonings ([timing note](transit_response_timing.md)). Full pace from day one is shown as a case for each. Borrowing the ADU ramp for fees was considered and rejected ([abandoned ideas](abandoned_ideas.md)).
3. **ADU legalizations:** count as stock growth or not.
