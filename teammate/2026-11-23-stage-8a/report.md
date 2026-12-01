# Teammate report: Stage 8a search and settings (2026-11-23)

## What merged

- Merged `teammate/8a-search-settings` into `integration` as merge commit **14df848 (progress note ab3abbb)**. `integration` is pushed and the branch is deleted.

## Changes (plan approved, answers 1-4)

- **Company-wide exact match:** new `GET /api/v1/people/lookup?q=`.
  - It matches leads and clients on:
    - the full mobile (normalised);
    - the full email (case-insensitive);
    - the FF ID;
    - the client no.
  - Each field is a setting; `crossBranchSearch` switches the whole lookup.
  - A person in my scope comes back `visible` and opens normally.
  - Anyone else comes back as a **Cross-branch card**:
    - the full mobile and email (answer 3);
    - the client no. and FF ID;
    - branch, stage or client, owner and the timeline;
    - `matchedOn`;
    - my actions: `canAddFollowUp`, `canSellHere`, `canBookTrial`.
- **Name and partial search** stay in the user's scope, with no setting (answer 1). A test checks this.
- **Cross-branch follow-up and Sell here** are now `POST /leads/{id}/cross-branch-follow-up` and `POST /leads/{id}/sell-here`.
  - The body carries `query`: the exact value that found the person. This is the gate; a wrong value returns 404.
  - `GET /leads/find` (mobile only, leads only) is removed.
- **`crossBranchOwnerChange` removed** (answer 2):
  - the key, the enum and all takeover code are gone (`TakeOverAsync`, the "On sale" move in Convert);
  - Sell here and a cross-branch Convert keep the owner and branch;
  - the migration deletes the companies' stored values.
- **New settings group "Search & cross-branch"** (CEO only):
  - `crossBranchSearch` (On);
  - `searchByMobile`, `searchByEmail`, `searchByFfId`, `searchByClientNo` (all On);
  - `crossBranchTrial` (On);
  - `moveSingleBranchPick` (Off);
  - `ownerChangeRequestExpiryDays` (7, 1–90).
  - Settings keys can now carry a group, and the Settings values page shows a heading per group.
- **Grid tick `trials.crossBranchTrial`** (action 38, "Book a trial for another branch's lead"): CEO, RM, CM, SM, SE and MXM (answer 4). The card's `canBookTrial` needs the tick, the setting, a branch of my own and no running trial. Booking itself is 8b.
- **Web:**
  - Leads and Clients lists call the lookup for any search of 3+ characters and show one Cross-branch card per hit, with "Open (read only)".
  - The read-only drawer works for leads and clients.
  - The follow-up dialog now says "Owner and branch stay".
  - The contract doc's settings table is updated.

## Decided by me

1. **The lookup is a separate call next to the list search.** The lists stay scope-only; an exact match on another branch's person adds a card above the empty state.
2. **The exact value is required on every cross-branch action**, not just the person id, so ids can't be tried one by one.

## Tests

- **.NET: 424/424 on run 2.**
  - New `Customers/PeopleLookupTests` (3 tests):
    - all four fields find a client of another branch, with full contact and timeline; partial values never match; each switch works;
    - name and partial search stay inside my branch;
    - `canBookTrial` needs the tick (MXM yes, trainer no) and the setting.
  - `SellHereTests` rewritten: no takeover; the exact value is the gate.
  - Run 1 had 3 expected changes: the action count (38), the settings count (23), and a SellHere follow-up that closes as "Client converted".
- **Playwright: full suite 61/61.** `sell-here.spec` now checks the Cross-branch card and that the client stays in Sector 31 with Arjun. `settings-values.spec` checks the group heading.

## Migration on the shared DB

- **Backup first:** `FitnessLabs_Dev_before_cross_branch_search.bak` (COPY_ONLY, CHECKSUM, INIT).
- **Applied:** `20261123120000_CrossBranchSearch`.
- **Checked after applying:**
  - the `crossBranchTrial` grant for CEO, RM, CM, SM, SE and MXM in tenants 1 and 2;
  - 0 `crossBranchOwnerChange` rows left.

```sql
BEGIN TRANSACTION;
IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'CreatedAt', N'CreatedBy', N'IsActive', N'Key', N'Name', N'SortOrder', N'UpdatedAt', N'UpdatedBy') AND [object_id] = OBJECT_ID(N'[Actions]'))
    SET IDENTITY_INSERT [Actions] ON;
INSERT INTO [Actions] ([Id], [CreatedAt], [CreatedBy], [IsActive], [Key], [Name], [SortOrder], [UpdatedAt], [UpdatedBy])
VALUES (38, '2026-11-04T00:00:00.0000000Z', NULL, CAST(1 AS bit), 'crossBranchTrial', N'Cross-branch trial', 38, NULL, NULL);
IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'CreatedAt', N'CreatedBy', N'IsActive', N'Key', N'Name', N'SortOrder', N'UpdatedAt', N'UpdatedBy') AND [object_id] = OBJECT_ID(N'[Actions]'))
    SET IDENTITY_INSERT [Actions] OFF;

IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'ActionId', N'MenuId', N'Label', N'SortOrder', N'ValueType') AND [object_id] = OBJECT_ID(N'[MenuActions]'))
    SET IDENTITY_INSERT [MenuActions] ON;
INSERT INTO [MenuActions] ([ActionId], [MenuId], [Label], [SortOrder], [ValueType])
VALUES (38, 17, N'Book a trial for another branch''s lead', 41, CAST(1 AS tinyint));
IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'ActionId', N'MenuId', N'Label', N'SortOrder', N'ValueType') AND [object_id] = OBJECT_ID(N'[MenuActions]'))
    SET IDENTITY_INSERT [MenuActions] OFF;

EXEC sp_set_session_context N'IsPlatform', 1;

INSERT dbo.RolePermissions (RoleId, MenuId, ActionId, TenantId)
SELECT r.Id, 17, 38, r.TenantId
FROM dbo.Roles r
WHERE r.TenantId IS NOT NULL AND r.IsSuperAdmin = 0
  AND (r.IsTopRole = 1 OR r.RoleKey IN (N'REGIONAL_MANAGER', N'CLUB_MANAGER', N'SALES_MANAGER', N'SALES_EXECUTIVE', N'MXM'))
  AND NOT EXISTS (SELECT 1 FROM dbo.RolePermissions x WHERE x.RoleId = r.Id AND x.MenuId = 17 AND x.ActionId = 38);

DELETE dbo.TenantSettings WHERE [Key] = N'crossBranchOwnerChange';

EXEC sp_set_session_context N'IsPlatform', NULL;

INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
VALUES (N'20261123120000_CrossBranchSearch', N'10.0.14');

COMMIT;
GO
```
