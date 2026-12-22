# Share of permits finished within five years

| Building | Months, permit to completion | Finished by year five if all get built | Ever built (Chicago) | **Used** | Ever built (national, former) | Former share |
|---|---:|---:|---:|---:|---:|---:|
| Single-family homes (1 unit) | 9.1 | 85% | 98% | **83%** | 99% | 84% |
| 2-4 units | 13.3 | 78% | 93% | **73%** | 84% | 65% |
| All buildings with 2+ units (used for 5+) | 17.2 | 71% | 97% | **69%** | 84% | 60% |

- **Months (estimated by Census):** Survey of Construction, Midwest, authorization to start plus start to completion, median of the annual averages for 2021-2025.
- **Formula:** permits arrive evenly over 60 months, so the share finished is 1 - months / 60. It applies because lags are well under 60 months.
- **Ever built (observed, Chicago):** Chicago new-construction permits issued 2016-2020, linked into projects and followed to their status in December 2026. Homes count as built if a permit for the site is complete or occupancy was approved; homes on permits that expired before the final inspection count as not built. Counting them as built instead gives 100%, 100% and 100%. See [the Chicago estimate](chicago_ever_built.md).
- **Ever built (former, national):** completions divided by permits, 2010-2024, from FRED; apartments lagged two years. A ratio of totals, not individual permits, and completions include homes built where no permit is needed. Kept as a low sensitivity.
- **Chicago stands in for Illinois.** Chicago issues the full building permit late, close to construction, which may explain why more of its permits are built than nationally. Its 5+ homes are mostly in buildings of 50 or more, where 99% were built; 5-49 unit buildings were 87-89%.
- **Limits:** build times are Midwest, not Illinois. The 2-4 unit sample is small and noisy. Census averages cover buildings that were finished. The 2+ unit timing includes 2-4 unit buildings.
- **Sources read:** the Census average tables for the Midwest, the FRED series and the Chicago permit records (status and milestone fields; the portal says status is not available for all permit types). The survey's methodology page was not read.

Reproduce: `python3 scripts/download_data.py census_timing chicago_permit_status`, then `Rscript prototypes/completion_timing/chicago_ever_built.R` and `Rscript prototypes/completion_timing/completion_timing.R`.
