# Parking constraints and neighborhood density: an exploratory check

**Result, December 17, 2026.** The current-law parking model estimates that
about **1,692 of 16,428** homes permitted in 2+ unit buildings outside the
existing transit-law area are in tracts with at least 2,000 households per
square mile. It gives those tracts a 50% chance that parking limits the number
of homes, and every other tract 0%. Both the threshold and 50% are judgments.
These are estimated locations of 2021–2025 permits, not observed project sites.

Replacing the jump with two **illustrative, not calibrated** gradual curves
raises the five-year estimate from 68 to 76 or 91 net permitted homes. Neither
curve establishes that a dense tract has a parking-constrained project. They
are sensitivity cases, not proposed new central estimates.

## Where the model expects apartments

The Census Bureau reports permits by municipality; the model estimates their
location within each municipality from Census address growth and ACS building
type. Tract density is ACS households divided by Census land area. The
state-law footprint is an approximation, allocated by block-group land share,
not a determination of eligibility at an individual address.

| Households per sq mi | Estimated homes in scope | Share | Estimated dropped parking spaces | Share of dropped spaces |
|---|---:|---:|---:|---:|
| 0–499 | 5,759 | 35.1% | 267 | 29.4% |
| 500–999 | 5,040 | 30.7% | 290 | 32.1% |
| 1,000–1,999 | 3,937 | 24.0% | 214 | 23.6% |
| 2,000–3,999 | 1,460 | 8.9% | 105 | 11.6% |
| 4,000+ | 232 | 1.4% | 29 | 3.2% |

Homes are the model's five-year baseline permits in 2–4 and 5+ unit buildings,
weighted by the share outside the transit-law area. Dropped spaces are
**estimated**, using the model's parking response curve; they are not observed
spaces. Numbers are rounded. About 85% of these predicted dropped spaces fall
below the current density threshold, where the model awards them no
room-on-the-lot effect.

## What a gradual assumption changes

Each curve specifies the assumed share of homes in projects where parking
limits the unit count. The current model is effectively **0% below 2,000 and
50% at or above 2,000**. The first alternative rises in a straight line from
0% at zero density to 50% at 2,000, remaining at 50% above that. The second
does the same but reaches 50% at 4,000. These anchor points are chosen to show
the consequences of smoothing; **no observed sites were used to fit them**.

| Assumption | Gain from cheaper building | Gain from room | Net permits | Finished within five years |
|---|---:|---:|---:|---:|
| Current step | 57 | 12 | 68 | 48 |
| Gradual, reaches 50% at 2,000 | 57 | 35 | 91 | 63 |
| Gradual, reaches 50% at 4,000 | 57 | 20 | 76 | 53 |
| Parking never limits homes | 57 | 0 | 57 | 39 |

For example, at 1,000 households per square mile, the current step gives a 0%
share; the gradual-2,000 case gives 25%, and gradual-4,000 gives 12.5%. The
same estimated reduction in parking and lot-area calculation then applies to
that share of the homes. This is a permit-weighted approximation, not the
fraction of projects known to be constrained. Completions use the existing
building-size-specific completion shares. Rows can differ by one due to
rounding. The two ways of adding homes may overlap, so their sum can be high.
Single-family homes remain unchanged at zero by assumption.

The alternatives also allow gains in lower-density tracts; smoothing while
retaining zero below 2,000 would answer a different question. Density alone
cannot establish that any particular amount of land is available or legally
usable for more homes. A dense tract may include a large site, and a
less-dense tract may contain a small one. Household density also depends on
occupancy, land uses, tract boundaries and height, not just lot pressure.

## Can we check this against real sites?

The local CMAP development file has **141 non-senior multifamily components**
of at least 20 homes, with start years from 2015–2025, outside Chicago.
Components need not be distinct projects or completed buildings. Of these, 59
are outside the approximate transit-law area. The current model has a tract
density for 57 of the 59; **15 of the 59 have a positive parking count**.
Zero and missing parking counts are both treated as unknown, since the source
does not define the parking field.

| Tract density | Outside-law CMAP components with density | Homes in those components | Components with parking recorded |
|---|---:|---:|---:|
| 0–499 | 11 | 2,295 | 1 |
| 500–999 | 22 | 3,610 | 7 |
| 1,000–1,999 | 15 | 3,094 | 3 |
| 2,000–3,999 | 7 | 1,397 | 2 |
| 4,000+ | 2 | 591 | 2 |

This checks **coverage**, not whether density predicts a binding constraint.
The CMAP sample is confined to seven northeastern counties, omits projects
under 20 homes and has selective missing parking counts. Its point locations
and estimated legal-area boundary may be imperfect; a tract with no matched
model density is left missing. The existing
[project review](parking_suburban_projects.md) identifies a Schaumburg
project built approximately at its calculated parking minimum, but that does
not show that the minimum limited its number of homes. It did not establish
enough site-level constraint labels to fit a density curve.

**Two preliminary site checks show why this is hard.** A
[2022 report on the proposed Belvedere in Naperville](https://www.nctv17.org/news/new-212-unit-apartment-complex-proposed-for-southwest-naperville/)
describes 212 homes on a roughly 20-acre property, with 9.63 acres to remain a
wetland preserve and creek. The article text was read; it reports a
commission recommendation, not final approval or whether parking limited the
unit count. The preserved land illustrates why total land or neighborhood
density cannot tell us how much room is usable. At The Lofts in Schaumburg,
the village's [approval text](https://schaumburg.novusagenda.com/AgendaPublic/AttachmentViewer.ashx?AttachmentID=36339&ItemID=18056)
was available only as a **search summary**: the page failed to load. That
summary describes a rezoning, planned-unit development and site-plan approval,
but does not reveal the binding constraint. These are illustrative cases,
not a representative or labeled sample.

Existing Microsoft building footprints are imagery-derived, not surveyed
property boundaries. The repository has an
[ADU footprint experiment](../prototypes/adu_uptake_benchmarks/output/footprint_challenge.md)
and a California single-family lot comparison, but those do **not** validate
multifamily site capacity in Illinois. We did not inspect imagery or site
plans for this analysis. A useful next check is to collect a defined sample
of approved apartment site plans, actual contemporaneous zoning and parking
rules, and parking variances inside and outside dense tracts. Record building
and surface-parking layouts, alternative constraints and whether a lower-
parking layout could legally accommodate more homes. Label uncertain cases
unknown; validate separately by building size and geography before fitting
or replacing the current assumption.

## Reproduce and source coverage

Run `Rscript prototypes/parking_il/density_proxy.R` from the repository root
after `run_parking.R` and `download_cmap.R`. It reads the local model output,
CMAP components, the Census 2024 tract boundaries and the existing
transit-law footprint; it writes four ignored CSVs in
`prototypes/parking_il/output/`. Input construction and dependencies are in
the [parking README](../prototypes/parking_il/README.md). Raw data are not
committed. The script checks that its current-step calculation reproduces the
model's room channel.

The CMAP landing page was previously read only through a fetch-tool summary;
its data dictionary does not define the parking field.
Its data-use terms have not been checked. The Census and transit inputs are
inherited from the model; their full source documentation was not reread for
this check. See [parking sources](parking_sources.md) and
[data provenance](DATA_PROVENANCE.md). The Microsoft dataset README was
previously read. No external imagery was newly analyzed.
