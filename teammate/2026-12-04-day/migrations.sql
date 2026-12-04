BEGIN TRANSACTION;
CREATE TABLE [PtSessions] (
    [Id] int NOT NULL IDENTITY,
    [TenantId] int NOT NULL,
    [PersonUserId] int NOT NULL,
    [SaleLineId] int NOT NULL,
    [BranchId] int NOT NULL,
    [TrainerUserId] int NOT NULL,
    [Date] date NOT NULL,
    [StartTime] time NOT NULL,
    [PolicyVersion] int NOT NULL,
    [RequestedBy] tinyint NOT NULL,
    [RequestedByUserId] int NOT NULL,
    [Status] tinyint NOT NULL,
    [PinHash] nvarchar(64) NOT NULL,
    [PinSalt] nvarchar(32) NOT NULL,
    [PinProtected] nvarchar(512) NULL,
    [AcceptedAt] datetime2 NULL,
    [DoneAt] datetime2 NULL,
    [DoneByUserId] int NULL,
    [ExpiredAt] datetime2 NULL,
    [NoShowMarkedAt] datetime2 NULL,
    [ReminderSentAt] datetime2 NULL,
    [CancelledBy] tinyint NULL,
    [CancelledByUserId] int NULL,
    [CancelledAt] datetime2 NULL,
    [CancelReason] nvarchar(200) NULL,
    [ClientNoticeCount] int NOT NULL,
    [DisputeKind] tinyint NULL,
    [DisputeStatus] tinyint NULL,
    [DisputeRaisedAt] datetime2 NULL,
    [DisputeDecidedByUserId] int NULL,
    [DisputeDecidedAt] datetime2 NULL,
    [DisputeNote] nvarchar(200) NULL,
    [CreatedAt] datetime2 NOT NULL,
    [CreatedBy] int NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] int NULL,
    [RowVersion] rowversion NOT NULL,
    CONSTRAINT [PK_PtSessions] PRIMARY KEY ([Id]),
    CONSTRAINT [CK_PtSessions_Dispute] CHECK (([DisputeKind] IS NULL AND [DisputeStatus] IS NULL) OR ([DisputeKind] IN (1, 2) AND [DisputeStatus] BETWEEN 1 AND 3 AND [DisputeRaisedAt] IS NOT NULL)),
    CONSTRAINT [CK_PtSessions_NoticeCount] CHECK ([ClientNoticeCount] >= 0),
    CONSTRAINT [CK_PtSessions_PolicyVersion] CHECK ([PolicyVersion] >= 1),
    CONSTRAINT [CK_PtSessions_RequestedBy] CHECK ([RequestedBy] IN (1, 2, 3)),
    CONSTRAINT [CK_PtSessions_Status] CHECK ([Status] BETWEEN 1 AND 9),
    CONSTRAINT [FK_PtSessions_Branches_TenantId_BranchId] FOREIGN KEY ([TenantId], [BranchId]) REFERENCES [Branches] ([TenantId], [Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_PtSessions_Customers_TenantId_PersonUserId] FOREIGN KEY ([TenantId], [PersonUserId]) REFERENCES [Customers] ([TenantId], [UserId]) ON DELETE NO ACTION,
    CONSTRAINT [FK_PtSessions_SaleLines_TenantId_SaleLineId] FOREIGN KEY ([TenantId], [SaleLineId]) REFERENCES [SaleLines] ([TenantId], [Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_PtSessions_Tenants_TenantId] FOREIGN KEY ([TenantId]) REFERENCES [Tenants] ([Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_PtSessions_Users_CancelledByUserId] FOREIGN KEY ([CancelledByUserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_PtSessions_Users_DisputeDecidedByUserId] FOREIGN KEY ([DisputeDecidedByUserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_PtSessions_Users_DoneByUserId] FOREIGN KEY ([DoneByUserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_PtSessions_Users_RequestedByUserId] FOREIGN KEY ([RequestedByUserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_PtSessions_Users_TrainerUserId] FOREIGN KEY ([TrainerUserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
);

IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'CreatedAt', N'CreatedBy', N'IsActive', N'Key', N'Name', N'SortOrder', N'UpdatedAt', N'UpdatedBy') AND [object_id] = OBJECT_ID(N'[Actions]'))
    SET IDENTITY_INSERT [Actions] ON;
INSERT INTO [Actions] ([Id], [CreatedAt], [CreatedBy], [IsActive], [Key], [Name], [SortOrder], [UpdatedAt], [UpdatedBy])
VALUES (44, '2026-11-04T00:00:00.0000000Z', NULL, CAST(1 AS bit), 'sessions', N'PT sessions', 44, NULL, NULL);
IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'Id', N'CreatedAt', N'CreatedBy', N'IsActive', N'Key', N'Name', N'SortOrder', N'UpdatedAt', N'UpdatedBy') AND [object_id] = OBJECT_ID(N'[Actions]'))
    SET IDENTITY_INSERT [Actions] OFF;

IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'ActionId', N'MenuId', N'Label', N'SortOrder', N'ValueType') AND [object_id] = OBJECT_ID(N'[MenuActions]'))
    SET IDENTITY_INSERT [MenuActions] ON;
INSERT INTO [MenuActions] ([ActionId], [MenuId], [Label], [SortOrder], [ValueType])
VALUES (44, 19, N'PT sessions (trainer app, PIN & backup)', 47, CAST(2 AS tinyint));
IF EXISTS (SELECT * FROM [sys].[identity_columns] WHERE [name] IN (N'ActionId', N'MenuId', N'Label', N'SortOrder', N'ValueType') AND [object_id] = OBJECT_ID(N'[MenuActions]'))
    SET IDENTITY_INSERT [MenuActions] OFF;

CREATE INDEX [IX_PtSessions_CancelledByUserId] ON [PtSessions] ([CancelledByUserId]);

CREATE INDEX [IX_PtSessions_DisputeDecidedByUserId] ON [PtSessions] ([DisputeDecidedByUserId]);

CREATE INDEX [IX_PtSessions_DoneByUserId] ON [PtSessions] ([DoneByUserId]);

CREATE INDEX [IX_PtSessions_Person] ON [PtSessions] ([TenantId], [PersonUserId], [Date], [StartTime]);

CREATE INDEX [IX_PtSessions_RequestedByUserId] ON [PtSessions] ([RequestedByUserId]);

CREATE INDEX [IX_PtSessions_Status_Date] ON [PtSessions] ([Status], [Date], [StartTime]);

CREATE INDEX [IX_PtSessions_TenantId_BranchId] ON [PtSessions] ([TenantId], [BranchId]);

CREATE INDEX [IX_PtSessions_TenantId_SaleLineId] ON [PtSessions] ([TenantId], [SaleLineId]);

CREATE INDEX [IX_PtSessions_TrainerUserId] ON [PtSessions] ([TrainerUserId]);

CREATE UNIQUE INDEX [UX_PtSessions_TrainerSlot] ON [PtSessions] ([TenantId], [TrainerUserId], [Date], [StartTime]) WHERE [Status] IN (1, 2);

IF OBJECT_ID(N'[security].[TenantPolicy]', N'SP') IS NOT NULL
EXEC(N'ALTER SECURITY POLICY [security].[TenantPolicy]
    ADD FILTER PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[PtSessions],
    ADD BLOCK PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[PtSessions]');

EXEC sp_set_session_context N'IsPlatform', 1;

INSERT dbo.RolePermissions (RoleId, MenuId, ActionId, TenantId, Scope)
SELECT r.Id, 19, 44, r.TenantId,
    CASE WHEN r.IsTopRole = 1 THEN 3 WHEN r.RoleKey = N'TRAINER' THEN 1 ELSE 2 END
FROM dbo.Roles r
WHERE r.TenantId IS NOT NULL AND r.IsSuperAdmin = 0
  AND (r.IsTopRole = 1 OR r.RoleKey IN (N'REGIONAL_MANAGER', N'CLUB_MANAGER', N'MXM', N'TRAINER'))
  AND NOT EXISTS (SELECT 1 FROM dbo.RolePermissions x WHERE x.RoleId = r.Id AND x.MenuId = 19 AND x.ActionId = 44);

EXEC sp_set_session_context N'IsPlatform', NULL;

INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
VALUES (N'20261204090000_PtSessions', N'10.0.14');

COMMIT;
GO

﻿BEGIN TRANSACTION;
EXEC sp_set_session_context N'IsPlatform', 1;
UPDATE dbo.NoSaleReasons SET IsSystem = 1, IsActive = 1 WHERE SystemKey = N'trialNotAttended';
EXEC sp_set_session_context N'IsPlatform', NULL;

INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
VALUES (N'20261204100000_TrialNotAttendedSystem', N'10.0.14');

COMMIT;
GO

﻿BEGIN TRANSACTION;
ALTER TABLE [TrialDays] ADD [ArmsCm] decimal(5,1) NULL;

ALTER TABLE [TrialDays] ADD [ChestCm] decimal(5,1) NULL;

ALTER TABLE [TrialDays] ADD [HipsCm] decimal(5,1) NULL;

ALTER TABLE [TrialDays] ADD [ThighsCm] decimal(5,1) NULL;

INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
VALUES (N'20261204110000_TrialDayBodyValues', N'10.0.14');

COMMIT;
GO

