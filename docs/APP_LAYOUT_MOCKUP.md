# Reform page layout: mockup and test plan

Status: **ideas only. The app has not been changed** (see the pending-integration note in [APP_PLAN.md](APP_PLAN.md)).

## The criticism

> Each reform page puts many settings ahead of the explanation. Move "Why the result looks like this" and "Biggest weakness" to the top and collapse the minor settings. Then have someone outside the project try it for ten minutes.

## What the page does today (read from `app/app.js`, lines 81-87)

The explore page is a two-column block. The left column holds every control: "Change the policy" (`s.law`, from the second control on), then "Change the assumptions" (`s.assumptions`), each with a slider, help text and a "what this means" or "where this number comes from" disclosure. The right column holds the result, the "What matters most" driver chart, then "Why the result looks like this" with "Biggest weakness" inside it, then the collapsed "What this can't tell you". So a first-time reader meets the settings first and the explanation after scrolling. That is the problem the reviewer names. I have not measured the page height; I only read the code.

## Proposed order (top to bottom)

```
┌──────────────────────────────────────────────────────────┐
│ Parking requirement reduction              [Illinois ▾]  │
├──────────────────────────────────────────────────────────┤
│ 1. THE ANSWER                                            │
│    About 1,100 extra homes finished by year 5            │
│    (range 300 to 2,400) · 0.3% above no reform           │
│    [range bar against the other reforms]                 │
├──────────────────────────────────────────────────────────┤
│ 2. WHY THE RESULT LOOKS LIKE THIS        (3-5 sentences) │
│    ...                                                   │
│ ┌──────────────────────────────────────────────────────┐ │
│ │ BIGGEST WEAKNESS  (shaded box, one paragraph)        │ │
│ └──────────────────────────────────────────────────────┘ │
├──────────────────────────────────────────────────────────┤
│ 3. WHAT MATTERS MOST   (driver chart, 3-4 bars)          │
├──────────────────────────────────────────────────────────┤
│ 4. TRY IT YOURSELF                                       │
│    Main settings (2-3 sliders, always open)              │
│      Policy: ______  Biggest uncertain input: ______     │
│    ▸ More assumptions (n)         collapsed              │
│    ▸ Policy details               collapsed              │
│    [Reset to central values]                             │
├──────────────────────────────────────────────────────────┤
│ ▸ How we get the number (steps table)       collapsed    │
│ ▸ What this can't tell you                  collapsed    │
│ ▸ Where the data come from                  collapsed    │
└──────────────────────────────────────────────────────────┘
```

On a phone this is already a single column, so the order is the same. On desktop, keep the answer and settings visible together by making the "Try it yourself" block a sticky right-hand column only after section 2, or put a one-line result strip (`1,100 homes, range 300 to 2,400`) pinned at the top that updates as sliders move. The strip means a reader can open a collapsed setting without losing the answer.

## Which settings to collapse

The rule: a setting stays open if it is **both** a top driver in the "What matters most" chart **and** something a policymaker would plausibly choose or argue about. Everything else collapses under "More assumptions (n)". The count in the label tells the reader that more exists. Any collapsed setting that has been moved off its central value shows a dot and "(changed)" in the summary, and the result line says "Using your settings", as it does now, so nothing is silently altered.

| Tier | Contents | Default state |
|---|---|---|
| Policy choices | What the reform changes (for example, share of requirements removed; fee cut of 50% of $50,000) | Open, 1-2 controls |
| Main uncertainty | The one or two inputs that move the result most (taken from the driver chart, not hand-picked) | Open |
| Minor assumptions | Everything else, including timing, speed and the per-slider "How we estimate this" text | Collapsed |
| Method detail | Steps table, year-by-year table, data sources | Collapsed |

I have not ranked the current controls for each reform. That needs a pass over the driver outputs for each scenario, and it should be generated from them so the open/collapsed split cannot drift from the chart.

## Smaller simplifications to consider

1. **One-sentence headline above everything**, in the form "X more homes by year 5, with a range of A to B." This already exists elsewhere in the app; reuse its wording.
2. **Cut the driver chart's explanatory paragraph** (line 83) to one sentence. The "dark line / speed is tested here" detail belongs in a disclosure.
3. **Merge "Change the policy" and "Change the assumptions"** under one heading, "Try it yourself", with the tiers above. Two headings with many sliders each is what makes the left column long.
4. **Keep "Biggest weakness" visually distinct** (shaded box) so it is not read as one more paragraph. It must stay in the same box as the reason for the result, because the weakness qualifies it.
5. **Do not hide "What this can't tell you" further than it is.** It is a Handbook requirement for every scenario, so it stays one click away at most.
6. **Compare page**: leave as is for the test, then see what the tester does first.

## Trade-offs

- Putting the explanation first means the reader sees the result before testing it. That is what we want, but the explanation text must be short, because a long block would just move the scroll problem.
- Collapsing settings hides ones some users want. The "(n)" count and the "(changed)" marker reduce the cost; they do not remove it.
- The Handbook asks for sensitivity ranges, so the range must stay in the headline and not only in the driver chart.

## Ten-minute outside test

Who: one person outside the project, ideally someone like a legislative staffer or planner, not an economist. Do not help.

Script (10 minutes, think aloud):

1. (0-1) Show the Compare page only. Ask: "What is this telling you?"
2. (1-3) "Open the page for one reform. In your own words, what is the estimate and why is it that size?" Note where they look first and whether they find the explanation.
3. (3-5) "What is the biggest reason to doubt it?" Note whether they find "Biggest weakness".
4. (5-8) "Change something you think is uncertain. What happened to the result?" Note whether they found a slider and understood the change.
5. (8-10) "What can this tool not tell you?" and "What would you change about this page?"

Record, for the current layout and again for the mockup: seconds to first correct statement of the result; whether they found the weakness unprompted; the count of sliders they touched; any word they did not understand. A fair comparison needs two different testers, one per layout, or one tester shown the layouts in a different order for each reform. One person is an anecdote, so look for the same confusion twice before changing anything.

## Status of evidence

Nothing here has been tested with users. The layout reading is from the code (not run in a browser). The proposed order and tiers are my suggestions, not results.
