#!/usr/bin/env python3
"""Bundle the exact GTFS files selected by the transit-frequency build."""
import argparse
import csv
import datetime as dt
import hashlib
import json
import subprocess
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FEEDS_USED = ROOT / "prototypes/transit_frequency_il/output/feeds_used.csv"
ARCHIVE_ROOT = ROOT / "data/raw/gtfs_snapshots"


def sha256_file(path):
    digest = hashlib.sha256()
    with path.open("rb") as source:
        for chunk in iter(lambda: source.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--snapshot-id",
        help="Archive name (defaults to the dated GTFS source directory name).",
    )
    args = parser.parse_args()

    if not FEEDS_USED.is_file():
        raise SystemExit(
            "Missing feeds_used.csv; run prototypes/transit_frequency_il/build_frequency.R first."
        )

    with FEEDS_USED.open(newline="", encoding="utf-8") as source:
        feeds = list(csv.DictReader(source))
    if not feeds or not {"feed_path", "sha256", "agency"} <= feeds[0].keys():
        raise SystemExit("feeds_used.csv lacks feed paths or SHA-256 checksums; rebuild it first.")

    snapshot_id = args.snapshot_id or Path(feeds[0]["feed_path"]).parent.name
    if not snapshot_id or Path(snapshot_id).name != snapshot_id:
        raise SystemExit("--snapshot-id must be a single filename component.")
    archive_path = ARCHIVE_ROOT / f"{snapshot_id}.zip"
    if archive_path.exists():
        raise SystemExit(f"Archive already exists: {archive_path.relative_to(ROOT)}")

    entries = []
    for row in feeds:
        relative_path = Path(row["feed_path"])
        if relative_path.is_absolute() or ".." in relative_path.parts:
            raise SystemExit(f"Invalid feed path in feeds_used.csv: {row['feed_path']}")
        source_path = ROOT / relative_path
        if not source_path.is_file():
            raise SystemExit(f"Missing selected GTFS feed: {row['feed_path']}")
        actual_hash = sha256_file(source_path)
        if actual_hash != row["sha256"]:
            raise SystemExit(f"SHA-256 mismatch for {row['feed_path']}; rebuild the feed outputs.")
        entries.append({
            "agency": row["agency"],
            "source_path": relative_path.as_posix(),
            "archive_path": f"feeds/{source_path.name}",
            "sha256": actual_hash,
            "service_date": row.get("date_used", ""),
            "stale": row.get("stale", ""),
        })

    try:
        commit = subprocess.run(
            ["git", "rev-parse", "HEAD"],
            cwd=ROOT, check=True, capture_output=True, text=True,
        ).stdout.strip()
        dirty = bool(subprocess.run(
            ["git", "status", "--porcelain"],
            cwd=ROOT, check=True, capture_output=True, text=True,
        ).stdout.strip())
    except (OSError, subprocess.CalledProcessError):
        commit = None
        dirty = None
    manifest = {
        "snapshot_id": snapshot_id,
        "created_utc": dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds"),
        "reference_date": feeds[0].get("reference_date", ""),
        "git_head": commit,
        "git_worktree_dirty": dirty,
        "feeds": entries,
    }

    ARCHIVE_ROOT.mkdir(parents=True, exist_ok=True)
    temporary = archive_path.with_suffix(".zip.tmp")
    try:
        with zipfile.ZipFile(temporary, "w", compression=zipfile.ZIP_STORED) as archive:
            for entry in entries:
                archive.write(ROOT / entry["source_path"], entry["archive_path"])
            archive.writestr("manifest.json", json.dumps(manifest, indent=2) + "\n")
        temporary.replace(archive_path)
    finally:
        temporary.unlink(missing_ok=True)
    print(f"Archived {len(entries)} selected GTFS feeds to {archive_path.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
