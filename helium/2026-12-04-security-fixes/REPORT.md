# HELIUM Report — Security Fixes (Review 9)

- **Workspace**: `D:\fitnesslab-helium`
- **Branch**: `helium/security-fixes` (branched from `origin/integration` at `394eda1`)
- **Date**: 2026-12-04
- **Migration**: `20261204101432_SecurityFixesReview9` (written; **NOT** applied to `FitnessLabs_Dev`)

---

## Summary of Changes by Item

### 1. PT Session PIN Brute-Force Lock & Per-Trainer Cap
- **What changed**:
  - Added `PinFailedCount`, `PinLockedAt`, and `PtPinAttempt` entity + DB configuration (`CK_PtSessions_PinFailed`, `PtPinAttempts` table with tenant RLS predicate).
  - Entering 5 wrong PINs on a session locks PIN entry on that session (`PinLockedAt`), raises a `ptSession.pinLocked` notice for MXMs/managers, and surfaces the session in the Today **`ptissues`** section (resolved by MXM via `POST /api/v1/pt-sessions/{id}/decide`: mark attended (`Done`) or unlock PIN (`PinFailedCount = 0`, `PinLockedAt = null`)).
  - Added a per-trainer cap across all sessions: **15 wrong PIN attempts within 1 hour** blocks the trainer from PIN completion for 1 hour (`409 Conflict` even on other sessions / valid PINs).
- **Files**:
  - `server/src/FL.Api/Data/Entities/PtSession.cs`
  - `server/src/FL.Api/Data/Configurations/PtSessionConfiguration.cs`
  - `server/src/FL.Api/Modules/PtSessions/PtSessionsModule.cs`
  - `apps/web/src/pages/TodayPage.tsx`, `apps/web/src/pages/pt/ptSessions.tsx`, `apps/web/src/pages/TrainerSessionsPage.tsx`

### 2. Clients Cannot Mark Own PT Session Done
- **What changed**:
  - Removed `POST /api/v1/client/pt-sessions/{id}/complete` and `ClientCompleteWithPinAsync` from `ClientPtSessionsController` / `PtSessionService`. Only staff/trainer PIN entry completes a session (`POST /api/v1/pt-sessions/{id}/complete`).
- **Files**:
  - `server/src/FL.Api/Modules/PtSessions/PtSessionsModule.cs`

### 3. 5-Minute Sweep Isolation & Notice Timing
- **What changed**:
  - `PtSessionService.SweepAsync` now processes each company inside its own isolated DI scope and `try/catch` (`SweepTenantAsync`), so one bad session or tenant failure logs an error without stopping remaining companies. Missing policy versions skip cleanly per session rather than aborting the batch.
  - Booking notices (`notifier.NotifyAsync`) in `CreateSessionAsync` were moved outside the `sp_getapplock` database transaction.
- **Files**:
  - `server/src/FL.Api/Modules/PtSessions/PtSessionsModule.cs`

### 4. PT Session Pay Rules
- **What changed**:
  - `LateCancel` pays the trainer according to `NoShowPaysTrainer` (matching `NoShow`).
  - `TrainerMiss` is **never** paid (`PaysTrainer` returns `false` for `TrainerMiss` and `TrainerMissPaidCount` excludes unpaid misses), unless the MXM decides the dispute in the trainer's favour (which transitions the session to `Done` and pays it).
- **Files**:
  - `server/src/FL.Api/Modules/PtSessions/PtSessionsModule.cs`

### 5. Collections CSV Formula Injection Escaping
- **What changed**:
  - Added `csvCell` in `CollectionsPage.tsx` to prefix cells starting with `=`, `+`, `-`, or `@` with `'` before CSV quoting.
- **Files**:
  - `apps/web/src/pages/CollectionsPage.tsx`

### 6. Sign-In Brute-Force Protection & `ForwardedHeaders:Mode`
- **What changed**:
  - Replaced ASP.NET Identity hard-lock dependency during sign-in with cross-address failure tracking in `AuthEvents` (`sp_getapplock`-guarded per account identifier since latest `SignIn`, `PasswordChanged`, or `PasswordResetByEmail`).
  - Applies growing cooldown delays after 5 wrong tries (`0,0,0,0,2,5,15,60,300` seconds via `RateLimiting:LoginDelayCsv`), never hard-locking the account; reaching **20 wrong tries in 24 hours** sends an `auth.repeatedFailures` bell notice to the user and CEO.
  - Added loose per-address cap (`RateLimiting:LoginPerIpLimit = 50` per `RateLimiting:LoginPerIpWindowMinutes = 15`).
  - Added `ForwardedHeaders:Mode` (`None` default using connection remote address; `Cloudflare` trusting `CF-Connecting-IP` only when the remote peer belongs to published Cloudflare IPv4/IPv6 CIDR ranges). Also updated E2E API launcher `apps/web/e2e/support/start-api.mjs` to set `RateLimiting__LoginPerIpLimit`.
- **Files**:
  - `server/src/FL.Api/Infrastructure/Logging/ClientInfo.cs`
  - `server/src/FL.Api/Infrastructure/RateLimiting/AuthRateLimits.cs`
  - `server/src/FL.Api/Modules/Auth/AuthService.cs`
  - `server/src/FL.Api/Program.cs`, `server/src/FL.Api/appsettings.json`
  - `apps/web/e2e/support/start-api.mjs`

