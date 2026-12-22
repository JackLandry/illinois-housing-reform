"""ARCHIVED / EXPLORATORY downloader for Bay Area zoning comparison files.

Not called by ``scripts/rebuild.sh`` and not a live input to the Illinois model.
Observed input: public Othering & Belonging Institute Bay Area zoning ZIP files
listed through the GitHub contents API. Output: ``data/raw/obi_bay_area_zoning/shapefile/*.zip``.
Run from the repository root: ``python3 scripts/download_obi_zoning.py``.
The existing source note records about 149 MB across 105 ZIP files and cites
Menendian, Gambhir, French & Gailes (2020), *Single-Family Zoning in the San
Francisco Bay Area*. The source repository describes MIT text plus a
noncommercial-use request and attribution; this was not independently checked
against the full source terms for this task. Verify permission before reuse or
redistribution. See ``prototypes/missing_middle/README.md``.
"""
import json
import urllib.request
from pathlib import Path

API = "https://api.github.com/repos/OtheringBelonging/BayAreaZoning/contents/data/shapefile"
OUT = Path(__file__).resolve().parents[1] / "data/raw/obi_bay_area_zoning/shapefile"


def main():
    """Fetch ZIP entries listed by the repository API into the local archive directory; skip complete existing files."""
    OUT.mkdir(parents=True, exist_ok=True)
    with urllib.request.urlopen(API, timeout=60) as r:
        files = [f for f in json.load(r) if f["name"].endswith(".zip")]
    for i, f in enumerate(files, 1):
        dest = OUT / f["name"]
        if dest.exists() and dest.stat().st_size == f["size"]:
            continue
        with urllib.request.urlopen(f["download_url"], timeout=180) as r:
            dest.write_bytes(r.read())
        print(f"{i}/{len(files)} {f['name']} ({f['size']:,} bytes)", flush=True)
    total = sum(p.stat().st_size for p in OUT.glob("*.zip"))
    print(f"done: {len(list(OUT.glob('*.zip')))} files, {total / 1e6:.0f} MB in {OUT}")


if __name__ == "__main__":
    main()
