# Development-fee pro forma

[Participant Handbook](../../project%20rules/Participant%20Handbook.md#the-five-scenarios) Scenario 5: cut development fees by 50% from a $50,000-per-unit benchmark. This prototype makes fees an explicit line in a per-unit budget so the effect on feasibility is visible.

Two parts:

1. **Rental unit pro forma.** Hard cost, land, fees and soft costs give total development cost. The break-even rent is the rent at which net operating income reaches the required yield on cost. All inputs are placeholders (see `assumptions.yml`); there is no tract-level rental run yet.
2. **For-sale house, Illinois tracts.** Reads the implied new-home price and cost from [`cost_gap_il`](../cost_gap_il/README.md). A project pencils when price covers cost, fees, soft costs and a normal 11% profit. The fee cut moves some tracts across that line.

The key assumption: the $50,000 is inside the cost-gap model's hard cost plus land allowance, so the baseline reproduces that model. Change it in `assumptions.yml` and the baseline feasibility changes everywhere.

## Run

```bash
python scripts/download_data.py acs bps fhfa bls addcount fhfa_land tiger   # inputs to the cost-gap model
Rscript prototypes/cost_gap_il/cost_gap.R                                 # writes the tract file this reads
Rscript prototypes/fee_proforma/run_proforma.R                               # writes output/
Rscript -e 'testthat::test_file("prototypes/fee_proforma/tests/test-proforma.R")'
```

Outputs: `output/summary.md`, `rental_budget.csv`, `rental_sensitivity.csv`, `for_sale_by_regime.csv`, `for_sale_sensitivity.csv`.
