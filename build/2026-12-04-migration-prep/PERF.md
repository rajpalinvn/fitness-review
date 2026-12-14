# Performance at migration volume (integration ce13e86)

Volume assumed: ~50k leads, ~10k clients, ~200k follow-ups, ~100k sale lines, PT sessions growing. Static read-only review; nothing run against data. "likely" = not measured. Paths relative to `server/src/FL.Api/` unless noted.

## Shared DB facts
Only SELECTs were run, on 2026-12-04.
- **Server:** SQL Server 2022 RTM, **Express Edition**.
  - Express has limits: 10 GB per database, about 1.4 GB of memory for data, and at most 4 cores.
  - Real gym data plus `log.AuditLogs` can grow past 10 GB. Staging and live need Standard edition, or Azure SQL. **Medium.** Decide this before the migration.
- **Size now (dev data, tiny):** the largest tables hold:

  | Table | Rows |
  |---|---|
  | AuditLogs | 10,306 |
  | RefreshTokens | 4,276 |
  | PersonEvents | 3,135 |
  | AuthEvents | 1,255 |
  | Users | 1,016 |
  | Customers | 965 |
  | FollowUps | 650 |
  | Sales | 328 |
  | SaleLines | 387 |

  So none of the findings below can be seen today. They are worked out from the code and the expected volume.
- **SQL Server's own missing-index list was not available:** our login lacks the permission to read it (VIEW SERVER PERFORMANCE STATE). Ask the DBA to read it after a load test on staging.
- **RefreshTokens is already 4x Users:** check that old tokens are cleaned up (Low, likely).

## High

**H1. Lead list: 3 correlated APPLYs per lead, evaluated before paging, and again for COUNT** - `Modules/Leads/LeadsModule.cs:474-487` (DetailJoins), `:543-575`.
ORDER BY uses `nf.DueDate` and `MAX(la.At, lf.At, c.CreatedAt)`, so SQL must evaluate `nf` (next open follow-up), `la` (PersonEvents TOP 1) and `lf` (MAX over all follow-ups incl. closed) for every visible lead (up to 50k) before OFFSET/FETCH. `lf` has no covering index (needs CreatedAt + ClosedAt for all statuses). Likely 1-3 s per page for an all-branches view.
Fix (index):
```sql
CREATE INDEX IX_FollowUps_TenantId_PersonUserId_Activity ON dbo.FollowUps (TenantId, PersonUserId) INCLUDE (CreatedAt, ClosedAt);
-- nf: extend existing filtered (TenantId, PersonUserId, DueDate, DueTime) WHERE Status = 1 with INCLUDE (TypeName)
```
Better: keep `Customers.NextDueDate / NextDueTime / LastActivityAt` up to date in the EF write paths and sort on an indexed column.

**H2. Client list: 2 TOP-1 APPLYs over Sales+SaleLines plus 3 EXISTS per client, sort on computed values** - `Modules/Clients/ClientsModule.cs:368-382`, `:396-409`, `:479-505`.
`ORDER BY CASE {AttentionSql}, le.LastEnd` is computed per row, so all ~10k clients are evaluated each page and again for COUNT. SaleLines only has `(TenantId, SaleId)`; `LineType` filter and `EndDate` order need key lookups.
Fix:
```sql
CREATE INDEX IX_Sales_TenantId_CustomerUserId_Cover ON dbo.Sales (TenantId, CustomerUserId) INCLUDE (Status, BranchId, SoldAt);  -- replaces IX (TenantId, CustomerUserId)
CREATE INDEX IX_SaleLines_TenantId_SaleId_LineType ON dbo.SaleLines (TenantId, SaleId, LineType)
  INCLUDE (StartDate, EndDate, Description, SalesRepUserId, PackageId, TrainerUserId, Sessions, NetAmount, PaidAmount);
```
Longer term: store `Customers.MembershipEndsOn / PtEndsOn` (updated on sale/cancel) and sort on it.

**H3. Search is `LIKE '%x%'` OR'd across columns - always a scan** - `Modules/Leads/LeadsModule.cs:560-561`, `Modules/Clients/ClientsModule.cs:491-493`, `Modules/FollowUps/FollowUpsModule.cs:95`, `Modules/Customers/Referrers.cs:26-27`, `Modules/Common/Paging.cs:20`.
Leading wildcard defeats the `(TenantId, FullName)` and `(TenantId, PhoneNumber)` indexes, and it is applied on top of the H1/H2 APPLY joins (likely evaluated after them). Search-as-you-type multiplies it.
Fix: phone - normalise numbers and use a prefix match on the last 10 digits (persisted computed column `PhoneTail` + index `(TenantId, PhoneTail)`); names - word-start prefix `LIKE 'x%'` on `FullName`, or a full-text index on `Users(FullName, Email)`. Debounce search in the web client.

