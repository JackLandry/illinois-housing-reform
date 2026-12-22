# Disclosures

**Updated December 21, 2026.** Some license, data-terms and code-similarity
checks were not done. [What was not checked](#what-was-not-checked) lists them. This
document distinguishes the offline app snapshot from the code and services
used to rebuild its estimates. See [data provenance](DATA_PROVENANCE.md) for
dataset-level sources, processing and unresolved terms.

# What Was Not Checked

These checks were not completed before submission. Anyone who plans to reuse or
redistribute the code or data should do them first.

| Check | What was done | What was not done |
|---|---|---|
| **Data terms** | License, name and attribution fields were read in the metadata of the main open-data portals ([results](DATA_PROVENANCE.md#license-metadata-check-december-21-2026)). | The terms of use themselves were not read. Chicago's zoning, permit and ADU datasets point to "See Terms of Use". Most Cook County Assessor datasets and the Tacoma, Boise, Wake County, Raleigh, Minneapolis, Bend, CMAP and RTA layers list no license. Terms were also not established for the transit agencies' GTFS feeds, Chicago's City Clerk API, PTAXSIM, the DuPage and Kane County layers, and the Durham and Portland services. |
| **Property-level extracts in the repository** | Small extracts are committed so the analysis can run: Chicago permit addresses, coordinates and parcel numbers near rail stations, and addresses and sponsors of tax-credit housing projects. All come from public sources. | Permission to redistribute them was not confirmed, and no privacy review of their fields was done. |
| **Code similarity** | The participant reports no known copied code beyond the starter template. | No code-similarity scan was run. AI-generated code could match third-party code without our knowing. |
| **AI providers' terms** | The output-ownership sections of the public terms were read ([details](#ai-assisted-code-generation)). | The agreements for the accounts and products actually used were not checked. |
| **Dependency licenses** | License fields were read from package metadata, and the R exception is explained [below](#r-packages-and-the-dependency-license-rule). | The license texts were not read, and the organizers have not confirmed our reading of the rule. |
| **AI-written code and comments** | Automated tests cover the core calculations. | Not every generated script was reviewed line by line by a person. |

# AI-Assisted Code Generation

The participant reports material use of **Claude Code (Anthropic), Codex
(OpenAI), and Gemini (Google)** for essentially all code production and
building the product, as well as some discussion of ideas. GitHub Copilot
was also used for repository work, including documentation and setup changes.
The participant directed and orchestrated implementation. The team remains
responsible for understanding, checking, testing and securing the work.

AI tools also helped draft and edit the written deliverables: the slide deck,
the Policy Scenario Comparison, the Model & Assumptions Overview, the demo
video script, the README and the other documentation.

On December 21, 2026, GitHub Copilot updated the ADU pooled-model timing panel
to assign Tacoma permits to five policy-anniversary years beginning May 1,
2019, added Tacoma's first and second policy-year observations to the pooled
fit, and regenerated the statewide scenario output. This is a material change
to model logic and estimates. It uses existing permit extracts, code and R
dependencies; no external code, pretrained model, hosted service or new
dependency was added. The ordinance effective date came from an official-source
search excerpt. The app was refreshed to
match later the same day.

On December 20, 2026, GitHub Copilot also added `acs_attached_detached.R`, `pilot_lincoln_valley.R` and a web-research pass for the Missing Middle subdivision shortlist. The research drew mostly on search snippets, and builder and listing pages were not verified; ACS microdata and the Kane parcel layer are public.

On December 20, 2026, GitHub Copilot corrected the Missing Middle ACS
comparison's PUMA geography, added explicit year-built controls and
area-resampling diagnostics, and updated the aggregate report. This is an
exploratory owner-reported-value comparison, not a duplex sale-price estimate.
It uses existing Census PUMS and TIGER/Line files and existing R dependencies;
no external code, service or dependency was added.

On December 20, 2026, GitHub Copilot added an exploratory Lincoln Valley
parcel/footprint overlay that queries two public Kane County ArcGIS services
and keeps parcel-level records in ignored local caches; only aggregate counts
are published. The County describes its GIS data as informational and “as is,”
and no explicit downstream reuse license was found. No new dependency or app
service was added.

On December 20, 2026, GitHub Copilot also added `collar_duplex.R`, which links DuPage and Kane duplex-labeled parcels to MyDec sales. It uses existing R packages and public county ArcGIS services only. Its county web sources were search summaries, and county data terms are unverified.

On December 21, 2026, Claude Code reviewed the submission documents against the
model outputs, corrected stale figures and descriptions, wrote the Missing
Middle method section of the Model & Assumptions Overview, drafted the slide deck and demo script,
and added JavaScript
to the CodeQL workflow and Python packages to Dependabot. It changed no model
calculation or estimate.
It later repaired document links, committed the small aggregate tables they point
to, and rewrote the open notes in this document as statements of what was not checked.

These are development aids, not services the offline app calls. The team's
December 19 household-vehicle parking exploration used GitHub Copilot to add
an R sensitivity script and focused checks under `states/`. It uses existing
public Census tables and existing R dependencies; no external code, hosted
service or new dependency was added. Vehicle-gap cuts and constrained-builder
shares are exploratory assumptions, not calibrated reform effects.

On December 20, GitHub Copilot extended that exploration to the native Illinois
parking inputs, using the shared large-building-only cohort logic and adding
a focused native-model check. It uses the same public Census tables and existing
R dependencies, adds no service or external code, and does not change the
central model or app. Vehicle targets and constrained-builder shares remain
explicit assumptions rather than measured reform effects.

On December 20, 2026, GitHub Copilot added an optional state-specific parameter
override, localized selected Indiana fee-model inputs from ACS 2020-24 data and
a published Indianapolis cap-rate forecast, and used Indiana's estimated
supply elasticity in the parking model. The fee calculation reuses the existing
capitalization method; no external code, service or dependency was added.
Census data are public domain. The Berkadia report's reuse terms were not checked; only the cited figure is used and the report
itself is not included.

GitHub Copilot subsequently updated the Indiana fee model to use county ACS
medians for homes and rents in newer buildings where those estimates are
available, retaining the statewide ACS premium as a disclosed fallback. This
adapts existing Illinois fee mechanics and uses public-domain Census data; no
third-party code, pretrained model, hosted service or dependency was added. The
ACS survey estimates
are not transaction-level project values.

On December 21, 2026, Claude Code moved the Indiana ADU estimate to the same
305-market model the Illinois estimate uses, repaired a state test and added the
state tests to CI. It also corrected the description of Indiana's 2026 housing law
from a third-party copy of the enrolled act. No
external code, service or dependency was added.
Later that day Claude Code added a sale-price sensitivity to the portable
Missing Middle model, filled in the Indiana summary table and updated the
Indiana slide. No external code, service or dependency was added.

On December 20, 2026, GitHub Copilot added an exploratory Cook County sales
inventory, assessor-linkage script, local verification queue, all-cohort
permit-keyword scan, and focused tests for the Missing Middle data plan. It
uses existing R packages and public portal APIs; no external code, hosted
service, or dependency was added. It does not change the headline model or app,
and it reports no duplex-side price comparison: the current screen has no
suburban Cook in-window sale candidates from permit-keyword PINs, and building
form, sold-unit scope and floor-area scope remain unverified. The keyword scan
is a lead-generation rule, not a housing classification or model.

On December 20, 2026, GitHub Copilot added
`pilot_lincoln_valley_candidate_sales.R` and focused tests to reproduce the
Lincoln Valley sale-to-footprint screening locally. It reads previously
downloaded MyDec sales and cached Kane County parcel and footprint records; no
new dependency or external service was added. The 14 two-parcel candidates are
leads only, not verified duplex-side sales. Kane County reuse terms
were not established.

The team's
December 19 adjustable-fee implementation used GitHub Copilot to export
fee-specific R scenarios and connect the inline starting-fee and percentage-cut controls, revenue arithmetic and
focused checks. It adds no external service or dependency.

On December 19, 2026, GitHub Copilot also added code documentation across
the model folders (script headers, section comments, named constants and
folder READMEs) and converted the cost-gap screen from Python to R. The
documentation edits were meant not to change any number; the R conversion
reproduces the Python output within rounding (largest relative difference
2e-4). Each script's comments describe what it does as read by the assistant,
and a person has not reviewed all of them. Comments say "source not documented"
where the origin of an assumption could not be found.

The team's specific product plans and applicable agreements have not all been checked.
On December 16, 2026, the output-ownership sections of the following public
terms were read, not as complete legal reviews:

- [GitHub's product terms](https://docs.github.com/en/site-policy/github-terms/github-terms-for-additional-products-and-features#github-copilot)
  identify different Copilot agreements depending on the account.
- [Anthropic's consumer terms, section 4](https://www.anthropic.com/legal/consumer-terms),
  and [commercial terms, section B](https://www.anthropic.com/legal/commercial-terms),
  address rights in output subject to their respective terms.
- [OpenAI's individual terms, Content](https://openai.com/policies/terms-of-use/),
  address ownership as between the user and OpenAI; its
  [service terms, section 4](https://openai.com/policies/service-terms/),
  warn that generated code may be subject to third-party licenses.
- [Google's Gemini API additional terms, Use of Generated Content](https://ai.google.dev/gemini-api/terms),
  say Google does not claim ownership of generated content and note possible
  attribution obligations. Whether those terms govern the Gemini product used
  for this project has not been established.

These passages do not establish that every generated fragment is free of
third-party rights or that every account permits the intended release.
The agreements for the products actually used were not checked, and generated
code was not reviewed for third-party matches. An output-ownership clause alone is not
proof that all output can be relicensed or that it is copyrightable.

GitHub Copilot also implemented the standalone R workflow for the Illinois
Missing Middle statewide scenario in
`prototypes/missing_middle/statewide/`. The logic uses existing committed
aggregate inputs and the repository's shared completion-timing helper; it adds
no external code, dependency, hosted service or app input. The workflow and
its outputs are exploratory and conditional. The underlying public source
records and reuse terms were not independently re-verified.

During the results refresh, GitHub Copilot added Missing Middle to the shared outcome and market-environment scripts (`prototypes/outcomes_il/outcomes.R`, `prototypes/market_environment/apply_market.R`, `results_table.R`) and refreshed the related documents. It added no external code, dependency, hosted service or pretrained model. Market scaling of Missing Middle by the single-family multiplier is an analyst assumption.

GitHub Copilot subsequently added an assumed five-year builder-uptake ramp for
planned-site Missing Middle switches, kept separate from and multiplied by the
existing policy-rollout schedule. The update changes analytical model code,
tests, outputs and documentation, but adds no external code, dependency,
hosted service, pretrained model or new source data. It does not model
competitive land-price feedback; modeled land costs remain fixed. Existing
source records and reuse terms have not been independently re-verified in
full.

OpenAI Codex implemented the profit maximization, return-on-capital and cost diagnostics. It also revised the statewide workflow and implemented the simplified
planned-site calculation, its ACS and sales aggregation, tests and documentation.
It used existing local inputs and added no hosted service or package dependency.

# Pretrained Models, Weights, and Embeddings

| Model / asset | Source | License / terms | Restrictions |
|---|---|---|---|
| No external pretrained models, weights or embeddings reported | Participant inventory | Not applicable | None identified for this category |

The participant reports no pretrained models or paid APIs incorporated in the
submitted tool or model pipeline. The ADU statistical model is fitted for this
project from city data; its fitted results are not an externally pretrained
model. The offline app displays previously calculated results and does not
invoke an AI model.

The **exploratory**, non-headline Microsoft building-footprints dataset consists
of machine-generated outlines from an external model. The project uses the
published dataset, not model weights or an inference service; see
[its provenance entry](DATA_PROVENANCE.md#other-national).

# External APIs and Hosted Services

The committed app runs locally without a hosted API, network access or an AI
subscription. Rebuilding the analyses is different: code retrieves public
data from external services, including the following. They are subject to
availability, changing records, rate limits and provider-specific terms.
Availability at the time of development is not a guarantee of continued free
access. Specific source versions, links and unresolved data terms are listed
in [data provenance](DATA_PROVENANCE.md).

| Service | Role | Access and what was not checked |
|---|---|---|
| Census, FHFA, BLS, USGS, FRED and other federal sources | Surveys, prices, geography, land cover and time series | Public downloads or endpoints; terms were not checked source by source, including for any non-federal material. |
| Illinois, Chicago and Cook County open-data portals; Chicago City Clerk API | Transfers, permits, zoning and assessor data | Public endpoints used in analysis; dataset and portal terms, redistribution rights and long-term access were not confirmed. Some records identify properties. |
| Municipal ArcGIS and PortlandMaps services | ADU permits, zoning and related records | Public services in Raleigh, Durham, Portland, Minneapolis, Bend and comparison cities; terms were not established for several of them, and old versions may not stay available. |
| Transit agencies and Mobility Database | GTFS feeds for transit coverage | Terms differ by agency and were not checked feed by feed; current feeds may not reproduce the saved vintage. |
| GitHub and GitHub Actions | Repository and development/CI workflows, not the offline app | Availability and service terms apply; GitHub is not needed to run a downloaded app snapshot. |

No separate paid data service was reported by the participant. The
ordered rebuild (`scripts/rebuild.sh`) needs no file saved by hand, and some
inputs are committed as frozen snapshots, including a trimmed copy of Portland's
ADU permit report; see [Rebuilding the estimates](REBUILD.md). HUD–USPS and NHGIS are documented as optional or exploratory,
not requirements for the current app snapshot.

# Dependency Licenses

First-party repository code is offered under [Apache 2.0](../LICENSE). The
offline browser app has no third-party JavaScript library; running the local
server uses Python. The model rebuild and tests use Python, R, R packages and
system libraries. Their licenses are separate from the project's license.
The rules require non-permissive or unknown dependencies to be "flagged and
resolved", with exceptions "summarized in your disclosures" (Official Rules
§7b(ii)). This section is that summary.

| Dependency | License | Runtime or dev-only | Notes |
|---|---|---|---|
| Third-party JavaScript packages | None | Browser runtime | The app uses browser features directly. |
| R and 150 direct and indirect packages | R is GPL. Package terms vary. | Model rebuild | Flagged for review. See the inventory below. |
| GEOS | Reported LGPL-2.1 | Spatial rebuild | Installed version and terms not checked. |
| Python | PSF license (from general knowledge; text not checked) | Local server, rebuild and tests | See the packages below. |
| Node.js | MIT (from general knowledge; text not checked) | Tests only | No browser dependency. |

## R packages and the dependency license rule

**What was found.** [The R dependency inventory](R_DEPENDENCIES.md), generated
by `Rscript scripts/r_dependencies.R` from the pinned CRAN snapshot (see
[`scripts/r-snapshot-date.txt`](../scripts/r-snapshot-date.txt)), lists 37 R
packages the code calls directly and 113 more they pull in. By their CRAN
`License` field (observed metadata; the license files themselves were not
read), 108 are permissive, 3 are weak copyleft (`data.table`, MPL-2.0; `DBI`
and `RSQLite`, LGPL), 38 are GPL, and 1 (`stringi`) names only "file LICENSE"
(its file describes a BSD-style license plus bundled ICU data; read secondhand
from the CRAN page). R itself is GPL-2 | GPL-3.

**Why removing `data.table` alone would not resolve it.** The GPL packages are
not confined to a few model scripts. `tidyverse` pulls in `modelr`,
`timechange`, `Rcpp` and `stringi`; `testthat` pulls in `diffobj`; `sf` pulls
in `units`, `classInt` and `e1071`. Any R analysis of this kind, and the R
interpreter itself, sits on GPL components. Rewriting the ADU model's 400 or so
`data.table` lines would add regression risk to a headline estimate and still
leave the R toolchain GPL-based.

**How it is resolved: a documented exception for analysis-time tools.**

1. **Nothing copyleft ships with the submission.** The repository contains
   first-party code (Apache 2.0) and no copy of any R package. Users install
   packages themselves from CRAN with `scripts/setup-r.R`. Copyleft terms
   (GPL, LGPL, MPL) attach to distributing those packages or works derived
   from them; this project distributes neither.
2. **The interactive tool has no R dependency at all.** The app in `app/` is
   plain HTML and JavaScript with no third-party library. It reads committed
   result tables, so it can be adopted or integrated in closed-source
   products without any R package. This is the "closed-source downstream
   integration" the rule protects.
3. **R is used only to rebuild the estimates.** The R scripts are Apache-2.0
   analysis code that call packages through the interpreter, the same way any
   R analysis runs on GPL-licensed R. Someone who wants to redistribute a
   bundled R environment would take on those packages' own terms; the
   inventory tells them which ones.
4. **MPL-2.0 (`data.table`) is file-level.** Even if it were redistributed,
   its obligations cover only `data.table`'s own files, not code that calls
   it.

This is the team's reading of the rule, not legal advice, and it has not
been confirmed by the organizers. If
they read it differently, the narrowest change would be to drop `data.table`, `mgcv`,
`lmtest` and `sandwich` from the ADU model, but the tidyverse's own GPL
dependencies would remain.

## Other runtimes

| Dependency | Role | Reported license | Status |
|---|---|---|---|
| Python packages in [`requirements.txt`](../requirements.txt) | Python prototypes, data download, tests | Package metadata reports BSD, MIT or related terms for several packages; NumPy's installed license expression also includes CC0-1.0; Matplotlib has its own license text | Pinned. Bundled components and transitive dependencies were not checked against the rules, so this is not a claim of full compliance. |
| Node.js | JavaScript tests only | MIT, plus bundled components under their own licenses (from general knowledge; not checked) | Test-time runtime; not distributed. |
| GDAL, GEOS, PROJ, udunits (system libraries) | Needed by `sf` and `units` to rebuild spatial inputs | GDAL and PROJ MIT, udunits a permissive UCAR license, GEOS LGPL-2.1 (from general knowledge of the projects, not checked against their license files) | Installed by the operating system; not distributed; same reasoning as the R packages. |

[GitHub's dependency-graph SBOM](submission/sbom.spdx.json) was exported on
December 21, 2026. It lists nine Python packages and the GitHub Actions used in
CI. GitHub reports no license for the Actions, which run only in CI, and labels
NumPy and Matplotlib with several license terms each, including CC0-1.0 for
part of NumPy. It does not detect R packages or system libraries; the
[R inventory](R_DEPENDENCIES.md) covers the R packages. The license texts
themselves were not read. The CodeQL workflow analyzes Python and JavaScript. CodeQL does not support R,
so the R models rely on their test suites, secret scanning and pinned packages.

# Generated or Copied Code

The participant reports no known copied or adapted code from other projects
apart from the Challenge starter template. The [official starter repository](https://github.com/theturnout/housing-challenge-starter-template)
publishes an [Apache 2.0 license](https://github.com/theturnout/housing-challenge-starter-template/blob/main/LICENSE).
The license was checked in the current template, not the version first imported. This
statement does not establish that AI-generated code has no third-party
matches; no code-similarity scan has been run. [NOTICE](../NOTICE) credits the
starter template.

Public third-party datasets, published figures and derived extracts are used;
they are not relicensed by the project's Apache license. The
[data inventory](DATA_PROVENANCE.md) records known terms and outstanding
questions. Free public access alone does not establish permission to
redistribute or remove privacy risks.
