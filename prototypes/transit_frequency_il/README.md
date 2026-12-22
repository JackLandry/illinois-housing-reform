# Illinois peak transit frequency from GTFS

Peak-hour transit frequency for every Illinois transit stop and 2020 census block group, computed from current GTFS schedules. It replaces EPA Smart Location Database (SLD) v3 `D4C` as the transit-density input for the Transit-Oriented Density and parking scenarios. The SLD is a 2020 snapshot with no usable data for 88 of 102 counties; see [`docs/DEFERRED.md`](../../docs/DEFERRED.md).

## Run

```bash
python scripts/download_data.py gtfs_il tiger_bg_il sld
```

```bash
Rscript prototypes/transit_frequency_il/build_frequency.R
```

The build takes about 30 seconds. It uses the tidyverse (dplyr, tidyr, readr, purrr, stringr) and `sf`. Results and the validation are in [`output/summary.md`](output/summary.md).

## Reproduce and preserve a feed snapshot

By default the build selects the latest dated folder under `data/raw/gtfs/`. To reproduce a prior run, select that exact folder instead:

```bash
GTFS_DIR=data/raw/gtfs/2026-11-11 Rscript prototypes/transit_frequency_il/build_frequency.R
python scripts/archive_gtfs_snapshot.py
```

The generated `feeds_used.csv` records the selected file path, service date, stale-feed
flag and SHA-256 for each agency. The tracked `output/summary.md` includes the same file
names and checksums. The archive command bundles only those selected GTFS ZIPs with a
`manifest.json` recording their checksums, reference date, repository HEAD and whether
the working tree was dirty. The archive is written under `data/raw/gtfs_snapshots/` and
is gitignored with the other raw data. To restore it, extract it under
`data/raw/gtfs/<snapshot-id>/` and point `GTFS_DIR` at the extracted `feeds/` subfolder.
Keep the archive with the code revision if you need to reproduce the same inputs later.
Do not commit or redistribute raw feeds unless their individual terms permit it.

For example, to restore the `2026-11-11.zip` archive:

```bash
mkdir -p data/raw/gtfs/2026-11-11
unzip -q data/raw/gtfs_snapshots/2026-11-11.zip -d data/raw/gtfs/2026-11-11
GTFS_DIR=data/raw/gtfs/2026-11-11/feeds Rscript prototypes/transit_frequency_il/build_frequency.R
```

## Feeds

- **Coverage:** 26 agencies, listed in `GTFS_IL` in `scripts/download_data.py`. That is every Illinois fixed-route system with a public feed, plus border systems (Metro St. Louis, Quad Cities Iowa side, Dubuque, Beloit, Gary, South Shore Line) whose stops can fall within ¼ mile of Illinois.
- **Sources:** each agency's own URL (from the NTD 2023 GTFS weblinks) and the Mobility Database's hosted copy are both downloaded into `data/raw/gtfs/<download date>/`. The build uses whichever copy runs the most trips on the reference date.
- **Stale feeds:** where no copy has service on the reference date, the build checks the 160 Wednesdays closest to the reference date and uses the nearest with at least 90% of the maximum Wednesday service in that window. It flags the result as stale:
  - Rockford: current feed (rmtd.org) ends 2026-10-10; used at its fall pattern
  - Madison County Transit: current feed (nextmctbus.org) has no service on the reference date; used at a typical Wednesday
  - Amtrak: feed starts 2026-12-13
  - Quad Cities MetroLINK (Metro QC): no longer stale when the current file is present. The agency site blocks scripted downloads, so fetch it by hand into `data/raw/gtfs/<date>/metroqc__direct0.zip`; without it the build falls back to a copy that ends June 2026 and downstate coverage is lower
  - Macomb: current feed (api.transloc.com/gtfs/wiu.zip) ends 2026-08-31, probably an academic-year campus shuttle
  - South Central IL MTD: refreshed 2026-12-14 (SCT-GTFS.zip, valid 2026-11-02 to 2027-12-31); no longer stale
