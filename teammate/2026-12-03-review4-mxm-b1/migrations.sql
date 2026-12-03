BEGIN TRANSACTION;
ALTER TABLE [PersonEvents] ADD [ByRoleId] int NULL;

ALTER TABLE [FollowUps] ADD [ClosedByRoleId] int NULL;

ALTER TABLE [FollowUps] ADD [CreatedByRoleId] int NULL;

ALTER TABLE [FollowUps] ADD [OutcomeNote] nvarchar(1000) NULL;

EXEC sp_set_session_context N'IsPlatform', 1;
EXEC(N'DISABLE TRIGGER [dbo].[TR_PersonEvents_AppendOnly] ON [dbo].[PersonEvents]');
EXEC(N'UPDATE e SET e.ByRoleId = u.RoleId FROM dbo.PersonEvents e JOIN dbo.Users u ON u.Id = e.ByUserId WHERE e.ByRoleId IS NULL');
EXEC(N'ENABLE TRIGGER [dbo].[TR_PersonEvents_AppendOnly] ON [dbo].[PersonEvents]');
EXEC(N'UPDATE f SET f.CreatedByRoleId = u.RoleId FROM dbo.FollowUps f JOIN dbo.Users u ON u.Id = f.CreatedBy WHERE f.CreatedByRoleId IS NULL');
EXEC(N'UPDATE f SET f.ClosedByRoleId = u.RoleId FROM dbo.FollowUps f JOIN dbo.Users u ON u.Id = f.ClosedByUserId WHERE f.ClosedByRoleId IS NULL');
EXEC sp_set_session_context N'IsPlatform', NULL;

INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
VALUES (N'20261202140000_TimelineRoles', N'10.0.14');

COMMIT;
GO

BEGIN TRANSACTION;
ALTER TABLE [PtQuoteRequests] DROP CONSTRAINT [CK_PtQuoteRequests_Closed];

ALTER TABLE [PtQuoteRequests] DROP CONSTRAINT [CK_PtQuoteRequests_Status];

DROP INDEX [IX_Assessments_PtTrialId] ON [Assessments];

DROP INDEX [UX_Assessments_OpenPerPerson] ON [Assessments];

ALTER TABLE [Assessments] DROP CONSTRAINT [CK_Assessments_Converted];

ALTER TABLE [Assessments] DROP CONSTRAINT [CK_Assessments_Closed];

ALTER TABLE [Assessments] DROP CONSTRAINT [CK_Assessments_Quote];

ALTER TABLE [Assessments] DROP CONSTRAINT [CK_Assessments_Status];

ALTER TABLE [PtQuoteRequests] ADD [DeclineReason] nvarchar(200) NULL;

ALTER TABLE [PtQuoteRequests] ADD [DeclinedByUserId] int NULL;

ALTER TABLE [PtQuoteRequests] ADD [DoneText] nvarchar(100) NULL;

ALTER TABLE [PtQuoteRequests] ADD [How] tinyint NOT NULL DEFAULT CAST(1 AS tinyint);

ALTER TABLE [PtQuoteRequests] ADD [PreferredTime] tinyint NULL;

DECLARE @var nvarchar(max);
SELECT @var = QUOTENAME([d].[name])
FROM [sys].[default_constraints] [d]
INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
WHERE ([d].[parent_object_id] = OBJECT_ID(N'[Assessments]') AND [c].[name] = N'PtTrialId');
IF @var IS NOT NULL EXEC(N'ALTER TABLE [Assessments] DROP CONSTRAINT ' + @var + ';');
ALTER TABLE [Assessments] ALTER COLUMN [PtTrialId] int NULL;

ALTER TABLE [Assessments] ADD [NoSaleReasonId] int NULL;

ALTER TABLE [Assessments] ADD [NoSaleRemark] nvarchar(200) NULL;

CREATE TABLE [NoSaleReasons] (
    [Id] int NOT NULL IDENTITY,
    [TenantId] int NOT NULL,
    [Name] nvarchar(60) NOT NULL,
    [IsSystem] bit NOT NULL,
    [IsActive] bit NOT NULL DEFAULT CAST(1 AS bit),
    [SortOrder] int NOT NULL,
    [CreatedAt] datetime2 NOT NULL,
    [CreatedBy] int NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] int NULL,
    [RowVersion] rowversion NOT NULL,
    CONSTRAINT [PK_NoSaleReasons] PRIMARY KEY ([Id]),
    CONSTRAINT [AK_NoSaleReasons_TenantId_Id] UNIQUE ([TenantId], [Id]),
    CONSTRAINT [CK_NoSaleReasons_Name] CHECK (LEN([Name]) > 0),
    CONSTRAINT [FK_NoSaleReasons_Tenants_TenantId] FOREIGN KEY ([TenantId]) REFERENCES [Tenants] ([Id]) ON DELETE NO ACTION
);

IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'CreatedAt', N'CreatedBy', N'Icon', N'IsActive', N'IsPlatformOnly', N'Key', N'Name', N'ParentId', N'Route', N'SortOrder', N'UpdatedAt', N'UpdatedBy') AND [object_id] = OBJECT_ID(N'[Menus]'))
    SET IDENTITY_INSERT [Menus] ON;
INSERT INTO [Menus] ([Id], [CreatedAt], [CreatedBy], [Icon], [IsActive], [IsPlatformOnly], [Key], [Name], [ParentId], [Route], [SortOrder], [UpdatedAt], [UpdatedBy])
VALUES (29, '2026-11-04T00:00:00.0000000Z', NULL, 'flag', CAST(1 AS bit), CAST(0 AS bit), 'no-sale-reasons', N'No sale reasons', 11, '/settings/no-sale-reasons', 10, NULL, NULL);
IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'CreatedAt', N'CreatedBy', N'Icon', N'IsActive', N'IsPlatformOnly', N'Key', N'Name', N'ParentId', N'Route', N'SortOrder', N'UpdatedAt', N'UpdatedBy') AND [object_id] = OBJECT_ID(N'[Menus]'))
    SET IDENTITY_INSERT [Menus] OFF;

IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'ActionId', N'MenuId', N'Label', N'SortOrder', N'ValueType') AND [object_id] = OBJECT_ID(N'[MenuActions]'))
    SET IDENTITY_INSERT [MenuActions] ON;
INSERT INTO [MenuActions] ([ActionId], [MenuId], [Label], [SortOrder], [ValueType])
VALUES (1, 29, NULL, 0, CAST(1 AS tinyint)),
(2, 29, NULL, 0, CAST(1 AS tinyint)),
(3, 29, NULL, 0, CAST(1 AS tinyint));
IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'ActionId', N'MenuId', N'Label', N'SortOrder', N'ValueType') AND [object_id] = OBJECT_ID(N'[MenuActions]'))
    SET IDENTITY_INSERT [MenuActions] OFF;

