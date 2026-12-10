# TEAMMATE · Shared DB fix · 2026-12-07

Branch `integration`, 4a3c24d → **c8151a7** (pushed). Nothing went to `main`. The tester env was not touched.

**Result:** `FitnessLabs_Dev` now matches integration exactly. Its schema and its `__EFMigrationsHistory` are identical to a fresh LocalDB built from integration's migrations (77 rows, same list). `has-pending-model-changes`: no changes. On LAN, Packages, Items, Convert, the trial context and Today all answer 200.

**Backup:** `FitnessLabs_Dev_before_20261207_dbfix.bak` (`COPY_ONLY, CHECKSUM, INIT`, on the SQL server's disk), taken before any change.

## What had happened (Fri 4 Dec, 18:10)

In one run on the shared DB:

- `20261204150000_SecurityFixesReview9` was rolled back by its `Down()`.
- An early version of `20261204123904_PerformanceIndexes`, from HELIUM's working copy, was applied.

**Cause:** the shared DB's connection string was in .NET user-secrets. Every worktree on this PC shares that one secrets file, so `dotnet ef database update` from any branch changed the shared DB.

## How I checked

1. I built a reference DB on LocalDB from integration's migrations.
2. I compared both DBs object by object: tables, columns, indexes (keys, INCLUDE and filter), constraints, triggers, row-level-security predicates, other objects, and the migration history.

The early `PerformanceIndexes` **changed indexes only**. It did not create the `CustomerStats` table, its triggers or RLS predicates; the pushed version on `helium/performance` (20261204160000) has those. Nothing else differed.

## What was dropped / put back · `undo-performance-indexes.sql`

This ran in one transaction, after a dry run with ROLLBACK.

| Change by the early PerformanceIndexes | Undone by |
|---|---|
| Added `IX_Users_Tenant_Search`, `IX_Customers_Tenant_Type_Stage`, `IX_DepositRefunds_Tenant_At`, `IX_Payments_Tenant_PaidAt`, `IX_Payments_Tenant_Sale_Id` | Dropped |
| Replaced `UX_Assessments_PersonNumber` with `IX_Assessments_Person_Cover` | Dropped the new one; `UX_Assessments_PersonNumber` re-created (unique) |
| Replaced `IX_PaymentAllocations_TenantId_PaymentId`, `IX_PaymentRows_TenantId_PaymentId`, `IX_PtSessions_TenantId_SaleLineId`, `IX_SaleLines_TenantId_SaleId` and `IX_Payments_TenantId_SaleId` with wider versions | Wider versions dropped; integration's indexes re-created |
| Added INCLUDE columns to `IX_Sales_Customer`, `IX_FollowUps_Person`, `IX_FollowUps_Person_Open` | Rebuilt without them (`DROP_EXISTING`) |
| History row `20261204123904_PerformanceIndexes` | Deleted |

No table, column or data was dropped.

## What was re-applied · `reapply-SecurityFixesReview9.sql`

`20261204150000_SecurityFixesReview9` was re-applied with `dotnet ef database update`, after the duplicate active key fob check (no rows). It brings back:

- the `GstRateChanges` and `PtPinAttempts` tables, with their RLS predicates;
- the `PtSessions.PinFailedCount` and `PinLockedAt` columns;
- `UX_KeyFobAssignments_Fob_Assigned`;
- Finance's Collections View All in both companies (checked).

The Key fob items are still at 18% in both companies.

No other integration migration was missing.

**Data lost on Friday, not recoverable:** the rollback deleted any rows written between 17:xx and 18:10 on 4 Dec to `GstRateChanges` and `PtPinAttempts`, and the PIN fail counts and locks on PT sessions. No backup was taken after `SecurityFixesReview9` was applied, so these can't be restored. They were test data only. All other data was not touched.

## Prevention · c8151a7

- `appsettings.Development.json` now sets `ConnectionStrings:Default` to `(localdb)\MSSQLLocalDB`, database `FitnessLabs_Local`. Local dev and `dotnet ef` in every worktree now default to LocalDB. I checked this: `dotnet ef database update` with no settings created `FitnessLabs_Local`, and the shared DB was unchanged.
- With the user's OK, the shared connection string was **moved** out of user-secrets. The value is unchanged and was never printed. It is now in an untracked file outside every repo: `D:\fitnesslab-teammate-docs\shared-db.env`, one line `ConnectionStrings__Default=…`. `Jwt:Key` and `Secrets:MasterKey` stay in user-secrets.
- The LAN API and my DB scripts read it from that file. LAN was restarted and checked: API health 200, web 200, all the calls above 200.
- CLAUDE.md has a new rule: never put the shared DB in user-secrets, and only the teammate applies migrations to the shared DB, after a backup.

## For TUNNEL (tester env), before the next restart

`tunnel-start.local.ps1` copies every key from the user-secrets file into env vars. `ConnectionStrings:Default` is **no longer in that file**. The running tester API is not affected, but on its next start it would have no database.

Add this after the `foreach ($p in $secrets.PSObject.Properties)` line:

```powershell
# 2026-12-07: the shared DB is no longer in user-secrets.
$line = Get-Content "D:\fitnesslab-teammate-docs\shared-db.env" | Where-Object { $_ -like "ConnectionStrings__Default=*" }
$apiEnv["ConnectionStrings__Default"] = $line.Substring("ConnectionStrings__Default=".Length)
```

Then re-run the regression from 18:17 on.

## For HELIUM and other agents

- Never run `dotnet ef database update` against the shared DB.
- `helium/performance` (20261204160000) is not merged. It reaches the shared DB only through a teammate merge.
