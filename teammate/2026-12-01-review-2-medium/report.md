# Teammate report: BUILD review 2, Medium and Low items (2026-12-01)

**Source:** `rajpalinvn/fitness-review`, `build/2026-11-24-review-2/REPORT.md`. The earlier decisions (H1–H4, M2, M3, M7) were already merged on 2026-11-24.

## What merged

| Branch | Commit | Merge |
|---|---|---|
| `teammate/review-2-medium` | bd5ae15 | **44fdec4** (progress note 6927dc9) |

- **No migration** and **no schema change**.

## Medium items

| Item | What changed |
|---|---|
| **M1** Quote access never ended | Access is checked again on every read. The person must not be Lost, and the caller must still hold `pt.quote` on the person's current branch. So access ends on Lost, on a move to a branch they don't cover, and on a role or branch change. The same check applies to booking a PT trial as the asked person. |
| **M2, M3** | Already decided and done on 2026-11-24. |
| **M4** People lookup open to everyone | It now needs `leads.view` or `clients.view`. A Trainer or Finance user gets nothing back. |
| **M5** Owner-change requests went stale | A request is out of date when the lead got a sale or was lost, moved, got a new owner, or its new owner can no longer own leads at that branch. Approving such a request closes it and returns 409 with the real reason. The nightly job also closes these requests. The requester is told. |
| **M6** Anyone could read a request | `GET owner-change-requests/people/{id}` now returns the request only to the requester, an approver, or someone who already sees the person. Everyone else gets 204. |
| **M7** | Already decided on 2026-11-24: self-approval is allowed. |
| **M8** One error dropped all home-branch moves | Each client is now saved separately. A failed save is skipped, and the task is still marked failed at the end, so the nightly run retries it (H2). If the seller is no longer active, the client moves branch but becomes Unassigned, and both branches' managers are told. |
| **M9** Catch-up could release a lead without a warning | A lead is released only if it was warned on an earlier run of the same release countdown. Otherwise it is warned now and released at the next run. |
| **M10** | No change needed. The nightly tasks already receive their own "today", and `LeadClock` uses `AsyncLocal`, which keeps each run's time zone separate from other requests. |
| **M11** Browser date in the web | The PT renewal badge (`clientText.ts`) now uses the company's date (`todayIso`). The other spots already used it. |
| **M12** Incentives | A billed quote's trainer must still be active and take PT at the selling branch, in both Convert and Buy PT. "Seller" credit stays with the person who bills, and the default stays None (decision B). |
| **M13** Sales rep from another branch | The rep must be the person selling (who keeps the credit on a cross-branch sale) or someone with `sales.rep` at the selling branch. |

## Low items

**Done:**
- **L1:** two Asks at the same moment now give 409, not 500.
- **L4:** Ask to own and every cross-branch action now also need the master setting `crossBranchSearch` to be On.
- **L7:** errors saving the nightly claim are now logged, except the expected duplicate.
- **L9:** a missing reference membership price now counts as ₹0 in Convert, as in Buy PT. It was a 500.

**Not done:**
- **L2 (Today speed):** this needs the query rewritten.
- **L3:** marked "likely" in the review, and the right behaviour is unclear.
- **L5:** that migration has already run everywhere, so fixing it now would change nothing.
- **L6:** the review found nothing broken; it only warns about the future.
- **L7, first run at startup:** I tried it and took it out. The job also runs inside the tests, and it would claim today's run there.
- **L7, UTC purge:** left as it is.
- **L8:** small and spread over many files.
- **L10:** needs a product decision.
- **M4, minimum length:** not changed. FF ID and client no. still match from 3 characters, because I don't know their real formats.

## Tests

- **.NET:**
  - **Full suite:** 441 of 444 passed. The 3 failures were old follow-up tests that clashed with task 2's new rules; after updating them, all 38 tests in the affected classes passed.
  - **New:** `ReviewTwoFixTests` covers M4 (a Trainer gets nothing), M5 (a lead lost after the Ask: approve returns 409 and the request closes) and M6 (204 for a stranger).
  - **Updated:** `PeopleLookupTests` now expects a Trainer to get no card.
- **Playwright:** 66/66 on the combined branch.

## Not covered by a test

M1, M8, M9, M12, M13, L1, L4 and L9.