EXEC(N'ALTER SECURITY POLICY [security].[TenantPolicy]
    ADD FILTER PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[NoSaleReasons],
    ADD BLOCK PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[NoSaleReasons]');

EXEC sp_set_session_context N'IsPlatform', 1;

UPDATE dbo.Assessments SET [Status] = CASE [Status] WHEN 2 THEN 5 WHEN 3 THEN 6 WHEN 4 THEN 7 ELSE [Status] END;
UPDATE dbo.PtQuoteRequests SET DoneText = N'Quote made' WHERE [Status] = 2 AND DoneText IS NULL;

INSERT dbo.NoSaleReasons (TenantId, Name, IsSystem, IsActive, SortOrder, CreatedAt)
SELECT t.Id, d.Name, d.IsSystem, 1, d.SortOrder, SYSUTCDATETIME()
FROM dbo.Tenants t
CROSS JOIN (VALUES
    (N'Price too high', 0, 1), (N'Doesn''t want PT', 0, 2), (N'Timing', 0, 3), (N'Joined another gym', 0, 4),
    (N'Will take later', 0, 5), (N'Not responding', 0, 6), (N'Trial not attended', 0, 7), (N'Other', 0, 8),
    (N'No quote after trial', 1, 9), (N'Quote expired', 1, 10), (N'Quote cancelled', 1, 11), (N'Trial cancelled', 1, 12)
) d (Name, IsSystem, SortOrder)
WHERE NOT EXISTS (SELECT 1 FROM dbo.NoSaleReasons x WHERE x.TenantId = t.Id AND x.Name = d.Name);

INSERT dbo.RolePermissions (RoleId, MenuId, ActionId, TenantId)
SELECT r.Id, 29, a.ActionId, r.TenantId
FROM dbo.Roles r
CROSS JOIN (VALUES (1), (2), (3)) a (ActionId)
WHERE r.TenantId IS NOT NULL AND r.IsSuperAdmin = 0
  AND (r.IsTopRole = 1 OR (a.ActionId = 1 AND r.RoleKey IN (N'REGIONAL_MANAGER', N'CLUB_MANAGER', N'MXM')))
  AND NOT EXISTS (SELECT 1 FROM dbo.RolePermissions x WHERE x.RoleId = r.Id AND x.MenuId = 29 AND x.ActionId = a.ActionId);

UPDATE dbo.TenantSettings SET [Value] = N'7' WHERE [Key] = N'reassessAfterDays' AND TRY_CAST([Value] AS int) < 7;

IF EXISTS (SELECT 1 FROM dbo.Tenants t WHERE (SELECT COUNT(*) FROM dbo.NoSaleReasons x WHERE x.TenantId = t.Id) < 12)
    THROW 50080, 'A company is missing a No sale reason.', 1;

EXEC sp_set_session_context N'IsPlatform', NULL;

ALTER TABLE [Assessments] ADD CONSTRAINT [CK_Assessments_Converted] CHECK (([Status] = 6 AND [ConvertedSaleLineId] IS NOT NULL AND [ConvertedAt] IS NOT NULL) OR ([Status] <> 6 AND [ConvertedAt] IS NULL));

CREATE INDEX [IX_PtQuoteRequests_DeclinedByUserId] ON [PtQuoteRequests] ([DeclinedByUserId]);

ALTER TABLE [PtQuoteRequests] ADD CONSTRAINT [CK_PtQuoteRequests_Closed] CHECK (([Status] = 1 AND [ClosedAt] IS NULL) OR ([Status] IN (2, 3) AND [ClosedAt] IS NOT NULL));

ALTER TABLE [PtQuoteRequests] ADD CONSTRAINT [CK_PtQuoteRequests_Declined] CHECK ([Status] <> 3 OR [DeclineReason] IS NOT NULL);

ALTER TABLE [PtQuoteRequests] ADD CONSTRAINT [CK_PtQuoteRequests_How] CHECK ([How] BETWEEN 1 AND 3);

ALTER TABLE [PtQuoteRequests] ADD CONSTRAINT [CK_PtQuoteRequests_Status] CHECK ([Status] IN (1, 2, 3));

ALTER TABLE [PtQuoteRequests] ADD CONSTRAINT [CK_PtQuoteRequests_Time] CHECK ([PreferredTime] IS NULL OR [PreferredTime] BETWEEN 1 AND 3);

CREATE UNIQUE INDEX [IX_Assessments_PtTrialId] ON [Assessments] ([PtTrialId]) WHERE [PtTrialId] IS NOT NULL;

CREATE INDEX [IX_Assessments_TenantId_NoSaleReasonId] ON [Assessments] ([TenantId], [NoSaleReasonId]);

CREATE UNIQUE INDEX [UX_Assessments_OpenPerPerson] ON [Assessments] ([TenantId], [PersonUserId]) WHERE [Status] IN (1, 2, 3, 4, 5);

ALTER TABLE [Assessments] ADD CONSTRAINT [CK_Assessments_Closed] CHECK (([Status] BETWEEN 1 AND 5 AND [ClosedAt] IS NULL) OR ([Status] IN (6, 7) AND [ClosedAt] IS NOT NULL));

ALTER TABLE [Assessments] ADD CONSTRAINT [CK_Assessments_Quote] CHECK ([Status] <> 5 OR [QuoteId] IS NOT NULL);

ALTER TABLE [Assessments] ADD CONSTRAINT [CK_Assessments_Status] CHECK ([Status] BETWEEN 1 AND 7);

ALTER TABLE [Assessments] ADD CONSTRAINT [CK_Assessments_Trial] CHECK ([PtTrialId] IS NOT NULL OR [QuoteId] IS NOT NULL);

CREATE UNIQUE INDEX [UX_NoSaleReasons_TenantId_Name] ON [NoSaleReasons] ([TenantId], [Name]);

ALTER TABLE [Assessments] ADD CONSTRAINT [FK_Assessments_NoSaleReasons_TenantId_NoSaleReasonId] FOREIGN KEY ([TenantId], [NoSaleReasonId]) REFERENCES [NoSaleReasons] ([TenantId], [Id]) ON DELETE NO ACTION;

ALTER TABLE [PtQuoteRequests] ADD CONSTRAINT [FK_PtQuoteRequests_Users_DeclinedByUserId] FOREIGN KEY ([DeclinedByUserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION;

INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
VALUES (N'20261202150000_PtInterestNoSale', N'10.0.14');

COMMIT;
GO

