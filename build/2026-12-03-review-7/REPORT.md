# Review 7: integration 877edc7 (since 597fb31)

🏗️ BUILD AGENT · fitness-labs · rajpal/stage-6-trials · 849bbba

Read-only: no app code changed, no commits.

**Scope:** 750a653 (review 5/6 fixes, key fob refunds, complimentary queue, one-open index, sign-in lock, No sale keys, PT interest), 29b4583 (MXM B2: trainer availability, multi-day PT trial, day log, Trials today), 0b0b186 (parity pass) and the tests, merged in 877edc7.

**How it was checked:** two reviewers read the diff. I re-read H1, H2, M1 and M2 myself. Everything comes from reading the code, not running it.

**Not reviewed in depth:** the PT interest rules (review-6 M1/M2) and the web pages.

All paths below are relative to `server/src/FL.Api/`.

## High

**H1. The NoSaleReasonKeys migration fails for every company if any company renamed a system reason.** Confirmed by reading.
- Where: `Data/Migrations/20261203120200_NoSaleReasonKeys.cs:28-31` gives system rows their key by their default **name**. Then `:53-55` stops the whole migration (THROW 50081) if any company has fewer than 5 keys.
- Why it can happen: renaming system reasons was allowed since 597fb31 (`NoSaleReasonsModule.cs:54`, "You can rename it").
- Scenario: one company renamed "Quote expired". The migration stops on the shared database, and the whole deploy is blocked.
- The same weakness exists without an error: `20261203120300_TrainerAvailabilityTrialDays.cs:228-230` keys "Trial not attended" by name. If that row was renamed, `LeadTrialDays.cs:134` never closes the round.
- Fix:
  - give the keys by `IsSystem = 1` plus the seed `SortOrder`, or by the reasons that old assessments already point to, not by name;
  - before applying, run a check on the shared DB: `SELECT TenantId, Name FROM NoSaleReasons WHERE IsSystem=1`.

**H2. Anyone can lock any account, SuperAdmin included, again and again.** Confirmed by reading.
- Where: `Modules/Auth/AuthService.cs:112-135`. The lock is per account only: 5 wrong passwords in 15 minutes lock it for 15 minutes. The only limit left is 50 a minute per IP (`Infrastructure/RateLimiting/AuthRateLimits.cs`).
- Scenario: a script sends 5 wrong passwords for the SuperAdmin's or a CEO's email every 15 minutes, from any IP. That person can never sign in. The only way back in is a password reset.
- Fix: lock per (account, IP) with a looser cap per account, or use a growing delay instead of a hard lock. Never hard-lock platform accounts; alert on them instead.

## Medium

**M1. The sign-in lock message shows which emails exist, and a success doesn't reset the count.** Confirmed by reading.
- Different answers:
  - `AuthService.cs:138` says "Too many wrong passwords… locked for N minutes" only for a real account;
  - an unknown email always gets "Invalid email or password";
  - the timing also differs, because the count and lock writes run only for real accounts.
- No reset: `:124-127` counts every `SignInFailed` in the last 15 minutes, even with a success in between. Scenario: 4 wrong, 1 right, then 1 wrong locks the user.
- Fix:
  - give the same message to every email;
  - count only failures after the last successful sign-in, or after the last unlock.

**M2. A seller can acknowledge their own complimentary line.** Confirmed by reading.
- Where: `Modules/Sales/Complimentary.cs:46-56` checks the scope and branch, but not `sale.SoldByUserId != Me`.
- Scenario: Club Managers and Regional Managers hold the acknowledge right, and they can also sell. A CM gives an item free and acknowledges it themselves.
- Fix: refuse it when the user is the seller, and hide those rows from that user's Today queue.

