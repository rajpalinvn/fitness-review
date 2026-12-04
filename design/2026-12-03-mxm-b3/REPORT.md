# Design · MXM B3 · 2026-12-03

Branch `design/mxm-b3` at `2e82953`, made from integration `e7b3835`. UI only. Not merged.

The reference is mockup Part 11 (`shared/pt-ui.js` form and dayLog, `shared/trial.js` assessment card, `shared/app.js` logDay timeline text).

**Merge note for TEAMMATE:** this branch already contains `design/mxm-b2` (merge commit `565d9ec`). Merge `design/mxm-b3` only, not b2 as well.
- B2 conflicted with integration's B3 day log ("Client moved it" and Move day) in `PtTrialDays.tsx`, `TodayPage.tsx` and `Assessments.tsx`.
- I resolved those conflicts here. Integration's Move behaviour stays as it is, with the B2 look on top.

**Checks**
- The web build passes.
- Full Playwright suite: **78/78 passed on the second run**, the new spec included.
  - The first run had 1 failure, in `assessments.spec.ts`: my new field labels had changed the names the spec uses ("Height (cm)", "Weight (kg)").
  - I gave the inputs those names back with `aria-label`. The spec was not changed.
- New spec `e2e/specs/mxm-b3-layout.spec.ts`. At 1280 and 1024 it checks:
  - nothing spills sideways out of the day log (Yes and Client moved it), the fitness form, or the PT assessment card;
  - picked chips show the selected style;
  - the per-field errors and the BMI value;
  - Sales (SE) sees "Hidden for your role" for health, and the health value is not on the page.
- Its data comes from `e2e/support/pt-seed.ts`: a client on +91 98765 xxxxx and a 3-day PT trial with a PT trainer.

## Health

Health visibility is not changed. The form shows Health only when the API sends `healthHidden: false`. Otherwise the view says "Hidden for your role" and the edit form leaves the field out, as before.
- Shots `se-form-view` and `se-card` show Sales.
- The timeline never shows health, because the server leaves it out.

## About the shots

- 16 shots at 1280 and 1024 in `after/`.
- `before/` has 9 of them, taken on `e7b3835`. The before capture stopped twice on errors in my capture spec: a wrong role key, then a response shape. By the stop rule I didn't run it a third time.
- So these have no before shot: `card-filled`, `form-view`, `form-edit`, `timeline`, `today-trials`, `se-form-view` and `se-card`. Only the fitness form layout changed in them, and the `form-filling` before/after pair shows that change.

| Shot | What |
|---|---|
| `card-start`, `card-filled` | The PT assessment card before and after the form is filled. |
| `log-errors`, `log-yes`, `log-no`, `log-moved`, `log-future` | Trial day log: no answer, Yes with body values, No with reasons, "Client moved it" with the new day and free slots, a future day (move only). |
| `form-empty`, `form-errors`, `form-filling` | Fitness form edit. |
| `form-view`, `form-edit` | The filled form, then Edit form. |
| `timeline` | Day logged, day moved, form filled, assessment started. |
| `today-trials` | MXM Today, Trials today. |
| `se-form-view`, `se-card` | The same form and card as Sales. |

## Changed (UI only)

| Screen | Change |
|---|---|
| Fitness form · edit | Picked Goal, Health and Level chips now show as picked. Before, they used the unstyled `chip active` class, so nothing looked picked: see the `form-filling` before shot. Height, Weight and BMI (auto) sit on one row of small fields, each with its unit (mockup `mini-field`). The six body values are two rows of three. The modal is the large size, as in the mockup. Package suggestion is a searchable dropdown, not a native select. Each error is an alert under its field, and missing Height, Weight or Remark gets the red border. A re-assessment shows "Re-assessment: 'was' shows Assessment #1". |
| Fitness form · view | New "Filled by Meera Joshi · today" row at the end, as in the mockup. Before, it was a grey line above. A re-assessment shows the hint "Previous vs now: 'was' shows …". |
| Trial day log | The B2 look with integration's B3 behaviour. The title is "Trial day 1 of 3 · name", or "Move trial day 3 of 3 · name" for a day still to come. Then "Attended?" Yes / No, the Reason chips (No show · Unwell · Busy · Other · Client moved it), "What was done", "Body values (optional)" in three small fields, and "Day remark". Each field shows its own error. The button is "Save day", or "Move day" when moving. Moving uses the app's date field ("7 Dec 2026") instead of a native date input. Its free slots read "9:00 pm", and the picked slot shows. |
| Trial days in NEXT STEP | Badges Not logged yet / Attended / Not attended · reason, now also for "Client moved it". |
| MXM Today · Trials today | From B2: "Name · 9:00 pm", "Day 1 of 3 · trainer Deepak · branch", and the same three badges. |
| Timeline | A day log row reads "logged PT trial day 1 of 3" with "Attended · Cardio, Strength · 82 kg …" or "Not attended · reason". Before, it said "Didn't come". The started, form and moved rows were already close to the mockup and are not changed. |
| PT assessment card | No change needed. It already matches the mockup: the Trial / Form / Quote / Billed lines, "Filled by … · goals · suggests …", and the actions. |
| Trainer availability, Book PT trial | Come in with the B2 merge. See the B2 report. |

## Not changed: API gaps (for TEAMMATE)

| What | Mockup | App |
|---|---|---|
| Form edit history | An "Edits" list under the form: date · who · what changed. | `FitnessFormBox` has no edits list. Only the timeline has "edited the fitness form · Changed: …". |
| Status after the form | Saving the form makes the round "Assessed", so the primary action becomes Create quote. | While the trial still runs, `shownStatus` stays "Trial running". The card keeps "Trial running" and Create quote is not the primary button. See `card-filled`. |
| Not attended remark | Required. | Optional, except for Client moved it (API rule). |
| Attended rule | "Pick what was done." | What was done or a remark (API rule). |
| Day log body values | Weight plus all six body values. | Weight, body fat and waist only (`LogTrialDayRequest`). |
| Day order after a move | Days in date order. | Days stay in day-number order, so Day 2 (moved to Mon 7 Dec) shows before Day 3 (Sat 5 Dec). `TrialDayView` keeps the old number. |
| Moved timeline line | "→ 7 Dec 9:00 pm". | The server writes "4 Dec 21:00 → 7 Dec 21:00" in 24-hour time. |
| Closed and Billed lines in the card | "No sale · reason · by Meera · remark" and "Billed 3 Dec · by Rahul". | `AssessmentView` has no closed-by or billed-by name. |
| Book PT trial in the card | Inside the card, with the hint "starts Re-assessment #2". | It is a separate button under the card. |
| PT trial in NEXT STEP | — | The free PT trial reads "Free membership trial · ends in 6 days · PT Trial 3 Sessions". The word "membership" looks wrong for a PT trial. It isn't part of B3, so I didn't change it. |

## Notes

- The capture spec `e2e/visual/mxm3.spec.ts` is local and not committed.
- `Modal` has a new optional `size="lg"` prop, which uses the mockup's `.modal-lg`. No other modal changes.
