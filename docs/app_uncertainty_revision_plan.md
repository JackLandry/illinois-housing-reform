# Plan: Separate uncertainty from questions the app does not answer

Status: partly done. On December 21, 2026 the user asked for uncertain inputs to come out of "What this can't tell you", and that was done in the app and the comparison document. The section renaming and "Main uncertainties" summary below are still proposed, not approved.

## Goal

Make the app distinguish between an estimate that depends on uncertain evidence
and an outcome it does not estimate at all. The Handbook asks for both sensitivity
and limitations; one should not stand in for the other.

The current app often labels assumptions it already lets readers change as
"What this can't tell you." Transit timing and the response outside Chicago are
examples. The same issue appears in the shared limitations, parking and fee
copy, and parts of Missing Middle. Simply renaming the existing section would
leave these different ideas mixed together.

## Editorial rules

Classify each claim before rewriting it:

| Kind of claim | Where it belongs | How to explain it |
|---|---|---|
| An uncertain input that the app tests | The relevant assumption's help text and, if important, the nearby uncertainty summary | State the central assumption, its evidence, what the alternatives change, and whether it is part of the headline range |
| Weak evidence or an untested modeling assumption | The uncertainty summary or relevant method explanation | Say what is assumed, why it may not transfer, and whether its effect has been tested; do not imply the displayed range covers it |
| An outcome, mechanism or geographic detail the model does not estimate | "Questions this model does not answer" | Name the missing answer and explain the practical boundary |
| A policy definition or benchmark condition | The policy explanation | Distinguish a stipulated scenario from a measured fact or uncertain behavioral response |

Split mixed items rather than force each paragraph into one category. Testing
alternative values does not establish which value is right, make observational
evidence causal, or show that the full uncertainty has been covered.

## Proposed presentation

Keep the existing page structure and controls. This is not the broader layout
redesign proposed in `APP_LAYOUT_MOCKUP.md`.

1. Use **"Main uncertainties"** in place of **"Biggest weakness"** for a short,
   scenario-specific summary. Preserve important evidence weaknesses, including
   the distinction between Chicago zoning comparisons and a measured reform
   effect. Ensure every reform, including ADUs, actually renders its summary;
   currently the renderer requires `why` as well as `weak`, and ADUs lack `why`.
2. Keep detailed evidence and tested alternatives beside the relevant control,
   using existing expandable explanations. Avoid repeating entire sensitivity
   discussions in a second section. Link or point readers to the named control
   where useful.
3. Replace **"What this can't tell you"** with **"Questions this model does not
   answer"**, retaining only genuine scope boundaries. Keep it no more hidden
   than the existing one-click disclosure.
4. Apply the same distinction on **How to read**: separate shared uncertainty
   from unmodeled questions. Keep the range explanation clear that the ranges
   are selected sensitivities, not confidence intervals or bounds on everything
   that could happen.

## Scenario-by-scenario treatment

| Area | Uncertainty or scenario context | Questions not answered |
|---|---|---|
| ADUs | Adoption transfer from seven states; sparse low-value-neighborhood evidence; assumed share that adds housing; unmeasured differences in local implementation | Which properties will build; separate effects of each local restriction; occupants and rents; identification of which permits legalize existing homes or become nonresidential uses |
| Transit | Chicago zoning comparison and causal limits; transfer outside Chicago; pace borrowed from overseas upzonings; unestimated displacement of building elsewhere in Illinois | Station-by-station construction; how much activity is genuinely additional statewide rather than relocated, since the current model does not identify that share |
| Parking | Incomplete local-rule survey; extrapolation to car-dependent places; assumed voluntary parking and constrained-project shares | Street parking outcomes; effects on excluded single-family construction or conversions; an authoritative inventory of each locality's rules |
| Fees | Challenge-set starting fee, not an observed Illinois average; response inferred from price changes; timing; demolition and tax-capitalization assumptions | Who ultimately receives the saving; local rents and prices; service and infrastructure consequences or which funding policy governments would choose |
| Missing Middle | Transferred costs, sale values and land values; assumed required profit, eligibility, switching and additional activity; timing | Property-specific feasibility; actual realized builder profits; buyer demand for a particular project |
| Baseline and shared guidance | Future market pace, completion timing and transfer of completion evidence; market presets do not identify separate interest-rate or cost shocks | Combined reform packages; local predictions; unmet housing need; outcomes outside the modeled housing measures |

These are classifications, not final replacement copy. Preserve dual boundaries
where necessary. For example, the parking survey is an uncertain model input
and is not an authoritative inventory. ADU additionality can be varied without
identifying the actual use of individual units.

For fees, acknowledge what the app already does: it has statewide and
county-funded property-tax alternatives and aggregate price feedback. Do not say
funding alternatives or all price changes are absent. The boundary is that the
app does not choose the funding policy or estimate local service outcomes,
distribution of benefits, or local rent and sale-price effects.

### Treatment of the two reported examples

- **Timing:** replace the absolute "How fast it would happen" limitation with
  an uncertainty explanation: the central timing assumption is borrowed from
  Auckland and Sao Paulo upzonings, not measured after an Illinois transit law.
  Point to "How fast builders respond" for the alternatives. Keep the original
  disclosure that those permit paths were read from published charts.
- **Outside Chicago:** explain that the central case applies Chicago's estimated
  relationship elsewhere, while half-strength and one-and-a-half-strength cases
  test that judgment. Locate this with "Response outside Chicago" and summarize
  it under "Main uncertainties"; do not describe the modeled comparison as
  wholly unanswered.

Do not carry existing numerical examples forward without checking them. The
app and comparison document currently quote different transit timing examples,
and several fee examples also use older totals. Where a numerical example is
necessary, calculate it from the current app snapshot and label its policy,
market and other settings. Prefer the existing live sensitivity display to new
hard-coded examples.

## Implementation scope after approval

- Revise `app/data.js` copy and the minimum rendering in `app/app.js` needed for
  the two categories. Reuse existing styling unless a small adjustment is needed.
- Review Compare, every reform page, control explanations and How to read for
  contradictory or duplicate wording, not just entries in `cannot`.
- Synchronize the corresponding sections of
  `docs/POLICY_SCENARIO_COMPARISON.md` and the explanation contract in
  `app/README.md` and `docs/APP_PLAN.md`. Check directly corresponding statements
  in `docs/MODEL_AND_ASSUMPTIONS.md`; change only those affected by this revision.
  Keep the comparison within its four-page deliverable limit.
- Do not change analytical assumptions, model arithmetic, controls, headline
  range definitions, generated datasets, rankings or results. Do not refresh
  the models. Preserve existing unrelated working-tree changes.

## Acceptance checks

- Every existing substantive caveat is retained in an appropriate place or
  explicitly consolidated with an equivalent explanation.
- No section says an effect is entirely unmodeled when the app already
  estimates it conditionally; no sensitivity is presented as proof or a
  comprehensive uncertainty bound.
- Every reform displays its main uncertainties and its genuinely unanswered
  questions. Labels and cross-references match the actual controls.
- Source qualifications survive, including charts read rather than underlying
  data and sources read only in part or through search summaries. This plan
  uses repository descriptions of those sources, not a fresh review of the
  external publications.
- Verify any retained examples against the current app calculations, run the
  existing app tests (`node --test app/tests/`), and inspect all five pages and
  How to read at desktop and mobile widths. Add a focused rendering check only
  if needed for changed conditional rendering; no new model tests or rebuilds.

Approval applies to this editorial and small presentation revision only.
