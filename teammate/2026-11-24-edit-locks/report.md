# Teammate report: Edit locks, Ctrl K, stage action and the "Another owner's lead" label (2026-11-24)

## What merged

| What | Commit | Merge |
|---|---|---|
| design/search-polish | e73d5cc | f6d433b |
| `teammate/ctrlk-edit-locks` | 85d09b8, 3f7990d | **b9bf8ec** (progress note 4ff9145) |

- `integration` is pushed. design/search-polish and the teammate branch are deleted.

## What changed

### 1. Ctrl K
- **Cause:** the app shell shows nothing until the signed-in user has loaded, so a Ctrl K pressed before then went to the browser.
- **Fix:** Ctrl K is now caught from the first page load (a window listener in `TopSearch.tsx`). If the search box is not on screen yet, it opens as soon as it appears, within 5 seconds.

### 2. Lead and client edit locks
These are the same rules for leads and clients (`Modules/Customers/DetailEdits.cs`). The FF ID rule is unchanged.

**New grid row "Edit locked lead fields" (`leads.editLocked`, a tick):** on by default for CEO, RM and CM, off for every other role. One row covers both leads and clients.

| Field | Who can change it |
|---|---|
| Mobile (with the duplicate check), Source, Campaign, Referred by, Source details, Inquiry type | If filled: only the new row, and a reason is required. If empty: anyone who can edit may fill it. |
| Email, Gender, Birth date | If empty: anyone who can edit. If filled: only the new row, with a reason. |
| Name, Temperature, Remarks | The owner, a manager (anyone who can assign the person: SM, CM, RM, CEO) or the new row. Anyone else may only fill an empty field. |
| Stage | No longer in the Details form. It has its own control on the Details tab, with the old rules, through `PUT /api/v1/leads/{id}/stage`. |
| Owner, Branch | Their own actions only, as before. |

- **Follow-up assignee:** a same-branch follow-up assignee who is not the owner may only fill empty fields.
- **Timeline:** every saved edit now writes one event, `DetailsEdited` (31). It reads "Details edited by X · Field: old → new; … · Reason: …".
- **Web form:** a locked field is greyed out, with a hint saying why. A "Reason for the change" field appears as soon as a locked field changes, and it is required.
- **API:** `LeadDetail` and `ClientDetail` now include `editRights` (`lockedFields`, `name`, `ownerFields`), and the API checks every rule again on save.
- **Choices you accepted:**
  - An empty locked field can be filled without the new row.
  - "Manager" means anyone who can assign the person (`leads.assign`).
  - One grid row covers leads and clients.
  - When the source is unchanged, a saved extra value that the source no longer asks for is kept rather than silently cleared.

### 3. "Another owner's lead · read only"
- **When it shows:** the person is in one of my branches but outside my Own scope.
- **How:** `PersonLookup` and `SearchPerson` gain a `sameBranch` flag.
- **Where the new text shows:** the search badge (under a new group, "Other owners"), the result card, and the read-only profile badge and note. "Cross-branch" stays for other branches.

## Tests

- **.NET:**
  - The last full run had 439 of 440 passing. The one failure was an existing test that saved a client without a reason; I added a reason to its request body, and that test class then passed 5/5.
  - New `Leads/EditLockTests` (2 tests) checks the owner, the assignee, SM, CM and the client rules, plus the timeline lines.
  - `GlobalSearchTests` now also checks `sameBranch`.
  - Several existing tests were updated:
    - Stage changes now use the new stage endpoint.
    - Some old test requests now need a reason when they change a filled field.
    - The action count is now 39.
- **Playwright:** 66/66 over runs 3 and 4.
  - Run 3: 65/66 passed. The failure was in `leads.spec.ts`: its last check still used the lead's old mobile after my new step had changed it.
  - Run 4: after that fix, `leads.spec.ts` passed 3/3.
  - `leads.spec.ts` now covers the stage control, the reason prompt and the timeline line.
  - `trials.spec.ts` now checks the stage control on the Details tab.

## Migration: `20261124120000_LeadEditLocks` (applied to FitnessLabs_Dev)

- It inserts permission rows only; there is no table change.
- **Backup first:** `BACKUP DATABASE FitnessLabs_Dev TO DISK = N'FitnessLabs_Dev_before_lead_edit_locks.bak' WITH COPY_ONLY, CHECKSUM, INIT;`. It succeeded: 2234 pages.
- **Check after applying:** CEO, CLUB_MANAGER and REGIONAL_MANAGER each got the row in both tenants (2 rows per role).

```sql
BEGIN TRANSACTION;
IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'CreatedAt', N'CreatedBy', N'IsActive', N'Key', N'Name', N'SortOrder', N'UpdatedAt', N'UpdatedBy') AND [object_id] = OBJECT_ID(N'[Actions]'))
    SET IDENTITY_INSERT [Actions] ON;
INSERT INTO [Actions] ([Id], [CreatedAt], [CreatedBy], [IsActive], [Key], [Name], [SortOrder], [UpdatedAt], [UpdatedBy])
VALUES (39, '2026-11-04T00:00:00.0000000Z', NULL, CAST(1 AS bit), 'editLocked', N'Edit locked fields', 39, NULL, NULL);
IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'CreatedAt', N'CreatedBy', N'IsActive', N'Key', N'Name', N'SortOrder', N'UpdatedAt', N'UpdatedBy') AND [object_id] = OBJECT_ID(N'[Actions]'))
    SET IDENTITY_INSERT [Actions] OFF;

IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'ActionId', N'MenuId', N'Label', N'SortOrder', N'ValueType') AND [object_id] = OBJECT_ID(N'[MenuActions]'))
    SET IDENTITY_INSERT [MenuActions] ON;
INSERT INTO [MenuActions] ([ActionId], [MenuId], [Label], [SortOrder], [ValueType])
VALUES (39, 16, N'Edit locked lead fields', 42, CAST(1 AS tinyint));
IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'ActionId', N'MenuId', N'Label', N'SortOrder', N'ValueType') AND [object_id] = OBJECT_ID(N'[MenuActions]'))
    SET IDENTITY_INSERT [MenuActions] OFF;

EXEC sp_set_session_context N'IsPlatform', 1;

INSERT dbo.RolePermissions (RoleId, MenuId, ActionId, TenantId)
SELECT r.Id, 16, 39, r.TenantId
FROM dbo.Roles r
WHERE r.TenantId IS NOT NULL AND r.IsSuperAdmin = 0
  AND (r.IsTopRole = 1 OR r.RoleKey IN (N'REGIONAL_MANAGER', N'CLUB_MANAGER'))
  AND NOT EXISTS (SELECT 1 FROM dbo.RolePermissions x WHERE x.RoleId = r.Id AND x.MenuId = 16 AND x.ActionId = 39);

EXEC sp_set_session_context N'IsPlatform', NULL;

INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
VALUES (N'20261124120000_LeadEditLocks', N'10.0.14');

COMMIT;
GO
```

## LAN

Restarted on 4ff9145: API 401 (signed out, as expected), web 200.
