# Review 6: timeline roles, MXM B1, Lost rule, Used-by-app types (integration 597fb31, since 7c746bb)

🏗️ BUILD AGENT · fitness-labs · rajpal/stage-6-trials · 849bbba

Read-only: no app code changed, no commits.
- **Scope:** 8f31cb9, 81a48de, bd88cb1, 1c3394a, 08f8e98, f7955ff, plus tests and docs, merged in 597fb31. Nothing was merged after it.
- **How it was checked:** one reviewer read the migrations and the nightly job; I confirmed H1 and read the PT interest permissions myself. Everything comes from reading the code, not running it.
- **Not reviewed in depth:** the Lost rule after 8f31cb9 / f7955ff, the Used-by-app types, and the re-assess SQL (`ClientPt.cs:39`).
- Paths are relative to `server/src/FL.Api/`.

## High

**H1. If the CEO renames a system No sale reason, the nightly job stops closing those rounds.** Confirmed by reading.
- Where:
  - `Modules/Leads/NoSaleReasonsModule.cs:14-15, 54` allows a system reason to be renamed ("You can rename it").
  - The nightly close looks the reason up by name: `LeadAssessments.cs:226` `r.Name == why`, then `:227` `continue`.
- Scenario: the CEO renames "Quote expired" to "Offer lapsed". From then on, no expired-quote round in that company is ever closed as No sale. The rounds stay open in Today and block new PT interest (one per person, none while a round is open).
- It also still returns `closing.Count` (`:231`), so the run log reports closes that never happened.
- Fix: give the system reasons a fixed key (as FollowUpTypes do with `SystemKey`) and look them up by key. Count only the rows actually closed.

## Medium

**M1. PT interest still goes to one picked person, so a branch with no MXM can't get interest at all.** Confirmed by reading.
- Where: `Modules/Leads/LeadQuotes.cs:184-187, 201, 206, 215`.
- The sender must pick one `AskedUserId` from staff with `pt.quote` at exactly Branch scope, and only that person is told.
- The mockup (#140 B) sends it to all of the branch's MXMs, or to its Club Managers when there is no MXM.
- Scenario: a branch with no MXM. The "Send PT interest" button shows, but the list of people to ask is empty, so the interest can't be sent.
- Fix: send it to the branch (with a `BranchId` and no fixed asked person), notify every MXM, and fall back to the Club Managers. Or confirm that one picked person is wanted.

**M2. PT interest works on leads only.** Likely.
- Where: `LeadQuotes.cs:95` (`LeadsOnly()`) and `:202`.
- The "Renewal talk" choice, and the re-assess rule for clients whose PT has ended, point to clients too. A client profile can't send interest.
- Fix: confirm against the mockup. If clients are in scope, load leads and clients.

**M3. Old No sale rounds get no No sale reason.** Confirmed by reading.
- Where: `Data/Migrations/20261202150000_PtInterestNoSale.cs:161-190` maps status 4 to 7 but leaves `NoSaleReasonId` NULL. The old free-text `CloseReason` isn't mapped.
- Effect: reports and filters by reason show every old close as "no reason".
- Fix: match `CloseReason` (the part before " · ") to the company's reason names, and fall back to "Other". Or record leaving them empty as a decision.

**M4. Old "trial running" rounds become "Trial booked" in the database.** Likely.
- Old status 1 (TrialRunning) stays 1, which now means TrialBooked.
- The screen is right only where `ShownStatus` (`LeadAssessments.cs:57`) works the step out from the trial dates. Any query or report that reads the stored `Status` shows "Trial booked".
- Fix: in the migration, set 1 → 2 where the trial has started. Or use `ShownStatus` everywhere and say so in a comment.

## Low
- **L1. Old timeline rows get the user's role today, not the role they had then** (`20261202140000_TimelineRoles.cs:46-49`). Someone promoted since shows the new role on old history. Fix: leave old rows NULL (no role shown), or accept and record it.
- **L2. `reassessAfterDays` stored as text that isn't a number is not raised to 7** (`PtInterestNoSale.cs:185`; `TRY_CAST` gives NULL). Rare.
- **L3. Old quote requests all become "Client asked", with no preferred time.** That's acceptable, but it isn't recorded as a decision.
- **L4. Anyone who can create a quote can Decline, not only the MXM it was sent to** (`LeadQuotes.cs:121, 131`). A Club Manager or the CEO can decline. The web follows the server's `canDecline`, so the two agree. Check #140.
- **L5. Sending PT interest needs the `sales.sellFromQuote` tick** (`LeadQuotes.cs:182`). That is a sale permission. Check the mockup's permissions.md for who sends interest.

## Checked and OK
- **Migrations and row-level security:**
  - `IsPlatform` is set and reset around every RLS write in both migrations, Up and Down.
  - `NoSaleReasons` has filter and block predicates.
  - Reasons are seeded per company (a cross join on Tenants, NOT EXISTS), and the migration fails if any company has fewer than 12.
  - New companies get the reasons.
  - Menu 29 rights: everything for the top role; View for Regional Manager, Club Manager and MXM.
  - Down maps the statuses back. Losing new statuses 1–4 to old 1 is expected.
- **Nightly No sale:**
  - it picks only open statuses 1–5 and can run twice safely;
  - quote-only rounds (no trial) are handled;
  - a cancelled quote closes the round only after `ValidTill < today`;
  - "no quote after the trial" closes only when the trial ended more than `noQuoteAfterTrialDays` days ago;
  - the setting is read per company.
- **Decline:** a reason is required, the decliner is stored, and the sender is told.
- **Quote access** (review 2 M1): it is checked again on every read. It needs the lead to be not Lost and the user's `pt.quote` reach to still cover its branch (`LeadQuotes.cs:84-90`), so it ends on Lost, a move, or a role or branch change.

## Missing tests
- Nightly close after a system reason is renamed (H1).
- Sending PT interest at a branch with no MXM (M1), and on a client (M2).
- Migration backfill with old status 1–4 rows and old No sale rows that have a `CloseReason` (M3, M4).
- Decline by a non-MXM user who can create quotes (L4).
- A cancelled quote-only round, before and after its valid-till.

## Open questions
1. Who receives PT interest: one picked person, or every MXM of the branch with the Club Managers as fallback (M1)?
2. Can a client (not only a lead) get PT interest (M2)?
3. Should old No sale rounds be mapped to reasons, or left empty (M3)?
4. Who may Decline, and who may send PT interest (L4, L5)?
