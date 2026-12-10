BEGIN TRANSACTION;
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

