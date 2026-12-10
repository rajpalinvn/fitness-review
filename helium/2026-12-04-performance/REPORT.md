# HELIUM Report — Performance Fixes & Indexes

- **Workspace**: `D:\fitnesslab-helium`
- **Branch**: `helium/performance` (branched from `origin/integration` at `1cf0bf5`)
- **Date**: 2026-12-04
- **Migration**: `20261204160000_PerformanceIndexes` (written; **NOT** applied to `FitnessLabs_Dev`)

---

## Summary of Changes by High Item

### 1. Lead List Computing Next Follow-Up & Last Activity Before Paging
- **Root cause**: `LeadService.ListAsync` ran `DetailJoins` (`LeadSources`, `Branches`, `Users o`, `LostReasons`, `OUTER APPLY PersonEvents`, `OUTER APPLY FollowUps` open/closed `MAX`) and correlated `Trials`/`FollowUps` subqueries for all leads in both `COUNT(*)` and the pre-paged sort query.
- **Fix**:
  - Added 1:1 satellite table `dbo.CustomerStats` (`CustomerStats` entity with tenant RLS predicate + covering index `UX_CustomerStats_Tenant_User`) holding precomputed `NextDueDate`, `NextDueTime`, and `LastActivityAt`, kept automatically in sync by set-based SQL `AFTER` triggers (`TR_Customers_StatsInit`, `TR_PersonEvents_CustomerCache`, `TR_FollowUps_CustomerCache`) so `Customers.RowVersion` is never bumped by background cache writes.
  - Split `LeadService.ListAsync` into two steps: lightweight `COUNT(*)` + `#Page` (`OFFSET @Skip FETCH NEXT @Take`) using `CustomerStats` (skipping `Users` join when no text search is active), followed by hydrating full `DetailJoins` / `FollowUpColumns` / `Trials` / assignee flags only for the `<= Take` paged rows.
- **Files**:
  - `server/src/FL.Api/Data/Entities/Customer.cs`, `server/src/FL.Api/Data/AppDbContext.cs`
  - `server/src/FL.Api/Data/Configurations/LeadConfigurations.cs`
  - `server/src/FL.Api/Modules/Customers/CustomerQueries.cs`
  - `server/src/FL.Api/Modules/Leads/LeadsModule.cs`

### 2. Client List Per-Row Lookups & Sort on Computed Values
- **Root cause**: `ClientService.ListAsync` ran `MembershipJoins` (`m`, `p`, `d`, `Packages`, `Branches`, `Users`), `AssessJoins`, `FobPendingSql`, `HasNext`, and `PtOnHold` across all clients in both `COUNT(*)` and sorting before `OFFSET ... FETCH NEXT`.
- **Fix**:
  - Extended `dbo.CustomerStats` with `MembershipEnd`, `PtEnd`, `HasBalanceDue`, `HasPaidMembership`, and `HasAssignedKeyFob`, maintained via set-based SQL `AFTER INSERT, UPDATE, DELETE` triggers (`TR_Sales_CustomerCache`, `TR_SaleLines_CustomerCache`, `TR_KeyFobs_CustomerCache`).
  - Split `ClientService.ListAsync` so `COUNT(*)` and `#Page` sort/filter against `CustomerStats` (joining `RepJoin` / `AssessJoins` only when filtered by `SalesRepId` or `Assess`, skipping `Users` join when not text-searching), and hydrating `MembershipJoins`, `AssessJoins`, `HasNext`, `PtOnHold`, and `PtSessions.UsedCountsBySaleLineAsync` (backed by `IX_PtSessions_SaleLine`) only for the `<= Take` paged rows.
- **Files**:
  - `server/src/FL.Api/Data/Entities/Customer.cs`, `server/src/FL.Api/Data/Configurations/SalesConfigurations.cs`, `server/src/FL.Api/Data/Configurations/ItemConfigurations.cs`
  - `server/src/FL.Api/Modules/Clients/ClientsModule.cs`

