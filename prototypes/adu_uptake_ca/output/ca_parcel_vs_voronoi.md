# Voronoi lot proxy against SCAG single-family parcels (tract level)

Tracts with >= 20 single-family parcels and >= 20 house-sized buildings in both sources: 3,992. 
Parcels: SCAG 2024 land use, single-family codes 1110-1113 and 1150, area from ACRES. Proxy: lot_features.py, 
street right-of-way removed. Ratio = Voronoi median lot / parcel median lot, per tract.

| County | Tracts | Parcel median lot (sq ft) | Voronoi median lot (sq ft) | Median ratio | Ratio p10-p90 | Corr (log lot) | Slope (log-log) | Lots: buildings / parcels | Corr (counts) |
|---|---|---|---|---|---|---|---|---|---|
| 06025 | 40 | 7,262 | 8,950 | 1.21 | 0.93-2.18 | 0.78 | 0.59 | 1.39 | 0.86 |
| 06037 | 2,219 | 6,482 | 6,579 | 1.03 | 0.87-1.18 | 0.85 | 0.73 | 1.29 | 0.89 |
| 06059 | 583 | 6,496 | 7,427 | 1.12 | 0.99-1.51 | 0.66 | 0.48 | 1.08 | 0.67 |
| 06065 | 512 | 7,705 | 9,136 | 1.15 | 0.92-1.40 | 0.78 | 0.51 | 1.20 | 0.81 |
| 06071 | 456 | 7,774 | 9,150 | 1.11 | 0.80-1.47 | 0.87 | 0.57 | 1.18 | 0.67 |
| 06111 | 182 | 6,849 | 7,696 | 1.11 | 1.00-1.30 | 0.87 | 0.76 | 1.21 | 0.85 |
| all | 3,992 | 6,888 | 7,432 | 1.07 | 0.89-1.31 | 0.83 | 0.66 | 1.22 | 0.83 |

A slope near 1 and a high correlation mean the proxy ranks tracts correctly even if its level is off; a constant
level bias is absorbed by standardisation in the model. A slope below 1 means the proxy compresses differences
between tracts, which would shrink its coefficient.

