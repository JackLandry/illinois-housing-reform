# CA tract-year ADU panel: variables

`data/cache/ca_tract_adu_panel.csv` (rebuild with build_tract_panel.py)

| Variable | Meaning |
|---|---|
| tract, year | 2020 census tract GEOID; ADU building-permit year |
| adu_all | ADU permit events (see counting rules in the script header) |
| adu_all_units | units on those events |
| adu_sf_proxy | events on parcels with at most 2 ADU events in the file (weak single-family proxy) |
| sf_homes | single-family homes, detached + attached (ACS B25024); use as the exposure |
| housing_units, share_sf_detached, share_5plus | stock mix (B25024) |
| median_value, median_income, median_rent, median_yr_built | ACS B25077, B19013, B25064, B25035 |
| owner_share, share_no_vehicle | B25003, B25044 |
| share_white_nh, share_black_nh, share_asian_nh, share_hispanic | B03002 |
| share_ba_plus | adults 25+ with a bachelor's degree or more (B15003) |
| population, pop_per_sq_km | B01003 and TIGER land area |
| county_fips | for county fixed effects or clustered errors |
| in_scag_region | tract is in LA, Orange, Riverside, San Bernardino, Ventura or Imperial county |
| adu_scag_sf, adu_scag_mf | ADU events on parcels SCAG 2024 classes single-family (1110-1113, 1150) or multifamily (1120-1125); blank outside the region |
| in_bay_area | tract is in one of the nine Bay Area counties |
| adu_obi_sf_zoned, adu_obi_mf_zoned | ADU events whose parcel Othering & Belonging Institute (2020) zones single-family (including two-family detached) or multi-family; ZONING, not use; blank outside the Bay Area |
| adu_obi_nonres_zoned, adu_obi_nondevelopable, adu_obi_no_match | non-residential, non-developable, and no polygon within 40 m (the rest sum to adu_all in the region) |
| adu_scag_ambiguous, adu_scag_nonres, adu_scag_nomatch | residential-ambiguous, non-residential, and unmatched parcels; the five adu_scag_ columns sum to adu_all inside the region |
