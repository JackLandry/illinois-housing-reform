# =====================================================================================================
# transit_map.R -- interactive Leaflet map of the transit areas used by the TOD model
# =====================================================================================================
# PURPOSE: lets a reader see where the "near transit" footprint is (rail 1/2 mile, frequent buses 1/8 mile, extra area from
#   bus-route crossings) and filter it by tract transit commute share. Display only; no model numbers are produced.
# INPUTS: prototypes/parking_demand/output/act_cover_geoms.rds (derived from GTFS, pop_act_coverage.R); app/transit_commute.R
#   (read-only helper that supplies commute shares from ACS B08301); TIGER 2024 tracts, places, roads, counties in
#   data/raw/tiger (downloaded on first run if missing).
# OUTPUT: prototypes/tod_il/output/transit_map.html (self-contained).
# PIPELINE: NOT in stage_transit of scripts/rebuild.sh. Run after pop_act_coverage.R: Rscript prototypes/tod_il/transit_map.R
# Assumptions: the commute-share thresholds come from `transit_thresholds` in app/transit_commute.R; map labels and the
#   simplification tolerances (2, 35, 120 m) are cosmetic.
# =====================================================================================================
# Run from the repository root after pop_act_coverage.R.
library(tidyverse)
source("app/transit_commute.R")
library(sf)
library(leaflet)
library(htmlwidgets)

out <- "prototypes/parking_demand/output"
coverage <- readRDS(file.path(out, "act_cover_geoms.rds"))$strict
base <- coverage$rail_corridor
full <- coverage$with_bus_hubs
extra <- st_difference(full, base)
stopifnot(abs(as.numeric(st_area(full) - st_area(base) - sum(st_area(extra)))) < 1)

display <- function(x) {
  x |>
    st_simplify(dTolerance = 2) |>
    st_cast("POLYGON", warn = FALSE) |>
    st_transform(4326)
}

# Partition coverage once so changing thresholds requires no spatial work in the browser.
tracts <- st_read("/vsizip/data/raw/tiger/tl_2024_17_tract.zip", quiet = TRUE) |>
  select(tract = GEOID) |> left_join(transit_commute(), by = "tract") |>
  st_transform(st_crs(full)) |> st_make_valid() |>
  mutate(band = 0)
for (n in transit_thresholds) {
  pass <- with(tracts, commuters > 0 & riders * 100 > n * commuters)
  tracts$band[which(pass)] <- n
}
zones <- tracts |> filter(band > 0) |> group_by(band) |> summarise(.groups = "drop")
stopifnot(nrow(zones) == length(transit_thresholds))
partition <- function(shape, key, color) {
  parts <- st_intersection(st_geometry(zones), shape)
  bands <- zones$band[attr(parts, "idx")[, 1]]
  pieces <- c(list(st_difference(shape, st_union(parts))), lapply(seq_along(parts), function(i) parts[i]))
  tibble(group = paste0(key, c(0, bands)), band = c(0, bands), crossing = key == "extra",
         color = color, km2 = map_dbl(pieces, ~sum(as.numeric(st_area(.x))) / 1e6),
         polygons = map(pieces, display))
}
layers <- bind_rows(partition(base, "base", "#007781"), partition(extra, "extra", "#c45508"))
stopifnot(abs(sum(layers$km2) - as.numeric(st_area(full))/1e6) < .001)
options_html <- paste0('<option value="', transit_thresholds, '">Above ', transit_thresholds, '%</option>', collapse = "")

