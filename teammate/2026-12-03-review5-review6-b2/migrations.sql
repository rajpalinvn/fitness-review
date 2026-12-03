BEGIN TRANSACTION;
ALTER TABLE [NumberSequences] DROP CONSTRAINT [CK_NumberSequences_Kind];

ALTER TABLE [NumberSequences] ADD CONSTRAINT [CK_NumberSequences_Kind] CHECK (([Kind] IN (1, 3) AND [BranchId] IS NOT NULL) OR ([Kind] = 2 AND [BranchId] IS NULL));

ALTER TABLE [KeyFobs] DROP CONSTRAINT [CK_KeyFobs_Deposit];

ALTER TABLE [KeyFobEvents] DROP CONSTRAINT [CK_KeyFobEvents_Kind];

ALTER TABLE [SaleLines] ADD [ComplimentaryAckAt] datetime2 NULL;

ALTER TABLE [SaleLines] ADD [ComplimentaryAckByUserId] int NULL;

ALTER TABLE [SaleLines] ADD [ComplimentaryAckNote] nvarchar(200) NULL;

ALTER TABLE [SaleFreeItems] ADD [OncePerClient] bit NOT NULL DEFAULT CAST(0 AS bit);

ALTER TABLE [KeyFobs] ADD [DepositForfeited] decimal(10,2) NOT NULL DEFAULT 0.0;

CREATE TABLE [DepositRefunds] (
    [Id] int NOT NULL IDENTITY,
    [TenantId] int NOT NULL,
    [KeyFobId] int NOT NULL,
    [PersonUserId] int NOT NULL,
    [BranchId] int NOT NULL,
    [SaleLineId] int NULL,
    [RefundNo] nvarchar(30) NOT NULL,
    [Amount] decimal(10,2) NOT NULL,
    [Forfeited] decimal(10,2) NOT NULL,
    [PaymentMethodId] int NOT NULL,
    [Reference] nvarchar(100) NULL,
    [Reason] nvarchar(200) NOT NULL,
    [RefundedAt] datetime2 NOT NULL,
    [RefundedByUserId] int NOT NULL,
    [CreatedAt] datetime2 NOT NULL,
    [CreatedBy] int NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] int NULL,
    [RowVersion] rowversion NOT NULL,
    CONSTRAINT [PK_DepositRefunds] PRIMARY KEY ([Id]),
    CONSTRAINT [CK_DepositRefunds_Money] CHECK ([Amount] > 0 AND [Forfeited] >= 0),
    CONSTRAINT [CK_DepositRefunds_Reason] CHECK (LEN([Reason]) > 0),
    CONSTRAINT [FK_DepositRefunds_Branches_TenantId_BranchId] FOREIGN KEY ([TenantId], [BranchId]) REFERENCES [Branches] ([TenantId], [Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_DepositRefunds_Customers_TenantId_PersonUserId] FOREIGN KEY ([TenantId], [PersonUserId]) REFERENCES [Customers] ([TenantId], [UserId]) ON DELETE NO ACTION,
    CONSTRAINT [FK_DepositRefunds_KeyFobs_TenantId_KeyFobId] FOREIGN KEY ([TenantId], [KeyFobId]) REFERENCES [KeyFobs] ([TenantId], [Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_DepositRefunds_PaymentMethods_TenantId_PaymentMethodId] FOREIGN KEY ([TenantId], [PaymentMethodId]) REFERENCES [PaymentMethods] ([TenantId], [Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_DepositRefunds_SaleLines_TenantId_SaleLineId] FOREIGN KEY ([TenantId], [SaleLineId]) REFERENCES [SaleLines] ([TenantId], [Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_DepositRefunds_Users_RefundedByUserId] FOREIGN KEY ([RefundedByUserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
);

IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'CreatedAt', N'CreatedBy', N'IsActive', N'Key', N'Name', N'SortOrder', N'UpdatedAt', N'UpdatedBy') AND [object_id] = OBJECT_ID(N'[Actions]'))
    SET IDENTITY_INSERT [Actions] ON;
INSERT INTO [Actions] ([Id], [CreatedAt], [CreatedBy], [IsActive], [Key], [Name], [SortOrder], [UpdatedAt], [UpdatedBy])
VALUES (40, '2026-11-04T00:00:00.0000000Z', NULL, CAST(1 AS bit), 'ackComplimentary', N'Acknowledge complimentary', 40, NULL, NULL);
IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'CreatedAt', N'CreatedBy', N'IsActive', N'Key', N'Name', N'SortOrder', N'UpdatedAt', N'UpdatedBy') AND [object_id] = OBJECT_ID(N'[Actions]'))
    SET IDENTITY_INSERT [Actions] OFF;

IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'ActionId', N'MenuId', N'Label', N'SortOrder', N'ValueType') AND [object_id] = OBJECT_ID(N'[MenuActions]'))
    SET IDENTITY_INSERT [MenuActions] ON;
