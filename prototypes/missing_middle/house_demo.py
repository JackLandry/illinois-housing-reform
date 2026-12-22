# ARCHIVED / ILLUSTRATIVE — not called by scripts/rebuild.sh; not a canonical model stage.
# Purpose: Small illustrative demonstration of a single-house development case.
# Inputs (observed/estimated/assumed): A caller-supplied description (assumed example input).
# Outputs: Printed/demo output only.
# Pipeline position: none; retained as exploratory research/reproduction code.
# Documentation: README.md; see also prototypes/missing_middle/README.md for the script map.
# Run from repository root: python3 prototypes/missing_middle/house_demo.py (check the map for required prior downloads).

"""Keep likely home demolitions. Portland's feed also includes accessory structures."""
def house_demo(description):
    text = description.fillna("").str.upper()
    first = text.str.extract(r"\b(HOUSE|SFR|RESID|DWELL|DUPLEX|HOME|SINGLE[ -]FAMILY|SFH|SFD|[12][ -]FAMILY|GARAGE|CARPORT|SHED|ACCESSORY|BARN|SHOP)",expand=False)
    return first.notna() & ~first.isin(["GARAGE","CARPORT","SHED","ACCESSORY","BARN","SHOP"])
