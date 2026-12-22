# Other Illinois Subsidized Housing Documentation

Automated acquisition via `python scripts/download_data.py subsidized_il`.

## Sources

1. **HUD HOME Program Activity (`HOME_Program_Activity` ArcGIS FeatureServer)**
   - Illinois subset (`STATE = 'IL'`, `1,744` rows through 2026): `data/raw/subsidized_il/hud/hud_home_il.json`
   - Includes completed IDIS activities across Illinois Participating Jurisdictions (Chicago, Cook County, State of Illinois/IHDA, Evanston, Decatur, Aurora, etc.) with `TOTAL_UNITS`, `TOTAL_HOME_UNITS`, `TOTAL_HOME_FUND`, and `COMPLETED_DT`.
   - **Limitation:** The ArcGIS FeatureServer omits the IDIS `ACTIVITY_TYPE` column (new construction vs. rehab vs. acquisition/homebuyer), so multifamily counts include both new construction and substantial rehabilitation, and many projects also appear in LIHTC.

2. **HUD Multifamily Assisted, Insured, and Pipeline Properties (`MULTIFAMILY_PROPERTIES_ASSISTED`, `HUD_Insured_Multifamily_Properties`, `Multifamily_Properties_and_Pipeline`)**
   - Illinois subsets (`944` assisted, `896` insured, `755` properties/pipeline): `data/raw/subsidized_il/hud/`
   - Joined on `PROPERTY_ID` in R (`prototypes/fees_il/build_subsidized.R`).
   - Covers Section 202 Elderly New Construction (`202/8 NC`, `PRAC/202`), Section 811 Supportive Housing (`811 PRA DEMO`, `PRAC/811`), Section 8 NC/HFA (`Sec 8 NC`, `HFDA/8 NC`), Public Housing RAD conversions (`RAD PH Conv`), HFA Risk Sharing (`542(c)`), FHA `221(d)(4)`/`231` new construction (distinguishing assisted/HFA properties from unassisted FHA-insured market-rate rentals), and active production pipeline projects (`Production_Pipeline_Y_N = 'Y'`).

3. **HUD USDA Rural Housing Assets (`USDA_Rural_Housing_Assets`)**
   - Illinois subset (`PRJ_ADDRESS_STATE = 'IL'`, `522` properties): `data/raw/subsidized_il/hud/hud_usda_rd_il.json`
   - Rural Section 515 / 514 / 538 properties across non-metro Illinois counties (mostly pre-2015 stock).

4. **IHDA Permanent Supportive Housing Development Program (PSHDP, 2021–2026)**
   - Five official approval PDFs (`2021`, `2022 Round IX`, `2023 Round X`, `2025 Round XI`, `2026 Round XII`) in `data/raw/subsidized_il/ihda_psh/`.
   - Financed via the Illinois Affordable Housing Trust Fund, National Housing Trust Fund, HOME-ARP, and Illinois Opioid Remediation Fund (generally **without** LIHTC).
   - **Limitation:** Individual approval tables report `NEW` vs. `REHAB`, city, county, and PSHD grant amounts (Rounds VIII, IX, XI) but omit per-project unit counts (IHDA press releases report round-level totals of 129 units in Round XI and 142 units in Round XII).

5. **City of Chicago Affordable Rental Housing Developments (`s6ha-ppgi`)**
   - `598` developments (`data/raw/subsidized_il/chicago/chicago_affordable_rental.json`), including `156` Affordable Requirements Ordinance (`ARO`) inclusionary developments (`1,727` affordable units), `Multifamily`, `Senior`, `Supportive Housing`, and `Senior HUD 202`.
   - **Limitation:** Cumulative inventory without year-built or new-construction vs. rehab flags.
