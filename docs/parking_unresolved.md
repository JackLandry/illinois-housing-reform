# Parking minimums: what is missing and what is unresolved (2026-12-15)

> **Note (2026-12-21).** The model no longer uses a town's parking ratio to set how much parking is built today; it uses 1.25 spaces per renter vehicle ([method](parking_model_explained.md#step-4-estimate-how-much-parking-is-built-today)). Missing ratios and the 1.75 default below therefore do not change results. Only whether a town has ended its minimum matters. The rest of this page records the earlier version.

This lists two gaps in the parking work:

1. Places where we have **no apartment parking minimum**.
2. Projects with **less parking than our minimum** where we do not know why.

**Background.** The parking model estimates how many more homes would be permitted if minimum parking rules ended. It needs each town's rule, in spaces per home. Ours come from a 60-place survey (44 with a numeric ratio) (`prototypes/parking_il/il_municipal_parking_minimums.csv`) built from web search summaries, not from reading the codes. Where a town has no number, the model assumes 1.75. Project parking counts come from the Chicago Metropolitan Agency for Planning (CMAP) [development database](https://cmap.illinois.gov/data/land-use/development-database/). Permit counts are Census Building Permits Survey totals for 2021-2025, in buildings with 5 or more homes.

## 1. Where we have no minimum

Outside Chicago, 18,223 homes were permitted in buildings with 5+ homes. We have a rule for places covering 9,961 (55%). The other 8,262 use the assumed 1.75.

**Update, 2026-12-16.** Rates were found for three towns (next section) and added to the model. We now have rules for 11,726 homes (64%) and lack them for 6,497. The current-law result stays at 69 homes; the high case moves from 221 to 220.

## Rates found after the first write-up

