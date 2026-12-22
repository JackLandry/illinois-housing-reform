# Illinois county supply estimates

Independent reconstruction using the journal archive. [Approach, sources and caveats](../county_svar.md). No estimates here change the fee model.

Of 93 Illinois counties with records, 80 have at least 15 usable annual equations. They represent 96,660 of 97,250 baseline permitted units (99.4%). Missing years break lag sequences.

## Comparing the earlier study with our reconstruction

All entries are stock responses. Draft uses Zillow, our fits use FHFA. Late starts in 1996. Next year shifts measurement by one period. The last column multiplies the production permit elasticity by the county’s annual construction rate.

| County | 2018 draft | Full | Late | Next year | Current model implied |
|---|---:|---:|---:|---:|---:|
| Cook | 0.0250 | 0.0365 | 0.0316 | 0.0387 | 0.0049 |
| Will | 0.1190 | 0.1369 | 0.2140 | 0.1514 | 0.0210 |
| Kane | 0.0920 | 0.1766 | 0.1691 | 0.1974 | 0.0212 |
| McHenry | 0.3620 | 0.2459 | 0.1197 | 0.2452 | 0.0234 |
| Du Page | 0.0550 | 0.1612 | 0.0362 | 0.1491 | 0.0125 |
| Lake | 0.0640 | 0.1060 | 0.1312 | 0.1090 | 0.0148 |
| Kendall | 0.4010 | 0.0950 | 0.5582 | 0.2459 | 0.0675 |
| Grundy | 0.2060 | 0.3269 | 0.4902 | 0.3010 | 0.0438 |

## Converting to permits

Baseline permit weights within each area. The five-year column is a diagnostic for a single demand shock. The final column counts counties with positive median price responses throughout the five years.

| Fit | Area | Counties | Current | One-year implied | Five-year diagnostic | Usable five-year fits |
|---|---|---:|---:|---:|---:|---:|
| Full | Other | 74 | 2.39 | 11.56 | 4.77 | 74 |
| Full | Cook | 1 | 0.97 | 7.26 | 2.50 | 1 |
| Full | Collar | 5 | 0.98 | 8.76 | 2.75 | 5 |
| No constant | Other | 74 | 2.39 | 11.08 | 4.65 | 74 |
| No constant | Cook | 1 | 0.97 | 6.90 | 2.27 | 1 |
| No constant | Collar | 5 | 0.98 | 6.93 | 1.83 | 5 |
| 1996–2016 | Other | 73 | 2.39 | 20.72 | 4.85 | 72 |
| 1996–2016 | Cook | 1 | 0.97 | 6.65 | 2.58 | 1 |
| 1996–2016 | Collar | 5 | 0.98 | 9.05 | 1.67 | 5 |

## Fee sensitivity

Only Cook and the five collar counties change elasticities. Each case solves statewide price feedback again. The AAA rows apply published researchers’ working-paper regressions to independently sourced Chicago inputs.

| Assumption | Net permits statewide | Net permits in six counties | Statewide price change |
|---|---:|---:|---:|
| Current | 12,277 | 4,421 | -0.204% |
| County pattern, same mean | 12,237 | 4,380 | -0.204% |
| AAA inputs 2012–17 | 13,712 | 5,872 | -0.228% |
| AAA inputs 1996–2006 | 18,269 | 10,482 | -0.301% |
| Paciorek Chicago | 18,107 | 10,319 | -0.298% |

## Rolling 20-year fits

Minimum and maximum one-year permit translations across the 18 complete windows from 1980–99 through 1997–2016. These are time variations, not confidence limits.

| County | Minimum | Maximum |
|---|---:|---:|
| Cook | 4.57 | 19.14 |
| Will | 3.34 | 11.43 |
| Kane | 4.61 | 12.11 |
| McHenry | 6.41 | 16.02 |
| Du Page | 4.59 | 16.81 |
| Lake | 5.06 | 15.35 |

## All eligible counties

Stock and permit columns are one-year estimates. Years counts usable equations. Draws checks the stock estimate with inverse Wishart simulations. The angle range spans the middle 80% of admissible shock ratios holding regression coefficients fixed. A dash means the production model allocates no positive baseline units.

