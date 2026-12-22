# Replacing Illinois development fees with property taxes

For 2027–31, test a permanent $5,000 per-unit impact-fee reduction and separately the Challenge's $25,000 reduction across all fee categories. The smaller amount is illustrative. The [handbook fee section](../project%20rules/Participant%20Handbook.md) specifies only total fees. Only relevant sections of the handbook and model code were reviewed.

## Funding plan

1. Measure eligible fee receipts by collecting agency and building type before setting the cut. For this simulation every baseline permit qualifies. Replace the gross reduction on 19,189.4 baseline units per year, or $95.95 million and $479.74 million respectively. Keep any fees on additional units for growth costs.
2. Pool a permanent residential levy statewide and distribute proceeds according to baseline losses. Compare each county funding its own losses. Faster-building counties have fewer existing homes per permit to share the cost. The largest modeled county charge for the larger cut approaches 25 basis points versus about 3 statewide. These are modeled effective rates, with no assessment of taxing authority.
3. Before implementation substitute actual taxable rolls and municipal collection boundaries, check exemptions and levy limits, and arrange bridge funding for the delay between permits and tax receipts. Reconcile receipts annually. The simulation balances gross forgone fees on the initial stock. It ignores new tax base, changes in existing levy receipts, collection costs and infrastructure costs. It does not establish overall budget neutrality.

## Additional Illinois units relative to 95,947 baseline permits

Net permits deduct estimated displaced homes. Finished units apply the existing structure-specific completion timing to net permits.

| Cut | Funding | Gross permits | Net permits | Net finished by 2031 |
|---|---|---:|---:|---:|
| $5,000 | No replacement | 2,225 | 2,029 | 1,443 |
| $5,000 | Statewide | 2,132 | 1,947 | 1,382 |
| $5,000 | County | 2,064 | 1,887 | 1,337 |
| $25,000 | No replacement | 11,656 | 10,639 | 7,558 |
| $25,000 | Statewide | 11,165 | 10,203 | 7,235 |
| $25,000 | County | 10,792 | 9,875 | 6,986 |

## How the tax changes building values

The estimated $1.626 trillion base sums projected 2026 tract units times ACS median owner values (B25077), filling missing values with county medians. Applying owner medians to rentals and vacant homes is approximate. The levy is allocated in proportion to original values. A $400,000 home owes about $118 more annually under the larger statewide cut. At an assumed 5% owner return plus the model's existing 2.2% tax, a permanent $118 bill lowers willingness to pay by $118 / 0.072 ≈ $1,639, leaving $23,361 of the saving before market feedback. Existing owners face the loss without receiving the fee cut. Apartments use the model's 5.75% cap rate plus 2.2% tax. Average new single-family and apartment values fall by $1,984 and $863 directly.

Let p be the statewide housing service price relative to baseline. Divide the annual incremental bill by the relevant yield and original value to get the fractional loss h. The property value ratio is p − h. The equivalent incremental rate on revised value is the original levy fraction divided by p − h. This allows rates to differ by type. Apply the existing supply elasticity to (p − h + fee saving / original value), retaining the permit ramp and demolition shares. Solve for p so completed supply matches stock demand with elasticity 0.8. Only the service price enters demand to avoid counting lower asset values as cheaper housing services.

Halving or increasing the base by 50% gives 9,768 or 10,348 net permits for the larger statewide cut. Half capitalization gives 10,421 and a 3% owner return gives 10,108. These are assumption checks. A levy confined to new construction, a temporary charge, rent shifts, and changes in land bids could produce different results.

Run `Rscript prototypes/fees_il/tax_swap.R` after the [fee model](../prototypes/fees_il/run_fees.R). The script checks the fee-only benchmark and zero capitalization and writes `prototypes/fees_il/output/tax_swap.csv` locally.
