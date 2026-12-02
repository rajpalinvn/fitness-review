BEGIN TRANSACTION;
ALTER TABLE [SaleLines] ADD [ItemId] int NULL;

ALTER TABLE [SaleLines] ADD [KeyFobId] int NULL;

CREATE TABLE [Items] (
    [Id] int NOT NULL IDENTITY,
    [TenantId] int NOT NULL,
    [Name] nvarchar(100) NOT NULL,
    [Kind] tinyint NOT NULL,
    [CostPrice] decimal(10,2) NOT NULL,
    [SellingPrice] decimal(10,2) NOT NULL,
    [TaxCategoryId] int NOT NULL,
    [IsSystem] bit NOT NULL,
    [IsActive] bit NOT NULL DEFAULT CAST(1 AS bit),
    [CreatedAt] datetime2 NOT NULL,
    [CreatedBy] int NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] int NULL,
    [RowVersion] rowversion NOT NULL,
    CONSTRAINT [PK_Items] PRIMARY KEY ([Id]),
    CONSTRAINT [AK_Items_TenantId_Id] UNIQUE ([TenantId], [Id]),
    CONSTRAINT [CK_Items_Kind] CHECK ([Kind] BETWEEN 1 AND 2),
    CONSTRAINT [CK_Items_Name] CHECK (LEN([Name]) > 0),
    CONSTRAINT [CK_Items_Prices] CHECK ([CostPrice] >= 0 AND [SellingPrice] >= 0),
    CONSTRAINT [FK_Items_TaxCategories_TenantId_TaxCategoryId] FOREIGN KEY ([TenantId], [TaxCategoryId]) REFERENCES [TaxCategories] ([TenantId], [Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_Items_Tenants_TenantId] FOREIGN KEY ([TenantId]) REFERENCES [Tenants] ([Id]) ON DELETE NO ACTION
);

CREATE TABLE [KeyFobs] (
    [Id] int NOT NULL IDENTITY,
    [TenantId] int NOT NULL,
    [BranchId] int NOT NULL,
    [No] nvarchar(40) NOT NULL,
    [Status] tinyint NOT NULL,
    [PersonUserId] int NULL,
    [DepositAmount] decimal(10,2) NOT NULL,
    [DepositRefunded] decimal(10,2) NOT NULL,
    [DepositClosed] bit NOT NULL,
    [IsComplimentary] bit NOT NULL,
    [ComplimentaryReason] nvarchar(200) NULL,
    [SaleLineId] int NULL,
    [CreatedAt] datetime2 NOT NULL,
    [CreatedBy] int NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] int NULL,
    [RowVersion] rowversion NOT NULL,
    CONSTRAINT [PK_KeyFobs] PRIMARY KEY ([Id]),
    CONSTRAINT [AK_KeyFobs_TenantId_Id] UNIQUE ([TenantId], [Id]),
    CONSTRAINT [CK_KeyFobs_Deposit] CHECK ([DepositAmount] >= 0 AND [DepositRefunded] >= 0 AND [DepositRefunded] <= [DepositAmount]),
    CONSTRAINT [CK_KeyFobs_No] CHECK (LEN([No]) > 0),
    CONSTRAINT [CK_KeyFobs_Person] CHECK ([Status] = 1 OR [PersonUserId] IS NOT NULL),
    CONSTRAINT [CK_KeyFobs_Status] CHECK ([Status] BETWEEN 1 AND 5),
    CONSTRAINT [FK_KeyFobs_Branches_TenantId_BranchId] FOREIGN KEY ([TenantId], [BranchId]) REFERENCES [Branches] ([TenantId], [Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_KeyFobs_Customers_TenantId_PersonUserId] FOREIGN KEY ([TenantId], [PersonUserId]) REFERENCES [Customers] ([TenantId], [UserId]) ON DELETE NO ACTION
);

CREATE TABLE [ItemStock] (
    [Id] int NOT NULL IDENTITY,
    [TenantId] int NOT NULL,
    [ItemId] int NOT NULL,
    [BranchId] int NOT NULL,
    [Qty] int NOT NULL,
    [CreatedAt] datetime2 NOT NULL,
    [CreatedBy] int NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] int NULL,
    [RowVersion] rowversion NOT NULL,
    CONSTRAINT [PK_ItemStock] PRIMARY KEY ([Id]),
    CONSTRAINT [CK_ItemStock_Qty] CHECK ([Qty] >= 0),
    CONSTRAINT [FK_ItemStock_Branches_TenantId_BranchId] FOREIGN KEY ([TenantId], [BranchId]) REFERENCES [Branches] ([TenantId], [Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_ItemStock_Items_TenantId_ItemId] FOREIGN KEY ([TenantId], [ItemId]) REFERENCES [Items] ([TenantId], [Id]) ON DELETE NO ACTION
);

