# Bugfix 1203 & Review 7 Fixes — Hydrogen Report

- **Branch**: `hydrogen/bugfix-1203` (branched from `origin/integration` at `6df911e`, NOT `hydrogen/pt-session-policy`)
- **Latest commit**: `9937b85` (11 commits ahead of `origin/integration`, one commit per item)
- **Migrations**: Verified on throwaway LocalDB only; **none applied to the shared SQL database**. After merging, TEAMMATE should apply:
  - `20261203120200_NoSaleReasonKeys` (updated for idempotency / renamed reasons)
  - `20261203120300_TrainerAvailabilityTrialDays` (updated for idempotency / renamed `Trial not attended`)
  - `20261203140000_KeyFobAssignments`
  - `20261203140100_CloseDuplicateOpenFollowUps`
  - `20261203140200_TrialEndedEarlyAt`

---

## Per-Item Summary

### A. Tester bugs

#### 1. Key fob refund on a reused fob tied to fob assignment (`c2f959e`)
- **What changed**: Added `KeyFobAssignment` entity (`KeyFobs.CurrentAssignmentId` and `DepositRefunds.KeyFobAssignmentId`) and RLS-enabled migration `20261203140000_KeyFobAssignments` backfilling historical assignments and linking existing deposit refunds. `AssignFobAsync` creates a new `KeyFobAssignment` row and resets `KeyFobs.DepositForfeited = 0`, `Available` allows both `InStock` and `Returned`, and `ClientItems` (`WithItemsAsync`, `AssignedFobAsync`, `ReturnKeyFobAsync`, `LostKeyFobAsync`, `ReplaceKeyFobAsync`, `RefundDepositAsync`) resolves and settles the deposit strictly on that client's `KeyFobAssignment` so refunding client B never touches client A's earlier deposit record.
- **Files**:
  - `server/src/FL.Api/Data/AppDbContext.cs`
  - `server/src/FL.Api/Data/Configurations/ItemConfigurations.cs`
  - `server/src/FL.Api/Data/Entities/Items.cs`
  - `server/src/FL.Api/Data/Migrations/20261203140000_KeyFobAssignments.cs`
  - `server/src/FL.Api/Data/Migrations/20261203140000_KeyFobAssignments.Designer.cs`
  - `server/src/FL.Api/Data/Migrations/AppDbContextModelSnapshot.cs`
  - `server/src/FL.Api/Modules/Clients/ClientItems.cs`
  - `server/src/FL.Api/Modules/Items/ItemsModule.cs`
  - `server/tests/FL.IntegrationTests/Clients/ItemsTests.cs`
- **Tests**: `ItemsTests.Reused_key_fob_refund_is_tied_to_assignment_and_never_touches_earlier_clients_deposit`; Playwright `specs/items-fobs.spec.ts`.

#### 2. "Move lead" with "Make owner" closes/hands over open follow-up (`2b67252`)
- **What changed**: Updated `LeadOwnership.cs` (`ChangeOwnerWithHandoverAsync` and `GivePersonAsync`) so `Handover.Move` inspects both `db.FollowUps` and tracked `db.FollowUps.Local` rows before deciding `StaffMade`, allowing "Move lead" with "Make owner" to close/hand over existing open staff follow-ups cleanly without tripping the one-open-staff-follow-up unique constraint.
- **Files**:
  - `server/src/FL.Api/Modules/Leads/LeadOwnership.cs`
  - `server/tests/FL.IntegrationTests/Leads/MoveRulesTests.cs`
- **Tests**: `MoveRulesTests.Move_with_make_owner_succeeds_when_old_owner_has_open_follow_up`; Playwright `specs/owner-change.spec.ts`.

#### 3. MXM direct link opens lead when accessible via PT scope (`3a17bd4`)
- **What changed**: Extended `LeadQuotes.QuoteAccessAsync` so branch users holding `pt.quote` can open a lead whenever an open `PtQuoteRequest`, open valid `PtQuote`, or active pre-quote `Assessment` (`TrialBooked`, `TrialRunning`, `FormPending`, `Assessed`) exists. Updated web routing and direct page (`LeadDirectPage` in `LeadsPage.tsx`, `LeadDetailRoute` in `App.tsx`) to permit `pt.quote` holders on `/leads/:id`.
- **Files**:
  - `server/src/FL.Api/Modules/Leads/LeadQuotes.cs`
  - `apps/web/src/App.tsx`
  - `apps/web/src/pages/leads/LeadsPage.tsx`
  - `server/tests/FL.IntegrationTests/Leads/PtQuoteTests.cs`
  - `apps/web/e2e/specs/pt-quotes.spec.ts`