- **No public feed:** none known. Quincy, Danville and Kankakee feeds were found 2026-12-14 (rapid.nationalrtap.org and danvillemasstransit.tripshot.com) and are included. `no_feed_county` is now always false. Amtrak is included in the Act footprint.
- **Shawnee MTD:** its feed has a single trip, so it adds nothing.

## Method

**Reference day:** Wednesday 2026-11-18. **Windows:** AM 6–9 am and PM 4–7 pm (the PM window is the SLD's). Trips per hour = distinct trips in the window ÷ hours.

**Cleaning** ([`gtfs_clean.R`](gtfs_clean.R)):
1. Find the active services on the date from `calendar.txt` and `calendar_dates.txt`.
2. Expand `frequencies.txt` into individual trips. Every current Illinois feed has an empty one, but the code handles it.
3. Fill stops with no scheduled time by linear interpolation along `shape_dist_traveled`, or along stop order when the distance is missing. This matters for DeKalb and Macomb, where about 70% of stop times are untimed.
4. Drop drop-off-only stops.
5. Roll platforms up to their parent station.

## Outputs (`output/`, CSVs gitignored)

| File | Unit | Key columns |
|---|---|---|
| `il_stop_route_peak.csv` | station × route × direction | `am_tph`, `pm_tph` (window averages), `tph_h6`-`tph_h8` and `tph_h15`-`tph_h18` (trips in each clock hour), `route_type`, `rail`. This is the input for a "major transit stop" headway rule, including the People Over Parking Act's any-peak-hour test. |
| `il_stop_peak.csv` | station | `am_tph_all` / `pm_tph_all` (all routes), `am_tph_best` / `pm_tph_best` (best single route-direction), `n_routes`, `rail`, `near_il` |
| `il_stop_service.csv` | station × route type | All-day rail stops on the selected feed date, including drop-off-only stops; used for rail hubs. |
| `il_bg2020_transit.csv` | 2020 block group | See below. |
| `il_bg2010_transit_vs_sld.csv` | 2010 block group | The same measures plus SLD `D4C` and population, for validation. |
| `feeds_used.csv` | agency | Copy used, date, stale flag, trip counts, share of times interpolated. |

Block-group columns. All count stops within ¼ mile (402 m) of the block-group boundary, which is the SLD's buffer:
- `d4c_route_maxdir`: PM trips per hour, counting each route once at its busier direction. This is the SLD-comparable measure.
- `d4c_gtfs`: PM trips per hour, all trips in both directions.
- `am_trips_ph`: AM trips per hour, all trips.
- `best_route_pm_tph` / `best_route_am_tph`: frequency of the best single route-direction at any nearby stop.
- `n_stops_qtr`: number of nearby stops.
- `rail_qtr`: a rail stop is nearby.
- `no_feed_county`: the county has a fixed-route system with no public feed.

## Validation against SLD D4C

The comparison uses 5,169 2010 block groups where both the SLD and GTFS show service.
- **Agreement:** log correlation 0.95 for both measures.
- **`d4c_gtfs`:** runs about 1.9× the SLD.
- **`d4c_route_maxdir`:** median ratio 1.00; the middle half of block groups falls between 0.91 and 1.28.

So the SLD's D4C effectively counts each route in one direction. The remaining spread mixes small definition differences with real service changes since 2020. Peoria agrees least (log correlation 0.30), consistent with its route network having changed since 2020.

## Caveats

- **One weekday schedule.** Planned service, not delivered service, and no weekend service.
- **Ferry service** is excluded from the parking-law footprint, despite the law including qualifying ferry terminals. Ferry events are excluded from the bus-frequency measures.
- **Stale feeds** (listed above) describe service at their own dates. Stale now: Amtrak, Macomb, Madison County Transit and Rockford. Replace them when the agencies publish current feeds.
- **Buffers use straight-line distance**, on 1:500k cartographic block groups clipped to shoreline. The SLD does the same.
- **Border systems** count only where their stops fall within ¼ mile of an Illinois block group.
