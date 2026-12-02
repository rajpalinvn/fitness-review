# Review 3: origin/integration 08ed1f4 (since review-2, 8fd54d1)

🏗️ BUILD AGENT · fitness-labs · rajpal/stage-6-trials · 849bbba

Read-only: no app code changed, no commits. Two reviewers read the diff; I re-read H1 myself. Everything comes from reading the code, not running it. Paths are under `server/src/FL.Api/` unless said otherwise.

## High

**H1. Convert bypasses the fill-once lock on Email, Gender and Birth date.** Confirmed by reading.
- Where: `Modules/Leads/LeadConvert.cs:146-152` and `:332-335`. Convert writes `user.Email`, `Gender` and `DateOfBirth` straight from the request. It never goes through `DetailChanges` / `EditRightsAsync`. The only check is `EnsureUniqueAsync`.
- Scenario: a Sales Executive without `leads.editLocked` opens Convert on a lead whose email is already filled. In Step 1 they change the email or gender, and it is saved with no reason and no DetailsEdited timeline event.
- Fix: run `DetailChanges.FillOnce` for these three fields with `EditRightsAsync(lead.CurrentBranchId, lead.OwnerUserId)`, require a reason, and call `changes.Write`. Or let Convert fill only empty values. If Convert is meant to allow corrections, say so (open question 1).

## Medium

**M1. A system "Trial ended" follow-up can stop the owner from closing their own follow-up.** Likely.
- Where: `Modules/Leads/LeadFollowUps.cs:172` vs `:246-249`. The "next is already set" check (`ownerOpen`) skips system rows. `RequireNoOpenFollowUpAsync` skips only system "Payment expected" rows, so a system TrialEnded row (`LeadTrials.cs:327`, assigned to the owner) still counts as open.
- Scenario: the owner logs the outcome of a manual follow-up while TrialEnded is also open.
  - With no next follow-up: "Set the next follow-up".
  - With one: "You already have an open follow-up here".
  - They are stuck until they close TrialEnded.
- Fix: use one rule in both places. Either TrialEnded counts as the owner's next follow-up, or `RequireNoOpenFollowUpAsync` leaves it out.

**M2. A branch-scoped user can change an "All branches" package for every branch.** Likely.
- Where: `Modules/Packages/PackagesModule.cs:107` (view) and UpdateAsync (around `:196`). The edit check is a plain `HasAsync` with no branch reach.
- Scenario: a Club Manager at branch A edits the company-wide "Gold 12M". They change its price, deactivate it, or limit it to branch A, and it disappears from branch B's sales.
- Fix: when the user's reach is limited, refuse to edit a package with no branch rows, or one with branches outside their reach.

## Low
- **L1.** The "one open follow-up per staff member" rule is checked and then inserted, with no unique index behind it, so a double click can create two (`LeadFollowUps.cs:172`). Fix: a filtered unique index, or accept the gap.
- **L2.** On a client, Log outcome and Cancel load the client with `clients.edit` (`Modules/Clients/ClientsModule.cs:672-682`). An assignee without that right may get 403 on their own follow-up. Unverified.
- **L3.** The FollowUpSale foreign key is `Restrict` in the migration but `NoAction` in the model config (`20261201120000_FollowUpSale.cs:41`, `LeadConfigurations.cs`). The SQL is the same, but a later `migrations add` may show a pending change.
- **L4.** The LeadEditLocks migration inserts RolePermissions without bumping `PermissionCacheVersion`. This only matters if the API isn't restarted afterwards.
- **L5.** The home-branch move only picks memberships with `StartDate == today` (`LeadHomeBranch.cs:91-99`). If all 3 attempts fail, or the job is down that day, the move is lost for good. Fix: also pick start dates after the last finished run.
- **L6.** `RetryAfter` is 50 minutes (`Infrastructure/Jobs/NightlyJob.cs:113`). A run longer than that can be claimed again by another instance and run twice, so notices may go out twice. Fix: a heartbeat or a longer cutoff.
- **L7.** The duplicate-Ask catch turns every `DbUpdateException` into 409 "already asked", including concurrency and foreign-key errors (`LeadOwnerChange.cs:112-116`). Fix: check for SQL errors 2601/2627, as `ClaimAsync` does.
- **L8.** People lookup: anyone with `leads.view` also gets client cards and timelines, and the reverse, when cross-branch search is on (`Modules/Customers/PeopleLookup.cs:38-60`). This is probably by design; confirm against the mockup's permissions.md.
- **L9.** In the Packages list, the branch filter puts "All branches" packages under every picked branch (`PackagesModule.cs:120`). The web should label them "All branches".

