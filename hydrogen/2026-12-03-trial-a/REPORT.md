# Trial A Report — Setup & Code Review of Commit `597fb31`

- **Agent**: HYDROGEN (`fitness-labs-hydrogen`)
- **Branch / Commit**: `hydrogen/trial-a` @ `597fb31` (`Merge branch 'teammate/review4-mxm-b1' into integration`, compared against `597fb31^`)
- **Date**: 2026-12-03
- **Mode**: Read-only review (no tracked files modified in `fitness-labs-hydrogen` or `fitness-labs`)

---

## Part 1 — Environment Setup & Build/Test Verification

1. **Git Worktree**: Created `D:\Rajpal Singh 2\Antigravity-2\fitness-labs-hydrogen` on branch `hydrogen/trial-a` from `origin/integration` (`597fb31`). `D:\Rajpal Singh 2\Antigravity-2\fitness-labs` remains untouched on `rajpal/stage-6-trials`.
2. **Standing Rules**: Saved in `C:\Users\rajpal\.gemini\GEMINI.md` (scoped explicitly to `fitness-labs-hydrogen`) and `D:\Rajpal Singh 2\Antigravity-2\fitness-labs-hydrogen\CLAUDE.local.md` (gitignored).
3. **Build & Test Results** (using isolated throwaway LocalDB databases and isolated E2E ports; `pnpm.cmd` used because `pnpm.ps1` is blocked by PowerShell execution policy):
   - **API build** (`dotnet build server/FL.sln`): **Passed** (0 errors, 3 pre-existing compiler warnings).
   - **Web install & build** (`pnpm.cmd install --frozen-lockfile`, `pnpm.cmd web:build` = `tsc --noEmit && vite build`): **Passed** (0 errors, 146 modules transformed).
   - **.NET tests** (`dotnet test server/FL.sln --no-build` against throwaway LocalDB DB):
     - `FL.UnitTests`: 0 tests present.
     - `FL.IntegrationTests`: **Passed — 479 passed, 0 failed, 0 skipped** (5m 44s).
   - **Playwright E2E** (`pnpm.cmd test:ui` against throwaway LocalDB DB `FitnessLabs_E2E_Hydrogen` with `FL_TEST_EMAIL=off`): **Passed — 73 passed, 0 failed** (5.1m).

---

## Part 2 — Code Review Findings (`597fb31^..597fb31`)

### High

#### 1. `QuoteAccessAsync` blocks MXM from opening leads shown in Today (`PT interest`, `Ready to quote`, `Quotes expiring`)
- **Where**: `server/src/FL.Api/Modules/Leads/LeadQuotes.cs:69-75`, `LeadQuotes.cs:78-80`, `LeadQuotes.cs:342-354`, `LeadQuotes.cs:377-413`; `apps/web/src/pages/TodayPage.tsx:180-217`, `TodayPage.tsx:362`; `server/src/FL.Api/Data/SeedData.Permissions.cs:72,91`
- **What goes wrong**:
  - Commit `597fb31` broadened Today's `"PT interest"` (`QuoteRequestsForMeAsync`, `LeadQuotes.cs:343-351`) to show open PT interests to **any** user with `pt.quote` at `Branch` or `All` (`r.AskedUserId == me || all || branches.Contains(c.CurrentBranchId)`), and added `"Ready to quote"` (`ReadyToQuoteAsync`, `LeadQuotes.cs:377-394`) and `"Quotes expiring"` (`QuotesExpiringAsync`, `LeadQuotes.cs:397-413`) for all `pt.quote` holders at `Branch`/`All`.
  - On the web (`TodayPage.tsx:188,199,211,362`), clicking any lead row in these three sections opens `<LeadProfile id={quoteLead} />`, which calls `GET /api/v1/leads/{id}`.
  - However, `MXM` has `leads.view = None` and `pt.quote = Branch` (`SeedData.Permissions.cs:72,91`), so `CanSeeAsync` is `false` and lead access relies on `QuoteAccessAsync` (`LeadQuotes.cs:69-75`). `QuoteAccessAsync` still requires `r.AskedUserId == Me` (on an `Open` `PtQuoteRequest`) or `q.CreatedByUserId == Me` (on an `Open` `PtQuote`). Consequently:
    1. In `"PT interest"`, an MXM clicking a lead sent to another MXM/CM in their branch gets **404 Not Found** (`LoadQuoteLeadAsync` / `GetAsync`), and cannot call `DeclineInterestAsync` even though `OpenRequestAsync` (`LeadQuotes.cs:121`) sets `CanDecline = view.AskedUserId == Me || canQuote` and `DeclineInterestAsync` (`LeadQuotes.cs:131`) allows `CanCreateQuoteAsync`.
    2. In `"Ready to quote"`, booking a PT trial closed the `PtQuoteRequest` to `Done` (`LeadAssessments.cs:70,80`), and no `PtQuote` exists yet — so **even the MXM who booked the trial** gets **404 Not Found** when opening the lead from Today.
    3. In `"Quotes expiring"`, an MXM clicking a lead whose quote was created by another MXM/CM in their branch gets **404 Not Found**.
  - (Similarly, `AskedForQuoteAsync` at `LeadQuotes.cs:78-80` only checks `r.AskedUserId == Me`.)
