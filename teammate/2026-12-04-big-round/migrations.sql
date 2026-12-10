BEGIN TRANSACTION;
CREATE TABLE [CashDayCloses] (
    [Id] int NOT NULL IDENTITY,
    [TenantId] int NOT NULL,
    [BranchId] int NOT NULL,
    [Date] date NOT NULL,
    [OpeningCash] decimal(12,2) NOT NULL,
    [CashIn] decimal(12,2) NOT NULL,
    [CashOut] decimal(12,2) NOT NULL,
    [ExpectedClosing] decimal(12,2) NOT NULL,
    [CountedCash] decimal(12,2) NOT NULL,
    [Difference] decimal(12,2) NOT NULL,
    [Reason] nvarchar(300) NULL,
    [Note] nvarchar(300) NULL,
    [ClosedByUserId] int NOT NULL,
    [ClosedAt] datetime2 NOT NULL,
    [RowVersion] rowversion NOT NULL,
    [CreatedAt] datetime2 NOT NULL,
    [CreatedBy] int NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] int NULL,
    CONSTRAINT [PK_CashDayCloses] PRIMARY KEY ([Id]),
    CONSTRAINT [CK_CashDayCloses_Counted] CHECK ([CountedCash] >= 0),
    CONSTRAINT [CK_CashDayCloses_Reason] CHECK ([Difference] = 0 OR ([Reason] IS NOT NULL AND LEN([Reason]) > 0)),
    CONSTRAINT [FK_CashDayCloses_Branches_TenantId_BranchId] FOREIGN KEY ([TenantId], [BranchId]) REFERENCES [Branches] ([TenantId], [Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_CashDayCloses_Users_ClosedByUserId] FOREIGN KEY ([ClosedByUserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
);

IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'CreatedAt', N'CreatedBy', N'IsActive', N'Key', N'Name', N'SortOrder', N'UpdatedAt', N'UpdatedBy') AND [object_id] = OBJECT_ID(N'[Actions]'))
    SET IDENTITY_INSERT [Actions] ON;
INSERT INTO [Actions] ([Id], [CreatedAt], [CreatedBy], [IsActive], [Key], [Name], [SortOrder], [UpdatedAt], [UpdatedBy])
VALUES (45, '2026-11-04T00:00:00.0000000Z', NULL, CAST(1 AS bit), 'cashDrawer', N'View cash drawer', 45, NULL, NULL),
(46, '2026-11-04T00:00:00.0000000Z', NULL, CAST(1 AS bit), 'closeDay', N'Close cash drawer day', 46, NULL, NULL);
IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'CreatedAt', N'CreatedBy', N'IsActive', N'Key', N'Name', N'SortOrder', N'UpdatedAt', N'UpdatedBy') AND [object_id] = OBJECT_ID(N'[Actions]'))
    SET IDENTITY_INSERT [Actions] OFF;

IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'ActionId', N'MenuId', N'Label', N'SortOrder', N'ValueType') AND [object_id] = OBJECT_ID(N'[MenuActions]'))
    SET IDENTITY_INSERT [MenuActions] ON;
INSERT INTO [MenuActions] ([ActionId], [MenuId], [Label], [SortOrder], [ValueType])
VALUES (45, 32, N'View cash drawer', 48, CAST(2 AS tinyint)),
(46, 32, N'Close cash drawer day', 49, CAST(2 AS tinyint));
IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'ActionId', N'MenuId', N'Label', N'SortOrder', N'ValueType') AND [object_id] = OBJECT_ID(N'[MenuActions]'))
    SET IDENTITY_INSERT [MenuActions] OFF;

CREATE INDEX [IX_CashDayCloses_ClosedByUserId] ON [CashDayCloses] ([ClosedByUserId]);

CREATE UNIQUE INDEX [UX_CashDayCloses_Branch_Date] ON [CashDayCloses] ([TenantId], [BranchId], [Date]);

