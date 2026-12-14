# Review 12: helium/performance (ff68c25, not merged, based on 1cf0bf5)

🏗️ BUILD AGENT · fitness-labs · rajpal/stage-6-trials · 849bbba

Read-only: no code changes and no commits. I made no change to the shared DB.
- **Folder:** the helium report folder `inbox/helium/2026-12-04-performance` doesn't exist, so I reviewed from the commit only.
- **How it was checked:**
  - two reviewers read the code, and I re-checked the search change and the EF trigger declarations myself;
  - one reviewer ran the migration on throwaway LocalDB databases, all dropped afterwards;
  - the full integration test suite ran on LocalDB.
- Paths are relative to `server/src/FL.Api/`.

## Verdict
**Merge for release 2 after fixes:** H1, M1 and M2 are needed, and M3 should be fixed too. The design itself is sound:
- the cache values are correct;
- paging keeps scope and order;
- Collections totals don't change;
- 529 of 529 integration tests pass.

**Keep the triggers.**
- **Indexed views can't do this.** They don't allow MAX over a union, TOP, EXISTS or outer joins.
- **A SaveChanges hook in the app** would be about as fast, but it would miss raw SQL and bulk loads, and it would be a second piece of code to keep in step with the list queries.

## What was run
- **`dotnet ef database update`** (EF 10.0.15) on a new LocalDB database: OK.
- **`dotnet ef migrations bundle`** applied to another new database: OK.
- **`dotnet ef migrations script --idempotent`** (what `tools/release.ps1` uses today): **fails**, see H1.
- **Trigger checks by hand** in the temp database:
  - multi-row inserts on Customers and FollowUps;
  - closing follow-ups in one statement, and deleting a follow-up;
  - inserting several PersonEvents at once;
  - a key fob going from Assigned to Lost;
  - moving a row to another person;
  - cancelling a sale.
  - **Every cached value was right.**
- **Down to `20261204090000_PtSessions` and then Up again:** clean. The rebuilt values were the same as the ones the triggers had kept.
- **Full `FL.IntegrationTests`, including ScalePerformanceTests:** **529 passed, 0 failed** (13 min).

## High

**H1. The release SQL script doesn't compile: the triggers aren't wrapped in EXEC.**
- Where: `Data/Migrations/20261204160000_PerformanceIndexes.cs:200-330`, all six `CREATE OR ALTER TRIGGER` blocks.
- What happens:
  - in the idempotent script, EF puts each statement inside `IF NOT EXISTS ... BEGIN ... END`;
  - `CREATE TRIGGER` must be the first statement in its batch;
  - so the script gives "Incorrect syntax near the keyword 'OR'" six times.
- Integration's `tools/release.ps1` still makes this script. This adds to the problem in review 11 H1, which isn't fixed yet either.
- Fix: write each trigger as `EXEC(N'CREATE OR ALTER TRIGGER ...')`, doubling any single quotes inside. Do it anyway, even if the release moves to a migration bundle (which works). The backfill (`:167-198`) is fine.

## Medium

**M1. Some list searches now drop matches in the middle of a name.** I confirmed the leads list myself.
- **Lists show only names that start with the text, if there are any.** `Modules/Leads/LeadsModule.cs:630-632` and `Modules/Clients/ClientsModule.cs:598-600` look for names that *start with* the text first, and use *contains* only when there are none.
  - Example: searching "an" used to find "Anil" and "Rohan". Now it finds only "Anil", and the total drops with it.
  - The same happens with digits: "3210" finds no phone number if any name or client number starts with "3210".
- **An exact client no., FF ID or email returns only that row, or none** (`Modules/Customers/CustomerSearch.cs:64-96`).
  - If that row is outside the caller's scope, or is the other type (a client email searched on Leads), the list shows **0 rows**. The old code still showed the other matches.
- **Ctrl+K drops leads that match only in the middle of a name** (`Modules/Search/GlobalSearch.cs:~45-56`). It falls back to *contains* only when both leads and clients have no *starts with* match, so one matching client hides those leads.
- Fix:
  - keep "starts with first" only for Ctrl+K;
  - on the list screens, use *contains*, or combine both;
  - when the exact match is empty after scope, or is the other type, carry on to the normal search instead of returning nothing.
- Check the mockup's search rules for each screen.

**M2. There is no way to rebuild the cache, and bulk loads skip the triggers.**
- `SqlBulkCopy` and `BULK INSERT` don't fire triggers unless `FIRE_TRIGGERS` is set, so an import of old data would leave the cache wrong, with no error.
- With the triggers on, a large import is slow: `TR_FollowUps_CustomerCache` re-reads every follow-up and event for each affected person.
- The backfill SQL exists only inside the migration.
- Fix:
  - add `dbo.CustomerStats_Rebuild @TenantId`: a MERGE built from the backfill SELECT, which also adds missing rows;
  - import steps: `DISABLE TRIGGER`, load, run the rebuild, `ENABLE TRIGGER`. Add this to the migration-prep plan.