CREATE TABLE [PackageFreeItems] (
    [PackageId] int NOT NULL,
    [ItemId] int NOT NULL,
    [TenantId] int NOT NULL,
    [Qty] int NOT NULL,
    [Rule] tinyint NOT NULL,
    CONSTRAINT [PK_PackageFreeItems] PRIMARY KEY ([PackageId], [ItemId]),
    CONSTRAINT [CK_PackageFreeItems_Qty] CHECK ([Qty] BETWEEN 1 AND 99),
    CONSTRAINT [CK_PackageFreeItems_Rule] CHECK ([Rule] BETWEEN 1 AND 2),
    CONSTRAINT [FK_PackageFreeItems_Items_TenantId_ItemId] FOREIGN KEY ([TenantId], [ItemId]) REFERENCES [Items] ([TenantId], [Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_PackageFreeItems_Packages_TenantId_PackageId] FOREIGN KEY ([TenantId], [PackageId]) REFERENCES [Packages] ([TenantId], [Id]) ON DELETE NO ACTION
);

CREATE TABLE [SaleFreeItems] (
    [Id] int NOT NULL IDENTITY,
    [TenantId] int NOT NULL,
    [SaleId] int NOT NULL,
    [PersonUserId] int NOT NULL,
    [BranchId] int NOT NULL,
    [ItemId] int NOT NULL,
    [ItemName] nvarchar(100) NOT NULL,
    [Qty] int NOT NULL,
    [Status] tinyint NOT NULL,
    [Reason] nvarchar(200) NULL,
    [DoneAt] datetime2 NULL,
    [DoneByUserId] int NULL,
    [CreatedAt] datetime2 NOT NULL,
    [CreatedBy] int NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] int NULL,
    [RowVersion] rowversion NOT NULL,
    CONSTRAINT [PK_SaleFreeItems] PRIMARY KEY ([Id]),
    CONSTRAINT [CK_SaleFreeItems_Qty] CHECK ([Qty] >= 1),
    CONSTRAINT [CK_SaleFreeItems_Status] CHECK ([Status] BETWEEN 1 AND 4),
    CONSTRAINT [FK_SaleFreeItems_Items_TenantId_ItemId] FOREIGN KEY ([TenantId], [ItemId]) REFERENCES [Items] ([TenantId], [Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_SaleFreeItems_Sales_TenantId_SaleId] FOREIGN KEY ([TenantId], [SaleId]) REFERENCES [Sales] ([TenantId], [Id]) ON DELETE NO ACTION
);

CREATE TABLE [StockMoves] (
    [Id] int NOT NULL IDENTITY,
    [TenantId] int NOT NULL,
    [ItemId] int NOT NULL,
    [BranchId] int NOT NULL,
    [Qty] int NOT NULL,
    [Kind] tinyint NOT NULL,
    [SaleLineId] int NULL,
    [PersonUserId] int NULL,
    [Note] nvarchar(200) NULL,
    [At] datetime2 NOT NULL,
    [ByUserId] int NOT NULL,
    CONSTRAINT [PK_StockMoves] PRIMARY KEY ([Id]),
    CONSTRAINT [CK_StockMoves_Kind] CHECK ([Kind] BETWEEN 1 AND 3),
    CONSTRAINT [CK_StockMoves_Qty] CHECK ([Qty] <> 0),
    CONSTRAINT [FK_StockMoves_Branches_TenantId_BranchId] FOREIGN KEY ([TenantId], [BranchId]) REFERENCES [Branches] ([TenantId], [Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_StockMoves_Items_TenantId_ItemId] FOREIGN KEY ([TenantId], [ItemId]) REFERENCES [Items] ([TenantId], [Id]) ON DELETE NO ACTION
);

CREATE TABLE [KeyFobEvents] (
    [Id] int NOT NULL IDENTITY,
    [TenantId] int NOT NULL,
    [KeyFobId] int NOT NULL,
    [Kind] tinyint NOT NULL,
    [PersonUserId] int NULL,
    [Amount] decimal(10,2) NULL,
    [Reason] nvarchar(200) NULL,
    [At] datetime2 NOT NULL,
    [ByUserId] int NOT NULL,
    CONSTRAINT [PK_KeyFobEvents] PRIMARY KEY ([Id]),
    CONSTRAINT [CK_KeyFobEvents_Kind] CHECK ([Kind] BETWEEN 1 AND 6),
    CONSTRAINT [FK_KeyFobEvents_KeyFobs_TenantId_KeyFobId] FOREIGN KEY ([TenantId], [KeyFobId]) REFERENCES [KeyFobs] ([TenantId], [Id]) ON DELETE NO ACTION
);

IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'CreatedAt', N'CreatedBy', N'Icon', N'IsActive', N'IsPlatformOnly', N'Key', N'Name', N'ParentId', N'Route', N'SortOrder', N'UpdatedAt', N'UpdatedBy') AND [object_id] = OBJECT_ID(N'[Menus]'))
    SET IDENTITY_INSERT [Menus] ON;
