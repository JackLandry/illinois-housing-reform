# Illinois fee cut using Census construction data

[Methods and interpretation](../README.md#independent-construction-counts). Each case holds the $25,000 saving, permit baseline and home values fixed. Results are additional units over five years. Other Illinois excludes Cook and the five collar counties.

## Policy estimates

The first two numeric columns show permits net of replacements. The remaining columns use statewide price feedback. Fallback 2 changes only the elasticity in 76 counties without tract estimates. Year five applies completion timing to net permits.

| Source | Specification | Fixed prices | With feedback | Of which Other Illinois | Fallback 2, statewide permits | Year five stock |
|---|---|---:|---:|---:|---:|---:|
| Screened | linear | 12,689 | 12,412 | 7,868 | 11,920 | 9,245 |
| Screened | quadratic | 11,724 | 11,497 | 8,159 | 10,910 | 8,542 |
| ACS screened | linear | 10,054 | 9,881 | 6,070 | 9,994 | 7,353 |
| ACS screened | quadratic | 8,643 | 8,521 | 6,112 | 8,625 | 6,338 |
| ACS all | linear | 9,870 | 9,704 | 5,963 | 9,852 | 7,219 |
| ACS all | quadratic | 8,447 | 8,331 | 5,757 | 8,552 | 6,188 |
| Permits | linear | 12,546 | 12,277 | 7,856 | 11,790 | 9,132 |
| Permits | quadratic | 10,904 | 10,709 | 7,644 | 10,296 | 7,956 |
| Permits, coverage check | linear | 12,286 | 12,028 | 7,604 | 11,625 | 8,945 |
| Permits, coverage check | quadratic | 10,520 | 10,339 | 7,271 | 10,051 | 7,677 |
| Permits, estimation sample | linear | 9,688 | 9,521 | 4,613 | 10,114 | 7,038 |
| Permits, estimation sample | quadratic | 7,131 | 7,044 | 3,915 | 7,877 | 5,201 |

## Elasticities by area

| Source | Area | Initial units | Decade flow | Linear | Quadratic |
|---|---|---:|---:|---:|---:|
| Screened | Collar | 689,060 | 105,922 | 1.132 | 0.474 |
| ACS screened | Collar | 717,954 | 133,700 | 0.883 | 0.319 |
| ACS all | Collar | 932,744 | 185,948 | 0.847 | 0.340 |
| Permits | Collar | 969,231 | 166,788 | 0.982 | 0.395 |
| Permits, coverage check | Collar | 969,231 | 166,788 | 0.982 | 0.395 |
| Permits, estimation sample | Collar | 969,231 | 166,788 | 1.027 | 0.450 |
| Screened | Cook | 1,755,190 | 110,945 | 0.883 | 0.980 |
| ACS screened | Cook | 1,502,232 | 121,021 | 0.803 | 0.731 |
| ACS all | Cook | 1,974,181 | 144,378 | 0.807 | 0.779 |
| Permits | Cook | 2,096,143 | 127,565 | 0.970 | 0.936 |
| Permits, coverage check | Cook | 2,096,143 | 127,565 | 0.970 | 0.936 |
| Permits, estimation sample | Cook | 2,096,143 | 127,565 | 1.112 | 0.905 |
| Screened | Other | 543,742 | 71,294 | 2.396 | 2.469 |
| ACS screened | Other | 576,336 | 91,477 | 1.906 | 1.914 |
| ACS all | Other | 916,016 | 134,014 | 1.876 | 1.815 |
| Permits | Other | 993,903 | 115,487 | 2.393 | 2.332 |
| Permits, coverage check | Other | 966,899 | 113,369 | 2.326 | 2.233 |
| Permits, estimation sample | Other | 212,146 | 30,487 | 1.490 | 1.279 |

## Historical county check

Property and ACS figures cover represented tracts. The last column counts missing property flow tracts excluded from the recorded sum. Permits cover whole counties. Occupied units divided by county stock reflects both coverage and vacancy.

| County | Occupied / county stock | Property records 2001–10 | ACS built 2000–09 | Permits 2001–10 | Missing tracts |
|---|---:|---:|---:|---:|---:|
| Boone County | 94.7% | 4,478 | 4,652 | 3,470 | 0 |
| Champaign County | 93.8% | 2,421 | 12,725 | 11,840 | 0 |
| Christian County | 8.4% | 94 | 83 | 714 | 0 |
| Cook County | 94.2% | 132,697 | 144,378 | 127,565 | 9 |
| DuPage County | 97.0% | 22,921 | 29,265 | 24,619 | 0 |
| Grundy County | 95.1% | 4,072 | 4,868 | 4,249 | 0 |
| Henry County | 94.3% | 754 | 1,238 | 849 | 0 |
| Jo Daviess County | 76.8% | 34 | 929 | 1,404 | 0 |
| Kane County | 96.2% | 29,360 | 37,432 | 36,981 | 1 |
| Kankakee County | 94.0% | 4 | 5,688 | 4,469 | 0 |
| Kendall County | 96.4% | 8,073 | 18,517 | 11,756 | 0 |
| Lake County | 95.7% | 29,341 | 35,713 | 28,199 | 0 |
| McHenry County | 96.5% | 9,998 | 23,441 | 24,846 | 0 |
| McLean County | 94.7% | 1,424 | 10,586 | 9,780 | 0 |
| Macon County | 92.7% | 1,848 | 3,265 | 3,011 | 0 |
| Madison County | 93.6% | 10,437 | 11,534 | 11,256 | 0 |
| Monroe County | 95.6% | 2,651 | 2,680 | 2,439 | 0 |
| Peoria County | 93.0% | 5,362 | 6,608 | 6,052 | 0 |
| Rock Island County | 94.1% | 2,050 | 3,600 | 2,702 | 0 |
| St. Clair County | 92.7% | 12,168 | 16,279 | 14,052 | 1 |
| Sangamon County | 92.1% | 0 | 9,166 | 7,275 | 0 |
| Tazewell County | 95.0% | 5,012 | 5,669 | 5,154 | 0 |
| Vermilion County | 91.9% | 0 | 1,291 | 476 | 0 |
| Will County | 95.5% | 17,097 | 60,097 | 52,143 | 0 |
| Winnebago County | 94.4% | 10,108 | 12,719 | 12,679 | 0 |
| Woodford County | 94.8% | 475 | 1,917 | 1,860 | 0 |
