# HELIUM · Performance Merge, Review 12 & Flaky Specs

- **Branch**: `helium/performance` (`0bbabd7`, merged `origin/integration` `4c23165` into `ff68c25`; pushed to `origin/helium/performance` only, never merged).
- **Workspace**: All repo/code edits inside `D:\fitnesslab-helium` only (plus this report in `D:\fitness-review-drop\inbox\helium\2026-12-09-performance\REPORT.md`).
- **Database safety**: Shared DB (`FitnessLabs_Dev`) was NEVER touched. `efbundle.exe` and tests ran only against throwaway LocalDB (`FitnessLabs_E2E_Helium` / `FitnessLabs_Test_*`) with explicit `--connection`.

---

## 1. Merge `origin/integration` (`4c23165`) into `helium/performance`
- **[CollectionsModule.cs](file:///D:/fitnesslab-helium/server/src/FL.Api/Modules/Reports/CollectionsModule.cs)**: Resolved conflict in favour of integration's `PersonId` filter (`CollectionsQuery.PersonId`), pushed `@PersonId` predicates into SQL `BuildRowsSql` while keeping `hasFilters` scoping and SQL aggregation. Added `PersonId` filter check in [CollectionsTests.cs](file:///D:/fitnesslab-helium/server/tests/FL.IntegrationTests/Clients/CollectionsTests.cs).
- **[ClientsModule.cs](file:///D:/fitnesslab-helium/server/src/FL.Api/Modules/Clients/ClientsModule.cs)**: Resolved conflict in favour of integration's Part 18 (#151) membership-only behaviour (`MembershipStatusSql` / `CachedMembershipStatusSql` using `COALESCE(cs.MembershipEnd, cs.PtEnd)` instead of PT end), `HasPendingIssue` (`SaleFreeItems.Status = 1`, `Pending = 4`), `IssuePending` output column, and active `KeyFobs.No` search in `ContainsClientPredicate` ([CustomerSearch.cs](file:///D:/fitnesslab-helium/server/src/FL.Api/Modules/Customers/CustomerSearch.cs)). Added `HasPendingIssue` to [Customer.cs](file:///D:/fitnesslab-helium/server/src/FL.Api/Data/Entities/Customer.cs), [LeadConfigurations.cs](file:///D:/fitnesslab-helium/server/src/FL.Api/Data/Configurations/LeadConfigurations.cs), [ItemConfigurations.cs](file:///D:/fitnesslab-helium/server/src/FL.Api/Data/Configurations/ItemConfigurations.cs), and [AppDbContextModelSnapshot.cs](file:///D:/fitnesslab-helium/server/src/FL.Api/Data/Migrations/AppDbContextModelSnapshot.cs).

## 2. BUILD Review 12 Fixes
- **(M1) List search matches anywhere in name again**:
  - Removed prefix-short-circuiting (`if (total == 0) contains`) in [LeadsModule.cs](file:///D:/fitnesslab-helium/server/src/FL.Api/Modules/Leads/LeadsModule.cs) and [ClientsModule.cs](file:///D:/fitnesslab-helium/server/src/FL.Api/Modules/Clients/ClientsModule.cs) `ListAsync` so non-exact text searches execute `ContainsLeadPredicate` / `ContainsClientPredicate` directly (backed by `IX_Users_Tenant_Search` + two-step `#Page` paging), while exact mobile / ClientNo / FF ID / email lookups still take the `ExactIds` unique-index seek path.
  - Updated [GlobalSearch.cs](file:///D:/fitnesslab-helium/server/src/FL.Api/Modules/Search/GlobalSearch.cs) (`SearchAsync`) so `SearchQuickAsync` always runs its `< Top` contains fill instead of suppressing it when prefix hits exist in the other list.
- **(M2) CustomerStats cache rebuild & bulk-import trigger switch**:
  - Added stored procedure `dbo.usp_RebuildCustomerStats (@TenantId int = NULL)` in [20261209120000_PerformanceIndexes.cs](file:///D:/fitnesslab-helium/server/src/FL.Api/Data/Migrations/20261209120000_PerformanceIndexes.cs) to cleanly delete stale rows, update existing rows, and insert missing `CustomerStats` rows for one company or all companies (preserving `SESSION_CONTEXT(N'IsPlatform')`).
  - Added two bulk-import trigger bypass mechanisms: per-session `EXEC sp_set_session_context N'SkipCustomerStats', 1;` inside all 7 CustomerStats triggers (`TR_Customers_StatsInit`, `TR_PersonEvents_CustomerCache`, `TR_FollowUps_CustomerCache`, `TR_Sales_CustomerCache`, `TR_SaleLines_CustomerCache`, `TR_KeyFobs_CustomerCache`, `TR_SaleFreeItems_CustomerCache`), plus `dbo.usp_SetCustomerStatsTriggers @Enabled = 0|1` for table-level disable/enable across connections (`bcp`). Documented both in [deploy/README.md](file:///D:/fitnesslab-helium/deploy/README.md).
- **(H1) Migration bundle (`efbundle.exe`) on empty LocalDB**:
  - Replaced `20261204160000_PerformanceIndexes.cs` with `20261209120000_PerformanceIndexes.cs` (timestamped after `20261208092324_PtClientsMenu`), calling `EXEC dbo.usp_RebuildCustomerStats;` after procedure creation.
  - Verified `dotnet ef migrations has-pending-model-changes` ("No changes"), built `efbundle.exe` (`-c Release -r win-x64 --self-contained`), and ran it against a dropped empty LocalDB (`FitnessLabs_E2E_Helium`): 1st run applied all 78 migrations cleanly (`Done.`); 2nd run reported `No migrations were applied. The database is already up to date.`. Verified `usp_SetCustomerStatsTriggers @Enabled = 0`, `1`, and `usp_RebuildCustomerStats` on the migrated DB.

## 3. Flaky Playwright Spec Fixes
- **`packages.spec.ts` ("Failed to fetch" network blip on Save)**:
  - Disabled keep-alive pooling on Vite's `/api` dev proxy via `new http.Agent({ keepAlive: false })` in [vite.config.ts](file:///D:/fitnesslab-helium/apps/web/vite.config.ts) so Windows Kestrel half-closed sockets aren't reused across E2E requests; awaited `client.invalidateQueries({ queryKey: ["packages"] })` before closing the drawer in [PackagesPage.tsx](file:///D:/fitnesslab-helium/apps/web/src/pages/PackagesPage.tsx); ensured dialog hides before switching tabs in [packages.spec.ts](file:///D:/fitnesslab-helium/apps/web/e2e/specs/packages.spec.ts).
- **`pt-sessions.spec.ts` / `client-pt.spec.ts` (slot taken / invalid across clock times)**:
  - Added `pickFutureSlots()` in [pt-client.ts](file:///D:/fitnesslab-helium/apps/web/e2e/support/pt-client.ts) (computes slots once, rounds past current minute, and skips the `23:00–23:59` IST window where 60-minute slots cross midnight); updated [pt-sessions.spec.ts](file:///D:/fitnesslab-helium/apps/web/e2e/specs/pt-sessions.spec.ts) Test 1 to pick a real free future slot returned by `/api/v1/trainers/{id}/free-slots`, Test 2 to use `pickFutureSlots(2, 70, 80)`, and [client-pt.spec.ts](file:///D:/fitnesslab-helium/apps/web/e2e/specs/client-pt.spec.ts) to use `pickFutureSlots(1, 70, 120)`.

## 4. Speed Before / After on LocalDB (20,000 Leads + 5,000 Clients + 5,000 Sales)
From `ScalePerformanceTests.Seed_20k_leads_5k_clients_and_measure_endpoints` (1 warmup + avg of 3 timed requests on LocalDB):

| Benchmark | Before (`1cf0bf5`) | After (`0bbabd7`) | Speedup |
| --- | ---: | ---: | ---: |
| `LeadsList_Page1` (`page=1&pageSize=25`) | 420 ms | 105 ms | ~4.0x |
| `LeadsList_Page20` (`page=20&pageSize=25`) | 402 ms | 106 ms | ~3.8x |
| `LeadsList_Attention` (`attention=true`) | 373 ms | 129 ms | ~2.9x |
| `LeadsList_SearchMiddleName` (`?search=Sharma`, all 20k match) | — | 279 ms | — |
| `ClientsList_Page1` (`allStatuses=true&pageSize=25`) | 324 ms | 29 ms | ~11.2x |
| `ClientsList_Attention` (`attention=true&pageSize=25`) | 355 ms | 41 ms | ~8.7x |
| `ClientsList_SearchMiddleName` (`?search=Sharma`, all 5k match) | — | 79 ms | — |
| `Search_ExactMobile` (`/api/v1/search?q=9876512345`) | 301 ms | 17 ms | ~17.7x |
| `Search_ExactClientNo` (`/api/v1/search?q=CL-002500`) | 301 ms | 15 ms | ~20.1x |
| `Search_ExactFfId` (`/api/v1/clients?search=FF-002500`) | 136 ms | 12 ms | ~11.3x |
| `Search_PrefixName` (`/api/v1/search?q=PerfLead123`) | 312 ms | 62 ms | ~5.0x |
| `Collections_90Days` | 187 ms | 173 ms | ~1.1x |
| `Collections_90Days_MethodFilter` | 202 ms | 95 ms | ~2.1x |

## 5. Checks & Results (Final Run After Last Edit)
- **`pnpm.cmd web:build`**: **Passed** (`✓ built in 322ms`).
- **`dotnet test server/tests/FL.IntegrationTests/FL.IntegrationTests.csproj --no-build`** (throwaway LocalDBs): **554 passed, 0 failed, 0 skipped** (includes new `Review12_list_search_matches_anywhere_in_name_and_rebuild_procedure_repairs_cache` and `CollectionsTests` `personId` check).
- **Playwright full suite (`FitnessLabs_E2E_Helium`, ports `5283`/`5293`)**: **100 passed (100/100)** (`--repeat-each=3` on `packages`, `pt-sessions`, `client-pt` also passed **18/18**).
- **`efbundle.exe` on empty LocalDB (`FitnessLabs_E2E_Helium`)**: **Passed** (1st run 78 migrations applied; 2nd run no pending migrations).

## 6. Files Changed / Added
- **Testing rules**: `.agents/rules/helium.md`
- **Server & Migrations**: `20261209120000_PerformanceIndexes.cs` (replaces `20261204160000_PerformanceIndexes.cs`), `AppDbContextModelSnapshot.cs`, `Customer.cs`, `LeadConfigurations.cs`, `ItemConfigurations.cs`, `ClientsModule.cs`, `LeadsModule.cs`, `CustomerSearch.cs`, `GlobalSearch.cs`, `CollectionsModule.cs`
- **Web & E2E**: `apps/web/vite.config.ts`, `PackagesPage.tsx`, `pt-client.ts`, `packages.spec.ts`, `pt-sessions.spec.ts`, `client-pt.spec.ts`
- **Docs & Tests**: `deploy/README.md`, `ScalePerformanceTests.cs`, `CollectionsTests.cs`