IF OBJECT_ID(N'[security].[TenantPolicy]', N'SP') IS NOT NULL
EXEC(N'ALTER SECURITY POLICY [security].[TenantPolicy]
    ADD FILTER PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[CashDayCloses],
    ADD BLOCK PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[CashDayCloses]');

EXEC sp_set_session_context N'IsPlatform', 1;

INSERT dbo.RolePermissions (RoleId, MenuId, ActionId, TenantId, Scope)
SELECT r.Id, 32, 45, r.TenantId,
    CASE WHEN r.IsTopRole = 1 THEN 3 ELSE 2 END
FROM dbo.Roles r
WHERE r.TenantId IS NOT NULL AND r.IsSuperAdmin = 0
  AND (r.IsTopRole = 1 OR r.RoleKey IN (N'REGIONAL_MANAGER', N'CLUB_MANAGER'))
  AND NOT EXISTS (SELECT 1 FROM dbo.RolePermissions x WHERE x.RoleId = r.Id AND x.MenuId = 32 AND x.ActionId = 45);

INSERT dbo.RolePermissions (RoleId, MenuId, ActionId, TenantId, Scope)
SELECT r.Id, 32, 46, r.TenantId,
    CASE WHEN r.IsTopRole = 1 THEN 3 ELSE 2 END
FROM dbo.Roles r
WHERE r.TenantId IS NOT NULL AND r.IsSuperAdmin = 0
  AND (r.IsTopRole = 1 OR r.RoleKey = N'CLUB_MANAGER')
  AND NOT EXISTS (SELECT 1 FROM dbo.RolePermissions x WHERE x.RoleId = r.Id AND x.MenuId = 32 AND x.ActionId = 46);

EXEC sp_set_session_context N'IsPlatform', NULL;

INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
VALUES (N'20261204120000_CashDrawer', N'10.0.14');

COMMIT;
GO

﻿BEGIN TRANSACTION;
ALTER TABLE [Items] DROP CONSTRAINT [FK_Items_TaxCategories_TenantId_TaxCategoryId];

ALTER TABLE [Packages] DROP CONSTRAINT [FK_Packages_TaxCategories_TenantId_TaxCategoryId];

ALTER TABLE [SaleLines] DROP CONSTRAINT [FK_SaleLines_TaxCategories_TenantId_TaxCategoryId];

IF OBJECT_ID(N'[security].[TenantPolicy]', N'SP') IS NOT NULL
EXEC(N'ALTER SECURITY POLICY [security].[TenantPolicy]
    DROP FILTER PREDICATE ON [dbo].[TaxCategories],
    DROP BLOCK PREDICATE ON [dbo].[TaxCategories]');

DROP TABLE [TaxCategories];

DROP INDEX [IX_SaleLines_TenantId_TaxCategoryId] ON [SaleLines];

DROP INDEX [IX_Packages_TenantId_TaxCategoryId] ON [Packages];

DROP INDEX [IX_Items_TenantId_TaxCategoryId] ON [Items];

EXEC sp_set_session_context N'IsPlatform', 1;
DELETE FROM dbo.RolePermissions WHERE MenuId = 13 AND ActionId IN (2, 3, 4);
EXEC sp_set_session_context N'IsPlatform', NULL;

DELETE FROM [MenuActions]
WHERE [ActionId] = 2 AND [MenuId] = 13;
SELECT @@ROWCOUNT;


DELETE FROM [MenuActions]
WHERE [ActionId] = 3 AND [MenuId] = 13;
SELECT @@ROWCOUNT;


DELETE FROM [MenuActions]
WHERE [ActionId] = 4 AND [MenuId] = 13;
SELECT @@ROWCOUNT;


DECLARE @var nvarchar(max);
SELECT @var = QUOTENAME([d].[name])
FROM [sys].[default_constraints] [d]
INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
WHERE ([d].[parent_object_id] = OBJECT_ID(N'[SaleLines]') AND [c].[name] = N'TaxCategoryId');
IF @var IS NOT NULL EXEC(N'ALTER TABLE [SaleLines] DROP CONSTRAINT ' + @var + ';');
ALTER TABLE [SaleLines] DROP COLUMN [TaxCategoryId];

DECLARE @var1 nvarchar(max);
SELECT @var1 = QUOTENAME([d].[name])
FROM [sys].[default_constraints] [d]
INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
WHERE ([d].[parent_object_id] = OBJECT_ID(N'[Packages]') AND [c].[name] = N'TaxCategoryId');
IF @var1 IS NOT NULL EXEC(N'ALTER TABLE [Packages] DROP CONSTRAINT ' + @var1 + ';');
ALTER TABLE [Packages] DROP COLUMN [TaxCategoryId];

DECLARE @var2 nvarchar(max);
SELECT @var2 = QUOTENAME([d].[name])
FROM [sys].[default_constraints] [d]
INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
WHERE ([d].[parent_object_id] = OBJECT_ID(N'[Items]') AND [c].[name] = N'TaxCategoryId');
IF @var2 IS NOT NULL EXEC(N'ALTER TABLE [Items] DROP CONSTRAINT ' + @var2 + ';');
ALTER TABLE [Items] DROP COLUMN [TaxCategoryId];

INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
VALUES (N'20261204130000_DropTaxCategoriesAndCrudActions', N'10.0.14');

COMMIT;
GO

﻿BEGIN TRANSACTION;
CREATE TABLE [BugReports] (
    [Id] int NOT NULL IDENTITY,
    [TenantId] int NULL,
    [UserId] int NOT NULL,
    [UserName] nvarchar(200) NOT NULL,
    [RoleName] nvarchar(100) NULL,
    [CompanyName] nvarchar(200) NULL,
    [Text] nvarchar(4000) NOT NULL,
    [Page] nvarchar(500) NULL,
    [AppVersion] nvarchar(100) NULL,
    [Browser] nvarchar(500) NULL,
    [ScreenshotPath] nvarchar(300) NULL,
    [ScreenshotType] nvarchar(50) NULL,
    [Status] tinyint NOT NULL,
    [ReportedAt] datetime2 NOT NULL,
    [DoneAt] datetime2 NULL,
    [DoneByUserId] int NULL,
    [CreatedAt] datetime2 NOT NULL,
    [CreatedBy] int NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] int NULL,
    [RowVersion] rowversion NOT NULL,
    CONSTRAINT [PK_BugReports] PRIMARY KEY ([Id]),
    CONSTRAINT [CK_BugReports_Text] CHECK (LEN([Text]) > 0),
    CONSTRAINT [FK_BugReports_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
);

IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'CreatedAt', N'CreatedBy', N'Icon', N'IsActive', N'IsPlatformOnly', N'Key', N'Name', N'ParentId', N'Route', N'SortOrder', N'UpdatedAt', N'UpdatedBy') AND [object_id] = OBJECT_ID(N'[Menus]'))
    SET IDENTITY_INSERT [Menus] ON;
