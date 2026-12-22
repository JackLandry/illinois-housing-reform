# USPS vacancy data -- manual step

HUD aggregates USPS address-vacancy counts at census-tract level (quarterly). Download requires a
free HUD USER account and a click-through, so it cannot be scripted anonymously.

1. Register / log in: https://www.huduser.gov/portal/datasets/usps.html
2. Download the quarterly tract-level files (Excel/CSV) into `data/raw/usps_vacancy/`.
3. Add the access date and quarter(s) to the data-provenance template.

Note: HUD's public API (hudapi/public/usps) is the USPS ZIP crosswalk (ZIP<->tract/county/CBSA), not the
vacancy counts; use it only to aggregate ZIP-level data. Unverified whether vacancy is exposed via API.