### 3. Search Fast Path (Exact Identifier First -> Indexed Prefix Search -> Contains Fallback)
- **Root cause**: Leads, Clients, and Global Search ran `LIKE '%q%'` across multiple columns on all rows, and Global Search invoked full `leads.ListAsync` / `clients.ListAsync` (including `COUNT(*)`, follow-up/membership joins, and sorting).
- **Fix**:
  - Added shared `CustomerSearch` helper:
    1. **Exact fast path**: 10+ digit mobiles normalized to E.164 -> `UX_Users_Tenant_Phone`; exact `ClientNo`/`FfId` -> `UX_Customers_Tenant_ClientNo` / `UX_Customers_Tenant_FfId`; exact email -> `UX_Users_Tenant_Email` (skipping the other entity type's scan if uniquely matched as Lead vs Client).
    2. **Indexed prefix fast path**: `u.FullName LIKE @Prefix`, `u.NormalizedEmail LIKE @UpperPrefix`, `c.ClientNo LIKE @Prefix`, `c.FfId LIKE @Prefix`, and `u.PhoneNumber LIKE '+91...' / '+...'` without leading wildcards, backed by filtered covering index `IX_Users_Tenant_Search` (`TenantId, UserType, FullName WHERE [IsDeleted] = 0`).
    3. **Contains fallback**: executes only when exact + prefix yield no hits (`ListAsync` / `GlobalSearch` suffix queries such as last 6 digits of mobile), preserving identical results.
  - Added lightweight `LeadService.SearchQuickAsync` and `ClientService.SearchQuickAsync` for `GlobalSearchService` (no `COUNT(*)`, `Status` computed only on `<= Top` hits) plus exact/prefix fast path for Staff search.
- **Files**:
  - `server/src/FL.Api/Modules/Customers/CustomerSearch.cs`
  - `server/src/FL.Api/Data/Configurations/UserConfigurations.cs`
  - `server/src/FL.Api/Modules/Leads/LeadsModule.cs`, `server/src/FL.Api/Modules/Clients/ClientsModule.cs`, `server/src/FL.Api/Modules/Search/GlobalSearch.cs`

### 4. Collections Date Indexes & SQL Filtering
- **Root cause**: `CollectionsService.ReportAsync` had no date index on `Payments(TenantId, PaidAt)` or company-wide `DepositRefunds(TenantId, RefundedAt)`, ran 3 separate correlated subqueries each on `PaymentAllocations` and `SaleLines`, pulled unfiltered rows into C# memory, and ran an O(n^2) `.First(...)` scan when filtering by `MethodId`.
- **Fix**:
  - Added covering indexes `IX_Payments_Tenant_PaidAt`, `IX_Payments_Tenant_Sale_Id`, `IX_DepositRefunds_Tenant_At`, `IX_PaymentRows_Tenant_Payment`, and `IX_PaymentAllocations_Tenant_Payment`.
  - Pushed permission scope (`All`/`Branch`/`Own`), `BranchId`, `CollectedByUserId`, `MethodId`, computed `CollectionType`, and `Search` into SQL `WHERE`.
  - Consolidated `PaymentAllocations` and `SaleLines` aggregates into one `OUTER APPLY` each, and queried scoped filter options lightly when filters are active (removing the O(n^2) C# loop).
- **Files**:
  - `server/src/FL.Api/Modules/Reports/CollectionsModule.cs`
  - `server/src/FL.Api/Data/Configurations/SalesConfigurations.cs`, `server/src/FL.Api/Data/Configurations/ItemConfigurations.cs`

### 5. Database Indexes & Migration (`20261204160000_PerformanceIndexes`)
- Created table `CustomerStats` (with `UX_CustomerStats_Tenant_User` and `[security].[TenantPolicy]` filter + block RLS predicates), backfilled existing rows, and installed set-based sync triggers (`TR_Customers_StatsInit`, `TR_PersonEvents_CustomerCache`, `TR_FollowUps_CustomerCache`, `TR_Sales_CustomerCache`, `TR_SaleLines_CustomerCache`, `TR_KeyFobs_CustomerCache`).
- Added/updated covering indexes: `IX_Users_Tenant_Search`, `IX_Customers_Tenant_Type_Stage`, `IX_Sales_Customer`, `IX_SaleLines_Tenant_Sale_Type`, `IX_Payments_Tenant_PaidAt`, `IX_Payments_Tenant_Sale_Id`, `IX_PaymentRows_Tenant_Payment`, `IX_PaymentAllocations_Tenant_Payment`, `IX_DepositRefunds_Tenant_At`, `IX_FollowUps_Person`, `IX_FollowUps_Person_Open`, `IX_PtSessions_SaleLine`, and `UX_Assessments_PersonNumber`.
- **Files**:
  - `server/src/FL.Api/Data/Migrations/20261204160000_PerformanceIndexes.cs`
  - `server/src/FL.Api/Data/Migrations/AppDbContextModelSnapshot.cs`
  - `server/src/FL.Api/Data/Configurations/PtSessionConfiguration.cs`, `server/src/FL.Api/Data/Configurations/TrialConfigurations.cs`

---

## LocalDB Benchmark Results (20,000 Leads + 5,000 Clients + 5,000 Sales/Payments)

Test: `FL.IntegrationTests.Performance.ScalePerformanceTests.Seed_20k_leads_5k_clients_and_measure_endpoints` (warmed up 1 call, average of 3 timed requests on throwaway LocalDB):

| Benchmark | Before (`1cf0bf5`) | After (`helium/performance`) | Speedup |
| --- | ---: | ---: | ---: |
| `LeadsList_Page1` (`page=1&pageSize=25`) | 420 ms | 127 ms | ~3.3x |
| `LeadsList_Page20` (`page=20&pageSize=25`) | 402 ms | 110 ms | ~3.7x |
| `LeadsList_Attention` (`attention=true`) | 373 ms | 154 ms | ~2.4x |
| `ClientsList_Page1` (`allStatuses=true&pageSize=25`) | 324 ms | 41 ms | ~7.9x |
| `ClientsList_Attention` (`attention=true&pageSize=25`) | 355 ms | 41 ms | ~8.7x |
| `Search_ExactMobile` (`/api/v1/search?q=9876512345`) | 301 ms | 23 ms | ~13.1x |
| `Search_ExactClientNo` (`/api/v1/search?q=CL-002500`) | 301 ms | 19 ms | ~15.8x |
| `Search_ExactFfId` (`/api/v1/clients?search=FF-002500`) | 136 ms | 12 ms | ~11.3x |
| `Search_PrefixName` (`/api/v1/search?q=PerfLead123`) | 312 ms | 59 ms | ~5.3x |
| `Collections_90Days` (all 5,000 rows over 90d) | 187 ms | 155 ms | ~1.2x |
| `Collections_90Days_MethodFilter` (method + branch + search) | 202 ms | 91 ms | ~2.2x |

Also verified suffix search fallback (`76512345` finds `+919876512345`) and scope-first dropdown options (`branches` and `methods` remain full when entry filters are applied).

---

## Tests & Build Verification

- **`dotnet test server/FL.sln --verbosity normal`** (throwaway LocalDB per fixture): **529 / 529 PASSED** (`0` failures, `0` skipped, including `ScalePerformanceTests` and all architecture/RLS/integration tests).
- **`pnpm.cmd web:build`** (`tsc --noEmit && vite build`): **PASSED** (`160` modules transformed, `0` errors).

---

## What Could Not Be Done / Notes for TEAMMATE
- Per workspace rules, `FitnessLabs_Dev` was **not** modified or migrated. Apply `20261204160000_PerformanceIndexes` (which creates `CustomerStats`, RLS predicates, backfill, covering indexes, and triggers).
- `build/2026-12-04-migration-prep/PERF.md` was not present in `D:\fitness-review-drop`; all High items enumerated in the task brief were completed and benchmarked.
