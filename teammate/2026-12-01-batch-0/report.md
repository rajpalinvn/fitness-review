# Teammate report: follow-up rules, batch 0 (2026-12-01)

Merged into integration: `teammate/batch-0-followups`, commit f987ba3, merge aa018cb, progress note 3c5219a. Pushed. No migration; all 8 items done, none skipped.

| # | Item | Result |
|---|---|---|
| 0 | Batch-3 report | Done. The LAN line now reads "Web: LAN URL answers 200." From now on, reports say only "LAN". |
| 1 | System types | Done. Add follow-up offers Call, WhatsApp, Visit planned, Free trial planned. The API refuses Payment expected and Trial ended from staff: "This type is made by the system. Choose another type." The next follow-up after a Payment expected starts on Call. |
| 2 | Timeline sentences | Done. Event 12: "Sales rep set to {rep} by {seller} · {package}". Event 28: "{who} asked to change the owner from {old} to {new} at {branch} · Reason: …". Event 29: "Owner change approved / rejected by {who}", "Owner change request expired", or "… cancelled by {who}" / "… closed" (system). The API now returns the names for 12 and 28. |
| 3 | Cancel reason | Done. Required from everyone; the dialog marks it required. |
| 4 | Next already set | Done. Counts only the owner's own open follow-up (no system rows, no other staff). The owner must set the next one. A non-owner assignee's next is optional ("Save and set next" button). |
| 5 | Mark as Lost | Done. Only the owner or a manager with `leads.markLost`; the assignee path no longer counts. A non-owner assignee's "Not interested" only saves the outcome and notifies the owner ("X logged Not interested for Y · note"). |
| 6 | Fill empty fields | Done. A same-branch follow-up assignee may fill empty lead fields again (new `can.fillEmpty`, button "Fill empty details"). The edit locks still refuse changing a filled field, Remarks, Temperature, the name and the stage. Not cross-branch. |
| 7 | Follow-ups page filter | Done. CEO, Regional Manager and Club Manager start on Everyone; everyone else on Assigned to me. |

## Tests

- .NET: **460/460**. New `BatchZeroTests` (5 tests): items 1, 2 (event 12), 3, 4 + 5, 6. `OwnerChangeTests` checks the names on events 28 / 29. `EditLockTests` is back to the 2026-11-24 rule (item 6). `FollowUpRuleTests` now expects the assignee's cancel reason (item 3).
- Playwright: **67/67 in one run**. `followups.spec`: only staff types are offered. `followups-page.spec`: cancel needs a reason; a Club Manager starts on Everyone. `owner-change.spec`: real sentences on the timeline, no "event N".

## LAN

- API restarted on integration: follow-up endpoints answer 401 when signed out.
- Web: LAN URL answers 200.
