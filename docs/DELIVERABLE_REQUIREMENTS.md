# Deliverable review checklist

See also the [GitHub release checklist](REPO_SETUP_GUIDE.md).

**How binding each source is**

| Label | Source | Force |
|---|---|---|
| **Rule** | [Official Rules](../project%20rules/Official%20Rules.md) §7–8 | Binding. An incomplete submission is not scored. |
| **Handbook** | [Participant Handbook](../project%20rules/Participant%20Handbook.md) | Binding unless the Rules differ. |
| **Template** | The Challenge's starter files: [Presentation Guide](PRESENTATION_GUIDE.md), plus the original prompts for the two written documents, which are in git at commit `37fbeda` | Guidance. The template is recommended, not required. |

**At a glance**

| Deliverable | Limit | Format | Current state |
|---|---|---|---|
| Demo video | 5 minutes at most | Viewable without an account | Not recorded. [Script](submission/demo_script.md) ready |
| Slide deck | 30 slides at most | PDF | [28 slides](submission/slides.pdf), awaiting final review |
| Policy Scenario Comparison | 4 pages at most, single-spaced | Non-technical written analysis | [4 pages](submission/policy_scenario_comparison.pdf), no room to add |
| Model & Assumptions Overview | 25 pages at most, single-spaced | Structured document | [24 pages](submission/model_and_assumptions_overview.pdf) |

## What applies to all four

**Every scenario must show four things (Handbook):**

1. How the result changes from the baseline.
2. What drives the difference: assumptions, data and mechanics.
3. How sensitive the result is to key inputs.
4. What the model cannot tell policymakers.

**Shared definitions (Handbook):** statewide totals, a five-year horizon, a baseline with no policy change, and a housing outcome that is defined and justified. Fees total $50,000 **per unit**.

**What loses points (Handbook):** single numbers without uncertainty, results without an explanation of why, precision about individual parcels, and code the team cannot explain.

**How judges score (Rules §8):**

| Criterion | Weight | Where these four deliverables earn it |
|---|---:|---|
| Transparency & Explainability | 30% | Mostly the Overview. It also breaks ties for the demo round. |
| Replicability & Scalability | 25% | Mostly the repository. The Overview covers other states. |
| Usability | 20% | Mostly the app. The video is a judge's guided look at it. |
| Methodological Soundness | 15% | Overview: parameter choices, reasonable ranges, internal consistency |
| Policy Insight & Interpretation | 10% | Comparison and slides |

## 1. Demo video

**Required (Rule)**

- [ ] A recording that shows **the tool in use**.
- [ ] No longer than five minutes. The Handbook and template say "5 minutes"; the Rules make it a maximum.
- [ ] Viewable without an account.

**Should show (Template)**

- [ ] The tool running on real inputs, "not slides about the tool".
- [ ] At least one scenario comparison from start to result.
- [ ] A user changing inputs, and what changes in the output.
- [ ] The link included with the submission.

**Style (Template):** lead with the result, then the method. Show one scenario fully instead of rushing through five. Say your biggest assumption out loud. Little or no editing is fine, and production polish is not scored.

**Check of the script**

| Item | Status |
|---|---|
| Length | About 3:30 planned |
| Result first, real tool, changing inputs, one reform start to finish | Covered |
| Biggest assumption said out loud | Covered. Names how common ADUs become as the biggest assumption for ADUs, the one reform followed |

## 2. Slide deck

**Required (Rule)**

- [ ] At most 30 slides, submitted as a PDF.
- [ ] Summarizes the **approach**, **findings** and **policy implications**.

**Should cover (Template)**

| Template item | Current slides | Status |
|---|---|---|
| The problem and your tool: what it does and for whom | 3 | Covered |
| Scenarios addressed, **and why** | 4 | Covered |
| How it works, at a policymaker's level | 5–9, 11, 13, 15, 17 | Covered |
| Key findings: the ranking and main drivers | 2, 8, 10, 12, 14, 16, 18–23 | Covered, with [sensitivity to sale prices and costs](POLICY_SCENARIO_COMPARISON.md) |
| Assumptions and limitations | 9, 10, 11, 13, 15, 17, 23, 24 | Covered |
| How to use it: who runs it and how | 3, 25 | Covered |
| *Rule:* policy implications | 27 | Covered; these are claims in your name, so check them closely |

## 3. Policy Scenario Comparison

**Required (Rule).** A non-technical analysis of up to four single-spaced pages that:

- [ ] compares the scenarios with the benchmark;
- [ ] explains what drives the differences;
- [ ] identifies which assumptions matter most;
- [ ] says what the tool cannot say.

**Template sections and prompts**

| Section | What the prompt asks | Status |
|---|---|---|
| Scenarios Addressed | List what you modeled, plus any extra scenarios | Covered |
| Ranking of Results | A table: effect against baseline, confidence, notes | Covered. "Strength of evidence" stands in for confidence |
| What Drives the Differences | For each scenario, tie the numbers to causes | Covered |
| Which Assumptions Matter Most | "If a reviewer could change one input and flip the results, name it." | Covered. Names the two changes that flip the ranking |
| What the Tool Cannot Say | Unanswered questions, and where over-reading would be a mistake | Covered |

**What judges look for (Rules §8):** drivers across scenarios, which assumptions matter most *with evidence they are reasonable*, and where the model can be appropriately applied.

## 4. Model & Assumptions Overview

The template calls this "the single most important document" for the 30% Transparency score, and asks for it to be understandable to a policymaker with no technical background.

**Required contents (Rule) and template prompts**

| Required content | What the prompt adds | Where it is | Status |
|---|---|---|---|
| Purpose and scope | Question, audience, geography, scenarios, what is out of scope | §1 | Covered |
| Core assumptions and rationale | Table of assumption, value, rationale, source; say where each value came from | Pointer section, then each reform's table (§5–9) | Covered. The ADU table (§7) was added December 21 |
| Data sources and cleaning | Summarize, then link to the provenance file | Summary, then §5–8a | Covered |
| Methodological approach: equations, logic flows, scenario definitions | A reader can follow it from input to output | §4–8a | Covered. The ADU worked example was added December 21 |
| Limitations and known edge cases | Honesty is "rewarded, not penalized" | §12 and each reform | Covered |
| Sensitivity notes | Which inputs move results most; ranges preferred | §10 and each reform | Covered |
| Intended users and appropriate uses | Also what it should **not** be used for | §2 | Covered |

**Also expected**

- **Handbook:** every dataset's source, version, access date, license, cleaning steps and limits, in the Overview and the [provenance file](DATA_PROVENANCE.md). The Overview summarizes and links, as the template advises.
- **Handbook:** the housing outcome defined and justified (§4), and major transit stops defined with the distance justified (§6). §6 says the distances follow the 2026 state law.
- **Rules §8:** what data the state had, what was used, and how the method applies to a state with less data (§11). Judges favor teams that show this.
