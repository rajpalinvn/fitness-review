# Teammate report: follow-up types and outcomes, batches 1 + 2 (2026-12-02)

**Merged into integration and pushed:**
- branch: `teammate/followup-lists`
- commit: 318b2d3
- merge: 2371e20
- progress note: ff59810

**Migrations:** `20261202120000_FollowUpTypes` and `20261202120100_FollowUpOutcomes`, both applied to the shared DB.

**Skipped:** none.

| # | Item | Result |
|---|---|---|
| A1 | FollowUpTypes table | Done. Columns: Name, Icon, Channel (Call / Message / Visit / Trial / Payment / Other), MadeBy (Staff / System), UsedOn (Leads / Clients / Both), IsActive, SortOrder, SystemKey. Row-level security like the other company tables; names are unique per company. |
| A2 | FollowUps.TypeId + TypeName, seed, backfill | Done. Every company gets Call, WhatsApp, Visit and Trial visit, plus the system types Trial ended and Payment expected (rename only). Old rows keep the name they had at the time ("Visit planned", "Free trial planned"); new rows use the new names. The `Type` column is gone. New companies get the same list. |
| A3 | Add follow-up | Done. Offers the active staff types in order, filtered by Used on. The server refuses a switched-off type, a system type, or a type not used on leads / clients. The code finds types by SystemKey only. |
| B4 | FollowUpOutcomes, seed, backfill | Done (details below the table). |
| B5 | Log outcome in two steps | Done. "Did you talk to them?" Yes / No, then that group's outcomes, then a Note or Reason (always required). Reschedule closes the follow-up and makes a linked one of the same type ("Reschedule the Call to"), keeping the planned note and the same assignee. Next makes a next follow-up of any staff type, starting on the outcome's default. AskLost is described below the table. |
| B6 | "Set a next follow-up" | Done. Lead owner: ticked; unticking needs a reason chip (Client will call back / Waiting for client / Other + text) and shows the warning with the company's release days. Non-owner and clients: unticked. Skipped when the owner has their own open follow-up. Replaces the batch 0 "owner must set the next one" rule. |
| B7 | Timeline lines | Done. "Asha talked · Interested · → Next: Call 5 Dec", "Asha not talked · Couldn't call · Reason: … · ↻ Rescheduled the Call 2 Dec → 4 Dec", "… · no next follow-up · reason: …". |
| C8 | Settings › Follow-up types and outcomes | Done (details below the table). |
| D9 | Backup + migrations on the shared DB | Done. Backup `FitnessLabs_Dev_before_followup_lists_20261202.bak` (COPY_ONLY, CHECKSUM, INIT). Applied with `dotnet ef database update`. Check after: 2 companies × 6 types / 7 outcomes, 223 follow-ups with a type, 0 Done rows without an outcome, 24 menu grants. The SQL is below and in `migrations.sql`. |
| D10 | Tests, merge, LAN | Done, see below. |
| 11 | Today "PT quote requests" View all | Done. "View all (n)" opens `/?all=quoteRequests`, and Today then lists every open request, oldest first. It stays on Today because an MXM can't open the Leads list. |

**B4 details:**
- Tables FollowUpOutcomes and FollowUpOutcomeTypes ("shows for types"; an empty list means all types).
- Snapshots on each follow-up: OutcomeId, OutcomeName, OutcomeGroup, OutcomeEffect. Two columns were added beyond the list:
  - OutcomeText (Note / Reason), so the timeline can say "Reason: …";
  - NoNextReason.
- A Reason outcome stores its text in CloseReason.
- Seeded outcomes:

| Group | Outcome | Effect | Notes |
|---|---|---|---|
| Talked | Interested | Next | default next: Call |
| Talked | Call later | Reschedule | |
| Talked | Will visit | Next | default next: Visit |
| Talked | Not interested | AskLost | |
| Talked | Will pay on date | Reschedule | Payment expected only, clients only |
| Not talked | No answer | Reschedule | |
| Not talked | Couldn't call | Reschedule | asks for a Reason |

- Old outcomes were backfilled by name.

**B5 AskLost details:**
- The owner, or a manager with markLost, is asked "Mark as Lost?". Answering No goes on to the next follow-up step.
- A non-owner only saves the outcome, and the owner is notified.
- On a client, AskLost works like Next.

