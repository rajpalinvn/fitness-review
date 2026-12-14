# Reports › Collections — Cash drawer & Close day Report (`hydrogen/cash-drawer`)

- **Branch**: `hydrogen/cash-drawer` (branched from `origin/integration` `fa7d75b`)
- **Head commit**: `2797675` (pushed to `origin/hydrogen/cash-drawer`)
- **Database rule**: Migration `20261204055007_CashDrawer` was tested only on LocalDB throwaway DBs (`FL.IntegrationTests`, `FitnessLabs_OpenApi_Hydrogen`, `FitnessLabs_E2E_Hydrogen`); **never applied to the shared SQL DB**. TEAMMATE will apply it after merge.
- **Scope constraint honored**: Existing **Summary** and **All entries** tabs in `CollectionsPage.tsx` and `CollectionsModule.cs` were left unchanged (DESIGN is restyling them in parallel).

## Commits (4 logical parts)
1. `72dd9e7` — `feat(cash-drawer): add CashDayClose entity, grid permissions and closed-day lock`
2. `8e62960` — `feat(cash-drawer): add Cash drawer endpoints, chronological opening cash and Close day API`
3. `961b907` — `feat(cash-drawer): add Cash drawer tab and Close day modal to Collections`
4. `2797675` — `test(cash-drawer): add .NET integration tests and Playwright E2E spec`

## What Was Built

