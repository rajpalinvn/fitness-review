# MXM B4 — PT Sessions Report (`hydrogen/pt-sessions`)

- **Branch**: `hydrogen/pt-sessions` (stacked on `hydrogen/pt-session-policy` `e3bcbfd`, NOT rebased)
- **Head commit**: `0975bf3` (pushed to `origin/hydrogen/pt-sessions`)
- **Database rule**: Migration `20261203150000_PtSessions` was tested only on LocalDB throwaway DBs (`FL.IntegrationTests`, `FitnessLabs_OpenApi_Hydrogen`, `FitnessLabs_E2E_Hydrogen`); **never applied to the shared SQL DB**. TEAMMATE will apply it after merge.
- **Client UI note**: Client sign-in is not yet on `origin/integration` (`UserType.Staff` only in `AuthService`; HELIUM is building client dummy login in parallel). All **Client API endpoints** (`/api/v1/client/pt-sessions/...`) are built and integration-tested (`PtSessionsTests`), while dedicated client web UI pages are left for when client login lands.

## Commits (6 logical parts)
1. `c4fbaf4` — `Part 1: add PtSession schema, pt.sessions permission, audit/log exclusions, and RLS migration`
2. `5cbef68` — `feat(pt-sessions): add PT session module, sweep job, availability & client integration`
3. `7da327c` — `test(pt-sessions): add integration tests for every status, PIN, sweep, disputes and policy versioning`
4. `a0e99d7` — `feat(pt-sessions): add staff/trainer web UI, client plans sessions table and Today issues`
5. `3dd4845` — `test(pt-sessions): add Playwright E2E for PIN completion & late cancel and preserve ptLine text`
6. `0975bf3` — `test(today): include ptissues section for Club Manager in TodayTests`

## What Was Built

### 1. Schema, Permissions & Migration (`20261203150000_PtSessions`)
- Added `PtSession` entity (`PtSessionStatus` `1..9`: Requested, Booked, Done, Expired, Declined, Cancelled, LateCancel, NoShow, TrainerMiss; `PtSessionActor`, `PtDisputeKind`, `PtDisputeStatus`), storing ONLY `PolicyVersion` (`int`), salted SHA-256 `PinHash`/`PinSalt` + DataProtection `PinProtected`, `ClientNoticeCount`, and dispute fields.
- Added `PtSessionConfiguration` with filtered unique slot index `UX_PtSessions_TrainerSlot` (`[Status] IN (1, 2)`), composite tenant FKs, and check constraints.
- Added RLS filter/block predicates on `dbo.PtSessions`, `PersonEventType` values (`PtSessionBooked`, `PtSessionDone`, `PtSessionCancelled`, `PtSessionDisputed`), audit exclusions in `AuditInterceptor`, HTTP request/response masking in `appsettings.json`, and grid permission `pt.sessions` (`CEO` All, `RM`/`CM`/`MXM` Branch, `TRAINER` Own; zero role-name checks in modules).

### 2. Backend API, Background Sweep & Integrations
- Added `PtSessionsModule`:
  - `PtSessionService`: trainer asks (`Requested -> Booked` / `Declined`), client self-requests (`/api/v1/client/pt-sessions/request`), MXM backup booking (`Booked` when `MxmBackupCanBook`), mutual acceptance/decline, PIN verification (`Done` from `Booked` or `Requested`, increments `ClientNoticeCount`, `PtUsed`, `TrainerPayCount`), free cancel vs late cancel (`LateCancel` / `TrainerMiss` with manager alerts), 24h disputes (`WasThere`, `TrainerDidntCome`) + MXM decision, `OpenDisputesAsync`, `TrainerDayAsync`, `MyClientsAsync`, `TrainerPayCountsAsync`.
  - `PtSessionRules`: reads all cancellation/grace/expiry/counting/dispute/reminder/PIN rules strictly from each session's `PolicyVersion`.
  - `PtSessionsController` (`/api/v1/pt-sessions/...`), `ClientPtSessionsController` (`/api/v1/client/pt-sessions/...`), `PtSessionIssuesSection` (`Today` section key `ptissues`).
- Added 5-minute `PtSessionSweepJob` (`PeriodicTimer`) invoking `PtSessionService.SweepAsync` for `Expired` (missed confirm-by), `NoShow` (grace elapsed), and `Reminder` notifications.
- Updated `TrainerAvailabilityModule.FreeCoreAsync` so `Requested`/`Booked` PT sessions block trainer free slots (and free up on Decline/Cancel/Expire), `ClientsModule` (`PtUsed`, `PtUsable = Max(0, PtUnlocked - PtUsed)`), `TodayModule`, `GlobalExceptionHandler` (`UX_PtSessions_TrainerSlot` -> `409`), and `Program.cs`.