| County | Years | Stock | Draws | Annual rate | Implied permits | Angle range | Current permits elasticity |
|---|---:|---:|---:|---:|---:|---:|---:|
| Adams | 31 | 0.0448 | 0.0453 | 0.392% | 11.42 | 2.38–54.72 | 2.39 |
| Bond | 22 | 0.1762 | 0.1754 | 0.744% | 23.67 | 4.35–129.44 | 2.39 |
| Boone | 35 | 0.1340 | 0.1334 | 1.652% | 8.11 | 1.30–50.36 | 2.39 |
| Bureau | 29 | 0.0537 | 0.0536 | 0.385% | 13.97 | 3.61–53.96 | 2.39 |
| Carroll | 24 | 0.0504 | 0.0513 | 0.636% | 7.93 | 1.24–50.41 | 2.39 |
| Cass | 23 | 0.0911 | 0.0916 | 0.355% | 25.69 | 5.85–112.77 | 2.39 |
| Champaign | 35 | 0.2223 | 0.2195 | 1.209% | 18.39 | 3.48–96.87 | 2.39 |
| Christian | 32 | 0.0431 | 0.0434 | 0.453% | 9.52 | 1.88–48.16 | 2.39 |
| Clark | 23 | 0.0423 | 0.0427 | 0.200% | 21.20 | 3.37–133.35 | 2.39 |
| Clinton | 29 | 0.0596 | 0.0597 | 0.790% | 7.54 | 1.45–39.36 | 2.39 |
| Coles | 30 | 0.0937 | 0.0933 | 0.440% | 21.32 | 4.77–95.53 | 2.39 |
| Cook | 35 | 0.0365 | 0.0367 | 0.503% | 7.26 | 1.55–34.03 | 0.97 |
| Crawford | 23 | 0.0391 | 0.0394 | 0.149% | 26.18 | 4.41–155.70 | 2.39 |
| De Kalb | 35 | 0.0547 | 0.0546 | 1.267% | 4.32 | 0.85–21.83 | 2.39 |
| Dewitt | 29 | 0.0203 | 0.0206 | 0.542% | 3.75 | 0.62–22.70 | 2.39 |
| Douglas | 26 | 0.0617 | 0.0615 | 0.560% | 11.02 | 2.04–59.71 | 2.39 |
| Du Page | 35 | 0.1612 | 0.1598 | 1.271% | 12.69 | 2.67–60.20 | 0.98 |
| Edgar | 23 | 0.0880 | 0.0880 | 0.224% | 39.21 | 6.17–250.03 | 2.39 |
| Effingham | 24 | 0.1005 | 0.0998 | 0.580% | 17.35 | 3.07–97.97 | 2.39 |
| Fayette | 26 | 0.0165 | 0.0168 | 0.176% | 9.39 | 1.67–52.89 | 2.39 |
| Ford | 29 | 0.0518 | 0.0519 | 0.412% | 12.57 | 2.69–58.98 | 2.39 |
| Franklin | 29 | 0.0195 | 0.0195 | 0.144% | 13.52 | 2.65–69.38 | 2.39 |
| Fulton | 31 | 0.0237 | 0.0238 | 0.337% | 7.05 | 1.46–34.21 | 2.39 |
| Greene | 22 | 0.0396 | 0.0399 | 0.138% | 28.66 | 4.64–176.30 | 2.39 |
| Grundy | 32 | 0.3269 | 0.3250 | 1.831% | 17.85 | 2.97–107.39 | 2.39 |
| Hancock | 22 | 0.0598 | 0.0601 | 0.165% | 36.18 | 7.95–165.02 | 2.39 |
| Henry | 32 | 0.0271 | 0.0274 | 0.356% | 7.63 | 2.05–28.34 | 2.39 |
| Iroquois | 24 | 0.0328 | 0.0330 | 0.451% | 7.26 | 1.45–36.34 | 2.39 |
| Jackson | 29 | 0.1232 | 0.1227 | 0.481% | 25.63 | 3.93–166.28 | 2.39 |
| Jefferson | 28 | 0.0852 | 0.0858 | 0.223% | 38.25 | 7.79–187.50 | 2.39 |
| Jersey | 29 | 0.0952 | 0.0942 | 1.044% | 9.12 | 1.39–59.92 | 2.39 |
| Jo Daviess | 29 | 0.1477 | 0.1462 | 0.956% | 15.45 | 2.48–96.64 | 2.39 |
| Kane | 35 | 0.1766 | 0.1798 | 2.155% | 8.19 | 1.37–49.28 | 0.98 |
| Kankakee | 32 | 0.1171 | 0.1166 | 0.842% | 13.91 | 2.69–71.96 | 2.39 |
| Kendall | 35 | 0.0950 | 0.0934 | 2.822% | 3.37 | 0.56–20.30 | 2.39 |
| Knox | 32 | 0.0376 | 0.0373 | 0.253% | 14.85 | 2.55–86.41 | 2.39 |
| La Salle | 35 | 0.0510 | 0.0507 | 0.532% | 9.59 | 1.87–49.26 | 2.39 |
| Lake | 35 | 0.1060 | 0.1056 | 1.503% | 7.05 | 1.30–38.49 | 0.98 |
| Lee | 32 | 0.0593 | 0.0590 | 0.592% | 10.02 | 2.16–46.42 | 2.39 |
| Livingston | 35 | 0.0510 | 0.0513 | 0.499% | 10.22 | 2.22–47.19 | 2.39 |
| Logan | 32 | 0.0587 | 0.0589 | 0.334% | 17.58 | 3.23–95.85 | 2.39 |
| Macon | 35 | 0.0870 | 0.0863 | 0.450% | 19.35 | 3.56–105.19 | 2.39 |
| Macoupin | 29 | 0.0803 | 0.0817 | 0.266% | 30.16 | 5.10–179.04 | 2.39 |
| Madison | 35 | 0.0850 | 0.0840 | 0.944% | 9.00 | 1.27–63.62 | 2.39 |
| Marion | 23 | 0.0207 | 0.0206 | 0.187% | 11.03 | 1.68–72.78 | 2.39 |
| Marshall | 24 | 0.0691 | 0.0692 | 0.417% | 16.55 | 2.75–99.85 | 2.39 |
| Mason | 23 | 0.0291 | 0.0291 | 0.278% | 10.47 | 2.30–47.58 | 2.39 |
| Massac | 19 | 0.0885 | 0.0890 | 0.202% | 43.87 | 6.87–280.97 | 2.39 |
| McDonough | 30 | 0.0837 | 0.0832 | 0.388% | 21.56 | 3.57–130.74 | 2.39 |
| McHenry | 35 | 0.2459 | 0.2475 | 2.378% | 10.34 | 1.85–57.49 | 0.98 |
| Mclean | 35 | 0.2430 | 0.2438 | 1.489% | 16.32 | 2.81–94.31 | 2.39 |
| Menard | 29 | 0.0758 | 0.0765 | 1.033% | 7.34 | 1.32–40.76 | 2.39 |
| Mercer | 24 | 0.0997 | 0.1005 | 0.414% | 24.11 | 4.49–129.85 | 2.39 |
| Monroe | 30 | 0.3398 | 0.3402 | 1.913% | 17.76 | 3.55–89.23 | 2.39 |
| Montgomery | 29 | 0.0207 | 0.0207 | 0.198% | 10.45 | 2.01–54.43 | 2.39 |
| Morgan | 31 | 0.1207 | 0.1202 | 0.280% | 43.14 | 8.03–231.26 | 2.39 |
| Moultrie | 22 | 0.0596 | 0.0595 | 0.822% | 7.25 | 1.52–34.53 | 2.39 |
| Ogle | 33 | 0.1137 | 0.1134 | 0.896% | 12.69 | 2.60–61.77 | 2.39 |
| Peoria | 35 | 0.0683 | 0.0685 | 0.559% | 12.22 | 2.69–55.66 | 2.39 |
| Piatt | 29 | 0.1009 | 0.1020 | 0.805% | 12.53 | 2.39–65.78 | 2.39 |
| Pike | 22 | 0.0662 | 0.0666 | 0.422% | 15.67 | 2.63–93.34 | 2.39 |
| Putnam | 22 | 0.0413 | 0.0412 | 0.974% | 4.24 | 0.80–22.58 | 2.39 |
| Randolph | 23 | 0.0473 | 0.0479 | 0.467% | 10.12 | 2.08–49.11 | 2.39 |
| Richland | 22 | 0.0445 | 0.0443 | 0.285% | 15.62 | 2.51–97.45 | 2.39 |
| Rock Island | 35 | 0.0343 | 0.0341 | 0.356% | 9.64 | 1.93–48.24 | 2.39 |
| Sangamon | 35 | 0.1437 | 0.1436 | 0.946% | 15.18 | 3.09–74.43 | 2.39 |
| Shelby | 22 | 0.0649 | 0.0652 | 0.588% | 11.04 | 2.24–54.16 | 2.39 |
| St Clair | 35 | 0.0680 | 0.0673 | 0.932% | 7.29 | 1.23–43.30 | 2.39 |
| Stephenson | 30 | 0.0700 | 0.0700 | 0.500% | 14.00 | 2.98–65.64 | 2.39 |
| Tazewell | 35 | 0.0575 | 0.0580 | 0.699% | 8.23 | 1.73–39.11 | 2.39 |
| Union | 17 | 0.0254 | 0.0251 | 0.426% | 5.96 | 0.89–40.09 | 2.39 |
| Vermilion | 31 | 0.0492 | 0.0493 | 0.151% | 32.60 | 6.54–163.16 | 2.39 |
| Wabash | 21 | 0.0342 | 0.0343 | 0.157% | 21.72 | 4.00–118.25 | 2.39 |
| Warren | 22 | 0.0623 | 0.0625 | 0.283% | 22.01 | 3.28–146.95 | 2.39 |
| Washington | 22 | 0.0544 | 0.0548 | 0.650% | 8.38 | 1.20–58.05 | 2.39 |
| Whiteside | 31 | 0.0805 | 0.0809 | 0.436% | 18.47 | 3.44–99.30 | 2.39 |
| Will | 35 | 0.1369 | 0.1384 | 2.139% | 6.40 | 1.06–38.56 | 0.98 |
| Williamson | 30 | 0.0651 | 0.0655 | 0.665% | 9.78 | 1.86–51.31 | 2.39 |
| Winnebago | 35 | 0.2011 | 0.1999 | 0.929% | 21.65 | 3.85–122.27 | 2.39 |
| Woodford | 30 | 0.1351 | 0.1359 | 1.122% | 12.03 | 1.90–76.15 | 2.39 |
