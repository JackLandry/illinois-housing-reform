# Share of permitted homes that get built: Chicago

Chicago new-construction permits issued 2016-2020, linked into 3,923 projects and followed to their status in December 2026. Homes come from each permit's work description (`prototypes/tod_il/chicago_units.R`), because the city's unit field is empty before 2024. Shares count homes, not permits, and leave out the few projects still open.

| Building | Projects | Homes | Built | Expired before final inspection | Cancelled, revoked or suspended | Still open | **Built, low (used)** | Built, high |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Single-family (1 unit) | 2,245 | 2,245 | 2,190 | 44 | 7 | 4 | **97.7%** | 99.7% |
| 2-4 units | 942 | 2,757 | 2,566 | 179 | 9 | 3 | **93.2%** | 99.7% |
| 5+ units | 736 | 29,011 | 28,009 | 950 | 40 | 12 | **96.6%** | 99.9% |

- **Built:** a permit for the site is complete, a certificate of occupancy was issued, or temporary or partial occupancy was approved (observed).
- **Low:** homes on permits that expired before the final inspection count as never built. **High:** they count as built but never closed out. The truth is between; the low case is used because it counts only what the city recorded.
- **The low case is a floor.** A 2022 City of Chicago Inspector General audit ([report](https://igchicago.org/wp-content/uploads/2022/08/Audit-of-the-Department-of-Buildings-Permit-Inspections-Process.pdf)) found that the city inspects only when the permit holder asks, and for buildings that need no certificate of occupancy (fewer than four homes) nothing forces the request. As of April 2021, only 16.7% of the 5,351 new-construction permits issued 2017-2019 had all their inspections done. In a targeted sample of 80 of the rest, checked on Google Street View, 42 buildings were fully built (35 of them single-family homes, some already sold), 20 could not be determined and 18 had not started or were voided. The sample was not random and the audit says it cannot be extrapolated, but it shows that an expired or open permit is often a finished, occupied building. Buildings that need a certificate of occupancy were almost always inspected (98.9% of required inspections done), so the gap between low and high should be smallest for large apartment buildings and largest for 2-4 unit buildings.
- **A site counts as built if any of its permits was.** An expired permit that was reissued and completed is one built project. Permits at one address, and 10+ unit permits with the same number of homes within about 60 m, are one project.

## 5+ unit buildings by size

| Homes in the building | Projects | Homes | Built, low |
|---|---:|---:|---:|
| 5-9 | 471 | 3,111 | 87.3% |
| 10-49 | 146 | 3,552 | 88.8% |
| 50+ | 117 | 22,336 | 99.1% |

Large buildings dominate the 5+ total. Smaller apartment buildings were built less often.

## By year issued

| Building | Year | Homes | Built, low | Built, high |
|---|---:|---:|---:|---:|
| 5+ units | 2016 | 6,155 | 96.1% | 100.0% |
| 5+ units | 2017 | 8,875 | 97.4% | 100.0% |
| 5+ units | 2018 | 5,243 | 95.3% | 99.2% |
| 5+ units | 2019 | 5,627 | 97.6% | 100.0% |
| 5+ units | 2020 | 3,111 | 95.7% | 100.0% |
| 5+ units | 2021 | 4,817 | 97.1% | 99.7% |
| 1-4 units | 2016 | 1,074 | 96.7% | 99.5% |
| 1-4 units | 2017 | 1,142 | 93.9% | 99.9% |
| 1-4 units | 2018 | 983 | 96.6% | 99.8% |
| 1-4 units | 2019 | 1,080 | 95.6% | 99.9% |
| 1-4 units | 2020 | 723 | 92.5% | 99.0% |
| 1-4 units | 2021 | 994 | 48.2% | 99.4% |

Permits issued in 2021 are left out of the estimate: many expired recently or are still open, so their status has not settled.

## Limits

- **Chicago, not Illinois.** Chicago may issue its full building permit closer to construction than other places, so more of its permits may be built. No other Illinois place with permit status has been checked.
- **Status is administrative.** A complete permit closed after the final inspections, which under the building code must pass before anyone may occupy the building, so COMPLETE is good evidence of a finished building. It is not a count of occupied homes. The audit above found that the city does not close permits consistently and that its divisions use "closed" differently; it uses the older system's open/closed wording, so matching it to the portal's COMPLETE and EXPIRED labels is our inference. Closeouts also lag: 16.7% of 2017-2019 permits were fully inspected in April 2021, against about 95% of projects marked built here in December 2026, so recent cohorts look less built than they are.
- **Source read:** the audit's report pages 1-19 in full (findings, methodology and the city's response as quoted by the Inspector General); pages 20-39, the rest of the city's response letter, were not read. A 2024 follow-up ([report](https://igchicago.org/wp-content/uploads/2024/06/Follow-up-to-OIGs-Audit-of-DOBs-Permit-Inspections-Process.pdf)) reportedly found the city had not carried out the corrective actions; it was not read, only seen in a search summary.
- **Homes come from permit text**, which came to 0.88 to 1.26 times the Census permit count for Chicago, depending on the year, (`prototypes/tod_il/output/chicago_units_vs_bps.csv`).
- **Only issued permits are counted.** Applications that never got a permit are outside both this and the Census permit counts.

Reproduce: `python3 scripts/download_data.py chicago_permit_status`, then `Rscript prototypes/completion_timing/chicago_ever_built.R`.
