# GitHub release checklist

Use this alongside the [submission files](submission/README.md) and [Official Rules, section 7](../project%20rules/Official%20Rules.md). Check the final revision on GitHub. Local tests cannot verify repository settings.

## Before publishing

- [ ] Review the files and Git history for credentials and material that cannot be redistributed. Follow the [security policy](../SECURITY.md) for exposed credentials.
- [ ] Run the [test suites](../README.md#run-and-test-the-app-snapshot), including the comparison with model outputs. Confirm the final commit passes [CI](../.github/workflows/ci.yml).
- [ ] Check the [dependency disclosures](DISCLOSURES.md) and [R inventory](R_DEPENDENCIES.md). If dependencies changed, export the SPDX SBOM from Insights → Dependency graph and update [the submission copy](submission/sbom.spdx.json) and its date in the README.

## Public access and security

- [ ] Publish the approved revision in a public GitHub repository. Open the repository and download its ZIP while signed out.
- [ ] Under Settings → Code security, confirm secret scanning is enabled and resolve every open secret alert.
- [ ] Confirm Dependabot alerts are enabled. The [weekly update schedule](../.github/dependabot.yml) covers Python and GitHub Actions.
- [ ] Run the existing [CodeQL workflow](../.github/workflows/codeql.yml) from Actions and verify both Python and JavaScript results appear under Security. This repository uses advanced setup. R coverage is described in [Disclosures](DISCLOSURES.md).
- [ ] Resolve critical and high findings in Dependabot and code scanning or document a justification for each remaining finding.

Also enable push protection and private vulnerability reporting where available.

## Final walkthrough

- [ ] Unzip the download, open `app/index.html`, change an assumption and export the comparison CSV.
- [ ] Review all three PDFs and verify the links from the [deliverables table](../README.md#challenge-deliverables).
- [ ] Add the demo URL to the table and submission form. Play it while signed out and verify it runs no longer than five minutes.