### 7. Key Fob Unique Index
- **What changed**:
  - Added filtered unique index `UX_KeyFobAssignments_Fob_Assigned` (`KeyFobId WHERE [Status] = 2`) in EF configuration and migration `20261204101432_SecurityFixesReview9`.
  - Migration explicitly checks for duplicate active key fob assignments (`Status = 2`) first and raises `THROW 51000` instead of deleting existing data.
- **Files**:
  - `server/src/FL.Api/Data/Configurations/ItemConfigurations.cs`
  - `server/src/FL.Api/Data/Migrations/20261204101432_SecurityFixesReview9.cs`

### 8. Key Fob Deposit Default 18% GST
- **What changed**:
  - Set default Key fob GST rate to `18%` (`GstSlabs.Goods`) for new tenants (`TenantsModule`), tax slab descriptions (`TaxCategoriesModule`), and existing `Items` where `Kind = 2 AND GstRate = 0` via migration (preserving existing `SaleLines.GstRate`).
- **Files**:
  - `server/src/FL.Api/Modules/Tenants/TenantsModule.cs`
  - `server/src/FL.Api/Modules/TaxCategories/TaxCategoriesModule.cs`
  - `server/src/FL.Api/Data/Migrations/20261204101432_SecurityFixesReview9.cs`

### 9. GST Rate Change History & Effective Date
- **What changed**:
  - Added `GstRateChanges` table (`GstRateChange` entity + RLS predicate) tracking `TargetKind` (Package/Item), `TargetId`, `OldRate`, `NewRate`, `EffectiveFrom` (defaults to today, future dates allowed), `ChangedByUserId`, and `ChangedAt`.
  - Packages and Items APIs return `NextGstRate`, `NextGstFrom`, and `GstHistory`; sales (`LeadConvert`, `LeadTrials`, `LeadQuotes`, `ClientBuyPt`, `ClientRenew`) resolve the GST rate effective on the sale date (`LeadClock.Today`).
  - Added `GST effective from`, upcoming GST badge, and `GST rate history` table in Packages and Items settings UI.
- **Files**:
  - `server/src/FL.Api/Data/Entities/GstSlabs.cs`, `server/src/FL.Api/Data/AppDbContext.cs`
  - `server/src/FL.Api/Data/Configurations/SalesConfigurations.cs`
  - `server/src/FL.Api/Modules/Packages/PackagesModule.cs`, `server/src/FL.Api/Modules/Items/ItemsModule.cs`
  - `server/src/FL.Api/Modules/Leads/LeadConvert.cs`, `LeadTrials.cs`, `LeadQuotes.cs`
  - `server/src/FL.Api/Modules/Clients/ClientBuyPt.cs`, `ClientRenew.cs`
  - `apps/web/src/pages/PackagesPage.tsx`, `apps/web/src/pages/ItemsPage.tsx`
  - `server/openapi.json`, `apps/web/src/generated/schema.d.ts`

### 10. Finance Collections Default Scope & Today Trials "View all"
- **What changed**:
  - Updated `FINANCE` seeded role grant for `Collections:View` to `All` (`SeedData.Permissions.cs` + migration update).
  - Updated `TrialsTodaySection` to emit `viewAll: "all=trialsToday"` when total trials today exceed 5 (unless already showing all), and wired `TodayPage.tsx` (`VIEWS.trialsToday`).
- **Files**:
  - `server/src/FL.Api/Data/SeedData.Permissions.cs`
  - `server/src/FL.Api/Modules/Leads/LeadTrialDays.cs`
  - `apps/web/src/pages/TodayPage.tsx`

---

## Tests & Build Verification

- **`pnpm.cmd web:build`** (`tsc --noEmit && vite build`): **PASSED** (`157` modules transformed, `0` errors).
- **`dotnet test server/FL.sln --verbosity normal`** (LocalDB throwaway per test fixture): **517 / 517 PASSED** (`0` failures, `0` warnings).
  - Covers new/updated tests in `PtSessionsTests`, `RateLimitTests`, `ClientAuthTests`, `MobileAuthTests`, `ClientInfoTests`, `CollectionsTests`, `TodayTests`, `ItemsTests`, and `GstTests`.
- **Playwright E2E specs** (`FitnessLabs_E2E_Helium`, ports `5283`/`5293`, applying `20261204101432_SecurityFixesReview9`): **14 / 14 PASSED** across 10 specs:
  - `client-login.spec.ts`
  - `client-pt.spec.ts`
  - `collections.spec.ts` (includes CSV formula prefix check)
  - `gst.spec.ts` (includes Key fob `18%`, `GST effective from`, and `GST rate history`)
  - `items-fobs.spec.ts`
  - `packages.spec.ts` (3 tests)
  - `permissions.spec.ts`
  - `pt-session-policy.spec.ts`
  - `pt-sessions.spec.ts` (2 tests)
  - `today.spec.ts` (2 tests)

---

## What Could Not Be Done / Notes for TEAMMATE
- Per workspace rules, `FitnessLabs_Dev` (and any shared/live DB) was **not** inspected or migrated.
- Before TEAMMATE applies `20261204101432_SecurityFixesReview9`, any duplicate active key fob rows (`Status = 2`) can be checked with:
  ```sql
  EXEC sp_set_session_context N'IsPlatform', 1;
  SELECT KeyFobId, COUNT(*) AS ActiveCount
  FROM dbo.KeyFobAssignments
  WHERE [Status] = 2
  GROUP BY KeyFobId
  HAVING COUNT(*) > 1;
  EXEC sp_set_session_context N'IsPlatform', NULL;
  ```
  If any rows are returned, resolve duplicates manually first; otherwise the migration throws before creating `UX_KeyFobAssignments_Fob_Assigned`.
