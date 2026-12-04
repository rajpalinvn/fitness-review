BEGIN TRANSACTION;
DECLARE @var nvarchar(max);
SELECT @var = QUOTENAME([d].[name])
FROM [sys].[default_constraints] [d]
INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
WHERE ([d].[parent_object_id] = OBJECT_ID(N'[SaleLines]') AND [c].[name] = N'TaxCategoryId');
IF @var IS NOT NULL EXEC(N'ALTER TABLE [SaleLines] DROP CONSTRAINT ' + @var + ';');
ALTER TABLE [SaleLines] ALTER COLUMN [TaxCategoryId] int NULL;

ALTER TABLE [SaleLines] ADD [TaxableAmount] decimal(10,2) NOT NULL DEFAULT 0.0;

DECLARE @var1 nvarchar(max);
SELECT @var1 = QUOTENAME([d].[name])
FROM [sys].[default_constraints] [d]
INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
WHERE ([d].[parent_object_id] = OBJECT_ID(N'[Packages]') AND [c].[name] = N'TaxCategoryId');
IF @var1 IS NOT NULL EXEC(N'ALTER TABLE [Packages] DROP CONSTRAINT ' + @var1 + ';');
ALTER TABLE [Packages] ALTER COLUMN [TaxCategoryId] int NULL;

ALTER TABLE [Packages] ADD [GstRate] decimal(5,2) NOT NULL DEFAULT 5.0;

DECLARE @var2 nvarchar(max);
SELECT @var2 = QUOTENAME([d].[name])
FROM [sys].[default_constraints] [d]
INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
WHERE ([d].[parent_object_id] = OBJECT_ID(N'[Items]') AND [c].[name] = N'TaxCategoryId');
IF @var2 IS NOT NULL EXEC(N'ALTER TABLE [Items] DROP CONSTRAINT ' + @var2 + ';');
ALTER TABLE [Items] ALTER COLUMN [TaxCategoryId] int NULL;

ALTER TABLE [Items] ADD [GstRate] decimal(5,2) NOT NULL DEFAULT 18.0;

UPDATE [Menus] SET [Name] = N'GST rates'
WHERE [Id] = 13;
SELECT @@ROWCOUNT;


EXEC sp_set_session_context N'IsPlatform', 1;

UPDATE p SET GstRate = CASE WHEN t.Rate IS NULL THEN 5 WHEN t.Rate = 0 THEN 0 WHEN t.Rate <= 12 THEN 5 WHEN t.Rate <= 28 THEN 18 ELSE 40 END
FROM dbo.Packages p LEFT JOIN dbo.TaxCategories t ON t.TenantId = p.TenantId AND t.Id = p.TaxCategoryId;

UPDATE i SET GstRate = CASE
    WHEN i.Kind = 2 AND NOT EXISTS (SELECT 1 FROM dbo.TenantSettings s WHERE s.TenantId = i.TenantId AND s.[Key] = N'keyFobDepositGst' AND s.[Value] = N'Item') THEN 0
    WHEN t.Rate IS NULL THEN CASE WHEN i.Kind = 2 THEN 0 ELSE 18 END
    WHEN t.Rate = 0 THEN 0 WHEN t.Rate <= 12 THEN 5 WHEN t.Rate <= 28 THEN 18 ELSE 40 END
FROM dbo.Items i LEFT JOIN dbo.TaxCategories t ON t.TenantId = i.TenantId AND t.Id = i.TaxCategoryId;

UPDATE dbo.SaleLines SET TaxableAmount = NetAmount - GstAmount;

DELETE FROM dbo.TenantSettings WHERE [Key] = N'keyFobDepositGst';

EXEC sp_set_session_context N'IsPlatform', NULL;

ALTER TABLE [Packages] ADD CONSTRAINT [CK_Packages_GstRate] CHECK ([GstRate] IN (0, 5, 18, 40));

ALTER TABLE [Items] ADD CONSTRAINT [CK_Items_GstRate] CHECK ([GstRate] IN (0, 5, 18, 40));

INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
VALUES (N'20261203150000_GstSlabs', N'10.0.14');

COMMIT;
GO

﻿BEGIN TRANSACTION;
IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'CreatedAt', N'CreatedBy', N'Icon', N'IsActive', N'IsPlatformOnly', N'Key', N'Name', N'ParentId', N'Route', N'SortOrder', N'UpdatedAt', N'UpdatedBy') AND [object_id] = OBJECT_ID(N'[Menus]'))
    SET IDENTITY_INSERT [Menus] ON;
INSERT INTO [Menus] ([Id], [CreatedAt], [CreatedBy], [Icon], [IsActive], [IsPlatformOnly], [Key], [Name], [ParentId], [Route], [SortOrder], [UpdatedAt], [UpdatedBy])
VALUES (31, '2026-11-04T00:00:00.0000000Z', NULL, 'report', CAST(1 AS bit), CAST(0 AS bit), 'reports', N'Reports', NULL, NULL, 17, NULL, NULL),
(32, '2026-11-04T00:00:00.0000000Z', NULL, 'card', CAST(1 AS bit), CAST(0 AS bit), 'collections', N'Collections', 31, '/reports/collections', 1, NULL, NULL);
IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'CreatedAt', N'CreatedBy', N'Icon', N'IsActive', N'IsPlatformOnly', N'Key', N'Name', N'ParentId', N'Route', N'SortOrder', N'UpdatedAt', N'UpdatedBy') AND [object_id] = OBJECT_ID(N'[Menus]'))
    SET IDENTITY_INSERT [Menus] OFF;

IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'ActionId', N'MenuId', N'Label', N'SortOrder', N'ValueType') AND [object_id] = OBJECT_ID(N'[MenuActions]'))
    SET IDENTITY_INSERT [MenuActions] ON;
INSERT INTO [MenuActions] ([ActionId], [MenuId], [Label], [SortOrder], [ValueType])
VALUES (1, 32, N'Collections report', 47, CAST(2 AS tinyint));
IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'ActionId', N'MenuId', N'Label', N'SortOrder', N'ValueType') AND [object_id] = OBJECT_ID(N'[MenuActions]'))
    SET IDENTITY_INSERT [MenuActions] OFF;

EXEC sp_set_session_context N'IsPlatform', 1;

INSERT dbo.RolePermissions (RoleId, MenuId, ActionId, TenantId, Scope)
SELECT r.Id, 32, 1, r.TenantId,
    CASE WHEN r.IsTopRole = 1 THEN 3 WHEN r.RoleKey IN (N'SALES_EXECUTIVE', N'SALES_MANAGER') THEN 1 ELSE 2 END
FROM dbo.Roles r
WHERE r.TenantId IS NOT NULL AND r.IsSuperAdmin = 0
  AND (r.IsTopRole = 1 OR r.RoleKey IN (N'REGIONAL_MANAGER', N'CLUB_MANAGER', N'SALES_MANAGER', N'SALES_EXECUTIVE'))
  AND NOT EXISTS (SELECT 1 FROM dbo.RolePermissions x WHERE x.RoleId = r.Id AND x.MenuId = 32 AND x.ActionId = 1);

UPDATE dbo.SaleLines SET TaxableAmount = NetAmount - GstAmount WHERE TaxableAmount <> NetAmount - GstAmount;

EXEC sp_set_session_context N'IsPlatform', NULL;

INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
VALUES (N'20261203160000_Collections', N'10.0.14');

COMMIT;
GO