INSERT INTO [Menus] ([Id], [CreatedAt], [CreatedBy], [Icon], [IsActive], [IsPlatformOnly], [Key], [Name], [ParentId], [Route], [SortOrder], [UpdatedAt], [UpdatedBy])
VALUES (33, '2026-11-04T00:00:00.0000000Z', NULL, NULL, CAST(1 AS bit), CAST(1 AS bit), 'bug-reports', N'Bug reports', 2, '/admin/bug-reports', 9, NULL, NULL);
IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'CreatedAt', N'CreatedBy', N'Icon', N'IsActive', N'IsPlatformOnly', N'Key', N'Name', N'ParentId', N'Route', N'SortOrder', N'UpdatedAt', N'UpdatedBy') AND [object_id] = OBJECT_ID(N'[Menus]'))
    SET IDENTITY_INSERT [Menus] OFF;

IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'ActionId', N'MenuId', N'Label', N'SortOrder', N'ValueType') AND [object_id] = OBJECT_ID(N'[MenuActions]'))
    SET IDENTITY_INSERT [MenuActions] ON;
INSERT INTO [MenuActions] ([ActionId], [MenuId], [Label], [SortOrder], [ValueType])
VALUES (1, 33, NULL, 0, CAST(1 AS tinyint)),
(3, 33, NULL, 0, CAST(1 AS tinyint));
IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'ActionId', N'MenuId', N'Label', N'SortOrder', N'ValueType') AND [object_id] = OBJECT_ID(N'[MenuActions]'))
    SET IDENTITY_INSERT [MenuActions] OFF;

CREATE INDEX [IX_BugReports_Status_ReportedAt] ON [BugReports] ([Status], [ReportedAt]);

CREATE INDEX [IX_BugReports_UserId] ON [BugReports] ([UserId]);

INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
VALUES (N'20261204140000_BugReports', N'10.0.14');

COMMIT;
GO

﻿BEGIN TRANSACTION;
ALTER TABLE [PtSessions] ADD [PinFailedCount] int NOT NULL DEFAULT 0;

ALTER TABLE [PtSessions] ADD [PinLockedAt] datetime2 NULL;