**H4. Collections report: no index on `Payments.PaidAt`; whole range loaded into memory; 3 correlated subqueries per payment** - `Modules/Reports/CollectionsModule.cs:88-111`, `:152-191`.
`WHERE p.TenantId = @TenantId AND p.PaidAt >= ... < ...` has only `(TenantId, BranchId)` / `(TenantId, SaleId)` to use, so Payments is scanned. Scope filter, options and totals run in C# after `ToList()` (`:152-157`); a long range sends every row, no paging.
Fix:
```sql
CREATE INDEX IX_Payments_TenantId_PaidAt ON dbo.Payments (TenantId, PaidAt) INCLUDE (BranchId, SaleId, ReceivedByUserId);
CREATE INDEX IX_PaymentAllocations_TenantId_PaymentId_Cover ON dbo.PaymentAllocations (TenantId, PaymentId) INCLUDE (SaleLineId, Amount);  -- replaces IX (TenantId, PaymentId)
```
Push branch / own scope into the SQL WHERE; cap the date range or page the entries list.

## Medium

**M1. `(@x IS NULL OR col = @x)` catch-all filters with a cached plan** - e.g. `Modules/Leads/LeadsModule.cs:545-561`, `Modules/Clients/ClientsModule.cs:481-493`, `Modules/Activity/ActivityModule.cs:184`, `Modules/Branches/BranchesModule.cs:105`. The plan compiled for the first parameter set is reused for all; likely poor plans. Fix: `OPTION (RECOMPILE)` on these list queries, or build WHERE only from supplied filters.

**M2. Follow-ups "Done" tab: `f.Status <> 1 AND f.ClosedAt >= @DoneSince` has no index** - `Modules/FollowUps/FollowUpsModule.cs:102`. Most of 200k rows are closed, so it scans.
```sql
CREATE INDEX IX_FollowUps_TenantId_ClosedAt ON dbo.FollowUps (TenantId, ClosedAt)
  INCLUDE (PersonUserId, AssignedToUserId, TypeId, Status) WHERE Status <> 1;
```
Open tabs use filtered `(TenantId, DueDate) WHERE Status = 1` - OK; add `INCLUDE (AssignedToUserId, TypeId, DueTime)` to drop lookups.

**M3. Every page request = OFFSET + full COUNT(*) over the same heavy joins** - `Modules/Common/Paging.cs:36-39`, Leads `:567`, Clients `:496`, FollowUps list. Fix: COUNT branch with only the joins its filters need (no display APPLYs); deep OFFSET is O(offset) - acceptable at page size 20.

**M4. Nightly lead release: one tracked load per acted-on lead** - `Modules/Leads/LeadRelease.cs:52-58` (`FirstAsync` + `Include(User)` in loop), plus `ReleaseAsync` per lead. First night after migration may hit thousands of leads at once (likely minutes). Fix: batch-load acted-on leads with one `Where(ids.Contains(...))`; dry-run the job on the migrated copy.

**M5. Nightly home-branch move: correlated subquery Sales x SaleLines x PersonEvents per client, then load + SaveChanges per client** - `Modules/Leads/LeadHomeBranch.cs:95-117`. Benefits from H2 indexes; PersonEvents `(TenantId, PersonUserId, At, Id)` exists - add `INCLUDE (Type)`. Per-client save is intentional (Review 2 M8).

**M6. Web bundle: no code splitting** - `apps/web/src/App.tsx` statically imports all pages (~34 imports); 0 `lazy(` / `import(` in `apps/web/src`; no `manualChunks` in `apps/web/vite.config`. One ~898 kB chunk on first load, including admin pages for floor staff. Dependencies are small (react, router, react-query, openapi-fetch), so the size is app code. Fix: `React.lazy` + `Suspense` per route group (admin, reports, PT, client portal).

## Low

**L1. 5-min PT sweep loads every Requested/Booked session of every tenant, tracked** - `Modules/PtSessions/PtSessionsModule.cs:1168-1190`. Bounded by open sessions (not history); filtered index `(Status, Date, StartTime) WHERE Status IN (1,2)` exists. Add `s.Date <= today + 1` so far-future bookings are not loaded every 5 minutes.

**L2. RLS predicate cost** - `Data/Migrations/20261112000016_CreateTenantRls.cs:21-27`: inline schema-bound TVF on SESSION_CONTEXT only, no table access - cheap. Almost all indexes lead with TenantId. Exceptions: PtSessions `(Status, Date, StartTime)` (platform sweep - fine), FollowUps `(PersonUserId, AssignedToUserId)`.

**L3. N+1 / per-row permission checks** - none significant found in lists: scope (`Covers`, `CanAssign`) is computed in memory from one reach per request (`Modules/Leads/LeadsModule.cs:582-589`); name lookups are batched with `Contains` (`Modules/Activity`, `Modules/Clients/ClientPortalModule.cs:91`).

**L4. Web lists without paging** - only ~5 page files use pageSize; the rest render the whole response. Fine for config lists (branches, packages); watch person timeline, PT sessions and collections entries (H4) as data grows (likely).

**L5. Migration import itself** - if the import goes through EF (repo rule: all writes via EF), every row writes `log.AuditLogs` rows in the same transaction: likely millions of audit rows and a slow import. Decide how the import is flagged/batched before running it.
