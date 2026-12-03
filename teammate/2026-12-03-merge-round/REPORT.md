# Merge round · 2026-12-03

New integration head: `e7b3835` (pushed). Merge commits:

| Branch | Head | Merge commit | Conflicts | Tests after merge |
|---|---|---|---|---|
| helium/fp-actions | e51914e | faa3f1f | none | .NET 486/486 |
| hydrogen/bugfix-1203 | 9937b85 | 6367e60 | none | .NET 499/499 |
| hydrogen/pt-session-policy | e3bcbfd | 0143c76 | none (snapshot merged cleanly) | .NET 503/503 |

helium/query-binding skipped (0 commits ahead of integration).
`dotnet ef migrations has-pending-model-changes` after all three: "No changes have been made to the model since the last migration."

## Backup
`FitnessLabs_Dev_before_merge_round_20261203.bak` (COPY_ONLY, CHECKSUM, INIT), taken before any migration.

## Step 2: edited old migrations
`20261203120200_NoSaleReasonKeys` and `20261203120300_TrainerAvailabilityTrialDays` were **already applied**, so their edits did not re-run. Read-only checks:
- NoSaleReasons: both tenants have exactly one row for each of the 7 keys (noQuoteAfterTrial, quoteExpired, quoteCancelled, trialCancelled, other, oldData, trialNotAttended); 13 rows each.
- 0 No sale rounds without a reason.
- Trainer availability: 14 weekly slots, 1 leave, 12 trial days; 0 PT trials without day rows; B2 grants 20 (= 10 roles × 2 actions).
Result: data correct, nothing to fix. Continued.

## Migrations applied (shared DB)
- 20261203105050_PtSessionPolicy (name kept)
- 20261203140000_KeyFobAssignments
- 20261203140100_CloseDuplicateOpenFollowUps: closed **8 follow-ups = 8 pairs** (as expected), 8 timeline "System closed" events; 0 duplicate pairs left.
- 20261203140200_TrialEndedEarlyAt

SQL (idempotent script from FitnessForms on): `migrations.sql`.

## Tests on the final head
- .NET 503/503
- Web build (tsc + vite) OK
- Playwright full suite 77/77. This also covers the 3 specs fixed after the B3 run (followups, profile timeline, Today phone width).

LAN restarted.