INSERT INTO [MenuActions] ([ActionId], [MenuId], [Label], [SortOrder], [ValueType])
VALUES (40, 18, N'Acknowledge complimentary items', 43, CAST(2 AS tinyint));
IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'ActionId', N'MenuId', N'Label', N'SortOrder', N'ValueType') AND [object_id] = OBJECT_ID(N'[MenuActions]'))
    SET IDENTITY_INSERT [MenuActions] OFF;

CREATE INDEX [IX_SaleLines_ComplimentaryAckByUserId] ON [SaleLines] ([ComplimentaryAckByUserId]);

CREATE INDEX [IX_SaleLines_ComplimentaryOpen] ON [SaleLines] ([TenantId]) WHERE [IsComplimentary] = 1 AND [ComplimentaryAckAt] IS NULL;

ALTER TABLE [SaleLines] ADD CONSTRAINT [CK_SaleLines_ComplimentaryAck] CHECK (([ComplimentaryAckAt] IS NULL AND [ComplimentaryAckByUserId] IS NULL) OR ([IsComplimentary] = 1 AND [ComplimentaryAckAt] IS NOT NULL AND [ComplimentaryAckByUserId] IS NOT NULL));

CREATE UNIQUE INDEX [UX_SaleFreeItems_OncePerClient] ON [SaleFreeItems] ([PersonUserId], [ItemId]) WHERE [OncePerClient] = 1 AND [Status] IN (1, 2);

ALTER TABLE [KeyFobs] ADD CONSTRAINT [CK_KeyFobs_Deposit] CHECK ([DepositAmount] >= 0 AND [DepositRefunded] >= 0 AND [DepositForfeited] >= 0 AND [DepositRefunded] + [DepositForfeited] <= [DepositAmount]);

ALTER TABLE [KeyFobEvents] ADD CONSTRAINT [CK_KeyFobEvents_Kind] CHECK ([Kind] BETWEEN 1 AND 7);

CREATE INDEX [IX_DepositRefunds_Branch_At] ON [DepositRefunds] ([TenantId], [BranchId], [RefundedAt]);

CREATE INDEX [IX_DepositRefunds_RefundedByUserId] ON [DepositRefunds] ([RefundedByUserId]);

CREATE INDEX [IX_DepositRefunds_TenantId_KeyFobId] ON [DepositRefunds] ([TenantId], [KeyFobId]);

CREATE INDEX [IX_DepositRefunds_TenantId_PaymentMethodId] ON [DepositRefunds] ([TenantId], [PaymentMethodId]);

CREATE INDEX [IX_DepositRefunds_TenantId_PersonUserId] ON [DepositRefunds] ([TenantId], [PersonUserId]);

CREATE INDEX [IX_DepositRefunds_TenantId_SaleLineId] ON [DepositRefunds] ([TenantId], [SaleLineId]);

CREATE UNIQUE INDEX [UX_DepositRefunds_RefundNo] ON [DepositRefunds] ([TenantId], [RefundNo]);