**C8 details:**
- Types and Outcomes tabs. Each row can be reordered by drag, or with ↑ / ↓ for keyboard users.
- Add, Edit, Switch off / on. Nothing is deleted.
- System types are rename only.
- A save is refused when an active type would be left with no active outcome in a group (also checked per leads / clients).
- Permission grid row "Follow-up types and outcomes" (menu 27): the CEO can view, create and edit; every other role can view.
- The Club setup card now opens the page.

## Questions / choices to confirm

- **Old rows keep their old names.** History rows keep "Visit planned" and "Free trial planned", because the type name is a snapshot.
- **"Will pay on date"** is set to clients only, since Payment expected exists only on clients.
- **Seed icons:** phone, message, building, calendar, flag, card.
- **No-next warning:** uses your wording ("Today 'No follow-up set'"). Today's real section is named "Overdue or not set".

## Tests

- .NET: **469/469**.
  - New `FollowUpListsTests`: defaults, Add follow-up rules, settings rules (rename only, reorder, coverage), Log outcome (reschedule, reason, owner no-next reason, helper).
  - Existing tests moved to type and outcome ids.
- Playwright: **71/71** on the second run. The first run had 4 failures:
  - a "View all" condition I had broken;
  - an index in the new spec;
  - an old spec expecting the Follow-up types card to say "Coming soon";
  - one other failure from the same broken "View all" condition.
- New `followup-lists.spec`: settings (rename, add, move, drag, switch off, coverage alert), the Add follow-up order, Not talked → Reason → Reschedule, the owner unticking with a reason, and Today View all.

## LAN

- API restarted on integration: answers 401 when signed out.
- Web: LAN URL answers 200.

## Migration SQL