panel <- sprintf('
<div style="width:min(285px,70vw);max-height:65vh;overflow:auto;padding:14px;background:white;border-radius:7px;
box-shadow:0 1px 7px #0003;color:#183149;font:14px/1.45 system-ui">
<strong style="font-size:18px">Transit upzoning in Illinois</strong>
<select aria-label="Zoom to region" style="display:block;width:100%%;margin:12px 0;padding:6px;font:inherit">
<option value="41.86,-87.79,10">Chicago area</option>
<option value="state">All Illinois</option>
<option value="42.27,-89.09,12">Rockford</option>
<option value="40.69,-89.59,12">Peoria</option>
<option value="40.49,-88.98,12">Bloomington–Normal</option>
<option value="40.11,-88.23,12">Champaign–Urbana</option>
<option value="39.8,-89.65,12">Springfield</option>
<option value="38.60,-90.04,11">Metro East</option>
</select>
<label><input type="checkbox" class="crossings" checked> Include frequent bus crossings</label>
<label style="display:block;margin-top:10px">Transit commute share in tract
<select class="commute" style="display:block;width:100%%;padding:6px;font:inherit">
<option value="0">No minimum</option>%s</select></label>
<output style="display:block;font-weight:700;margin:12px 0" aria-live="polite"></output>
<b style="color:#006b75">■ Stations and frequent buses</b><br>
½ mile from stations or ⅛ mile from frequent bus corridors.
<div class="extra-key" style="margin-top:8px"><b style="color:#aa4800">■ Added by bus crossings</b><br>
Extra area within ½ mile of qualifying crossings.</div>
<details style="margin-top:10px"><summary style="cursor:pointer">How to read the map</summary>
The commute filter keeps only areas in tracts above the selected share of commuters using public transit. Workers at home are excluded (2020–2024 ACS B08301). Distances are straight-line estimates. Shading shows the transit criteria before housing and zoning checks. It does not establish legal eligibility or predict construction.</details></div>', options_html)

# Geography
# Embed Census geography so file:// previews never request map tiles.
# Keep the basemap continuous around Illinois, including across Lake Michigan.
region <- st_bbox(c(xmin = -93, ymin = 36, xmax = -85.6, ymax = 43.6), crs = st_crs(4269))
regional_layer <- function(layer) {
  purrr::map(c("17", "18", "19", "21", "26", "29", "55"), function(state) {
    filename <- paste0("tl_2024_", state, "_", tolower(layer), ".zip")
    path <- file.path("data/raw/tiger", filename)
    if (!file.exists(path)) {
      url <- paste0("https://www2.census.gov/geo/tiger/TIGER2024/", layer, "/", filename)
      download.file(url, path, mode = "wb")
    }
    st_read(paste0("/vsizip/", normalizePath(path)), quiet = TRUE,
            wkt_filter = st_as_text(st_as_sfc(region)))
  }) |> dplyr::bind_rows()
}
places <- regional_layer("PLACE") |>
  st_drop_geometry() |>
  dplyr::arrange(desc(ALAND)) |>
  dplyr::transmute(state = STATEFP, name = NAME, lat = as.numeric(INTPTLAT), lon = as.numeric(INTPTLON))
roads <- regional_layer("PRISECROADS") |>
  st_transform(5070) |>
  st_simplify(dTolerance = 35) |>
  st_transform(4326)

path <- "data/raw/tiger/cb_2024_us_county_500k.zip"
if (!file.exists(path)) {
  download.file(paste0("https://www2.census.gov/geo/tiger/GENZ2024/shp/", basename(path)),
                path, mode = "wb")
}
counties <- st_read(paste0("/vsizip/", normalizePath(path)), quiet = TRUE,
                    wkt_filter = "POLYGON((-108 27,-70 27,-70 49,-108 49,-108 27))") |>
  st_transform(5070) |>
  st_simplify(dTolerance = 120) |>
  st_transform(4326)

map <- leaflet(options = leafletOptions(preferCanvas = TRUE)) |>
  addPolygons(data = counties, fillColor = ~ifelse(STATEFP == "17", "#faf8f2", "#f2f1eb"), fillOpacity = 1, color = "#d9dedf", weight = 1, options = pathOptions(interactive = FALSE)) |>
  addPolylines(data = roads, color = "#aeaa9e", weight = 1, opacity = .32, group = "Major roads", label = ~FULLNAME) |>
  groupOptions("Major roads", zoomLevels = 9:20)
for (i in seq_len(nrow(layers))) {
  map <- addPolygons(map, data = layers$polygons[[i]], color = layers$color[i],
    weight = 0, stroke = FALSE, fillOpacity = .48, group = layers$group[i],
    options = pathOptions(interactive = FALSE))
}
map <- map |>
  setView(-87.79, 41.86, 10) |>
  addScaleBar(position = "bottomleft") |>
  addControl(panel, position = "topleft", className = "transit-info") |>
  onRender("function(el, x, data) {
    const map = this, panel = el.querySelector('.transit-info');
    el.style.background = '#dee8eb';
    map.attributionControl.addAttribution('U.S. Census Bureau · TIGER/Line 2024, boundaries 2024');
    const places = HTMLWidgets.dataframeToD3(data.places);
    const layers = HTMLWidgets.dataframeToD3(data.layers);
    const crossings = panel.querySelector('.crossings'), commute = panel.querySelector('.commute');
    function refresh() {
      let area = 0;
      for (const layer of layers) {
        const group = map.layerManager.getLayerGroup(layer.group);
        const visible = layer.band >= Number(commute.value) && (!layer.crossing || crossings.checked);
        if (visible) { group.addTo(map); area += layer.km2; }
        else map.removeLayer(group);
      }
      panel.querySelector('.extra-key').hidden = !crossings.checked;
      panel.querySelector('output').textContent = area.toLocaleString('en-US', {maximumFractionDigits:1}) + ' km² statewide';
      drawNames();
    }
    crossings.onchange = commute.onchange = refresh;
    const labels = L.layerGroup().addTo(map);
    function drawNames() {
      labels.clearLayers();
      const occupied = [], size = map.getSize();
      const zoom = map.getZoom();
      const bounds = el.getBoundingClientRect(), card = panel.getBoundingClientRect();
      const spacing = zoom <= 8 ? 70 : zoom >= 12 ? 115 : 175;
      const major = new Set(['Chicago','Rockford','Peoria','Springfield','Champaign','Bloomington','Decatur','Quincy','Carbondale','Belleville','Moline']);
      places.forEach(function(place) {
        if (zoom <= 8) {
          const nearby = {29: ['St. Louis'], 55: ['Milwaukee','Madison'], 18: ['Indianapolis','South Bend','Evansville'], 21: ['Louisville'], 19: ['Des Moines']};
          if (place.state === '17' ? !major.has(place.name) : !(nearby[place.state] || []).includes(place.name)) return;
        }
        const ll = [place.lat, place.lon], p = map.latLngToContainerPoint(ll);
        const w = place.name.length * 3.8 + 7;
        if (p.x < w || p.y < 15 || p.x > size.x-w || p.y > size.y-30) return;
        if (p.x-w < card.right-bounds.left+12 && p.y < card.bottom-bounds.top+15) return;
        if (occupied.some(b => Math.hypot((b.x-p.x)/Math.max(spacing,b.w+w), (b.y-p.y)/(spacing*.7)) < 1)) return;
        occupied.push({x:p.x,y:p.y,w:w});
        const span = document.createElement('span');
        span.textContent = place.name;
        span.style.cssText = 'display:block;text-align:center;white-space:nowrap;font:600 12px/18px system-ui;color:#485866;text-shadow:0 0 3px white,0 0 3px white,0 0 3px white;pointer-events:none';
        L.marker(ll,{interactive:false,keyboard:false,icon:L.divIcon({
          className:'city-name',html:span.outerHTML,iconSize:[2*w,18]
        })}).addTo(labels);
      });
    }
    map.on('moveend resize',drawNames);
    refresh();
    L.DomEvent.disableClickPropagation(panel);
    L.DomEvent.disableScrollPropagation(panel);
    panel.querySelector('select').onchange = function() {
      if (this.value === 'state') {
        map.fitBounds([[36.95,-91.55],[42.55,-87.45]], {
          paddingTopLeft: el.clientWidth > 700 ? [320,10] : [0,285]
        });
      } else {
        const [lat,lon,z] = this.value.split(',').map(Number);
        map.setView([lat,lon],z);
      }
    };
  }", data = list(places = places, layers = select(layers, group, band, crossing, km2)))

saveWidget(map, "prototypes/tod_il/output/transit_map.html", title = "Illinois transit areas")
