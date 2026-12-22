# Submission files

Start with the [policy comparison](policy_scenario_comparison.pdf) for the five reforms, then use the [model overview](model_and_assumptions_overview.pdf) to trace the assumptions. The [repository guide](../../README.md) includes the offline app and test commands.

| File | Editable source | Challenge limit |
|---|---|---|
| [Policy Scenario Comparison](policy_scenario_comparison.pdf) | [Markdown](../POLICY_SCENARIO_COMPARISON.md) | 4 pages |
| [Model & Assumptions Overview](model_and_assumptions_overview.pdf) | [Markdown](../MODEL_AND_ASSUMPTIONS.md) | 25 pages |
| [Slide deck](slides.pdf) | [HTML](source/slides.html) and [app screenshots](source/) | 30 slides |
| [Demo script](demo_script.md) | Record the walkthrough and add a public video link to the [deliverables table](../../README.md#challenge-deliverables). | 5 minutes |

The [software bill of materials](sbom.spdx.json) comes from GitHub's dependency graph. Read it alongside the [R package inventory](../R_DEPENDENCIES.md), [disclosures](../DISCLOSURES.md) and [data provenance](../DATA_PROVENANCE.md).

## Updating the PDFs

Edit the sources above. If the app changed, check [Compare](source/app_compare.png) and [Explore](source/app_explore.png) against the current interface. The exporter uses the saved screenshots.

From the repository root, with Pandoc, Poppler's `pdfinfo` and Chrome or Chromium installed, run

```sh
bash scripts/export_documents.sh
```

The [export script](../../scripts/export_documents.sh) defaults to Google Chrome on macOS. For another installation, set `CHROME` to the path of the browser executable. The script overwrites the PDFs and stops if a page limit is exceeded. Review page breaks, charts and links before submitting. The [link filter](source/links.lua) directs relative links to the repository's main branch.

See the [deliverable checklist](../DELIVERABLE_REQUIREMENTS.md) for review notes, the [release checklist](../REPO_SETUP_GUIDE.md) for public access and security checks, and the [Official Rules](../../project%20rules/Official%20Rules.md) for submission requirements.