**M3. Review-5 M1 is still open: anyone who can issue items can bill accessories free or skip the fob deposit.** Confirmed by reading.
- Where: `Modules/Items/ItemsModule.cs` (`Free` in `PrepareAsync` / `FobLineAsync`). Only a reason and `IssueCoversAsync` are checked.
- The new Acknowledge queue reviews it afterwards, but doesn't stop it.
- Fix: require `clients.waive` (or a discount right) when `Free` is set. Or record that acknowledging afterwards is your decision (mockup #141 suggests that).

**M4. Two bookings at once for the same trainer slot: the user loses everything with a vague error.** Likely.
- Where: `Modules/Leads/LeadTrials.cs:288-293` and `LeadTrialDays.cs:46-56`. The lock is per person, not per trainer.
- What happens: two MXMs booking different people into the same slot both pass `FreeAsync`. The unique index `UX_TrialDays_TrainerSlot` stops the second one, but it gets the generic 409 "A record with this value already exists", and the whole booking is rolled back, payment step included.
- Fix: take an applock on `trial-slot:{tenant}:{trainer}`, and map the index to "This slot was just taken; pick another", as `GlobalExceptionHandler.cs:49` does for follow-ups.

**M5. Overlapping slots can be booked twice.** Confirmed by reading.
- Where: `Modules/Trainers/TrainerAvailabilityModule.cs:142, 152` and the index at `20261203120300:189-194`. A slot is taken only on an exact (trainer, date, StartTime) match.
- Scenario: a trial day is booked at 10:00. The trainer's weekly slot or `ptSlotMinutes` then changes to 10:30. The 10:30 slot shows as free and can be booked over the 10:00 hour.
- Fix: in `FreeAsync`, treat a slot as taken when it is within ±`ptSlotMinutes` of a booked day. The database can't guard overlaps, so take the per-trainer lock from M4.

**M6. A booking without day picks skips every slot check.** Confirmed by reading.
- Where: `LeadTrialDays.cs:38-39`. If `PtDays` is missing or empty, the days are saved with `StartTime = NULL`. These days are not checked for leave or free slots, aren't covered by the unique index, and don't block anything in `FreeAsync`.
- Scenario: any API caller books a trainer who is on leave.
- Fix: require picks for new PT trials. Keep NULL only for migrated rows.

**M7. An MXM at branch A can wipe a trainer's branch-B slots and leave.** Confirmed by reading.
- Where: `TrainerAvailabilityModule.cs:76, 124-129`. With Branch scope, you may edit any trainer who shares one branch with you, and `SaveAsync` replaces all of their slots and leave.
- Fix: with Branch scope, replace only the slots in your own branches and keep the others. Leave is per trainer, so decide who owns it.

**M8. Two parts of the trial day rules aren't built.** Confirmed by reading.
- "Client moved it": there is no endpoint to move a day, and picks are capped at `EndDate` (`LeadTrialDays.cs:44`), so the end-date extension (`:59`) never runs.
- "Every day didn't come": the round closes as No sale, but the trial's end isn't set, so it shows as running until the planned end.
- Fix: add a move-day endpoint (check the slot is free, push the end out), and set the trial's end when it is closed for no-show. Or list both as known gaps in the B2 plan.

**M9. The 8 old duplicate follow-up pairs are left open, not closed.** Confirmed by reading.
- Where: `20261203120100_OneOpenStaffFollowUp.cs:26-34`. Only the newest open row of each pair gets `StaffMade = 1`. The older one stays open with `StaffMade = 0`. There is no status change, outcome, event or audit row.
- Safe:
  - it picks the same row on every run;
  - it sets IsPlatform;
  - it skips system rows;
  - the filter matches the code rule;
  - it can't fail on any company.
- Side effects:
  - those 8 people still show two open follow-ups;
  - `RequireNoOpenFollowUpAsync` blocks a new one until both are closed.
- Owner change Move (`LeadOwnership.cs:66-68`) avoids the unique-key error by setting `StaffMade = false`. So it creates two open staff follow-ups again, on purpose.
- Fix: close the older row in the migration (status Cancelled, reason "Duplicate closed by system", plus a timeline event). Or confirm both behaviours are wanted.

**M10. Trainer slots don't yet subtract PT sessions** (`TrainerAvailabilityModule.cs:142`, with a "later" comment). This is fine until B4, but record it in the plan.

## Low
- **L1. Anyone with `pt.quote` can read any trainer's slots, leave notes and free slots, for any branch** (`TrainerAvailabilityModule.cs:87, 172-174`). Fix: limit to trainers in your own branches.
- **L2. A day can be logged again after the round closed as No sale** (`LeadTrialDays.cs:97-138`). Changing it to "attended" doesn't reopen the round. Fix: block re-logging once the round is closed, or reopen the round.
- **L3. Adding leave on a day with booked trial days gives no warning** (`TrainerAvailabilityModule.cs:123-130`).
- **L4. The migration works out "today" as UTC+5:30** (`NoSaleReasonKeys.cs:50`), not from the company's time zone. That's fine while every company is in India.
- **L5. Fob options show another branch's next receipt number to a viewer who can't issue there** (`Modules/Clients/ClientItems.cs`, `KeyFobOptionsAsync`). Fix: return it only when `CanIssue` is true.
- **L6. Fob deposit refunds:**
  - the refund carries no GST reversal (fine if the deposit line has no GST; please confirm);
  - a part refund books the rest as kept straight away (matches the comment and the mockup).
- **L7. The app has no cash or collection report yet.** When one is built, it must subtract `DepositRefunds` by method and branch.

## Review-5 and review-6 status

| Finding | Status | Details |
|---|---|---|
| R5 H1: refund left no money record | Fixed | `DepositRefund` row with amount, kept amount, method, reference, branch, its own `-RF` number per branch, a `SaleLineId` link, in one transaction |
| R5 M1: free items without the waive right | Open | M3 above |
| R5 M2: `bill-options` leaked other branches | Fixed | `SellsAtAsync` plus `SeesPersonAsync` |
| R5 L1: Waive had no branch check | Fixed | |
| R6 H1: renamed system reason stopped the nightly close | Fixed in code | Lookup by `SystemKey` (`LeadAssessments.cs:220`). The migration's key backfill has the problem in H1 above |
| R6 M3: old No sale rounds had no reason | Fixed | Mapped to "Other (old data)" |
| R6 M4: old "trial running" stored as "Trial booked" | Fixed | 1 → 2 where the trial has started |
| R6 L2: non-number `reassessAfterDays` not raised | Fixed | |
| R6 M1, M2, L4, L5 (PT interest) | Not re-checked | |

## Checked and OK
- **Refunds:**
  - the amount is checked: above 0, at most what is left, 2 decimals;
  - the payment method must be active, with a reference where the method needs one;
  - the branch is checked;
  - two refunds at once fail on the fob's RowVersion inside one transaction.
- **Complimentary queue:** filtered by branch reach and the picked branch, with no leak across branches. Acknowledging twice gives 409.
- **Migrations:**
  - IsPlatform is set and reset around every RLS write;
  - the new tables have RLS predicates;
  - the backfills (kept amounts, earlier complimentary lines marked acknowledged, once-per-client) are correct;
  - the permission grants have no duplicates.
- **Follow-up index:** the unique-key error maps to a clear 409 (`GlobalExceptionHandler.cs:49`).
- **Trainer slots and trial days:**
  - weekly slot overlap is checked across branches, including slots that cross midnight;
  - past times are left out in company local time;
  - the day count is min(Sessions, Days), one per date, all within the trial;
  - who logs a day: the trainer (Own), the branch MXM or CM (Branch), the top role (All). The date must be today or earlier.
- **Trials today:** filtered by own days, branch scope and the picked branches.

## Missing tests
- **Migrations:** NoSaleReasonKeys with a renamed system reason (H1); OneOpenStaffFollowUp against the 8 real duplicate pairs.
- **Sign-in:**
  - a platform or CEO account under repeated wrong passwords (H2);
  - the same message for unknown and locked emails;
  - a success between failures resets the count.
- **Complimentary and free items:** a seller acknowledging their own line; Free without the right.
- **Slots and trial days:**
  - two bookings racing for the same trainer slot;
  - an overlap after `ptSlotMinutes` changes;
  - a booking with no day picks while the trainer is on leave;
  - a Branch-scope availability save keeping other branches' slots;
  - free slots read across branches;
  - re-logging a day after No sale;
  - all days missed closing the round and setting the end.
- **Owner change:** Move when the new owner already has an open staff follow-up.

## Open questions
1. **Before applying NoSaleReasonKeys to the shared DB:** may I run the read-only check `SELECT TenantId, Name FROM NoSaleReasons WHERE IsSystem=1` to see whether any company renamed a system reason?
2. **The sign-in lock:** per account (now), per account and IP, or a growing delay? And should SuperAdmin ever be hard-locked?
3. **The 8 duplicate follow-up pairs:** close the older row in the migration, or leave both open?
4. **Free items:** is acknowledging afterwards enough, or is the waive right needed up front?
5. **"Client moved it" and early end on no-show:** build them now, or later?
