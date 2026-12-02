# Teammate report: design/dropdowns + tester bugs (2026-12-02)

Merged into integration and pushed:
- design/dropdowns (aedc917): merge cbe28b8.
- teammate/tester-bugs-1202: commit b47dc8e, merge a74afcd, progress note 08ed1f4.

No migration and no schema change in this batch.

| # | Item | Result |
|---|---|---|
| 1 | Merge design/dropdowns | Done. Clean merge, no conflicts. |
| 2a | Timeline "Open follow-ups" | Fixed. The bug was in the web only: when the rule returned "no buttons", the timeline treated it as "own". Now only the assignee gets Log outcome and Cancel, and a CM / RM / CEO gets Close. The lead owner gets nothing on someone else's follow-up. The API already refused these actions. |
| 2b | Client profile after Convert | Fixed. "Done · open client profile" now refreshes the person's trials, client data, timeline and follow-ups first. The cancelled trial and "Pending · Cancel trial" no longer show. |
| 2c | SE "Lead not found" on a no-owner lead | Intended, no code change. The default grid gives "View unassigned leads" and "Take an unassigned lead" only to CEO (All) and RM and CM (Branch); SE is None. `leads.own` only means "can be an owner". The pool is for managers to hand out. A CEO can tick both cells for SE in the permission grid; the new test shows the SE can then see and Take the lead. |
| 3 | Today order | Kept as is: Payment due is sorted by due date, oldest first; PT quote requests by request date, oldest first. |
| 4 | Tests, merge, LAN | Done, see below. |

Earlier today (same request thread): a one-off data fix cancelled 3 old membership trials of converted clients, with reason "Converted to client". There was a backup first. It was direct SQL, so there are no audit rows.

## Tests

- .NET: **465/465**. `LeadTests.Take_and_assign...` now also checks the SE pool rule (404 by default, OK after the grid opt-in, then Take).
- Playwright: **69/69 in one run**.
  - New `timeline-actions.spec`: the owner sees no buttons on a helper's follow-up; the helper sees Log outcome and Cancel.
  - New test in `trials.spec`: book a free trial, Convert, and the client profile shows no trial line and no Cancel trial.

## LAN

- API restarted on integration: answers 401 when signed out.
- Web: LAN URL answers 200.