- **Tests**: `PtQuoteTests.Mxm_can_open_lead_with_active_branch_pt_request_or_assessment`; Playwright `specs/pt-quotes.spec.ts` (direct `/leads/:id` navigation assertion).

---

### B. Review 7 fixes

#### 4. Sign-in throttling per `(email, ip)`, growing delay, no SuperAdmin hard lock, no email enumeration (`90b6309`)
- **What changed**: Updated `AuthRateLimits.cs` (`LoginFailWindowMinutes = 15`, `LoginHardLockFailures = 5`, `LoginDelayCsv`) and `AuthService.cs` (`LoginAsync`): counts sign-in failures per `(email, ip)` since the latest `SignIn`/`PasswordChanged`/`PasswordResetByEmail` event, applies progressive delays (`0, 0, 2, 5, 15, ...` seconds), hard-locks only non-platform accounts (`TenantId != null`) per `(email, ip)` so `SuperAdmin` (`TenantId == null`) is never hard-locked, resets count on successful login, and returns identical `InvalidLogin` / `TooManyAttempts` text for known and unknown emails.
- **Files**:
  - `server/src/FL.Api/Infrastructure/RateLimiting/AuthRateLimits.cs`
  - `server/src/FL.Api/Modules/Auth/AuthService.cs`
  - `server/tests/FL.IntegrationTests/Tenancy/RateLimitTests.cs`
- **Tests**: `RateLimitTests.Five_wrong_passwords_lock_that_account_and_ip_with_generic_message_and_another_ip_still_works`, `RateLimitTests.Growing_delay_applies_and_success_resets_failure_count`, `RateLimitTests.SuperAdmin_is_never_hard_locked`, `RateLimitTests.Unknown_emails_get_the_same_progression_without_enumeration`; Playwright `specs/auth-screens.spec.ts`.

#### 5. Seller cannot acknowledge own complimentary item (`81e9a23`)
- **What changed**: Updated `Complimentary.cs`: `Open` Today queue excludes rows where `s.SoldByUserId == me`, and `AcknowledgeAsync` returns `403 Forbidden` when `sale.SoldByUserId == Me`. Sales of complimentary items remain unblocked and await acknowledgement by another eligible manager.
- **Files**:
  - `server/src/FL.Api/Modules/Sales/Complimentary.cs`
  - `server/tests/FL.IntegrationTests/Clients/ItemsTests.cs`
- **Tests**: `ItemsTests.Seller_cannot_acknowledge_own_complimentary_item_while_other_manager_can`; Playwright `specs/review4-mxm.spec.ts`.

#### 6. Idempotent migration closing older duplicate open staff follow-ups (`4db480a`)
- **What changed**: Added `20261203140100_CloseDuplicateOpenFollowUps` (`SnapshotMigration`, SQL-only) which finds duplicate open staff follow-ups per person, cancels older rows (`Status = 3`, `CloseReason = N'Duplicate closed by system'`, `ClosedAt = SYSUTCDATETIME()`), and appends one `FollowUpsClosed` (`Type = 33`) `PersonEvents` entry per affected person. Guarded with `StaffMade = 1` / `Status = 1` filters so re-runs are no-ops. Not applied to shared DB.
- **Files**:
  - `server/src/FL.Api/Data/Migrations/20261203140100_CloseDuplicateOpenFollowUps.cs`
  - `server/tests/FL.IntegrationTests/FollowUps/CloseDuplicateOpenFollowUpsMigrationTests.cs`
- **Tests**: `CloseDuplicateOpenFollowUpsMigrationTests.Closes_older_duplicate_open_follow_up_and_is_safe_to_rerun`.