### 1. Schema, Permissions Grid & Closed-Day Lock (`20261204055007_CashDrawer`)
- Added [CashDayClose.cs](file:///D:/Rajpal%20Singh%202/Antigravity-2/fitness-labs-hydrogen/server/src/FL.Api/Data/Entities/CashDayClose.cs) and [CashDayCloseConfiguration.cs](file:///D:/Rajpal%20Singh%202/Antigravity-2/fitness-labs-hydrogen/server/src/FL.Api/Data/Configurations/CashDayCloseConfiguration.cs): per-branch, per-day snapshot (`OpeningCash`, `CashIn`, `CashOut`, `ExpectedClosing`, `CountedCash`, `Difference`, `Reason`, `Note`, `ClosedByUserId`, `ClosedAt`) with unique index `UX_CashDayCloses_Branch_Date`, check constraints `CK_CashDayCloses_Counted` (`[CountedCash] >= 0`) and `CK_CashDayCloses_Reason` (`[Difference] = 0 OR ([Reason] IS NOT NULL AND LEN([Reason]) > 0)`), and tenant RLS filter/block predicates.
- Added two new grid rows in [SeedData.Permissions.cs](file:///D:/Rajpal%20Singh%202/Antigravity-2/fitness-labs-hydrogen/server/src/FL.Api/Data/SeedData.Permissions.cs) under Reports › Collections ([PermissionsModule.cs](file:///D:/Rajpal%20Singh%202/Antigravity-2/fitness-labs-hydrogen/server/src/FL.Api/Modules/Permissions/PermissionsModule.cs)):
  - `collections.cashDrawer` (`View cash drawer`): Scope — CEO `All`, RM `Branch`, CM `Branch`, others `None`.
  - `collections.closeDay` (`Close cash drawer day`): Scope — CEO `All`, CM `Branch`, others `None`.
  - [PermissionService.cs](file:///D:/Rajpal%20Singh%202/Antigravity-2/fitness-labs-hydrogen/server/src/FL.Api/Modules/Permissions/PermissionService.cs): includes Reports › Collections in `GetMenuTreeAsync` when any `collections:*` action is granted; no role-name checks anywhere in module code.
- Enforced closed-day lock in [AppDbContext.cs](file:///D:/Rajpal%20Singh%202/Antigravity-2/fitness-labs-hydrogen/server/src/FL.Api/Data/AppDbContext.cs) (`EnforceCashDrawerLockAsync`):
  - Blocks adding, editing, or deleting Cash `Payment` / `PaymentRow` / `DepositRefund` entries whose local date/branch has a closed `CashDayClose` (`409 Conflict`).
  - Blocks editing or deleting `CashDayClose` records once closed (`409 Conflict`).
  - Non-cash entries (UPI / Card / Bank transfer) and deposits kept (no cash) remain allowed on closed days, and cash adjustments/corrections are recorded on later open days.

### 2. Backend Cash Drawer API ([CashDrawerModule.cs](file:///D:/Rajpal%20Singh%202/Antigravity-2/fitness-labs-hydrogen/server/src/FL.Api/Modules/Reports/CashDrawerModule.cs))
- `GET /api/v1/reports/collections/cash-drawer`: computes chronological per-branch per-day opening cash (`OpeningCash` carries forward the previous closed day's physical `CountedCash` or prior open day's `ExpectedClosing`), `CashIn` (Cash receipts), `CashOut` (Cash refunds / deposit returns), `ExpectedClosing` (`OpeningCash + CashIn - CashOut`), and close details (`CountedCash`, `Difference`, `Reason`, `Note`, `ClosedByName`, `ClosedAt`, `CanClose`) strictly via `collections.cashDrawer` & `collections.closeDay` permissions.
- `POST /api/v1/reports/collections/cash-drawer/close`: serialized with `sp_getapplock` (`cash-drawer:{tenantId}:{branchId}`), computes `OpeningCash`/`CashIn`/`CashOut`/`ExpectedClosing`/`Difference`, requires non-empty `Reason` when `Difference != 0`, prevents future close (`400`), duplicate close (`409`), and closing earlier than an already-closed day (`409`).
- Mapped `UX_CashDayCloses_Branch_Date` -> `409` in [GlobalExceptionHandler.cs](file:///D:/Rajpal%20Singh%202/Antigravity-2/fitness-labs-hydrogen/server/src/FL.Api/Infrastructure/Logging/GlobalExceptionHandler.cs) and registered `CashDrawerService` in [Program.cs](file:///D:/Rajpal%20Singh%202/Antigravity-2/fitness-labs-hydrogen/server/src/FL.Api/Program.cs).
- Regenerated [openapi.json](file:///D:/Rajpal%20Singh%202/Antigravity-2/fitness-labs-hydrogen/server/openapi.json) and [schema.d.ts](file:///D:/Rajpal%20Singh%202/Antigravity-2/fitness-labs-hydrogen/apps/web/src/generated/schema.d.ts) using throwaway LocalDB `FitnessLabs_OpenApi_Hydrogen`.

### 3. Web UI ([CashDrawerTab.tsx](file:///D:/Rajpal%20Singh%202/Antigravity-2/fitness-labs-hydrogen/apps/web/src/pages/CashDrawerTab.tsx), [CollectionsPage.tsx](file:///D:/Rajpal%20Singh%202/Antigravity-2/fitness-labs-hydrogen/apps/web/src/pages/CollectionsPage.tsx), [App.tsx](file:///D:/Rajpal%20Singh%202/Antigravity-2/fitness-labs-hydrogen/apps/web/src/App.tsx))
- Added **Cash drawer** tab (`has("collections", "cashDrawer")`) between **Summary** and **All entries**, showing per-branch per-day `Opening cash`, `Cash in`, `Cash out (refunds)`, `Expected closing`, and `Day` status (`Open` + `Close day` button when `canClose`, or `Day closed` + `Counted`, difference, reason, closed by, note).
- Added **Close day** modal: shows date, opening cash, cash in, cash out, expected closing, `Counted cash` input, live `Difference` readout, `Reason` (required when difference ≠ 0), and optional `Note`.
- Updated `CollectionsGuard` in `App.tsx` so roles granted `collections.cashDrawer` or `collections.closeDay` without `collections.view` can still open `/reports/collections`.

## Files Changed
- `server/src/FL.Api/Data/Entities/CashDayClose.cs`
- `server/src/FL.Api/Data/Configurations/CashDayCloseConfiguration.cs`
- `server/src/FL.Api/Data/AppDbContext.cs`
- `server/src/FL.Api/Data/SeedData.Permissions.cs`
- `server/src/FL.Api/Data/Migrations/20261204055007_CashDrawer.cs`
- `server/src/FL.Api/Data/Migrations/20261204055007_CashDrawer.Designer.cs`
- `server/src/FL.Api/Data/Migrations/AppDbContextModelSnapshot.cs`
- `server/src/FL.Api/Modules/Permissions/PermissionsModule.cs`
- `server/src/FL.Api/Modules/Permissions/PermissionService.cs`
- `server/src/FL.Api/Modules/Reports/CashDrawerModule.cs`
- `server/src/FL.Api/Infrastructure/Logging/GlobalExceptionHandler.cs`
- `server/src/FL.Api/Program.cs`
- `server/openapi.json`
- `server/tests/FL.IntegrationTests/Permissions/PermissionTests.cs`
- `server/tests/FL.IntegrationTests/Clients/CashDrawerTests.cs`
- `apps/web/src/generated/schema.d.ts`
- `apps/web/src/App.tsx`
- `apps/web/src/pages/CashDrawerTab.tsx`
- `apps/web/src/pages/CollectionsPage.tsx`
- `apps/web/e2e/specs/cash-drawer.spec.ts`

## Test & Verification Results
- **`.NET` integration tests (`dotnet test server/FL.sln --nologo`)** on throwaway LocalDB after final commit `2797675`: **509 passed, 0 failed, 0 skipped**, including all 3 [CashDrawerTests](file:///D:/Rajpal%20Singh%202/Antigravity-2/fitness-labs-hydrogen/server/tests/FL.IntegrationTests/Clients/CashDrawerTests.cs), [CollectionsTests](file:///D:/Rajpal%20Singh%202/Antigravity-2/fitness-labs-hydrogen/server/tests/FL.IntegrationTests/Clients/CollectionsTests.cs), and [PermissionTests](file:///D:/Rajpal%20Singh%202/Antigravity-2/fitness-labs-hydrogen/server/tests/FL.IntegrationTests/Permissions/PermissionTests.cs).
- **Web build (`pnpm.cmd web:build`)**: **Passed** (`tsc --noEmit && vite build`, 0 errors).
- **Playwright E2E (`cash-drawer.spec.ts`, `collections.spec.ts`, `permissions.spec.ts`, `items-fobs.spec.ts`)** on LocalDB `FitnessLabs_E2E_Hydrogen` (ports `5183`/`5193`): **4 passed, 0 failed** (`56.6s`).