**M3. No test checks the cached values.** ScalePerformanceTests measures speed only. Fix: a test that compares CustomerStats with the old live calculation after each of these:
- a sale is cancelled;
- a payment changes the balance;
- a fob is lost or reassigned;
- a follow-up is closed or deleted;
- a person is moved.

## Low
- **L1. A Customer row can't be deleted while its cache row exists.** `FK_CustomerStats_Customers` is Restrict (migration `:71`). No code deletes customers today. Any future clean-up must delete the cache row first.
- **L2. The new Customers trigger isn't declared to EF.** `Data/Configurations/LeadConfigurations.cs:63` declares only `TR_Customers_ClientNoFixed`, not `TR_Customers_StatsInit`. Saves still work, because one declared trigger is enough. Declare it anyway, so the model is complete.
- **L3. Cache writes skip the audit log.** Trigger writes to CustomerStats bypass the "all writes via EF" rule. That's fine for a cache that is worked out from other tables, but record it as a decision in CLAUDE.md.
- **L4. The triggers send a "Null value is eliminated by an aggregate" info message.** It is harmless, but noisy if info messages are logged.
- **L5. Two-step paging can leave its temp table behind** (`ClientsModule.cs:553-585`, `LeadsModule.cs:585-617`).
  - The fallback search runs `CREATE TABLE #Page` again on the same connection.
  - If the first batch failed before its `DROP`, the second fails with "already exists".
  - Fix: add `IF OBJECT_ID('tempdb..#Page') IS NOT NULL DROP TABLE #Page;` before the create.
- **L6. Collections type of a sale with no lines changes** (`Modules/Reports/CollectionsModule.cs:137-138`). The added `COUNT(*) > 0` turns such a payment from key fob deposit into a sale payment. Totals don't change, and it's likely unreachable. Drop the `COUNT(*) > 0`.
- **L7. Collections rows at the same time may sort differently.** The tie-break on receipt number now follows the SQL collation.
- **L8. Deadlocks and lock escalation** (judged, not measured).
  - **Deadlocks:** each trigger locks one cache row per person. A deadlock needs two transactions touching the same two people in opposite order, so the risk is low.
  - **Lock escalation:** only statements over about 5,000 rows, that is bulk jobs.
  - Read committed snapshot is on, so the triggers' reads don't block.

## Checked and OK
- **Triggers:**
  - they work on whole sets of rows (`inserted` and `deleted`), with no single-row variables;
  - a move updates both the old and the new person;
  - cancelled sales (Status 3) are left out;
  - a fob counts only while Assigned;
  - a missing follow-up time sorts last, as before;
  - nothing else writes the six tables outside EF (no ExecuteUpdate, ExecuteDelete or raw SQL writes).
- **EF saves:** the new triggers on FollowUps, Sales, SaleLines and KeyFobs are declared with `HasTrigger`, and Customers and PersonEvents already had one. So EF doesn't use the OUTPUT clause on any of them.
- **Row-level security:**
  - the cache row always has the parent row's TenantId, so a trigger write can't fail on its own;
  - a write with no context is blocked at the parent row, and the cache stays unchanged (tested);
  - CustomerStats has filter and block predicates;
  - the migration sets IsPlatform and resets it;
  - CustomerStats has no triggers of its own, so there is no recursion.
- **Backfill vs the old live SQL:** the same results.
  - The latest membership and PT ends match.
  - The balance due and fob-pending rules match `FobPendingSql` at 1cf0bf5 (`ClientsModule.cs:441-444`).
  - Last activity matches the old max of last action, last follow-up and created date.
- **Two-step paging:**
  - the sort orders match the old ones, and each ends on a unique tie-break, so paging is stable;
  - scope (Own, Branch, All, cross-branch reach), header branch, region and every filter are applied in both the count and the page;
  - the second step joins only `#Page`, so it can't leak rows;
  - an explicit `TenantId` filter is added, and RLS still applies;
  - a missing cache row is read through a LEFT JOIN with defaults.
- **Search:**
  - "+91 98765 43210", the bare 10 digits and "98765" all work;
  - Ctrl+K still hides cross-branch clients, as before;
  - search text is now LIKE-escaped, which is an improvement.
- **Collections in SQL:** totals are the same for every filter.
  - Scope is applied in SQL, and `?branchId=` is ANDed with it, so it can't widen scope.
  - Refunds are negative, and kept deposits are left out.
  - GST is split per payment row with the same rounding.
  - The method filter works as before.

## Before merging
1. H1: wrap the 6 triggers in `EXEC(N'...')`, and prove it with the idempotent script on an empty database.
2. M1: restore *contains* matches on the list screens, after checking the mockup's search rules.
3. M2: add the rebuild procedure and the import steps.
4. M3: add the cache-value tests.
5. L2 and L5: small changes.

## Open questions
1. Will the release use the migration bundle or the SQL script? Review 11 H1 is still open on integration.
2. Should the list screens keep "starts with first" search, or go back to *contains*? (M1)
3. May trigger writes to the cache skip the audit log, recorded as a rule? (L3)