- **How sure**: Confirmed by reading.
- **Suggested fix**: In `QuoteAccessAsync` (`LeadQuotes.cs:69-75`), grant access to non-Lost leads when the caller's `pt.quote` reach covers the lead's branch (`Branch` or `All` via `CanCreateQuoteAsync` / `StillQuoterAsync`) **and** the lead has open PT work: an `Open` `PtQuoteRequest`, an open `Assessment` round (`TrialBooked`/`TrialRunning`/`FormPending`/`Assessed`/`QuoteSent`), or an `Open` unexpired `PtQuote` (keeping `r.AskedUserId == Me || q.CreatedByUserId == Me` as a subset). Update `AskedForQuoteAsync` similarly if branch-wide PT trial booking from open interest is intended.

#### 2. Web vs Server permission mismatch on Client follow-ups (`ClientProfile.tsx` vs `ClientsModule.cs` & `LeadFollowUps.cs`)
- **Where**: `apps/web/src/pages/clients/ClientProfile.tsx:101,182-187,214`; `server/src/FL.Api/Modules/Clients/ClientsModule.cs:692-709,887-896`; `server/src/FL.Api/Modules/Leads/LeadFollowUps.cs:305-321`; `apps/web/src/pages/leads/FollowUpDialogs.tsx:199,295-300`
- **What goes wrong**:
  - Commit `597fb31` changed `ClientsController.LogOutcome` and `CancelFollowUp` (`ClientsModule.cs:890-896`) and `ClientService.LogOutcomeAsync` / `CancelFollowUpAsync` (`ClientsModule.cs:698-709`) from `clients.edit` to `clients.view` (`crossOk: true`), so follow-up assignees without `clients.edit` (e.g., `MXM` with `clients.view = Branch` and `clients.edit = None`, a `SALES_EXECUTIVE` on another SE's client where `clients.edit = Own`, or cross-branch assignees) and managers with `leads.assign` (`CloseAnyFollowUp`) can log outcomes or close follow-ups on clients, matching `/follow-ups` (`FollowUpsPage.tsx:34`).
  - **Mismatch 1 (Web blocks what server allows)**: `ClientProfile.tsx:182,185` still wraps Next Step's `Close` and `Log outcome` buttons in `p.can.edit &&`, and `ClientProfile.tsx:214` passes `canAct={p.can.edit}` to `TimelinePanel`. Because `p.can.edit` is `false` for `MXM`, for non-owner `SE`, and for all cross-branch clients (`ClientsModule.cs:583-586`), these users cannot log outcomes or close follow-ups from `ClientProfile` even though the API and `/follow-ups` allow it.
  - **Mismatch 2 (Server allows adding next follow-up without `clients.edit`)**: `ClientsModule.cs:692-696,887` still requires `clients.edit` to add a follow-up on a client, and `ClientProfile.tsx:98,222` blocks adding follow-ups when `!p.can.edit`. Yet `LogOutcomeAsync` (`ClientsModule.cs:698-703`) only checks `clients.view`, and `LogOutcomeOnAsync` (`LeadFollowUps.cs:305-321`) creates `request.Next` via `AddFollowUpAsync` without checking `clients.edit`, while `OutcomeDialog` (`FollowUpDialogs.tsx:199,295-300`) shows `"Set a next follow-up"` to any client follow-up assignee (accessible via `/follow-ups`).
- **How sure**: Confirmed by reading.
- **Suggested fix**:
  1. In `ClientProfile.tsx:182-187,214`, remove the `p.can.edit &&` / `canAct={p.can.edit}` gates on `Log outcome` and `Close` and rely on `canClose` (matching `LeadProfile.tsx` and `FollowUpsPage.tsx`).
  2. Decide whether a client follow-up assignee without `clients.edit` may schedule `request.Next` from `Log outcome`: either enforce `clients.edit` when `request.Next` is non-null on a client (and gate `nextStep` in `OutcomeDialog` accordingly) or document that `Log outcome` intentionally permits setting the next follow-up for any assignee.

---

### Medium

#### 3. Renaming a system `NoSaleReason` breaks `CloseStaleAssessmentsAsync` (and renaming `"Other"` breaks remark validation)
- **Where**: `server/src/FL.Api/Modules/Leads/LeadAssessments.cs:31,178,212-228,231`; `server/src/FL.Api/Modules/Leads/NoSaleReasonsModule.cs:10-12,100`; `apps/web/src/pages/NoSaleReasonsPage.tsx:83,107-108`; `apps/web/src/pages/leads/Assessments.tsx:57`
- **What goes wrong**:
  - `NoSaleReasonsModule.cs:10-12,100` and `NoSaleReasonsPage.tsx:83,107-108` allow the CEO to rename `IsSystem = true` rows (`"System rows are the app's own reasons for the nightly closes: rename only"`).
  - However, `CloseStaleAssessmentsAsync` (`LeadAssessments.cs:212-227`) matches system reasons by hardcoded `Name` strings (`"Quote expired"`, `"Quote cancelled"`, `"Trial cancelled"`, `"No quote after trial"`) via `reasons.FirstOrDefault(r => r.TenantId == a.TenantId && r.Name == why)`. If the CEO renames any of those 4 rows, `reason` is `null` and `if (reason is null) continue;` (`LeadAssessments.cs:227`) silently skips closing all matching stale rounds forever. Worse, `LeadAssessments.cs:231` still returns `closing.Count` instead of the actual number closed, so `NightlyJob` logs false closes.
  - Similarly, `LeadAssessments.cs:31,178` and `Assessments.tsx:57` identify `"Other"` by `Name == "Other"`, so renaming `"Other"` disables required-remark validation.
- **How sure**: Confirmed by reading.
- **Suggested fix**: Add a nullable `SystemKey` column to `NoSaleReasons` (mirroring `FollowUpTypes.SystemKey` and `LostReasons.SystemKey`), populate it in migration + `TenantsModule`, look up system reasons in `CloseStaleAssessmentsAsync` and `"Other"` by `SystemKey` instead of `Name`, and track/return the actual count closed.

#### 4. Helper's `AskLost` next follow-up UI shows wrong assignee and hides option when owner has an open follow-up
- **Where**: `apps/web/src/pages/leads/FollowUpDialogs.tsx:53,106,192,199`; `server/src/FL.Api/Modules/Leads/LeadFollowUps.cs:178-179,318`
- **What goes wrong**:
  - Commit `597fb31` changed `LeadFollowUps.cs:178,318` so a helper (without `leads.markLost`) logging an `AskLost` outcome can add a next follow-up **for themselves** (`selfOk: askLost && !canLost && ownerId != Me`), defaulting `AssignedToUserId == null` to `Me`.
  - In `FollowUpDialogs.tsx:199`, `nextStep` was enabled for `onlySave`, rendering `useFollowUpForm`. When `!canAssign` (normal for SE helpers and cross-branch), `FollowUpDialogs.tsx:106` displays **`Assigned to <ownerName> (lead owner).`**, contradicting both line 291 (`"You may add a follow-up of your own."`) and server behavior (which assigns it to `Me`). If a helper does hold `leads.assignFollowUp`, line 53 still defaults `assignee` to `lead.ownerUserId` instead of `me?.id`.
  - Additionally, if the lead owner already has an open follow-up (`ownerOpen` at line 192 is truthy), `nextStep` at line 199 hides `"Set a next follow-up"` even though the helper has no open follow-up of their own and `LeadFollowUps.cs:318` (`selfOk`) allows it.
- **How sure**: Confirmed by reading.
- **Suggested fix**: Pass `selfOnly={onlySave}` into `useFollowUpForm` so it defaults/locks to `me.id` and displays `"Assigned to you."`; when `onlySave` is true, check whether `me` (not `ownerOpen`) already has an open staff follow-up before hiding `nextStep`.

#### 5. `QuoteBox` does not close a `quoteOnly` `LeadProfile` when PT interest is declined
- **Where**: `apps/web/src/pages/leads/QuoteBox.tsx:39`; `apps/web/src/pages/leads/LeadProfile.tsx:196-197`; `server/src/FL.Api/Modules/Leads/LeadQuotes.cs:69-75,124-142`
- **What goes wrong**:
  - Commit `597fb31` changed `QuoteBox.tsx:39` from `dialog === "create"` to `dialog && typeof dialog === "object"` (which only matches `CancelQuoteDialog`).
  - When an MXM who sees a lead only via an open PT interest (`p.quoteOnly == true`) clicks **Decline** (`dialog === "decline"`), `DeclineInterestAsync` sets `PtQuoteRequest.Status = Declined`. If the MXM has no open quote on that lead, `QuoteAccessAsync` immediately becomes `false`, so `done()` invalidating `quoteKey(personId)` triggers a **404 Not Found** on `GET /api/v1/leads/{id}/quotes` (and any other action on the still-open `LeadProfile` drawer).
- **How sure**: Confirmed by reading.
- **Suggested fix**: In `QuoteBox.tsx:39`, also call `onAccessEnds(text)` when `dialog === "decline"` and the user has no remaining open quote on the lead (or check the returned `QuoteBox` / catch 404).

---

### Low

#### 6. `CloseStaleAssessmentsAsync` uses strict `>` vs setting text `"when its trial ended this many days ago"`
- **Where**: `server/src/FL.Api/Modules/Leads/LeadAssessments.cs:216`; `server/src/FL.Api/Modules/Settings/Keys/PtSettingKeys.cs:21-23`
- **What goes wrong**: `PtSettingKeys.cs:22` describes `noQuoteAfterTrialDays` (default `2`) as `"when its trial ended this many days ago and no quote was made"`. `LeadAssessments.cs:216` checks `today.DayNumber - t.EndDate.DayNumber > waits[x.a.TenantId]` (`>`), so with `2` days, a trial ending on day `D` is not closed on `D + 2` (`2 > 2` is false) and waits until `D + 3` (consistent with `ReviewFourMxmTests.cs:210` using `AddDays(-3)`). By contrast, `ReassessAfterDays` (`ClientPt.cs:39`) and `ExClientAfterDays` (`LeadTrials.cs:130`) use `>=`.
- **How sure**: Confirmed by reading (boundary intent is slightly ambiguous between setting text and test).
- **Suggested fix**: Confirm whether day `D + N` should close (`>=`) or wait until `D + N + 1` (`>`), and align `LeadAssessments.cs:216` or `PtSettingKeys.cs:22`.

#### 7. `Assessments.tsx` `CloseDialog` leaves quote, timeline, Today, and client count queries stale
- **Where**: `apps/web/src/pages/leads/Assessments.tsx:40-44`
- **What goes wrong**: When `CloseDialog` closes a round as No sale, `LeadAssessments.cs:180-185` also cancels any open `PtQuote` and writes a `PersonEvent`. `Assessments.tsx:40-44` only invalidates `["trials", personId]`, leaving `["lead-quotes", personId]`, `["lead-timeline", personId]` / `["client-timeline", personId]`, `["clients-assess"]`, and `["today"]` stale until reload.
- **How sure**: Confirmed by reading.
- **Suggested fix**: Invalidate `["lead-quotes", personId]`, `["lead-timeline", personId]`, `["client-timeline", personId]`, `["clients-assess"]`, and `["today"]` in `CloseDialog`'s `onDone` (and call `onChanged` if passed), matching `QuoteBox.tsx:394-398`.

#### 8. `PtInterestNoSale.Down()` fails if quote-only rounds exist; `Up()` leaves old `NoSaleReasonId` null; `Assessment.Status` CLR default
- **Where**: `server/src/FL.Api/Data/Migrations/20261202150000_PtInterestNoSale.cs:164,425-433`; `server/src/FL.Api/Data/Entities/Assessment.cs:34`
- **What goes wrong**:
  - In `PtInterestNoSale.Down()` (`425-433`), `Assessments.PtTrialId` is altered back to `nullable: false, defaultValue: 0` before recreating unique index `IX_Assessments_PtTrialId` and while `FK_Assessments_Trials_PtTrialId` is still present; any quote-only round (`PtTrialId IS NULL`) causes rollback failure.
  - In `Up()`, existing `Status = 4` (`NoSale`) assessments are migrated to `Status = 7` with `NoSaleReasonId = NULL` (safe because nullable and `CloseReason` is preserved, though `NoSaleReason` is `null` in `AssessmentView`).
  - In `Assessment.cs:34`, the CLR initializer defaults `Status` to `AssessmentStatus.TrialRunning` (`2`) instead of `AssessmentStatus.TrialBooked` (`1`) (overridden by callers `StartAssessmentAsync` / `AssessmentQuotedAsync`).
- **How sure**: Confirmed by reading.
- **Suggested fix**: Set `Assessment.Status` default to `AssessmentStatus.TrialBooked`; leave `Up()` backfill as-is unless historical `NoSaleReasonId` reporting is needed.

#### 9. `ClientPt.AssessSql` / `AssessmentsToDoAsync` UTC-vs-local date comparison and Expired-client membership edge case
- **Where**: `server/src/FL.Api/Modules/Clients/ClientPt.cs:35-43,141`
- **What goes wrong**:
  - `ClientPt.cs:39-40,141` compares `la.ClosedAt` (UTC `datetime2`) directly with local `@Today` / `p.EndDate` (`date`). For IST (+05:30) events between 00:00 and 05:29 local time, UTC date is one day earlier, which can shift `ReassessDue` by 1 day or show `"PT ended ..."` when a No sale closed on `p.EndDate`.
  - Also, `AssessSql` checks `ma.Active = 1` for `NeverAssessed` (`line 41`) but not for `ReassessDue` (`lines 39-40`), so an Expired client (`Status = 3`, not yet `ExClient`) without an active membership still appears in `Re-assess due` even though `BookRuleAsync` (`LeadTrials.cs:142-146`) and `BuyPtAsync` (`ClientBuyPt.cs:161`) require an active membership for PT trials / PT-only sales.
- **How sure**: Likely (UTC/local edge case verified by reading; `ma.Active` behavior for `Status = 3` clients depends on whether MXM should still see them to sell Premium PT / renewal).
- **Suggested fix**: Store/compare `ClosedAt` in company-local date or convert using tenant timezone offset if exact midnight accuracy is needed; confirm whether `Status = 3` clients with expired memberships belong in `ReassessDue`.

---

## Checked and OK

- **`20261202140000_TimelineRoles.cs` migration backfill**: Properly sets `sp_set_session_context N'IsPlatform', 1` before touching RLS tables, disables/re-enables `TR_PersonEvents_AppendOnly` around the `PersonEvents.ByRoleId` update, and safely backfills `FollowUps.CreatedByRoleId` and `ClosedByRoleId` from `Users.RoleId`. `AuditInterceptor.cs:269-273` and `PersonEventWriter.cs:24` populate the role IDs on new writes without setting them on system closes (`ClosedByUserId == null`).
- **`20261202150000_PtInterestNoSale.cs` schema & RLS/permission backfill**: Correctly drops and recreates affected check constraints and filtered unique indexes (`UX_Assessments_OpenPerPerson`, `IX_Assessments_PtTrialId`), adds `TenantPolicy` RLS filter/block predicates to `NoSaleReasons`, maps `Assessments.Status` (`2->5, 3->6, 4->7`) and `PtQuoteRequests.DoneText` (`'Quote made'` where `Status = 2`), seeds all 12 `NoSaleReasons` per tenant with an assertion check, seeds Menu 29 `RolePermissions` matching `SeedData.Permissions.cs:171-172` (View for `REGIONAL_MANAGER`, `CLUB_MANAGER`, `MXM`; full for top role), and clamps `reassessAfterDays < 7` to `7` matching `PtSettingKeys.cs:19`. `TenantsModule.cs:71-73` seeds the same 12 reasons for new tenants.
- **One Lost rule (`leads.markLost`) for owner & manager (`LeadFollowUps.cs:290-296` vs `FollowUpDialogs.tsx:195-199,228`)**: Owner or manager with `leads.markLost` covering the lead sees the `"Mark as Lost?"` prompt, can choose `"No, keep as lead"` to continue with `"Set a next follow-up"`, or mark Lost (closing remaining open follow-ups with one `FollowUpsClosed` timeline event per batch, `LeadFollowUps.cs:380-382`). Helpers without `leads.markLost` get `403` if sending `LostReasonId` and otherwise save the outcome and notify the owner.
- **"Used by app" follow-up types & default-next guard (`FollowUpLists.cs:202`, `FollowUpListsModule.cs:142-148`, `FollowUpSettingsPage.tsx:164,173-178,235`)**: Server and web agree that `System` types plus `Call` and `Visit` are rename-only and cannot be switched off; active outcomes' `DefaultNextTypeId` cannot be switched off; switched-off rows sort to the bottom in `AdminAsync`.
- **No sale reasons CRUD (`NoSaleReasonsModule.cs` vs `NoSaleReasonsPage.tsx` & `ResourcePage.tsx`)**: Menu key `"no-sale-reasons"` (`view`, `create`, `edit`) matches between `SeedData.cs`, `NoSaleReasonsModule.cs:68-75`, `SettingsPage.tsx:136`, and `NoSaleReasonsPage.tsx:15`; system reasons can be renamed but not deactivated.
- **Timeline display (`ProfileParts.tsx`, `leadText.ts`, `LeadFollowUps.cs`, `FollowUpsModule.cs`)**: `ProfileParts.tsx:96-97` handles both historical (`2,3,4`) and new (`5,6,7`) `AssessmentClosed` values; `FollowUpsModule.cs:203` preserves combined `"Note · OutcomeNote"` on the Follow-ups list while `ProfileParts.tsx:135` shows `outcomeNote ?? note`.
- **`ExpireQuotesAsync` + `CloseStaleAssessmentsAsync` ordering in `NightlyJob.cs:76-85`**: `ExpireQuotesAsync` runs first and transitions overdue `Open` quotes to `Expired`; `CloseStaleAssessmentsAsync` also handles both `Expired` and `Open && ValidTill < today`, plus `Cancelled && ValidTill < today` and cancelled/ended trials, and uses `IgnoreQueryFilters()` with `UsePlatformAccess()` in `NightlyJob`.
- **`LeadHomeBranch.cs:103-105` & `LeadOwnerChange.cs:113`**: Catch-up window for `FollowRunningMembershipsAsync` checks `!BranchMoved` since `SoldAt`; `AskOwnerChangeAsync` narrows unique-constraint catch to SQL errors `2601`/`2627`.
