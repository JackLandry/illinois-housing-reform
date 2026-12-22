# Illinois LIHTC developments and 2021–2025 multifamily permits

This note summarizes the Illinois Low-Income Housing Tax Credit (LIHTC) datasets added from the Illinois Housing Development Authority (IHDA, updated 2026-10-13) and the HUD ArcGIS LIHTC layer (placed in service through 2020). It checks how much of the baseline 2+ unit permitting in the fee and cost-check models coincides with new subsidized LIHTC construction.

## Cleaned datasets

- `prototypes/fees_il/data/il_lihtc_ihda.csv` — **1,387** IHDA 4% and 9% awards (1985–2026; **1,022** 9% and **365** 4%).
- `prototypes/fees_il/data/il_lihtc_hud.csv` — **1,445** HUD LIHTC properties in Illinois through 2020 placed in service (**1,107** IHDA `ILA*` and **338** City of Chicago DOH `ILB*`), including census tract GEOIDs and coordinates.

## 2021–2025 IHDA new-construction LIHTC vs. 2+ unit baseline permits

IHDA new-construction approvals (`NEW` or mixed `NEW, REHAB`) are compared below against the fee model's 5-year scaled 2+ unit baseline (`45,149` units statewide, split between Chicago and Suburban Cook using suburban Cook's share of 5+ unit place permits). Rehab/acquisition LIHTC deals are shown separately because they generally do not add new-construction units.

| Region | 2+ unit baseline permits | IHDA new LIHTC projects (board 2021–25) | IHDA new LIHTC units (board 2021–25) | 4% new units | 9% new units | New LIHTC share of baseline | IHDA new LIHTC units (closed 2021–25) | Rehab/acq LIHTC units (board 2021–25) |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Chicago | 22,801 | 20 | 1,990 | 1,304 | 686 | 8.7% | 1,722 | 4,002 |
| Suburban Cook | 3,252 | 17 | 965 | 307 | 658 | 29.7% | 1,073 | 1,406 |
| Collar | 10,169 | 23 | 1,158 | 146 | 1,012 | 11.4% | 842 | 2,311 |
| Other Illinois | 8,927 | 42 | 1,949 | 60 | 1,889 | 21.8% | 1,883 | 2,508 |
| Illinois total (IHDA) | 45,149 | 102 | 6,062 | 1,817 | 4,245 | 13.4% | 5,520 | 10,227 |

### Key takeaways for the fee reduction model

1. **Substantial subsidized share outside Chicago's unsubsidized core.** Statewide, IHDA new-construction approvals in 2021–2025 total **6,062 units** (**13.4%** of 2+ unit baseline permits), with **5,520 units** closing in 2021–2025. Outside Chicago, IHDA new-construction approvals equal **29.7%** of 2+ unit baseline permits in Suburban Cook, **11.4%** in the Collar counties, and **21.8%** in Other Illinois.
2. **Why unsubsidized rent screens miss baseline permits.** In `prototypes/new_construction_values_il/output/cost_check.md`, market-rent valuations fall well short of unsubsidized walk-up construction costs in Other Illinois (54.4% of benchmark cost) and Suburban Cook (76.7%). New LIHTC projects bridge that gap through federal tax-credit equity and soft financing, rather than market rents.
3. **Chicago count is a lower bound.** IHDA's spreadsheet covers Chicago developments that received IHDA allocations (such as IHDA's City of Chicago set-aside and IHDA-financed 4% deals), but **excludes** projects funded solely through the City of Chicago Department of Housing's separate QAP and municipal bond allocations.
4. **Timing and pipeline.** Board approval precedes closing and building-permit issuance, so 2021–2025 board approvals include deals permitted toward the end of the window (or in 2026), while 2021–2025 closings include some 2019–2020 board approvals. In addition, IHDA lists **26** additional 2026 new-construction board approvals and pending 4% PPA/application pipeline deals (**1,550 units**) outside the 2021–2025 window.

## Largest Other Illinois counties by 2021–2025 IHDA new-construction units

County ratios above 100% (e.g., Peoria, Macon, Winnebago) reflect timing lags between LIHTC board approval and permit issuance, townhome or scattered-site LIHTC projects permitted as 1-unit structures rather than 2+ units, or incomplete multi-unit permit reporting in BPS.

| County | Observed 2+ permits (2021–25) | Baseline 2+ permits | IHDA new projects (board) | IHDA new units (board) | Share of baseline | IHDA new units (closed) |
|---|---:|---:|---:|---:|---:|---:|
| Madison County | 261 | 265 | 5 | 206 | 77.9% | 178 |
| St. Clair County | 1,430 | 1,449 | 3 | 166 | 11.5% | 166 |
| Peoria County | 22 | 22 | 3 | 159 | 713.0% | 189 |
| Winnebago County | 112 | 114 | 2 | 124 | 109.2% | 60 |
| Champaign County | 2,278 | 2,309 | 2 | 116 | 5.0% | 180 |
| Grundy County | 128 | 130 | 3 | 114 | 87.9% | 74 |
| Williamson County | 289 | 293 | 2 | 97 | 33.1% | 56 |
| Kendall County | 1,135 | 1,150 | 2 | 90 | 7.8% | 90 |
| Ogle County | 102 | 103 | 2 | 90 | 87.1% | 90 |
| Kankakee County | 92 | 93 | 2 | 86 | 92.2% | 36 |
| Sangamon County | 352 | 357 | 2 | 85 | 23.8% | 40 |
| Macon County | 26 | 26 | 1 | 63 | 239.1% | 0 |

## Twinned 4%/9% addresses (2021–2026)

Several IHDA projects pair a 4% and a 9% allocation at the same street address. Most report separate unit counts by tranche (e.g., 44 + 20 at 3959 N. Lincoln Ave), though `1201 N. California Avenue Family Apartments` lists 32 units on both rows; check before summing if combining across years.

| Credit | Development | Address | City | Construction | Units | Board year | Status |
|---|---|---|---|---|---:|---:|---|
| 4% | 3959 N. Lincoln Avenue 4% | 3959 N. Lincoln Avenue | Chicago | NEW | 44 | 2026 | CLOSED |
| 4% | Casa Yucatan (4%) | 2136 S Ashland | Chicago | NEW | 70 | 2024 | CLOSED |
| 9% | 3959 N. Lincoln Avenue 9% | 3959 N. Lincoln Avenue | Chicago | NEW | 20 | 2024 | CLOSED |
| 4% | Island Terrace - 4pct | 6430 S Stoney Island Ave | Chicago | ACQUISITION, REHAB | 180 | 2023 | CLOSED |
| 9% | Casa Yucatan (9%) | 2136 S Ashland | Chicago | NEW | 32 | 2023 | CLOSED |
| 9% | Riverwalk Homes 9% | 350 N Broadway St | Joliet | NEW, REHAB | 46 | 2023 | BOARD APPROVED |
| 4% | 1201 N. California Avenue Family Apartments - 4% | 1201 N. California Avenue | Chicago | NEW | 32 | 2022 | CLOSED |
| 4% | Riverwalk Homes 4% | 350 N Broadway St | Joliet | REHAB | 131 | — | OPEN |
| 9% | 1201 N. California Avenue Family Apartments - 9% | 1201 N. California Avenue | Chicago | NEW | 32 | 2021 | CLOSED |
| 9% | Island Terrace 9pct | 6430 S Stoney Island Ave | Chicago | REHAB | 60 | 2021 | CLOSED |