CREATE TABLE [GstRateChanges] (
    [Id] int NOT NULL IDENTITY,
    [TenantId] int NOT NULL,
    [TargetKind] tinyint NOT NULL,
    [TargetId] int NOT NULL,
    [OldRate] decimal(5,2) NOT NULL,
    [NewRate] decimal(5,2) NOT NULL,
    [EffectiveFrom] date NOT NULL,
    [ChangedByUserId] int NOT NULL,
    [ChangedAt] datetime2 NOT NULL,
    CONSTRAINT [PK_GstRateChanges] PRIMARY KEY ([Id]),
    CONSTRAINT [CK_GstRateChanges_Kind] CHECK ([TargetKind] IN (1, 2)),
    CONSTRAINT [CK_GstRateChanges_Rates] CHECK ([OldRate] IN (0, 5, 18, 40) AND [NewRate] IN (0, 5, 18, 40)),
    CONSTRAINT [FK_GstRateChanges_Tenants_TenantId] FOREIGN KEY ([TenantId]) REFERENCES [Tenants] ([Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_GstRateChanges_Users_ChangedByUserId] FOREIGN KEY ([ChangedByUserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
);

CREATE TABLE [PtPinAttempts] (
    [Id] bigint NOT NULL IDENTITY,
    [TenantId] int NOT NULL,
    [PtSessionId] int NOT NULL,
    [TrainerUserId] int NOT NULL,
    [At] datetime2 NOT NULL,
    CONSTRAINT [PK_PtPinAttempts] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_PtPinAttempts_PtSessions_PtSessionId] FOREIGN KEY ([PtSessionId]) REFERENCES [PtSessions] ([Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_PtPinAttempts_Users_TrainerUserId] FOREIGN KEY ([TrainerUserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
);

ALTER TABLE [PtSessions] ADD CONSTRAINT [CK_PtSessions_PinFailed] CHECK ([PinFailedCount] >= 0);

EXEC sp_set_session_context N'IsPlatform', 1;
IF EXISTS (SELECT 1 FROM dbo.KeyFobAssignments WHERE [Status] = 2 GROUP BY KeyFobId HAVING COUNT(*) > 1)
    THROW 51000, N'Duplicate active key fob assignments (Status = 2) exist for the same KeyFobId. Inspect and resolve manually before applying UX_KeyFobAssignments_Fob_Assigned.', 1;
EXEC sp_set_session_context N'IsPlatform', NULL;

CREATE UNIQUE INDEX [UX_KeyFobAssignments_Fob_Assigned] ON [KeyFobAssignments] ([KeyFobId]) WHERE [Status] = 2;

CREATE INDEX [IX_GstRateChanges_ChangedByUserId] ON [GstRateChanges] ([ChangedByUserId]);

CREATE INDEX [IX_GstRateChanges_Target_From] ON [GstRateChanges] ([TenantId], [TargetKind], [TargetId], [EffectiveFrom]);

CREATE INDEX [IX_PtPinAttempts_PtSessionId] ON [PtPinAttempts] ([PtSessionId]);

CREATE INDEX [IX_PtPinAttempts_Trainer_At] ON [PtPinAttempts] ([TenantId], [TrainerUserId], [At]);

CREATE INDEX [IX_PtPinAttempts_TrainerUserId] ON [PtPinAttempts] ([TrainerUserId]);

IF OBJECT_ID(N'[security].[TenantPolicy]', N'SP') IS NOT NULL
EXEC(N'ALTER SECURITY POLICY [security].[TenantPolicy]
    ADD FILTER PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[GstRateChanges],
    ADD BLOCK PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[GstRateChanges],
    ADD FILTER PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[PtPinAttempts],
    ADD BLOCK PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[PtPinAttempts]');

EXEC sp_set_session_context N'IsPlatform', 1;

-- Review 9: default Key fob deposit GST to 18% (previously 0%); existing SaleLines keep their stored rate.
UPDATE dbo.Items SET GstRate = 18 WHERE Kind = 2 AND GstRate = 0;

-- Review 9: Finance defaults to View All (Scope = 3) on Reports > Collections.
INSERT dbo.RolePermissions (RoleId, MenuId, ActionId, TenantId, Scope)
SELECT r.Id, 32, 1, r.TenantId, 3
FROM dbo.Roles r
WHERE r.TenantId IS NOT NULL AND r.IsSuperAdmin = 0 AND r.RoleKey = N'FINANCE'
  AND NOT EXISTS (SELECT 1 FROM dbo.RolePermissions x WHERE x.RoleId = r.Id AND x.MenuId = 32 AND x.ActionId = 1);

EXEC sp_set_session_context N'IsPlatform', NULL;

INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
VALUES (N'20261204150000_SecurityFixesReview9', N'10.0.14');

COMMIT;
GO

