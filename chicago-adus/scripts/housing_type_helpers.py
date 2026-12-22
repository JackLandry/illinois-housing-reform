"""Shared address normalization for the ADU housing-type analysis."""

import re

SUFFIXES = {
    "AV": "AVE", "AVENUE": "AVE", "STREET": "ST", "BOULEVARD": "BLVD",
    "BV": "BLVD", "ROAD": "RD", "DRIVE": "DR", "PLACE": "PL", "COURT": "CT",
    "LANE": "LN", "PARKWAY": "PKWY", "PKY": "PKWY", "TERRACE": "TER", "HIGHWAY": "HWY",
    "SAINT": "ST",
    "NORTH": "N", "SOUTH": "S", "EAST": "E", "WEST": "W",
}


def normalize_address(value):
    value = re.sub(r"[.,]", "", (value or "").upper())
    return " ".join(SUFFIXES.get(word, word) for word in value.split())


def application_address(row):
    parts = [row.get(key, "") for key in ("street_number", "street_direction", "street_name")]
    return normalize_address(" ".join(parts)) or normalize_address(row.get("address", ""))


def situs_base(value):
    """Remove apartment/unit text after a recognized street suffix.

    Ignore tokens in the street-name position, e.g. AVENUE F or DR MARTIN
    LUTHER KING. This does not select an individual condo PIN.
    """
    words = normalize_address(value).split()
    suffixes = {"AVE", "BLVD", "ST", "RD", "DR", "PL", "CT", "LN", "PKWY", "TER", "HWY"}
    positions = [i for i, word in enumerate(words) if i >= 3 and word in suffixes]
    if positions:
        return " ".join(words[:positions[-1] + 1])
    if len(words) >= 3 and words[2] == "BROADWAY":
        return " ".join(words[:3])
    return " ".join(words)


def address_search_pattern(value):
    words = value.split()
    if len(words) > 3 and words[-1] in {"AVE", "BLVD", "ST", "RD", "DR", "PL", "CT", "LN", "PKWY", "TER", "HWY"}:
        words.pop()
    # Wildcards broaden retrieval only. Classification still requires an exact
    # normalized base address after apartment suffixes have been removed.
    return " ".join("AV%" if word == "AVE" else "%" if word == "ST" else word for word in words) + "%"


def sql_text(value):
    return "'" + value.replace("'", "''") + "'"