#### 7. Trainer slots: overlap validation, multi-day leave checks, per-trainer booking lock & clear 409 (`a445aa0`)
- **What changed**: Updated `TrainerAvailabilityModule.cs` (`FreeAsync` overlap checks `< ptSlotMinutes`, `HasWeeklySlotsAsync`, `LeaveDatesAsync`), `LeadTrials.cs` (per-trainer `trial-slot:{tenant}:{trainer}` applock before `AddTrialDaysAsync`), `LeadTrialDays.cs` (requires `ptDays` whenever weekly slots exist at the branch, checks trainer leave across all trial dates even for unscheduled trials, wraps `MoveTrialDayAsync` in the per-trainer slot lock), and `GlobalExceptionHandler.cs` (maps `UX_TrialDays_TrainerSlot` to HTTP `409` `"This trainer slot was just taken. Pick another."`).
- **Files**:
  - `server/src/FL.Api/Infrastructure/Logging/GlobalExceptionHandler.cs`
  - `server/src/FL.Api/Modules/Leads/LeadTrialDays.cs`
  - `server/src/FL.Api/Modules/Leads/LeadTrials.cs`
  - `server/src/FL.Api/Modules/Trainers/TrainerAvailabilityModule.cs`
  - `server/tests/FL.IntegrationTests/Leads/ReviewSixB2Tests.cs`
- **Tests**: `ReviewSixB2Tests.Slot_overlap_and_leave_checks_block_invalid_multi_day_bookings`; Playwright `specs/assessments.spec.ts`, `specs/review5-b2.spec.ts`.

#### 8. MXM can edit only their own branch's trainer slots (`b68b901`)
- **What changed**: Scoped `TrainerAvailabilityModule` (`EditAccessAsync`, `GetAsync`, `SaveAsync`, `FreeAsync`): a `Branch`-scoped user (MXM / CM) only sees and replaces `TrainerWeeklySlots` belonging to their own branches while other branches' slots remain preserved; cross-branch slot overlap is still checked across all branches; saving a slot for another branch returns `403 Forbidden`; modifying leave for a multi-branch trainer when caller does not cover all of the trainer's branches is forbidden (existing leaves preserved on UI save); `pt.quote` `GetAsync` and `FreeAsync` are likewise scoped to the caller's branches.
- **Files**:
  - `server/src/FL.Api/Modules/Trainers/TrainerAvailabilityModule.cs`
  - `server/tests/FL.IntegrationTests/Leads/ReviewSixB2Tests.cs`
- **Tests**: `ReviewSixB2Tests.Mxm_edits_only_own_branch_slots_and_preserves_other_branch_slots_and_leave`; Playwright `specs/review5-b2.spec.ts`.

#### 9. Ending a trial early takes effect immediately (`814ad56`)
- **What changed**: Added `Trial.EndedEarlyAt` (`DateTime?`) + migration `20261203140200_TrialEndedEarlyAt` and `EndTrialEarlyAsync` in `LeadTrials.cs`. Calling `EndTrialEarlyAsync` when every PT trial day is logged "didn't come" (`LeadTrialDays.cs`) or when an MXM closes an active PT round as `No sale` (`LeadAssessments.cs`) immediately sets `EndedEarlyAt`, caps `EndDate` to today when already started, cancels remaining unlogged `TrialDays` to free trainer slots, and closes the open "Trial ended" follow-up. Updated `IsRunning`, `AnyTrialRunningAsync`, `ShownStatus`, `LeadsModule` SQL (`TrialApproval`/`TrialEnded`), `CustomerQueries.CrossReachSql`, `LeadOwnership`, `LeadRelease`, `LeadConvert`, `LeadFitnessForms`, and nightly/adjust calculations so early-ended trials take effect immediately rather than waiting until day end.
- **Files**:
  - `server/src/FL.Api/Data/Entities/Trial.cs`
  - `server/src/FL.Api/Data/Migrations/20261203140200_TrialEndedEarlyAt.cs`
  - `server/src/FL.Api/Data/Migrations/20261203140200_TrialEndedEarlyAt.Designer.cs`
  - `server/src/FL.Api/Data/Migrations/AppDbContextModelSnapshot.cs`
  - `server/src/FL.Api/Modules/Customers/CustomerQueries.cs`
  - `server/src/FL.Api/Modules/Leads/LeadAssessments.cs`
  - `server/src/FL.Api/Modules/Leads/LeadConvert.cs`
  - `server/src/FL.Api/Modules/Leads/LeadFitnessForms.cs`
  - `server/src/FL.Api/Modules/Leads/LeadOwnership.cs`
  - `server/src/FL.Api/Modules/Leads/LeadRelease.cs`
  - `server/src/FL.Api/Modules/Leads/LeadTrialDays.cs`
  - `server/src/FL.Api/Modules/Leads/LeadTrials.cs`
  - `server/src/FL.Api/Modules/Leads/LeadsModule.cs`
  - `server/tests/FL.IntegrationTests/Leads/ReviewSixB2Tests.cs`
- **Tests**: `ReviewSixB2Tests.Ending_trial_early_takes_effect_immediately`; Playwright `specs/trials.spec.ts`, `specs/assessments.spec.ts`.

