# Project conventions

## North star: Participant Handbook
- The saved [Participant Handbook](project%20rules/Participant%20Handbook.md) is the explicit north star for **all** modeling in this repository—not only ADUs, but also the statewide baseline, Transit-Oriented Density (`prototypes/tod_il/`), Parking Requirement Reduction (`prototypes/parking_il/`), Development Fee Reduction (`prototypes/fees_il/`, `prototypes/fee_proforma/`), Missing Middle / Gentle Density, and cross-cutting screens (`prototypes/cost_gap_il/`, `prototypes/new_construction_values_il/`). Where it conflicts with the saved [Official Rules](project%20rules/Official%20Rules.md), the Official Rules prevail.
- Every model and scenario must adhere to the Handbook's core requirements:
  - **Statewide 5-year impact relative to baseline:** Aggregate results to Illinois statewide over a 5-year horizon relative to the current-law, current-market baseline, and clearly define and justify the housing outcome (permits, completions, or stock growth).
  - **Benchmark scenario definitions:** Follow the Handbook's specifications for the Baseline and the five benchmark scenarios (ADUs, Missing Middle/Gentle Density, Transit-Oriented Density, Parking Requirement Reduction, and Development Fee Reduction at 50% of $50,000/unit).
  - **Required elements for every scenario:** Show (1) how outputs change relative to baseline, (2) what drives the differences (assumptions, data, mechanics), (3) sensitivity ranges and uncertainty rather than single-point forecasts, and (4) what the model cannot tell policymakers.
  - **Transparency over parcel-level precision:** Prioritize non-technical policymaker interpretability, replicability, and free/open-source reproducibility over fine-grained parcel precision or opaque-box complexity.

## Exploratory work
- Keep verification lightweight across the project. Run the analysis, sanity-check the main results and investigate anything surprising. Add focused tests when they help resolve a specific uncertainty.
- Save comprehensive test coverage, full-suite runs, clean-checkout checks and repeat runs to verify identical outputs for finalization, unless the user requests them earlier.

## Model development
- Scope all modeling—ADUs, transit-oriented density, parking reduction, development fees, missing middle, and baseline—to the Illinois Housing Challenge simulation defined in the [Participant Handbook](project%20rules/Participant%20Handbook.md).
- For ADUs specifically, investigate local rules only when they affect how we use legalization examples to estimate additional Illinois permits and completions. See the [ADU benchmark plan](docs/adu_benchmark_expansion_plan.md).
- While model assumptions and estimates are changing, update the analytical scripts, outputs and project documentation. Leave the app and its generated inputs at their current snapshot unless the user requests an app refresh. Record pending integration in `docs/APP_PLAN.md`.

## Language
- Write code in **R with the tidyverse** (dplyr, tidyr, readr, purrr, stringr, ggplot2, etc.) by default.
- Use the native pipe `|>` and tidyverse style.
- Python is reserved for the existing prototypes and cases where R is clearly unsuitable (e.g. the data download script); do not add new Python where R will do.
- Documentation lives in Markdown under `docs/`.

## Explanations
- Explain in detail and with background, both in replies and in documentation. Assume the reader has not seen the code or earlier notes.
- For each assumption, result or weakness, say what it is, where it comes from, why it matters and how much it changes the result. Use a worked example with real numbers when the logic has several steps.
- Say plainly whether an input is observed, estimated or assumed.

## Sources
- Always flag in replies when a source was not read in full. Say what was read (full, part, abstract, secondhand or search summary) and why if access failed.
- In repository files, do not write "read in part", "partly read" or similar, and never claim a partly read source was read in full. Still note there when only an abstract, secondhand account or search summary was used.
- Parking sources are tracked in `docs/parking_sources.md`.