INSERT INTO [Menus] ([Id], [CreatedAt], [CreatedBy], [Icon], [IsActive], [IsPlatformOnly], [Key], [Name], [ParentId], [Route], [SortOrder], [UpdatedAt], [UpdatedBy])
VALUES (28, '2026-11-04T00:00:00.0000000Z', NULL, 'tag', CAST(1 AS bit), CAST(0 AS bit), 'items', N'Items', 11, '/settings/items', 9, NULL, NULL);
IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'CreatedAt', N'CreatedBy', N'Icon', N'IsActive', N'IsPlatformOnly', N'Key', N'Name', N'ParentId', N'Route', N'SortOrder', N'UpdatedAt', N'UpdatedBy') AND [object_id] = OBJECT_ID(N'[Menus]'))
    SET IDENTITY_INSERT [Menus] OFF;

IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'ActionId', N'MenuId', N'Label', N'SortOrder', N'ValueType') AND [object_id] = OBJECT_ID(N'[MenuActions]'))
    SET IDENTITY_INSERT [MenuActions] ON;
INSERT INTO [MenuActions] ([ActionId], [MenuId], [Label], [SortOrder], [ValueType])
VALUES (1, 28, NULL, 0, CAST(1 AS tinyint)),
(3, 28, N'Items · Manage items', 0, CAST(1 AS tinyint));
IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'ActionId', N'MenuId', N'Label', N'SortOrder', N'ValueType') AND [object_id] = OBJECT_ID(N'[MenuActions]'))
    SET IDENTITY_INSERT [MenuActions] OFF;

CREATE INDEX [IX_SaleLines_TenantId_ItemId] ON [SaleLines] ([TenantId], [ItemId]);

CREATE INDEX [IX_SaleLines_TenantId_KeyFobId] ON [SaleLines] ([TenantId], [KeyFobId]);

CREATE INDEX [IX_Items_TenantId_TaxCategoryId] ON [Items] ([TenantId], [TaxCategoryId]);

CREATE UNIQUE INDEX [UX_Items_TenantId_KeyFob] ON [Items] ([TenantId], [Kind]) WHERE [Kind] = 2;

CREATE UNIQUE INDEX [UX_Items_TenantId_Name] ON [Items] ([TenantId], [Name]);

CREATE INDEX [IX_ItemStock_TenantId_BranchId] ON [ItemStock] ([TenantId], [BranchId]);

CREATE UNIQUE INDEX [UX_ItemStock_Item_Branch] ON [ItemStock] ([TenantId], [ItemId], [BranchId]);

CREATE INDEX [IX_KeyFobEvents_Fob_At] ON [KeyFobEvents] ([TenantId], [KeyFobId], [At]);

CREATE INDEX [IX_KeyFobs_Branch_Status] ON [KeyFobs] ([TenantId], [BranchId], [Status]);

CREATE INDEX [IX_KeyFobs_TenantId_PersonUserId] ON [KeyFobs] ([TenantId], [PersonUserId]);

CREATE UNIQUE INDEX [UX_KeyFobs_Person_Assigned] ON [KeyFobs] ([PersonUserId]) WHERE [Status] = 2;

CREATE UNIQUE INDEX [UX_KeyFobs_TenantId_No] ON [KeyFobs] ([TenantId], [No]);