```sql
BEGIN TRANSACTION;
CREATE TABLE [FollowUpTypes] (
    [Id] int NOT NULL IDENTITY,
    [TenantId] int NOT NULL,
    [Name] nvarchar(60) NOT NULL,
    [Icon] nvarchar(40) NOT NULL,
    [Channel] tinyint NOT NULL,
    [MadeBy] tinyint NOT NULL,
    [UsedOn] tinyint NOT NULL,
    [IsActive] bit NOT NULL DEFAULT CAST(1 AS bit),
    [SortOrder] int NOT NULL,
    [SystemKey] nvarchar(40) NULL,
    [CreatedAt] datetime2 NOT NULL,
    [CreatedBy] int NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] int NULL,
    [RowVersion] rowversion NOT NULL,
    CONSTRAINT [PK_FollowUpTypes] PRIMARY KEY ([Id]),
    CONSTRAINT [AK_FollowUpTypes_TenantId_Id] UNIQUE ([TenantId], [Id]),
    CONSTRAINT [CK_FollowUpTypes_Channel] CHECK ([Channel] BETWEEN 1 AND 6),
    CONSTRAINT [CK_FollowUpTypes_MadeBy] CHECK ([MadeBy] BETWEEN 1 AND 2),
    CONSTRAINT [CK_FollowUpTypes_Name] CHECK (LEN([Name]) > 0),
    CONSTRAINT [CK_FollowUpTypes_System] CHECK ([MadeBy] = 1 OR [SystemKey] IS NOT NULL),
    CONSTRAINT [CK_FollowUpTypes_UsedOn] CHECK ([UsedOn] BETWEEN 1 AND 3),
    CONSTRAINT [FK_FollowUpTypes_Tenants_TenantId] FOREIGN KEY ([TenantId]) REFERENCES [Tenants] ([Id]) ON DELETE NO ACTION
);

CREATE UNIQUE INDEX [UX_FollowUpTypes_TenantId_Name] ON [FollowUpTypes] ([TenantId], [Name]);

CREATE UNIQUE INDEX [UX_FollowUpTypes_TenantId_SystemKey] ON [FollowUpTypes] ([TenantId], [SystemKey]) WHERE [SystemKey] IS NOT NULL;

EXEC(N'ALTER SECURITY POLICY [security].[TenantPolicy]
    ADD FILTER PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[FollowUpTypes],
    ADD BLOCK PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[FollowUpTypes]');

ALTER TABLE [FollowUps] ADD [TypeId] int NULL;

ALTER TABLE [FollowUps] ADD [TypeName] nvarchar(60) NULL;

EXEC sp_set_session_context N'IsPlatform', 1;

INSERT dbo.FollowUpTypes (TenantId, Name, Icon, Channel, MadeBy, UsedOn, IsActive, SortOrder, SystemKey, CreatedAt)
SELECT t.Id, d.Name, d.Icon, d.Channel, d.MadeBy, d.UsedOn, 1, d.SortOrder, d.SystemKey, SYSUTCDATETIME()
FROM dbo.Tenants t
CROSS JOIN (VALUES
    (N'Call', N'phone', 1, 1, 3, 1, N'call'),
    (N'WhatsApp', N'message', 2, 1, 3, 2, N'whatsApp'),
    (N'Visit', N'building', 3, 1, 3, 3, N'visit'),
    (N'Trial visit', N'calendar', 4, 1, 3, 4, N'trialVisit'),
    (N'Trial ended', N'flag', 4, 2, 3, 5, N'trialEnded'),
    (N'Payment expected', N'card', 5, 2, 2, 6, N'paymentExpected')
) d (Name, Icon, Channel, MadeBy, UsedOn, SortOrder, SystemKey)
WHERE NOT EXISTS (SELECT 1 FROM dbo.FollowUpTypes x WHERE x.TenantId = t.Id AND (x.SystemKey = d.SystemKey OR x.Name = d.Name));

UPDATE f SET f.TypeId = ty.Id, f.TypeName = m.OldName
FROM dbo.FollowUps f
JOIN (VALUES (1, N'call', N'Call'), (2, N'whatsApp', N'WhatsApp'), (3, N'visit', N'Visit planned'),
             (4, N'trialVisit', N'Free trial planned'), (5, N'paymentExpected', N'Payment expected'),
             (6, N'trialEnded', N'Trial ended')) m (OldType, SystemKey, OldName) ON m.OldType = f.[Type]
JOIN dbo.FollowUpTypes ty ON ty.TenantId = f.TenantId AND ty.SystemKey = m.SystemKey;

IF EXISTS (SELECT 1 FROM dbo.Tenants t WHERE (SELECT COUNT(*) FROM dbo.FollowUpTypes x WHERE x.TenantId = t.Id AND x.SystemKey IS NOT NULL) <> 6)
    THROW 50060, 'A company is missing a default follow-up type.', 1;
IF EXISTS (SELECT 1 FROM dbo.FollowUps WHERE TypeId IS NULL OR TypeName IS NULL)
    THROW 50061, 'A follow-up has no type after the backfill.', 1;

EXEC sp_set_session_context N'IsPlatform', NULL;

DROP INDEX [UX_FollowUps_SaleId_OpenPayment] ON [FollowUps];

ALTER TABLE [FollowUps] DROP CONSTRAINT [CK_FollowUps_Type];

DECLARE @var nvarchar(max);
SELECT @var = QUOTENAME([d].[name])
FROM [sys].[default_constraints] [d]
INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
WHERE ([d].[parent_object_id] = OBJECT_ID(N'[FollowUps]') AND [c].[name] = N'Type');
IF @var IS NOT NULL EXEC(N'ALTER TABLE [FollowUps] DROP CONSTRAINT ' + @var + ';');
ALTER TABLE [FollowUps] DROP COLUMN [Type];

DECLARE @var1 nvarchar(max);
SELECT @var1 = QUOTENAME([d].[name])
FROM [sys].[default_constraints] [d]
INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
WHERE ([d].[parent_object_id] = OBJECT_ID(N'[FollowUps]') AND [c].[name] = N'TypeId');
IF @var1 IS NOT NULL EXEC(N'ALTER TABLE [FollowUps] DROP CONSTRAINT ' + @var1 + ';');
ALTER TABLE [FollowUps] ALTER COLUMN [TypeId] int NOT NULL;

DECLARE @var2 nvarchar(max);
SELECT @var2 = QUOTENAME([d].[name])
FROM [sys].[default_constraints] [d]
INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
WHERE ([d].[parent_object_id] = OBJECT_ID(N'[FollowUps]') AND [c].[name] = N'TypeName');
IF @var2 IS NOT NULL EXEC(N'ALTER TABLE [FollowUps] DROP CONSTRAINT ' + @var2 + ';');
ALTER TABLE [FollowUps] ALTER COLUMN [TypeName] nvarchar(60) NOT NULL;

CREATE UNIQUE INDEX [UX_FollowUps_SaleId_OpenPayment] ON [FollowUps] ([SaleId]) WHERE [SaleId] IS NOT NULL AND [Status] = 1;

ALTER TABLE [FollowUps] ADD CONSTRAINT [CK_FollowUps_TypeName] CHECK (LEN([TypeName]) > 0);

CREATE INDEX [IX_FollowUps_TenantId_TypeId] ON [FollowUps] ([TenantId], [TypeId]);

ALTER TABLE [FollowUps] ADD CONSTRAINT [FK_FollowUps_FollowUpTypes_TenantId_TypeId] FOREIGN KEY ([TenantId], [TypeId]) REFERENCES [FollowUpTypes] ([TenantId], [Id]) ON DELETE NO ACTION;

INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
VALUES (N'20261202120000_FollowUpTypes', N'10.0.14');

COMMIT;
GO

BEGIN TRANSACTION;
CREATE TABLE [FollowUpOutcomes] (
    [Id] int NOT NULL IDENTITY,
    [TenantId] int NOT NULL,
    [Name] nvarchar(60) NOT NULL,
    [Group] tinyint NOT NULL,
    [Effect] tinyint NOT NULL,
    [TextKind] tinyint NOT NULL,
    [ForLeads] bit NOT NULL,
    [ForClients] bit NOT NULL,
    [DefaultNextTypeId] int NULL,
    [IsActive] bit NOT NULL DEFAULT CAST(1 AS bit),
    [SortOrder] int NOT NULL,
    [CreatedAt] datetime2 NOT NULL,
    [CreatedBy] int NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] int NULL,
    [RowVersion] rowversion NOT NULL,
    CONSTRAINT [PK_FollowUpOutcomes] PRIMARY KEY ([Id]),
    CONSTRAINT [AK_FollowUpOutcomes_TenantId_Id] UNIQUE ([TenantId], [Id]),
    CONSTRAINT [CK_FollowUpOutcomes_DefaultNext] CHECK ([DefaultNextTypeId] IS NULL OR [Effect] <> 2),
    CONSTRAINT [CK_FollowUpOutcomes_Effect] CHECK ([Effect] BETWEEN 1 AND 3),
    CONSTRAINT [CK_FollowUpOutcomes_For] CHECK ([ForLeads] = 1 OR [ForClients] = 1),
    CONSTRAINT [CK_FollowUpOutcomes_Group] CHECK ([Group] BETWEEN 1 AND 2),
    CONSTRAINT [CK_FollowUpOutcomes_Name] CHECK (LEN([Name]) > 0),
    CONSTRAINT [CK_FollowUpOutcomes_TextKind] CHECK ([TextKind] BETWEEN 1 AND 2),
    CONSTRAINT [FK_FollowUpOutcomes_FollowUpTypes_TenantId_DefaultNextTypeId] FOREIGN KEY ([TenantId], [DefaultNextTypeId]) REFERENCES [FollowUpTypes] ([TenantId], [Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_FollowUpOutcomes_Tenants_TenantId] FOREIGN KEY ([TenantId]) REFERENCES [Tenants] ([Id]) ON DELETE NO ACTION
);

CREATE TABLE [FollowUpOutcomeTypes] (
    [OutcomeId] int NOT NULL,
    [TypeId] int NOT NULL,
    [TenantId] int NOT NULL,
    CONSTRAINT [PK_FollowUpOutcomeTypes] PRIMARY KEY ([OutcomeId], [TypeId]),
    CONSTRAINT [FK_FollowUpOutcomeTypes_FollowUpOutcomes_TenantId_OutcomeId] FOREIGN KEY ([TenantId], [OutcomeId]) REFERENCES [FollowUpOutcomes] ([TenantId], [Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_FollowUpOutcomeTypes_FollowUpTypes_TenantId_TypeId] FOREIGN KEY ([TenantId], [TypeId]) REFERENCES [FollowUpTypes] ([TenantId], [Id]) ON DELETE NO ACTION
);

CREATE INDEX [IX_FollowUpOutcomes_TenantId_DefaultNextTypeId] ON [FollowUpOutcomes] ([TenantId], [DefaultNextTypeId]);

CREATE UNIQUE INDEX [UX_FollowUpOutcomes_TenantId_Name] ON [FollowUpOutcomes] ([TenantId], [Name]);

CREATE INDEX [IX_FollowUpOutcomeTypes_TenantId_OutcomeId] ON [FollowUpOutcomeTypes] ([TenantId], [OutcomeId]);

CREATE INDEX [IX_FollowUpOutcomeTypes_TenantId_TypeId] ON [FollowUpOutcomeTypes] ([TenantId], [TypeId]);

EXEC(N'ALTER SECURITY POLICY [security].[TenantPolicy]
    ADD FILTER PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[FollowUpOutcomes],
    ADD BLOCK PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[FollowUpOutcomes],
    ADD FILTER PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[FollowUpOutcomeTypes],
    ADD BLOCK PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[FollowUpOutcomeTypes]');

ALTER TABLE [FollowUps] ADD [OutcomeId] int NULL;

ALTER TABLE [FollowUps] ADD [OutcomeName] nvarchar(60) NULL;

ALTER TABLE [FollowUps] ADD [OutcomeGroup] tinyint NULL;

ALTER TABLE [FollowUps] ADD [OutcomeEffect] tinyint NULL;

ALTER TABLE [FollowUps] ADD [OutcomeText] tinyint NULL;

ALTER TABLE [FollowUps] ADD [NoNextReason] nvarchar(300) NULL;

IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'CreatedAt', N'CreatedBy', N'Icon', N'IsActive', N'IsPlatformOnly', N'Key', N'Name', N'ParentId', N'Route', N'SortOrder', N'UpdatedAt', N'UpdatedBy') AND [object_id] = OBJECT_ID(N'[Menus]'))
    SET IDENTITY_INSERT [Menus] ON;
INSERT INTO [Menus] ([Id], [CreatedAt], [CreatedBy], [Icon], [IsActive], [IsPlatformOnly], [Key], [Name], [ParentId], [Route], [SortOrder], [UpdatedAt], [UpdatedBy])
VALUES (27, '2026-11-04T00:00:00.0000000Z', NULL, 'followups', CAST(1 AS bit), CAST(0 AS bit), 'follow-up-settings', N'Follow-up types and outcomes', 11, '/settings/follow-ups', 8, NULL, NULL);
IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'CreatedAt', N'CreatedBy', N'Icon', N'IsActive', N'IsPlatformOnly', N'Key', N'Name', N'ParentId', N'Route', N'SortOrder', N'UpdatedAt', N'UpdatedBy') AND [object_id] = OBJECT_ID(N'[Menus]'))
    SET IDENTITY_INSERT [Menus] OFF;

IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'ActionId', N'MenuId', N'Label', N'SortOrder', N'ValueType') AND [object_id] = OBJECT_ID(N'[MenuActions]'))
    SET IDENTITY_INSERT [MenuActions] ON;
INSERT INTO [MenuActions] ([ActionId], [MenuId], [Label], [SortOrder], [ValueType])
VALUES (1, 27, NULL, 0, CAST(1 AS tinyint)),
(2, 27, NULL, 0, CAST(1 AS tinyint)),
(3, 27, NULL, 0, CAST(1 AS tinyint));
IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'ActionId', N'MenuId', N'Label', N'SortOrder', N'ValueType') AND [object_id] = OBJECT_ID(N'[MenuActions]'))
    SET IDENTITY_INSERT [MenuActions] OFF;

EXEC sp_set_session_context N'IsPlatform', 1;

INSERT dbo.FollowUpOutcomes (TenantId, Name, [Group], Effect, TextKind, ForLeads, ForClients, DefaultNextTypeId, IsActive, SortOrder, CreatedAt)
SELECT t.Id, d.Name, d.Grp, d.Effect, d.TextKind, d.ForLeads, d.ForClients, nt.Id, 1, d.SortOrder, SYSUTCDATETIME()
FROM dbo.Tenants t
CROSS JOIN (VALUES
    (N'Interested', 1, 1, 1, 1, 1, N'call', 1),
    (N'Call later', 1, 2, 1, 1, 1, NULL, 2),
    (N'Will visit', 1, 1, 1, 1, 1, N'visit', 3),
    (N'Not interested', 1, 3, 1, 1, 1, N'call', 4),
    (N'Will pay on date', 1, 2, 1, 0, 1, NULL, 5),
    (N'No answer', 2, 2, 1, 1, 1, NULL, 6),
    (N'Couldn''t call', 2, 2, 2, 1, 1, NULL, 7)
) d (Name, Grp, Effect, TextKind, ForLeads, ForClients, NextKey, SortOrder)
LEFT JOIN dbo.FollowUpTypes nt ON nt.TenantId = t.Id AND nt.SystemKey = d.NextKey
WHERE NOT EXISTS (SELECT 1 FROM dbo.FollowUpOutcomes x WHERE x.TenantId = t.Id AND x.Name = d.Name);

INSERT dbo.FollowUpOutcomeTypes (TenantId, OutcomeId, TypeId)
SELECT o.TenantId, o.Id, ty.Id
FROM dbo.FollowUpOutcomes o
JOIN dbo.FollowUpTypes ty ON ty.TenantId = o.TenantId AND ty.SystemKey = N'paymentExpected'
WHERE o.Name = N'Will pay on date'
  AND NOT EXISTS (SELECT 1 FROM dbo.FollowUpOutcomeTypes x WHERE x.OutcomeId = o.Id AND x.TypeId = ty.Id);

UPDATE f SET f.OutcomeId = o.Id, f.OutcomeName = o.Name, f.OutcomeGroup = o.[Group], f.OutcomeEffect = o.Effect,
             f.OutcomeText = o.TextKind
FROM dbo.FollowUps f
JOIN (VALUES (1, N'Interested'), (2, N'No answer'), (3, N'Call later'), (4, N'Will visit'), (5, N'Not interested')) m (OldOutcome, Name)
    ON m.OldOutcome = f.Outcome
JOIN dbo.FollowUpOutcomes o ON o.TenantId = f.TenantId AND o.Name = m.Name;

INSERT dbo.RolePermissions (RoleId, MenuId, ActionId, TenantId)
SELECT r.Id, 27, a.ActionId, r.TenantId
FROM dbo.Roles r
CROSS JOIN (VALUES (1), (2), (3)) a (ActionId)
WHERE r.TenantId IS NOT NULL AND r.IsSuperAdmin = 0
  AND (r.IsTopRole = 1 OR (a.ActionId = 1 AND r.RoleKey IS NOT NULL))
  AND NOT EXISTS (SELECT 1 FROM dbo.RolePermissions x WHERE x.RoleId = r.Id AND x.MenuId = 27 AND x.ActionId = a.ActionId);

IF EXISTS (SELECT 1 FROM dbo.Tenants t WHERE (SELECT COUNT(*) FROM dbo.FollowUpOutcomes x WHERE x.TenantId = t.Id) < 7)
    THROW 50062, 'A company is missing a default follow-up outcome.', 1;
IF EXISTS (SELECT 1 FROM dbo.FollowUps WHERE Outcome IS NOT NULL AND OutcomeId IS NULL)
    THROW 50063, 'A follow-up has no outcome after the backfill.', 1;
IF EXISTS (SELECT 1 FROM dbo.Roles r WHERE r.IsTopRole = 1 AND r.TenantId IS NOT NULL
           AND (SELECT COUNT(*) FROM dbo.RolePermissions x WHERE x.RoleId = r.Id AND x.MenuId = 27) <> 3)
    THROW 50064, 'A top role is missing a follow-up settings grant.', 1;

EXEC sp_set_session_context N'IsPlatform', NULL;

ALTER TABLE [FollowUps] DROP CONSTRAINT [CK_FollowUps_Outcome];

DECLARE @var3 nvarchar(max);
SELECT @var3 = QUOTENAME([d].[name])
FROM [sys].[default_constraints] [d]
INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
WHERE ([d].[parent_object_id] = OBJECT_ID(N'[FollowUps]') AND [c].[name] = N'Outcome');
IF @var3 IS NOT NULL EXEC(N'ALTER TABLE [FollowUps] DROP CONSTRAINT ' + @var3 + ';');
ALTER TABLE [FollowUps] DROP COLUMN [Outcome];

ALTER TABLE [FollowUps] ADD CONSTRAINT [CK_FollowUps_Outcome] CHECK (([Status] = 2 AND [OutcomeId] IS NOT NULL AND [OutcomeName] IS NOT NULL AND [OutcomeGroup] BETWEEN 1 AND 2 AND [OutcomeEffect] BETWEEN 1 AND 3 AND [OutcomeText] BETWEEN 1 AND 2) OR ([Status] <> 2 AND [OutcomeId] IS NULL AND [OutcomeName] IS NULL AND [OutcomeGroup] IS NULL AND [OutcomeEffect] IS NULL AND [OutcomeText] IS NULL AND [NoNextReason] IS NULL));

CREATE INDEX [IX_FollowUps_TenantId_OutcomeId] ON [FollowUps] ([TenantId], [OutcomeId]);

ALTER TABLE [FollowUps] ADD CONSTRAINT [FK_FollowUps_FollowUpOutcomes_TenantId_OutcomeId] FOREIGN KEY ([TenantId], [OutcomeId]) REFERENCES [FollowUpOutcomes] ([TenantId], [Id]) ON DELETE NO ACTION;

INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
VALUES (N'20261202120100_FollowUpOutcomes', N'10.0.14');

COMMIT;
GO

```