All four rates come from [Zoneomics](https://www.zoneomics.com), a third-party copy of town codes, read by a fetch tool. They have not been checked against the official codes.

| Town | 5+ unit homes | Rule (spaces per home) | Where |
|---|---:|---|---|
| McHenry | 938 | 1.5 | [Table 3, 11-12-4](https://www.zoneomics.com/code/mchenry-IL/chapter_12) |
| Crystal Lake | 507 | 1 studio, 1.5 one-bedroom, 2 for two or more, plus 0.25 guest | [Table 4-200D](https://www.zoneomics.com/code/crystal-lake-IL/chapter_4) |
| Lockport | 320 | 1.25 | [Table 102-1, Sec. 156.102](https://www.zoneomics.com/code/lockport-IL/chapter_5) |
| Skokie | 325 | 1.35 plus 0.15 guest = 1.5, matching the survey | [Sec. 118-218(b)](https://www.zoneomics.com/code/skokie-IL/chapter_12). The table's column headings are garbled; the clearest sentence with this rate applies to the B4 shopping district |

**Aurora** remains a gap: its 1.0 is the [rental licensing](https://www.aurora.il.us/Property-Business/Rental-Properties/Landlord-Resources/Rental-Ordinance) minimum, which points to the zoning ordinance for layout rules.

**Still blocked:** Oswego (the only code text on CMAP's page is a 2022 draft file, not read) and South Elgin (a CMAP-hosted copy was reported, but no link to it was found).

### Surveyed, still no usable number (2,767 homes)

The search found the code section but not the rate.

| Town | 5+ unit homes permitted | Code section to open |
|---|---:|---|
| Oswego | 924 | Appendix B (UDO), Sec. 10 |
| Volo | 300 | Set project by project (planned developments) |
| O'Fallon | 298 | Title XV |
| Elgin | 294 | Title 19, Sec. 19.45.080 |
| North Aurora | 260 | Title 17, Ch. 13 |
| Jerseyville | 248 | Title 11, Sec. 11-13-6-1 |
| Bloomington | 192 | Ch. 44, Sec. 44-1208 |
| Mount Prospect | 159 | Ch. 14, Sec. 14.2207 |
| Urbana (only the one-bedroom rate, 0.7) | 66 | Art. VIII, Table VIII-7 |
| Belleville | 20 | Sec. 162.438 |
| Oak Lawn | 6 | Title 4, Ch. 5 |

Decatur, Orland Park, Berwyn, Hoffman Estates and Elmhurst also lack a number but had no 5+ unit permits in these years. Elmhurst's 2026 rule is entered separately in `assumptions.yml`.

Two other entries have a number that is only partly checked: **Skokie** (1.5, full bedroom schedule not seen; 325 homes) and **Aurora** (1.0, taken from the rental licensing code, not the zoning table; 22 homes).

### Never surveyed (3,730 homes in 80 places)

The count includes unincorporated county areas. The largest:

| Place | 5+ unit homes | Place | 5+ unit homes |
|---|---:|---|---:|
| East St. Louis | 138 | Shiloh | 116 |
| Darien | 136 | Montgomery | 108 |
| Oak Forest | 130 | Huntley | 106 |
| Hampshire | 120 | Pingree Grove | 104 |
| Mahomet | 116 | Addison | 103 |

Five CMAP projects away from transit are in places with no rule: East Dundee, Huntley, Lansing, Mundelein and unincorporated DuPage County. 

## 2. Our minimum is higher than what was built, and we do not know why

"Below" means spaces per home under 95% of our townwide figure. There are 26 such projects without an explanation. Possible reasons are a lower rule for that district or housing type, permission to build less, a wrong survey figure, or a wrong CMAP record. We have **not** confirmed that any of these numbers is what was approved: they are CMAP's parking counts.

Two below-minimum projects are left out because we have an explanation: The Lofts in Schaumburg built its real minimum (our figure was too high), and 680 E. Algonquin in Schaumburg appears to have had its minimum relaxed. See [the suburban projects doc](parking_suburban_projects.md).

### Away from transit (4 projects): these matter most for the scenario

| Town | Project | Homes | Built per home | Our minimum | What we know |
|---|---|---:|---:|---:|---|
| Aurora | Meridian Business Campus | 116 | 0.86 | 1.0 | Planned development; our figure is from the licensing code; no parcel record found |
| Plainfield | Sixteen 30 | 284 | 1.13 | 1.5 | Has attached and detached garages that the count might omit (not checked) |
| Schaumburg | 90 North | 260 | 1.68 | 1.84 | Sources give 368, 384 and 437 spaces; shared parking is a possible reason (not checked) |
| South Elgin | Panton Station | 100 | 1.88 | 2.0 | A rental listing shows "Max of 200", but the page refused access, so we do not know if that counts spaces |

### Set aside: not a fair comparison (4 projects)

| Project | Why |
|---|---|
| River East, St. Charles | Not built: plans stalled after a September 2022 council vote ([Patch](https://patch.com/illinois/stcharles-il/apartment-plans-stalled-after-st-charles-city-council-vote), title and search summary only). The July plan had 42 homes and 60 spaces, but only 36 on the site and 24 along 2nd Avenue ([Daily Herald](https://www.dailyherald.com/business/20220721/revised-apartment-complex-plans-clear-st-charles-plan-commission)) |
| Hope Manor, Joliet | Veterans' supportive housing. A contractor's [48-home project](https://www.henrybros.com/bid/hope-manor-village-joliet/) with a similar name is a **different, newer building**, so its parking does not apply here |
| Grand at Twin Lakes, Palatine | Senior living; Palatine's senior rate not found |
| Oak Trace, Downers Grove | Senior living; the survey records a 0.6 senior rate, well under the 1.03 built |

### Near transit (22 projects, plus 2 senior)

The state law now bars minimums here, so these do not affect the scenario. They do show how far our townwide figures can be from practice. None was looked up.

| Town (our minimum) | Projects: built spaces per home (homes) |
|---|---|
| Evanston (1.375) | Chicago + Main 1.03 (112); 1620 Central 1.15 (47); 1571 Maple 0.12 (101); Link 0.72 (242); Albion 0.70 (273); 1555 Ridge 0.90 (68); Emerson 0.16 (152, senior); Evanston Senior Housing 0.92 (60, senior); Tapestry Station 0.39 (120); 605 Davis 0.19 (419) |
| Downers Grove (2.0) | Burlington Station 1.15 (89); 719 Rogers 1.00 (20) |
| Arlington Heights (1.75) | Parkview 1.33 (45); Hickory-Kensington 0.49 (76) |
| Oak Park (1.0) | Albion 0.78 (265); Porter 0.80 (158) |
| Crystal Lake (2.0) | Enclave 1.33 (48) |
| Clarendon Hills (2.1) | 229 Park Ave 1.00 (42) |
| Des Plaines (2.0) | Graceland 0.94 (33) |
| Glenview (2.0) | Riverforest 1.53 (36) |
| Lombard (1.5) | Elan Yorktown 1.14 (295) |
| Naperville (2.0) | Ellsworth Station 1.77 (39) |
| Niles (2.0) | NoVu 1.50 (180) |
| Wheaton (2.25) | Faywell 1.28 (334) |

Downtown or district rules are a likely reason for several. The survey records a 1.4 downtown rate for Downers Grove, reductions near transit for Oak Park and lower rates in some Wheaton planned developments.

## What to look up first

1. **Oswego's code** (924 homes), the largest remaining gap.
2. **Approval records** for the four unexplained projects away from transit.
3. **Bedroom-based rules.** Our single figure assumes too many two-bedroom homes (see the Schaumburg example). Crystal Lake's rule is of this kind.

Some code websites (American Legal, Municode) refused automated access, so lookups there need a person with a browser or a request to the town.