## Review-2 findings: status
- **Fixed:**
  - H1: same-branch cross follow-up, through `RefuseSameBranchAsync` for leads and clients.
  - H2: nightly retry (`Attempts` ≤ 3, conditional claim, `FinishedAt` only on full success).
  - H4: manual move undone (event-based, but see L5).
  - M5: stale owner-change requests (`StaleReasonAsync` re-checks owner, branch, stage, sale and the target's `leads.own`).
  - M6: reading someone else's request.
  - M8: home-branch moves are saved per person; an inactive seller moves the client to Unassigned.
  - M12: Premium PT credit (`MembershipCreditAsync`; the quote trainer is re-checked).
  - M13: rep picker limited to the branch.
  - L1: 500 → 409 (but see L7).
  - L5: MXM migration.
- **Partly fixed:** M4, people lookup (needs `leads.view` or `clients.view`; see L8).
- **Not re-checked in this pass:** M1–M3 (PT-quote access), M7, M9–M11, and the review-2 open questions.

## Checked and OK
- **"All branches" packages:**
  - `SellableAsync` still filters by tenant.
  - The sale branch comes from `SaleBranchAsync` (the lead's branch or my own branch), never from the package.
  - Buy PT uses the target branch.
  - Price doesn't depend on branch.
  - Branch IDs given on save are checked as active branches of the same tenant.
- **Fill-once on Edit:**
  - `DetailChanges` covers every field in `ApplyDetailsAsync`.
  - Rights are worked out on the server from the stored owner and branch.
  - The reason is checked before any change.
  - No other write path (except Convert, H1) changes these fields.
- **Follow-ups:**
  - Log outcome is assignee-only.
  - A manager may Cancel only at Branch or All scope on that branch.
  - A reason (≤ 200 characters) is required from everyone.
  - Staff can't pick Payment expected or Trial ended.
  - The next follow-up is required only from the owner.
  - Lost through Log outcome needs `leads.markLost`, and the assignee doesn't count for it.
- **Migrations:**
  - LeadEditLocks sets and resets `IsPlatform` in Up and Down, and its insert is guarded by NOT EXISTS.
  - FollowUpSale: the column is nullable, the foreign key on (TenantId, Id) blocks another tenant's sale, the filtered unique index is right, and Down runs in a valid order.
  - NightlyRetries only adds a tinyint column, default 1.
- **Nightly claim race:** two instances are blocked by the unique key plus a conditional UPDATE.

## Missing tests
- Convert changing a filled email, gender or birth date without `editLocked` is refused (H1).
- The owner with an open TrialEnded logs the outcome of a manual follow-up (M1).
- A branch-scoped editor changing an "All branches" package (M2). An "All branches" package shows in Convert, Buy PT and Trial options at every branch, including a branch added later.
- A client follow-up closed by an assignee without `clients.edit` (L2).
- Cancel: a manager from another branch, or an Own-scope owner, gets 403. A reason of only spaces is refused.
- Fill-once:
  - an empty locked field filled without `editLocked` needs no reason;
  - a filled field changed with `editLocked` but no reason gets 400.
- Nightly: a failed task followed by a retry; the stop at 3 attempts; an old unfinished claim taken over; a missed start day for the home-branch move (L5).
- Owner change: two Asks at once return 409; approval after the target loses `leads.own`.
- People lookup: a Trainer or Finance user gets nothing.

## Open questions
1. May Convert correct an already filled email, gender or birth date (H1)? If not, H1 must be fixed before merge.
2. "All branches" packages: should only whole-company users (CEO) be able to edit them (M2)?
3. Review-2 questions 1–4 are still open.
