# Design · MXM B1 · 2026-12-03

Branch `design/mxm-b1` at `546e3ba`, made from integration `597fb31`. UI only. Not merged.

The mockup in the repo is updated to `6ae141d` (Part 11) in its own commit, `af165d9`. The reference was the mockup's `shared/trial.js` (QuoteUI.box), `shared/pt-ui.js` (interest, decline, noSale) and `features/today/today.js` (the PT sections).

**Checks**
- The web build passes.
- Full Playwright suite: 73/73 passed. The first full run had 2 failures from my changes; I fixed both, and the second full run passed.

## About the shots

- 19 shots at 1280 and 1024, in `before/` and `after/` with the same names.
- The company, staff and leads are real (e2e). All mobiles are in the +91 98765 test range.
- Some data is faked in the browser so that every state shows:
  - the Today PT sections get extra rows aged today, yesterday and 4 days;
  - Aarav's assessment card goes through each status, one shot per status.

## Changed (UI only)

| Screen | Change | Shots |
|---|---|---|
| PT assessment card (lead and client profile) | The "PT quote" box is now the mockup's **PT assessment** card. It shows the round ("Assessment #1") with its status pill. Under it are step lines: **Trial** (trainer, dates, booked / ends in N days / ended), **Form**, **Quote** (package, price, discount, valid till, trainer, "Cancel quote"), then **Billed** or **Closed** ("No sale · reason · remark"). Below those come the PT interest line and "Earlier: …" for older rounds. The actions are PT interest, Create quote, Decline interest and No sale; Create quote is the main button when there is no round, the round is Assessed, or it has ended. With no round, the card says "No assessment yet. It starts with a PT trial or a quote." | `card-none`, `card-booked`, `card-running`, `card-form-pending`, `card-assessed`, `card-quote-sent`, `card-converted`, `card-no-sale` |
| Status colours | As in the mockup: Trial booked / Trial running / Assessed blue, Form pending / Quote sent amber, Converted green, No sale grey. They were amber for most. | the same |
| NEXT STEP | The assessment line stays, but its "Close · No sale" link moved to the card as the **No sale** button. | the same |
| PT interest dialog | Chips show which one is picked. They had `active`, which has no style, so a picked chip looked unpicked. **Send to** is chips ("Meera Joshi (MXM)") when there are up to 4 staff, and the search dropdown when there are more. Each field shows its own error under it, like the mockup; before, there was one error at the bottom. With no MXM at the branch, the hint says "No MXM at <branch>." | `se-lead-card`, `se-interest-form`, `se-interest-errors`, `se-interest-filled`, `se-lead-interest-sent` |
| No sale dialog | The title is "No sale · Assessment #1 · <name>". Picked chips show. "Choose a reason." / "Write the reason." appear under their own field. | `dlg-nosale`, `dlg-nosale-errors` |
| Decline dialog | The title is "Decline PT interest · <name>". It opens from the card's **Decline interest** button, which was a small link. | `dlg-decline` |
| MXM Today · PT interest | Rows are grouped under **TODAY / YESTERDAY / PENDING** headers. The remark is on its own line. The branch is dropped from the line. The badges stay: Today / Yesterday blue, "Waiting N days" amber. The order is unchanged (the API's). | `mxm-today`, `mxm-today-ready` |
| Settings › No sale reasons | "Used by app" has the mockup's lock badge. The words stay "Used by app", as you chose in review 4. | `set-nosale` |

**Tests changed**
- `pt-quotes`:
  - the first error is read with `getByText`, because each field now shows its own;
  - the MXM is picked from the Send to chips;
  - the buttons are "Create quote" and "Cancel quote".
- `assessments`: the button is "Create quote". The dialog name, "Create PT quote", is unchanged.

## Not changed: behaviour or data gaps (for TEAMMATE)

| What | Mockup | App |
|---|---|---|
| Form line | "Filled by Deepak · weight loss, stamina · suggests PT 24" | `AssessmentView` has no form data. The line goes by status: Not filled yet (booked / running / form pending), Filled (assessed / quote sent), and "Not recorded" for converted or no-sale rounds. Suggest: `formByName`, `formGoals`, `formSuggestPackage`. |
| Closed by | "No sale · reason · by Meera" or "by the system" | No closer in `AssessmentView`. |
| Billed by | "Billed 3 Dec · by Priya" | Only `closedAt`; no "by". |
| Book PT trial | Button on the card and on each PT interest row on Today | No Book PT trial flow yet (Part 11 E). Rows keep **Open**. |
| Fitness form | "Fill fitness form" / "Fitness form" actions | Not built (Part 11 G). |
| PT interest row | "Name · Lead / Client", "from Rahul SE" | `QuoteRequestItem` has no `isClient` and no sender role. |
| Ready to quote | Status "Assessed", "form done, no quote yet", goals and suggestion, a "Create quote" button | The app's rule is "trial over, no quote yet" with a "Trial over" badge, and the row opens the profile. Left as is. |
| No sale text | "Re-assess comes due 30 days later" | The setting value isn't sent to the dialog, so it says "comes due later". |
| Other MXM Today sections | Assessments to do, Trials today, Forms pending, PT session issues | Only PT interest, Ready to quote and Quotes expiring exist, plus Assessments to do with no rows. |

## Notes

- The capture spec `e2e/visual/mxm.spec.ts` is local and not committed, as with earlier batches.
- The Today date ("Thursday, 3 Dec" → "Thu, 3 Dec") and the sidebar role line are fixed on `design/mockup-parity`, so they still show the old way in these shots.
