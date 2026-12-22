# ADU affordability summary

The historical dataset provides `AFF_ADUS` (minimum affordable ADUs). The replacement dataset provides `number_affordable_units_required`; it is mapped to the same `aff_adus` analysis field. These are application requirements, not counts of completed or occupied affordable units.

## Headline
- Applications: 1607 records, 1765 proposed ADUs, 123 required affordable ADUs, 92 projects with a recorded requirement, $20,500 recorded in required fees, 5.7% of records and 7.0% of proposed ADUs
- Issued_historical: 816 records, 907 proposed ADUs, 70 required affordable ADUs, 55 projects with a recorded requirement, no fee field in this source, 6.7% of records and 7.7% of proposed ADUs
- Pre_certified_current: 522 records, 547 proposed ADUs, 21 required affordable ADUs, 16 projects with a recorded requirement, $10,500 recorded in required fees, 3.1% of records and 3.8% of proposed ADUs

## Notes
- Records with a positive recorded affordable-unit requirement are counted as affordable projects.
- The historical application and issued views end in March 2026. The replacement feed uses a different status vocabulary and currently has no rows labeled `Issued`; current `Pre-Certified` records are summarized separately.
- The last historical submission is March 16 and the first current submission is March 31, 2026; the exported sources have no application records for March 17 to 30.
- The current pre-certified subset includes rows whose status begins with `Pre-Certified`, including `Pre-Certified: admin adjust`. It is not added to the historical issued count.
- Fee totals are recorded required amounts; they are not evidence that a fee was paid.
- The replacement feed does not include the historical community-area or ADU-zone fields; those fields remain blank for current records.
