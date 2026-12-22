# Fee model: municipal comparison

This comparison varies the geography of the former land-price sensitivity only. See the [linear Census permit results](summary.md) for the main estimate.

Each county and building type keeps exactly its original baseline. The 2021–2025 municipal permit shares split that baseline, including county unincorporated areas. The Census files include estimates for missing reports. Chicago is split into the existing house-price tiers for pass-through. Municipalities use the counties assigned in the Census place records; those assignments need not match every building's actual county. Apartment values use all of a municipality's estimated tract locations, even across a county line.

The local-value comparison uses the same town, county and regional new-house sale medians as the existing model. For apartments, parking-model estimates allocate municipal permits to tracts using address growth, then weight neighborhood-rent-derived values; this is not observed project location outside Chicago. Chicago is one municipality, so its values are not neighborhood estimates here. Missing apartment values use the county value. Local values are rescaled within each county and type to keep the original permit-weighted mean; this preserves the original new-building rent calibration. Local pass-through shares use the existing town, county, region and Chicago-tier estimates, whose weighted county averages match the county model. The same $25,000 cut, elasticity and county/type demolition rates apply in every row.

| Assumptions | Baseline permits | Extra permits | Demolished | Net added | Difference from county net |
|---|---:|---:|---:|---:|---:|
| County model | 95,947.0 | 7,439.9 | 696.8 | 6,743.1 | 0.0 |
| Local values only | 95,947.0 | 7,638.3 | 717.9 | 6,920.3 | 177.2 |
| Local pass-through only | 95,947.0 | 7,456.4 | 697.9 | 6,758.5 | 15.4 |
| Both local | 95,947.0 | 7,720.9 | 727.6 | 6,993.3 | 250.2 |

| Structure | County net added | Both local net added | Difference |
|---|---:|---:|---:|
| 1 unit | 2,862.5 | 2,975.4 | 112.9 |
| 2+ units | 3,880.6 | 4,017.9 | 137.3 |

House price sources, weighted by baseline permits: town 73.1%, county 15.9%, region 11.0%. Apartment baseline with no usable local tract value: 0.0 (0.0%); those units use the county fallback before rescaling.

A lower home value makes the same dollar saving a larger percentage incentive, and the response is nonlinear. The joint result also reflects where low values and high pass-through coincide; the separate changes therefore do not simply add up. Different estimates do not prove which geography predicts actual reform responses better. Apartment location and price estimates, local sales samples, extrapolation of single-family lot gaps to apartments, and zero historical-permit cells remain important limitations. The baseline uses 98 counties; four missing counties still receive no separate allocation.

This comparison relies on the existing pipelines and their source notes. See [the fee method](../README.md) and [data provenance](../../../docs/DATA_PROVENANCE.md).
