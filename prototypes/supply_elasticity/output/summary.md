# Illinois housing supply elasticities

A supply elasticity says how many percent more homes get built when prices rise 1% relative to cost.

| Area | Estimate | All homes (stock) | New homes, share of stock | Converted to permits |
|---|---|---:|---:|---:|
| Illinois metro tracts | Recommended by the authors (finite mixture, curved) | 0.26 | 0.11 | **1.2** |
| Illinois metro tracts | Same, straight-line | 0.24 | 0.14 | **1.5** |
| Illinois metro tracts | Same, 2011 development | 0.25 | 0.10 | **1.1** |
| Illinois metro tracts | Simpler IV, curved | 0.34 | 0.16 | **1.7** |
| Illinois metro tracts | Simpler IV, straight-line | 0.35 | 0.22 | **2.4** |
| Chicago metro | Recommended by the authors (finite mixture, curved) | 0.19 | 0.06 | **0.7** |
| Chicago metro | Same, straight-line | 0.19 | 0.10 | **1.1** |
| Chicago metro | Same, 2011 development | 0.18 | 0.06 | **0.6** |
| Chicago metro | Simpler IV, curved | 0.27 | 0.11 | **1.2** |
| Chicago metro | Simpler IV, straight-line | 0.29 | 0.18 | **1.9** |
| Other Illinois metros | Recommended by the authors (finite mixture, curved) | 0.50 | 0.26 | **2.9** |
| Other Illinois metros | Same, straight-line | 0.42 | 0.27 | **2.9** |
| Other Illinois metros | Same, 2011 development | 0.48 | 0.25 | **2.7** |
| Other Illinois metros | Simpler IV, curved | 0.57 | 0.32 | **3.4** |
| Other Illinois metros | Simpler IV, straight-line | 0.54 | 0.35 | **3.8** |

- **Coverage (observed):** 2421 Illinois tracts in metro areas, 3.8 million occupied homes in 2000. Rural areas are not covered.
- **Stock versus permits:** the paper measures change in homes relative to all existing homes over 2000-2010. Our fee and parking models apply elasticity to new permits, a much smaller base. A stock figure cannot be used directly.
- **Conversion (our estimate):** new-home figure / share of stock newly built. Illinois permitted 452,243 homes in 2001-2010, 9.3% of the 2000 stock. The paper does a similar conversion tract by tract (its section 5.5) and reports a national median of 1.9.
- **Sensitivity to the base:** a share of 6% or 12% instead of 9.3% would multiply the converted figures by 1.5 or 0.8. The chosen base includes the 2008-2010 collapse.
- **Limits:** the authors say their setup is not the right one for new-construction elasticities and that differences between metros are less reliable than differences within them. The data are 2000-2010, over ten years, not five. Chicago's figure uses the statewide building share. Averages are weighted by existing homes, not by where permits are.

**Source.** Baum-Snow and Han, *The Microgeography of Housing Supply*; September 2023 working-paper version and data explanation. Read: the introduction, parts of the data, method, results (section 5) and the data explanation; not the whole paper.

**Manual step.** Download `gamma_estimates_sep2023.zip` from [the author's page](https://sites.google.com/site/baumsnow/research) and unzip the `.dta` files into `data/raw/baum_snow_han/`. License not stated; the files are not redistributed here.