### 3. Staff & Trainer Web UI
- Exported OpenAPI and regenerated `server/openapi.json` and `apps/web/src/generated/schema.d.ts`.
- Added `apps/web/src/pages/pt/ptSessions.tsx`: `BookPtSessionDialog`, `CancelPtSessionDialog`, `DecidePtDisputeDialog`, and `PtSessionsSection` (`Sessions` table with date/time/status/disputes/client notices/trainer pay/`vN` + `Book session (backup)` + `Decide` / `PIN -> Done` / `Cancel` actions).
- Added `apps/web/src/pages/TrainerSessionsPage.tsx` (`/pt/trainer`, guarded by `pt.sessions`) with day navigation, trainer pay count card (session count only), pending client requests (`Accept`/`Decline`), today's sessions (inline PIN completion & cancel), PT trial days, and My PT clients (`Ask a session`).
- Updated `PlansTab.tsx`, `ClientProfile.tsx`, `clientText.ts`, `styles.css`, `TodayPage.tsx` (`ptissues` section + `Decide` modal + link to `/pt/trainer`), and `App.tsx`.

## Files Changed
- `server/src/FL.Api/Data/Entities/PtSession.cs`
- `server/src/FL.Api/Data/Configurations/PtSessionConfiguration.cs`
- `server/src/FL.Api/Data/AppDbContext.cs`
- `server/src/FL.Api/Data/Entities/PersonEvent.cs`
- `server/src/FL.Api/Data/SeedData.Permissions.cs`
- `server/src/FL.Api/Data/Migrations/20261203150000_PtSessions.cs`
- `server/src/FL.Api/Data/Migrations/20261203150000_PtSessions.Designer.cs`
- `server/src/FL.Api/Data/Migrations/AppDbContextModelSnapshot.cs`
- `server/src/FL.Api/Infrastructure/Logging/AuditInterceptor.cs`
- `server/src/FL.Api/Infrastructure/Logging/GlobalExceptionHandler.cs`
- `server/src/FL.Api/Infrastructure/Jobs/PtSessionSweepJob.cs`
- `server/src/FL.Api/Modules/PtSessions/PtSessionsModule.cs`
- `server/src/FL.Api/Modules/Trainers/TrainerAvailabilityModule.cs`
- `server/src/FL.Api/Modules/Clients/ClientsModule.cs`
- `server/src/FL.Api/Modules/Today/TodayModule.cs`
- `server/src/FL.Api/Program.cs`
- `server/src/FL.Api/appsettings.json`
- `server/openapi.json`
- `server/tests/FL.IntegrationTests/Permissions/PermissionTests.cs`
- `server/tests/FL.IntegrationTests/PtSessions/PtSessionsTests.cs`
- `server/tests/FL.IntegrationTests/Today/TodayTests.cs`
- `apps/web/src/generated/schema.d.ts`
- `apps/web/src/App.tsx`
- `apps/web/src/styles.css`
- `apps/web/src/pages/pt/ptSessions.tsx`
- `apps/web/src/pages/TrainerSessionsPage.tsx`
- `apps/web/src/pages/TodayPage.tsx`
- `apps/web/src/pages/clients/PlansTab.tsx`
- `apps/web/src/pages/clients/ClientProfile.tsx`
- `apps/web/src/pages/clients/clientText.ts`
- `apps/web/e2e/specs/pt-sessions.spec.ts`

## Test & Verification Results
- **`.NET` integration tests (`dotnet test server/FL.sln --nologo`)**: **493 passed, 0 failed, 0 skipped** (throwaway LocalDB, run after final commit `0975bf3`), including 4 new `PtSessionsTests` and updated `TodayTests` & `PermissionTests`.
- **Web build (`pnpm.cmd web:build`)**: **Passed** (`tsc --noEmit && vite build`, 0 errors).
- **Playwright E2E (`pt-sessions.spec.ts`, `pt-session-policy.spec.ts`, `buy-pt.spec.ts`, `premium-pt.spec.ts`, `review5-b2.spec.ts`)**: **6 passed, 0 failed** on LocalDB `FitnessLabs_E2E_Hydrogen` (ports `5183`/`5193`), including:
  - `Book PT session (backup) and complete it by PIN on Trainer screen`
  - `Late cancel within free-cancel window: trainer miss & client late cancel`