#### 10. Health/fitness form data hidden from Finance as well as SE/SM (`80a3c96`)
- **What changed**: Verified `LeadFitnessForms.HealthHiddenAsync` checks `trials.logDay == PermissionScope.None` (covering `SALES_EXECUTIVE`, `SALES_MANAGER`, and `FINANCE` without violating `NoRoleNameChecksTests`), while `FINANCE` defaults also deny lead/client views (`leads.view = None`, `clients.view = None`). Updated comments in `LeadFitnessForms.cs`, `FitnessForm.cs`, and `FitnessForm.tsx`, and added an integration test verifying both `SALES_MANAGER` and `FINANCE` (default `404`, and `healthHidden = true`, `health = null`, `healthOther = null`, `PUT -> 403` even if granted `leads.view`).
- **Files**:
  - `apps/web/src/pages/leads/FitnessForm.tsx`
  - `server/src/FL.Api/Data/Entities/FitnessForm.cs`
  - `server/src/FL.Api/Modules/Leads/LeadFitnessForms.cs`
  - `server/tests/FL.IntegrationTests/Leads/MxmB3Tests.cs`
- **Tests**: `MxmB3Tests.Health_is_hidden_from_sales_manager_and_finance`, `NoRoleNameChecksTests.No_role_name_or_id_in_modules`; Playwright `specs/assessments.spec.ts`.

#### 11. Robust `NoSaleReasonKeys` & `trialNotAttended` migrations (`9937b85`)
- **What changed**: Made `20261203120200_NoSaleReasonKeys.cs` and `20261203120300_TrainerAvailabilityTrialDays.cs` handle renamed system reasons, pre-existing `SystemKey` values, and partial schema/data states safely: guarded column/index creation (`COL_LENGTH` / `sys.indexes`), name match guarded by `SystemKey IS NULL AND NOT EXISTS (...)`, fallback match by original `IsSystem` + `SortOrder` (7–12), and `INSERT` fallback for any still-missing system key so `UX_NoSaleReasons_TenantId_SystemKey` never hits duplicates and `THROW 50081` is avoided when reasons were renamed or reordered.
- **Files**:
  - `server/src/FL.Api/Data/Migrations/20261203120200_NoSaleReasonKeys.cs`
  - `server/src/FL.Api/Data/Migrations/20261203120300_TrainerAvailabilityTrialDays.cs`
  - `server/tests/FL.IntegrationTests/Leads/NoSaleReasonKeysMigrationTests.cs`
- **Tests**: `NoSaleReasonKeysMigrationTests.Handles_renamed_system_reasons_partial_keys_and_missing_rows`, `NoSaleReasonKeysMigrationTests.Clean_schema_handles_renamed_reasons_and_reapply_sql_safely`.

---

## Verification Summary (after all edits)

- **Full `.NET` test suite** (`dotnet test server/FL.sln --nologo`):
  - `FL.IntegrationTests`: **498 passed, 0 failed, 0 skipped** (6m 34s) on throwaway LocalDB DBs
  - `FL.UnitTests`: 0 tests matched in repo (empty unit test assembly)
- **Web build** (`pnpm.cmd web:build`): **passed** (`tsc --noEmit && vite build`)
- **Playwright E2E** (throwaway LocalDB + isolated ports):
  - Specs: `items-fobs.spec.ts`, `owner-change.spec.ts`, `pt-quotes.spec.ts`, `auth-screens.spec.ts`, `review4-mxm.spec.ts`, `assessments.spec.ts`, `review5-b2.spec.ts`, `trials.spec.ts`
  - Result: **16 passed, 0 failed** (1.6m)

## Anything not done / notes
- **Shared database**: Untouched per standing rules; TEAMMATE should apply the new/updated migrations after merge.
- **UI Playwright coverage gaps**: No new dedicated Playwright specs were added for multi-branch MXM trainer availability editing (`b68b901` UI uses filtered `branches` from `GetAsync`), immediate early trial end (`assessments.spec.ts`/`trials.spec.ts` cover existing flows while early end is covered by `ReviewSixB2Tests.Ending_trial_early_takes_effect_immediately`), or Finance opening a fitness form (`FINANCE` has no `leads.view`/`clients.view` by default; `healthHidden` UI rendering in `FitnessForm.tsx` and backend rules are covered by `MxmB3Tests.Health_is_hidden_from_sales_manager_and_finance`).
