# Teammate report · 2026-12-03 · review 5, review 6, MXM B2

🔧 TEAMMATE AGENT · fitnesslab-teammate · integration · 877edc7

Merged into integration as 877edc7 (pushed; work branch deleted). Main not touched.

## Checks
- .NET: 481 / 481 passed (full run).
- Playwright: full run 1: 71 / 74 (3 specs still read the full Plans cards on the "All" sub-tab). Fixed the specs; full run 2: 73 / 74. The last failure (`convert.spec.ts:139`, the same cause) is fixed in the spec but not re-run: the two-run limit was reached.
- Shared DB: backed up first (`FitnessLabs_Dev_before_review5_b2_20261203.bak`, COPY_ONLY, CHECKSUM, INIT), then the 4 migrations below were applied with `dotnet ef database update`. The SQL is in `migrations.sql` (script form; it fails as one sqlcmd batch because columns are used in the batch that adds them, so EF applied it statement by statement).
- After the update: grants 6 (ack complimentary) and 20 (availability, log day); 14 keyed No sale reasons; 0 No sale rounds without a reason; 5 PT trial day rows back-filled; 0 open complimentary lines.

## Per item

| # | Item | Result | Migration |
|---|---|---|---|
| 0 | Merge design/mockup-parity (0b0b186) | Done. Mockup copy now 6ae141d (newer than integration's 695d5c2). 2 code conflicts resolved: Follow-up types row (Locked badge kept, plus Used by app), styles (both kept). | — |
| 1a | Fob deposit refund = money out | Done. `DepositRefunds` row: method + reference, its own number per branch (`<code>-RF000001`), branch = the branch the fob was returned to. Part refund allowed with a reason; the rest is saved as "deposit forfeited" (KeyFobs.DepositForfeited + fob event). Lost fobs also record the forfeited amount. On the timeline. Setting "GST on the key fob deposit", default No GST. | 20261203120000_KeyFobRefundsComplimentary |
| 1b | Complimentary | Done. A free accessory or a fob without deposit waits in Today "Complimentary to acknowledge" for `sales.ackComplimentary` (new key: CEO All, RM / CM Branch). Acknowledge with an optional note; timeline line. Old complimentary lines count as acknowledged. Waive checks the branch. | same |
| 1c | bill-options leak | Done. Only a branch I sell or issue at (else 404); the person's fob / free items only when I can see the person. | — |
| 1d | One fob for all branches | Done. Assign uses the branch of the first paid membership; renewals never bill a fob (server refuses, web hides it). One assigned fob per client was already a unique index. | — |
| 1e | The 5 Lows | L1 waive branch check: done. L2 same item paid + free: the paid qty takes stock first, the free one goes Pending. L3 once per client: filtered unique index. L4 (cancel / refund path) noted, not built. L5 fob from the selling branch: done with 1d. | same |
| 2 | Tester bugs | Sell here: Convert now asks bill-options for the selling branch (new `saleBranchId` in the convert context). "1 key fobs" → "1 key fob". Convert Details Gender: the caret now stays inside the field (dropdown wrapper gets the same width cap). | — |
| 3 | Review 3 L1 | Done. `FollowUps.StaffMade` + unique index: one open staff-added follow-up per staff member per person. The shared DB had 8 duplicate pairs: they stay open; only the newest of each pair is marked, so nothing was closed. Sell here now closes my other open follow-ups on the person ("Replaced by Sell here") before adding its Visit. L8 left as is (by design). | 20261203120100_OneOpenStaffFollowUp |
| 4 | Sign-in limit | Done. Only wrong passwords count, per account: 5 in 15 minutes lock that account for 15 minutes with the message "Too many wrong passwords. This account is locked for N more minutes…". Successful sign-ins are never limited. Per address: 50 a minute. The old per address + email limit is removed. | — |
| 5 | Review 6 | H1: system reasons found by `SystemKey`; the nightly run counts only real closes. PT interest: MXMs of the branch, CMs if none, never empty while someone quotes; senders = anyone with Sell membership; works on clients (`POST /clients/{id}/pt-interest`); Decline = the asked person or a branch head / multi-branch / top role. Old No sale rounds → "Other (old data)"; old started trials → status Trial running. Lows: L2 done (non-number → 7); L4, L5 done with the rules above; L1 kept (user decision: old rows get the current role); L3 recorded here as a decision (old requests = Client asked, no time). | 20261203120200_NoSaleReasonKeys |
| 6 | DESIGN parity list | Owner role on lead and client profiles "(SE)"; follow-up rows show the assignee role and "Made by the system"; profile ‹ i of N › through the list it was opened from; Plans › All shows a Payments line and compact cards in two columns (a card opens its kind with the full card). | — |
| 7 | MXM B2 | Trainer availability: weekly slots per branch + leave, `ptSlotMinutes` (60, 30–120), page `/trainers/availability` (Settings card and a Today link). Key `pt.availability`: trainer Own, MXM / CM / RM Branch, CEO All. Free slots = slots − leave − booked trial days − passed times. PT trial booking picks one free slot per day (the package's sessions within its days); a slot can't be booked twice (unique index). A trainer with no availability: days are booked without a time. Day log: attended Yes / No + reason, what was done, weight / body fat / waist, remark; key `trials.logDay` (trainer Own, MXM / CM Branch); timeline line per log; every day missed closes the round as No sale "Trial not attended". Today "Trials today" with Log. Old PT trials back-filled with day rows. | 20261203120300_TrainerAvailabilityTrialDays |
| 8 | MXM B3 | Not started (no time). | — |
| 9 | Tests, merge, LAN | See Checks. LAN restarted. | — |

## Open points
- Collection reports don't exist yet. Refunds are stored ready for them (branch, date, method, amount, refund number).
- `convert.spec.ts` last fix not run (Playwright limit).
- Trial day "Client moved it" (move a day) is not built; not in the item list.
