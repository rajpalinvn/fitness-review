# HELIUM AGENT Report — `fp-actions` (Follow-ups filter & tab count mismatch)

- **Branch**: `helium/fp-actions` (from `origin/integration`)
- **Date**: 2026-12-03

## What Changed

### 1. Fix `/api/v1/follow-ups` query parameter binding (`fp-actions`)
- **Root cause**: `FollowUpsController.List` declared `([FromQuery] FollowUpListQuery query, [FromQuery] PageQuery page, CancellationToken ct)`. Because `PageQuery` has a `Page` property and the frontend sends `Page=1` in the query string, ASP.NET Core MVC model binding detected a prefix match (`ContainsPrefix("page")`) and switched the binding prefix for `PageQuery` to `"page."`. As a result, `Search` and `PageSize=25` were ignored by `List` (falling back to `Search = null` and default `PageSize = 20`), while `/api/v1/follow-ups/counts` bound `search` directly and returned the filtered count (`Today 1`).
- **Fix**: Updated `FollowUpsController.List` to use `[FromQuery(Name = "")] FollowUpListQuery query, [FromQuery(Name = "")] PageQuery paging` so all filter and paging parameters bind at the root query level without prefix collision.
- **Files**:
  - `server/src/FL.Api/Modules/FollowUps/FollowUpsModule.cs`

### 2. Tests added
- **.NET integration test**: Added `List_and_counts_match_across_search_paging_and_all_filters` verifying `Page=1&PageSize=25` returns all 21 items on page 1 (confirming `PageSize=25` binds instead of defaulting to 20), and verifying `list.total`, `list.items.length`, and `/api/v1/follow-ups/counts` match across name search, mobile search, `TypeId`, `AllAssignees`, `AssigneeId`, and `BranchId`.
  - `server/tests/FL.IntegrationTests/FollowUps/FollowUpsPageTests.cs`
- **Playwright E2E spec**: Added `Follow-ups page: tab counts and table rows match across name, type, assignee and branch filters` verifying tab count equals table row count when filtering by name (`Tarun Bedi`, `Tarun`), switching tabs (`Today`, `Upcoming`), filtering by `Type`, `Assigned to` (`Everyone`, `Assigned to me`, specific staff), and `Branch`.
  - `apps/web/e2e/specs/followups-page.spec.ts`

## Tests & Build Run

| Check | Target / Scope | Result |
| --- | --- | --- |
| `dotnet test server/tests/FL.IntegrationTests/FL.IntegrationTests.csproj --filter "FullyQualifiedName~FollowUp\|FullyQualifiedName~TodayTests"` | Throwaway LocalDB (`FitnessLabs_Test_*` via `ApiFixture`) | Passed: 31/31 (0 failed, 0 skipped, 31s) |
| `pnpm.cmd --filter web test:e2e followups-page.spec.ts` | Throwaway LocalDB `FitnessLabs_E2E_Helium`, ports 5283 (API) / 5293 (Web) | Passed: 2/2 (33.0s) |
| `pnpm.cmd web:build` | Web (`tsc --noEmit && vite build`) | Passed (built in 253ms) |

## What Could Not Be Done
- Did not run the full 76-test Playwright suite or full `FL.IntegrationTests` suite outside `FollowUp`/`Today` tests; ran the targeted Follow-ups Playwright spec and FollowUp/Today `.NET` integration tests.
- Did not touch `D:\2026\GymOSRedesign\gym-os-playwright\scripts\` (read-only reference).
