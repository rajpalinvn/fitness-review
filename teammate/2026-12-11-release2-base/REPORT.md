# Release 2 base merges

**TUNNEL: test 8bab5cb.** It is the second merge (2352b93) plus a docs/PROGRESS.md entry only. The tester API needs a restart to run it.

Both branches are merged into integration (no squash, no conflicts) and pushed. Integration head is 8bab5cb.

| Branch | Commit | Merge | .NET | Playwright |
|---|---|---|---|---|
| hydrogen/pt-trial-rename | 26d0769 | 3db29f3 | 567/567 (unit 4 + integration 563) | 106/106 |
| helium/performance | 0bbabd7 | 2352b93 | 569/569 (unit 4 + integration 565) | 106/106 |

All tests ran on LocalDB.

## Migration on the shared DB

The migration is `20261209120000_PerformanceIndexes`.

1. **Before:** the shared DB's last migration was `20261208110543_EmailTemplates`. It belongs to the email branch and is not in integration; I left it alone.
2. **Model check:** `has-pending-model-changes` reported none after the merge.
3. **Backup:** `FitnessLabs_Dev_before_20261211_perfindexes.bak`, taken with COPY_ONLY, CHECKSUM, INIT. It is in the SQL Server default backup folder.
4. **Applied after the tests passed:** `dotnet ef database update 20261209120000_PerformanceIndexes --connection <shared DB>`. Result: "Applying migration ... Done."
5. **Checked after:**
   - the last migration is `20261209120000_PerformanceIndexes`;
   - CustomerStats has 1280 rows, one for each of the 1280 customers;
   - all 7 triggers are present.

The idempotent SQL is in this folder: `20261209120000_PerformanceIndexes.sql`. It:
- adds 13 indexes;
- adds the `CustomerStats` table;
- adds 7 triggers;
- adds 2 procedures: `usp_RebuildCustomerStats` and `usp_SetCustomerStatsTriggers`;
- adds `CustomerStats` to the RLS policy;
- fills `CustomerStats` once.

`UX_Assessments_PersonNumber` already existed as a unique index; the migration only recreates it with included columns.

## Not done

- The email branch is not merged.
- Release tags were not moved: `release-1` stays on 0c7c14a and `release-1.1` on e6fd2b3.