ALTER TABLE [SaleLines] ADD CONSTRAINT [FK_SaleLines_Users_ComplimentaryAckByUserId] FOREIGN KEY ([ComplimentaryAckByUserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION;

EXEC(N'ALTER SECURITY POLICY [security].[TenantPolicy]
    ADD FILTER PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[DepositRefunds],
    ADD BLOCK PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[DepositRefunds]');

EXEC sp_set_session_context N'IsPlatform', 1;

UPDATE dbo.KeyFobs SET DepositForfeited = DepositAmount - DepositRefunded
WHERE DepositClosed = 1 AND [Status] IN (3, 4) AND DepositAmount > DepositRefunded;

UPDATE l SET ComplimentaryAckAt = l.CreatedAt, ComplimentaryAckByUserId = s.SoldByUserId,
    ComplimentaryAckNote = N'Before the acknowledge step'
FROM dbo.SaleLines l JOIN dbo.Sales s ON s.Id = l.SaleId
WHERE l.IsComplimentary = 1;

UPDATE x SET OncePerClient = 1
FROM dbo.SaleFreeItems x
WHERE x.[Status] IN (1, 2)
  AND EXISTS (SELECT 1 FROM dbo.PackageFreeItems f JOIN dbo.SaleLines l ON l.PackageId = f.PackageId
              WHERE l.SaleId = x.SaleId AND f.ItemId = x.ItemId AND f.[Rule] = 1)
  AND x.Id = (SELECT MIN(y.Id) FROM dbo.SaleFreeItems y
              WHERE y.PersonUserId = x.PersonUserId AND y.ItemId = x.ItemId AND y.[Status] IN (1, 2));

INSERT dbo.RolePermissions (RoleId, MenuId, ActionId, TenantId, Scope)
SELECT r.Id, 18, 40, r.TenantId, CASE WHEN r.IsTopRole = 1 THEN 3 ELSE 2 END
FROM dbo.Roles r
WHERE r.TenantId IS NOT NULL AND r.IsSuperAdmin = 0
  AND (r.IsTopRole = 1 OR r.RoleKey IN (N'REGIONAL_MANAGER', N'CLUB_MANAGER'))
  AND NOT EXISTS (SELECT 1 FROM dbo.RolePermissions x WHERE x.RoleId = r.Id AND x.MenuId = 18 AND x.ActionId = 40);

EXEC sp_set_session_context N'IsPlatform', NULL;

INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
VALUES (N'20261203120000_KeyFobRefundsComplimentary', N'10.0.14');

COMMIT;
GO

BEGIN TRANSACTION;
ALTER TABLE [FollowUps] ADD [StaffMade] bit NOT NULL DEFAULT CAST(0 AS bit);

EXEC sp_set_session_context N'IsPlatform', 1;

UPDATE f SET StaffMade = 1
FROM dbo.FollowUps f JOIN dbo.FollowUpTypes t ON t.Id = f.TypeId
WHERE t.MadeBy = 1 AND f.BySystem = 0
  AND (f.[Status] <> 1 OR f.Id = (SELECT MAX(x.Id) FROM dbo.FollowUps x JOIN dbo.FollowUpTypes xt ON xt.Id = x.TypeId
                                  WHERE x.[Status] = 1 AND xt.MadeBy = 1 AND x.BySystem = 0
                                    AND x.PersonUserId = f.PersonUserId AND x.AssignedToUserId = f.AssignedToUserId));

EXEC sp_set_session_context N'IsPlatform', NULL;

CREATE UNIQUE INDEX [UX_FollowUps_OneOpenStaff] ON [FollowUps] ([PersonUserId], [AssignedToUserId]) WHERE [Status] = 1 AND [StaffMade] = 1;

INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
VALUES (N'20261203120100_OneOpenStaffFollowUp', N'10.0.14');

COMMIT;
GO

BEGIN TRANSACTION;
ALTER TABLE [NoSaleReasons] ADD [SystemKey] nvarchar(30) NULL;

EXEC sp_set_session_context N'IsPlatform', 1;

UPDATE dbo.NoSaleReasons SET SystemKey = CASE Name
    WHEN N'No quote after trial' THEN N'noQuoteAfterTrial' WHEN N'Quote expired' THEN N'quoteExpired'
    WHEN N'Quote cancelled' THEN N'quoteCancelled' WHEN N'Trial cancelled' THEN N'trialCancelled' END
WHERE IsSystem = 1;
UPDATE dbo.NoSaleReasons SET SystemKey = N'other' WHERE IsSystem = 0 AND Name = N'Other';

INSERT dbo.NoSaleReasons (TenantId, Name, IsSystem, SystemKey, IsActive, SortOrder, CreatedAt)
SELECT t.Id, N'Other (old data)', 1, N'oldData', 1,
    ISNULL((SELECT MAX(x.SortOrder) FROM dbo.NoSaleReasons x WHERE x.TenantId = t.Id), 0) + 1, SYSUTCDATETIME()
FROM dbo.Tenants t
WHERE NOT EXISTS (SELECT 1 FROM dbo.NoSaleReasons x WHERE x.TenantId = t.Id AND (x.SystemKey = N'oldData' OR x.Name = N'Other (old data)'));
UPDATE dbo.NoSaleReasons SET SystemKey = N'oldData', IsSystem = 1 WHERE Name = N'Other (old data)' AND SystemKey IS NULL;

UPDATE a SET NoSaleReasonId = r.Id
FROM dbo.Assessments a JOIN dbo.NoSaleReasons r ON r.TenantId = a.TenantId AND r.SystemKey = N'oldData'
WHERE a.[Status] = 7 AND a.NoSaleReasonId IS NULL;

UPDATE a SET [Status] = 2
FROM dbo.Assessments a JOIN dbo.Trials t ON t.Id = a.PtTrialId
WHERE a.[Status] = 1 AND t.CancelledAt IS NULL
  AND t.StartDate <= CAST(DATEADD(MINUTE, 330, SYSUTCDATETIME()) AS date);

UPDATE dbo.TenantSettings SET [Value] = N'7' WHERE [Key] = N'reassessAfterDays' AND TRY_CAST([Value] AS int) IS NULL;

IF EXISTS (SELECT 1 FROM dbo.Tenants t WHERE (SELECT COUNT(*) FROM dbo.NoSaleReasons x
           WHERE x.TenantId = t.Id AND x.SystemKey IN (N'noQuoteAfterTrial', N'quoteExpired', N'quoteCancelled', N'trialCancelled', N'oldData')) < 5)
    THROW 50081, 'A company is missing a system No sale reason.', 1;

EXEC sp_set_session_context N'IsPlatform', NULL;

CREATE UNIQUE INDEX [UX_NoSaleReasons_TenantId_SystemKey] ON [NoSaleReasons] ([TenantId], [SystemKey]) WHERE [SystemKey] IS NOT NULL;

INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
VALUES (N'20261203120200_NoSaleReasonKeys', N'10.0.14');

COMMIT;
GO

BEGIN TRANSACTION;
CREATE TABLE [TrainerLeaves] (
    [Id] int NOT NULL IDENTITY,
    [TenantId] int NOT NULL,
    [TrainerUserId] int NOT NULL,
    [Date] date NOT NULL,
    [Note] nvarchar(200) NULL,
    CONSTRAINT [PK_TrainerLeaves] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_TrainerLeaves_Users_TrainerUserId] FOREIGN KEY ([TrainerUserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
);

CREATE TABLE [TrainerWeeklySlots] (
    [Id] int NOT NULL IDENTITY,
    [TenantId] int NOT NULL,
    [TrainerUserId] int NOT NULL,
    [BranchId] int NOT NULL,
    [DayOfWeek] int NOT NULL,
    [StartTime] time NOT NULL,
    CONSTRAINT [PK_TrainerWeeklySlots] PRIMARY KEY ([Id]),
    CONSTRAINT [CK_TrainerWeeklySlots_Day] CHECK ([DayOfWeek] BETWEEN 0 AND 6),
    CONSTRAINT [FK_TrainerWeeklySlots_Branches_TenantId_BranchId] FOREIGN KEY ([TenantId], [BranchId]) REFERENCES [Branches] ([TenantId], [Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_TrainerWeeklySlots_Users_TrainerUserId] FOREIGN KEY ([TrainerUserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
);

CREATE TABLE [TrialDays] (
    [Id] int NOT NULL IDENTITY,
    [TenantId] int NOT NULL,
    [TrialId] int NOT NULL,
    [TrainerUserId] int NOT NULL,
    [DayNo] int NOT NULL,
    [Date] date NOT NULL,
    [StartTime] time NULL,
    [Cancelled] bit NOT NULL,
    [Attended] bit NULL,
    [AbsentReason] tinyint NULL,
    [DoneTags] int NOT NULL,
    [WeightKg] decimal(5,1) NULL,
    [BodyFatPct] decimal(4,1) NULL,
    [WaistCm] decimal(5,1) NULL,
    [Remark] nvarchar(500) NULL,
    [LoggedByUserId] int NULL,
    [LoggedAt] datetime2 NULL,
    [CreatedAt] datetime2 NOT NULL,
    [CreatedBy] int NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] int NULL,
    [RowVersion] rowversion NOT NULL,
    CONSTRAINT [PK_TrialDays] PRIMARY KEY ([Id]),
    CONSTRAINT [CK_TrialDays_Absent] CHECK ([AbsentReason] IS NULL OR ([Attended] = 0 AND [AbsentReason] BETWEEN 1 AND 4)),
    CONSTRAINT [CK_TrialDays_DayNo] CHECK ([DayNo] >= 1),
    CONSTRAINT [CK_TrialDays_Logged] CHECK (([Attended] IS NULL AND [LoggedAt] IS NULL) OR ([Attended] IS NOT NULL AND [LoggedAt] IS NOT NULL AND [LoggedByUserId] IS NOT NULL)),
    CONSTRAINT [FK_TrialDays_Trials_TenantId_TrialId] FOREIGN KEY ([TenantId], [TrialId]) REFERENCES [Trials] ([TenantId], [Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_TrialDays_Users_LoggedByUserId] FOREIGN KEY ([LoggedByUserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_TrialDays_Users_TrainerUserId] FOREIGN KEY ([TrainerUserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
);

IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'CreatedAt', N'CreatedBy', N'IsActive', N'Key', N'Name', N'SortOrder', N'UpdatedAt', N'UpdatedBy') AND [object_id] = OBJECT_ID(N'[Actions]'))
    SET IDENTITY_INSERT [Actions] ON;
INSERT INTO [Actions] ([Id], [CreatedAt], [CreatedBy], [IsActive], [Key], [Name], [SortOrder], [UpdatedAt], [UpdatedBy])
VALUES (41, '2026-11-04T00:00:00.0000000Z', NULL, CAST(1 AS bit), 'availability', N'Trainer availability', 41, NULL, NULL),
(42, '2026-11-04T00:00:00.0000000Z', NULL, CAST(1 AS bit), 'logDay', N'Log trial day', 42, NULL, NULL);
IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'CreatedAt', N'CreatedBy', N'IsActive', N'Key', N'Name', N'SortOrder', N'UpdatedAt', N'UpdatedBy') AND [object_id] = OBJECT_ID(N'[Actions]'))
    SET IDENTITY_INSERT [Actions] OFF;

IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'ActionId', N'MenuId', N'Label', N'SortOrder', N'ValueType') AND [object_id] = OBJECT_ID(N'[MenuActions]'))
    SET IDENTITY_INSERT [MenuActions] ON;
INSERT INTO [MenuActions] ([ActionId], [MenuId], [Label], [SortOrder], [ValueType])
VALUES (42, 17, N'Log a PT trial day', 45, CAST(2 AS tinyint)),
(41, 19, N'Edit trainer availability and leave', 44, CAST(2 AS tinyint));
IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'ActionId', N'MenuId', N'Label', N'SortOrder', N'ValueType') AND [object_id] = OBJECT_ID(N'[MenuActions]'))
    SET IDENTITY_INSERT [MenuActions] OFF;

CREATE INDEX [IX_TrainerLeaves_TrainerUserId] ON [TrainerLeaves] ([TrainerUserId]);

CREATE UNIQUE INDEX [UX_TrainerLeaves] ON [TrainerLeaves] ([TenantId], [TrainerUserId], [Date]);

CREATE INDEX [IX_TrainerWeeklySlots_TenantId_BranchId] ON [TrainerWeeklySlots] ([TenantId], [BranchId]);

CREATE INDEX [IX_TrainerWeeklySlots_TrainerUserId] ON [TrainerWeeklySlots] ([TrainerUserId]);

CREATE UNIQUE INDEX [UX_TrainerWeeklySlots] ON [TrainerWeeklySlots] ([TenantId], [TrainerUserId], [BranchId], [DayOfWeek], [StartTime]);

CREATE INDEX [IX_TrialDays_Date] ON [TrialDays] ([TenantId], [Date]) WHERE [Cancelled] = 0;

CREATE INDEX [IX_TrialDays_LoggedByUserId] ON [TrialDays] ([LoggedByUserId]);

CREATE INDEX [IX_TrialDays_TenantId_TrialId] ON [TrialDays] ([TenantId], [TrialId]);

CREATE UNIQUE INDEX [UX_TrialDays_TrainerSlot] ON [TrialDays] ([TrainerUserId], [Date], [StartTime]) WHERE [StartTime] IS NOT NULL AND [Cancelled] = 0;

CREATE UNIQUE INDEX [UX_TrialDays_Trial_DayNo] ON [TrialDays] ([TrialId], [DayNo]);

EXEC(N'ALTER SECURITY POLICY [security].[TenantPolicy]
    ADD FILTER PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[TrainerWeeklySlots],
    ADD BLOCK PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[TrainerWeeklySlots],
    ADD FILTER PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[TrainerLeaves],
    ADD BLOCK PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[TrainerLeaves],
    ADD FILTER PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[TrialDays],
    ADD BLOCK PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[TrialDays]');

EXEC sp_set_session_context N'IsPlatform', 1;

WITH n AS (SELECT TOP (60) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS k FROM sys.all_objects)
INSERT dbo.TrialDays (TenantId, TrialId, TrainerUserId, DayNo, [Date], StartTime, Cancelled, DoneTags, CreatedAt)
SELECT t.TenantId, t.Id, t.TrainerUserId, n.k, DATEADD(DAY, n.k - 1, t.StartDate), NULL,
    CASE WHEN t.CancelledAt IS NULL THEN 0 ELSE 1 END, 0, SYSUTCDATETIME()
FROM dbo.Trials t
JOIN dbo.Packages p ON p.Id = t.PackageId
JOIN n ON n.k <= CASE WHEN ISNULL(p.Sessions, DATEDIFF(DAY, t.StartDate, t.EndDate) + 1) < DATEDIFF(DAY, t.StartDate, t.EndDate) + 1
                      THEN ISNULL(p.Sessions, DATEDIFF(DAY, t.StartDate, t.EndDate) + 1)
                      ELSE DATEDIFF(DAY, t.StartDate, t.EndDate) + 1 END
WHERE t.[Type] = 2 AND t.TrainerUserId IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM dbo.TrialDays d WHERE d.TrialId = t.Id);

UPDATE dbo.NoSaleReasons SET SystemKey = N'trialNotAttended'
WHERE Name = N'Trial not attended' AND SystemKey IS NULL
  AND NOT EXISTS (SELECT 1 FROM dbo.NoSaleReasons x WHERE x.TenantId = NoSaleReasons.TenantId AND x.SystemKey = N'trialNotAttended');

INSERT dbo.RolePermissions (RoleId, MenuId, ActionId, TenantId, Scope)
SELECT r.Id, g.MenuId, g.ActionId, r.TenantId,
    CASE WHEN r.IsTopRole = 1 THEN 3 WHEN r.RoleKey = N'TRAINER' THEN 1 ELSE 2 END
FROM dbo.Roles r
CROSS JOIN (VALUES (19, 41), (17, 42)) g (MenuId, ActionId)
WHERE r.TenantId IS NOT NULL AND r.IsSuperAdmin = 0
  AND (r.IsTopRole = 1 OR r.RoleKey IN (N'REGIONAL_MANAGER', N'CLUB_MANAGER', N'MXM', N'TRAINER'))
  AND NOT EXISTS (SELECT 1 FROM dbo.RolePermissions x WHERE x.RoleId = r.Id AND x.MenuId = g.MenuId AND x.ActionId = g.ActionId);

EXEC sp_set_session_context N'IsPlatform', NULL;

INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
VALUES (N'20261203120300_TrainerAvailabilityTrialDays', N'10.0.14');

COMMIT;
GO