CREATE INDEX [IX_PackageFreeItems_TenantId_ItemId] ON [PackageFreeItems] ([TenantId], [ItemId]);

CREATE INDEX [IX_PackageFreeItems_TenantId_PackageId] ON [PackageFreeItems] ([TenantId], [PackageId]);

CREATE INDEX [IX_SaleFreeItems_Person_Item] ON [SaleFreeItems] ([TenantId], [PersonUserId], [ItemId]);

CREATE INDEX [IX_SaleFreeItems_TenantId_ItemId] ON [SaleFreeItems] ([TenantId], [ItemId]);

CREATE INDEX [IX_SaleFreeItems_TenantId_SaleId] ON [SaleFreeItems] ([TenantId], [SaleId]);

CREATE INDEX [IX_StockMoves_Item_Branch_At] ON [StockMoves] ([TenantId], [ItemId], [BranchId], [At]);

CREATE INDEX [IX_StockMoves_TenantId_BranchId] ON [StockMoves] ([TenantId], [BranchId]);

EXEC(N'ALTER SECURITY POLICY [security].[TenantPolicy]
    ADD FILTER PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[Items],
    ADD BLOCK PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[Items],
    ADD FILTER PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[ItemStock],
    ADD BLOCK PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[ItemStock],
    ADD FILTER PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[StockMoves],
    ADD BLOCK PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[StockMoves],
    ADD FILTER PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[KeyFobs],
    ADD BLOCK PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[KeyFobs],
    ADD FILTER PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[KeyFobEvents],
    ADD BLOCK PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[KeyFobEvents],
    ADD FILTER PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[PackageFreeItems],
    ADD BLOCK PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[PackageFreeItems],
    ADD FILTER PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[SaleFreeItems],
    ADD BLOCK PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[SaleFreeItems]');

EXEC sp_set_session_context N'IsPlatform', 1;

INSERT dbo.Items (TenantId, Name, Kind, CostPrice, SellingPrice, TaxCategoryId, IsSystem, IsActive, CreatedAt)
SELECT t.Id, N'Key fob', 2, 0, 0, tc.Id, 1, 1, SYSUTCDATETIME()
FROM dbo.Tenants t
CROSS APPLY (SELECT TOP (1) x.Id FROM dbo.TaxCategories x WHERE x.TenantId = t.Id
             ORDER BY CASE WHEN x.Name = N'Goods 18%' THEN 0 WHEN x.Rate = 18 THEN 1 ELSE 2 END, x.Id) tc
WHERE NOT EXISTS (SELECT 1 FROM dbo.Items i WHERE i.TenantId = t.Id AND i.Kind = 2);

INSERT dbo.RolePermissions (RoleId, MenuId, ActionId, TenantId)
SELECT r.Id, 28, a.ActionId, r.TenantId
FROM dbo.Roles r
CROSS JOIN (VALUES (1), (3)) a (ActionId)
WHERE r.TenantId IS NOT NULL AND r.IsSuperAdmin = 0
  AND (r.IsTopRole = 1 OR (a.ActionId = 1 AND r.RoleKey IN (N'REGIONAL_MANAGER', N'CLUB_MANAGER', N'SALES_MANAGER')))
  AND NOT EXISTS (SELECT 1 FROM dbo.RolePermissions x WHERE x.RoleId = r.Id AND x.MenuId = 28 AND x.ActionId = a.ActionId);

IF EXISTS (SELECT 1 FROM dbo.Tenants t WHERE NOT EXISTS (SELECT 1 FROM dbo.Items i WHERE i.TenantId = t.Id AND i.Kind = 2))
    THROW 50070, 'A company is missing its Key fob item.', 1;

EXEC sp_set_session_context N'IsPlatform', NULL;

ALTER TABLE [SaleLines] ADD CONSTRAINT [FK_SaleLines_Items_TenantId_ItemId] FOREIGN KEY ([TenantId], [ItemId]) REFERENCES [Items] ([TenantId], [Id]) ON DELETE NO ACTION;

ALTER TABLE [SaleLines] ADD CONSTRAINT [FK_SaleLines_KeyFobs_TenantId_KeyFobId] FOREIGN KEY ([TenantId], [KeyFobId]) REFERENCES [KeyFobs] ([TenantId], [Id]) ON DELETE NO ACTION;

INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
VALUES (N'20261202130000_ItemsStockKeyFobs', N'10.0.14');

COMMIT;
GO

