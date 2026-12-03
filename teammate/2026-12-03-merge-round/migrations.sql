BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261203140000_KeyFobAssignments'
)
BEGIN
    ALTER TABLE [KeyFobs] ADD [CurrentAssignmentId] int NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261203140000_KeyFobAssignments'
)
BEGIN
    ALTER TABLE [DepositRefunds] ADD [KeyFobAssignmentId] int NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261203140000_KeyFobAssignments'
)
BEGIN
    CREATE TABLE [KeyFobAssignments] (
        [Id] int NOT NULL IDENTITY,
        [TenantId] int NOT NULL,
        [KeyFobId] int NOT NULL,
        [BranchId] int NOT NULL,
        [PersonUserId] int NOT NULL,
        [SaleLineId] int NULL,
        [Status] tinyint NOT NULL,
        [DepositAmount] decimal(10,2) NOT NULL,
        [DepositRefunded] decimal(10,2) NOT NULL,
        [DepositForfeited] decimal(10,2) NOT NULL,
        [DepositClosed] bit NOT NULL,
        [IsComplimentary] bit NOT NULL,
        [ComplimentaryReason] nvarchar(200) NULL,
        [AssignedAt] datetime2 NOT NULL,
        [ReturnedAt] datetime2 NULL,
        [RowVersion] rowversion NOT NULL,
        CONSTRAINT [PK_KeyFobAssignments] PRIMARY KEY ([Id]),
        CONSTRAINT [AK_KeyFobAssignments_TenantId_Id] UNIQUE ([TenantId], [Id]),
        CONSTRAINT [CK_KeyFobAssignments_Deposit] CHECK ([DepositAmount] >= 0 AND [DepositRefunded] >= 0 AND [DepositForfeited] >= 0 AND [DepositRefunded] + [DepositForfeited] <= [DepositAmount]),
        CONSTRAINT [CK_KeyFobAssignments_Status] CHECK ([Status] BETWEEN 2 AND 5),
        CONSTRAINT [FK_KeyFobAssignments_Branches_TenantId_BranchId] FOREIGN KEY ([TenantId], [BranchId]) REFERENCES [Branches] ([TenantId], [Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_KeyFobAssignments_Customers_TenantId_PersonUserId] FOREIGN KEY ([TenantId], [PersonUserId]) REFERENCES [Customers] ([TenantId], [UserId]) ON DELETE NO ACTION,
        CONSTRAINT [FK_KeyFobAssignments_KeyFobs_TenantId_KeyFobId] FOREIGN KEY ([TenantId], [KeyFobId]) REFERENCES [KeyFobs] ([TenantId], [Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_KeyFobAssignments_SaleLines_TenantId_SaleLineId] FOREIGN KEY ([TenantId], [SaleLineId]) REFERENCES [SaleLines] ([TenantId], [Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261203140000_KeyFobAssignments'
)
BEGIN
    CREATE INDEX [IX_DepositRefunds_TenantId_KeyFobAssignmentId] ON [DepositRefunds] ([TenantId], [KeyFobAssignmentId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261203140000_KeyFobAssignments'
)
BEGIN
    CREATE INDEX [IX_KeyFobAssignments_Fob_Id] ON [KeyFobAssignments] ([TenantId], [KeyFobId], [Id]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261203140000_KeyFobAssignments'
)
BEGIN
    CREATE INDEX [IX_KeyFobAssignments_Person_Status] ON [KeyFobAssignments] ([TenantId], [PersonUserId], [Status]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261203140000_KeyFobAssignments'
)
BEGIN
    CREATE INDEX [IX_KeyFobAssignments_TenantId_BranchId] ON [KeyFobAssignments] ([TenantId], [BranchId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261203140000_KeyFobAssignments'
)
BEGIN
    CREATE INDEX [IX_KeyFobAssignments_TenantId_SaleLineId] ON [KeyFobAssignments] ([TenantId], [SaleLineId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261203140000_KeyFobAssignments'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [UX_KeyFobAssignments_Person_Assigned] ON [KeyFobAssignments] ([PersonUserId]) WHERE [Status] = 2');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261203140000_KeyFobAssignments'
)
BEGIN
    ALTER TABLE [DepositRefunds] ADD CONSTRAINT [FK_DepositRefunds_KeyFobAssignments_TenantId_KeyFobAssignmentId] FOREIGN KEY ([TenantId], [KeyFobAssignmentId]) REFERENCES [KeyFobAssignments] ([TenantId], [Id]) ON DELETE NO ACTION;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261203140000_KeyFobAssignments'
)
BEGIN
    IF OBJECT_ID(N'[security].[TenantPolicy]', N'SP') IS NOT NULL
    EXEC(N'ALTER SECURITY POLICY [security].[TenantPolicy]
        ADD FILTER PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[KeyFobAssignments],
        ADD BLOCK PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[KeyFobAssignments]');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261203140000_KeyFobAssignments'
)
BEGIN
    EXEC sp_set_session_context N'IsPlatform', 1;

    INSERT dbo.KeyFobAssignments (
        TenantId, KeyFobId, BranchId, PersonUserId, SaleLineId,
        [Status], DepositAmount, DepositRefunded, DepositForfeited, DepositClosed,
        IsComplimentary, ComplimentaryReason, AssignedAt, ReturnedAt)
    SELECT
        f.TenantId, f.Id, f.BranchId, f.PersonUserId, f.SaleLineId,
        f.[Status], f.DepositAmount, f.DepositRefunded, f.DepositForfeited, f.DepositClosed,
        f.IsComplimentary, f.ComplimentaryReason, f.CreatedAt,
        CASE WHEN f.[Status] = 4 THEN COALESCE(f.UpdatedAt, f.CreatedAt) ELSE NULL END
    FROM dbo.KeyFobs f
    WHERE f.PersonUserId IS NOT NULL AND f.[Status] BETWEEN 2 AND 5
      AND NOT EXISTS (SELECT 1 FROM dbo.KeyFobAssignments a WHERE a.KeyFobId = f.Id AND a.PersonUserId = f.PersonUserId);

    UPDATE f
    SET f.CurrentAssignmentId = a.Id
    FROM dbo.KeyFobs f
    CROSS APPLY (
        SELECT TOP (1) a.Id
        FROM dbo.KeyFobAssignments a
        WHERE a.TenantId = f.TenantId AND a.KeyFobId = f.Id AND a.PersonUserId = f.PersonUserId
        ORDER BY a.Id DESC
    ) a
    WHERE f.CurrentAssignmentId IS NULL AND f.PersonUserId IS NOT NULL;

    UPDATE r
    SET r.KeyFobAssignmentId = a.Id
    FROM dbo.DepositRefunds r
    CROSS APPLY (
        SELECT TOP (1) a.Id
        FROM dbo.KeyFobAssignments a
        WHERE a.TenantId = r.TenantId AND a.KeyFobId = r.KeyFobId AND a.PersonUserId = r.PersonUserId
          AND (r.SaleLineId IS NULL OR a.SaleLineId = r.SaleLineId)
        ORDER BY a.Id DESC
    ) a
    WHERE r.KeyFobAssignmentId IS NULL;

    EXEC sp_set_session_context N'IsPlatform', NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261203140000_KeyFobAssignments'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261203140000_KeyFobAssignments', N'10.0.14');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261203140100_CloseDuplicateOpenFollowUps'
)
BEGIN
    EXEC sp_set_session_context N'IsPlatform', 1;

    DECLARE @closed TABLE (
        TenantId int NOT NULL,
        PersonUserId int NOT NULL,
        BranchId int NOT NULL,
        FollowUpId int NOT NULL
    );

    ;WITH ranked AS (
        SELECT f.Id, f.TenantId, f.PersonUserId, c.CurrentBranchId AS BranchId,
               ROW_NUMBER() OVER (
                   PARTITION BY f.PersonUserId, f.AssignedToUserId
                   ORDER BY f.StaffMade DESC, f.Id DESC) AS rn
        FROM dbo.FollowUps f
        JOIN dbo.FollowUpTypes t ON t.TenantId = f.TenantId AND t.Id = f.TypeId
        JOIN dbo.Customers c ON c.TenantId = f.TenantId AND c.UserId = f.PersonUserId
        WHERE f.[Status] = 1 AND t.MadeBy = 1 AND f.BySystem = 0
    )
    UPDATE f
    SET f.[Status] = 3,
        f.CloseReason = N'Duplicate closed by system',
        f.ClosedAt = SYSUTCDATETIME(),
        f.UpdatedAt = SYSUTCDATETIME()
    OUTPUT inserted.TenantId, inserted.PersonUserId, r.BranchId, inserted.Id
    INTO @closed (TenantId, PersonUserId, BranchId, FollowUpId)
    FROM dbo.FollowUps f
    JOIN ranked r ON r.Id = f.Id
    WHERE r.rn > 1
      AND f.[Status] = 1
      AND f.StaffMade = 0;

    INSERT dbo.PersonEvents (TenantId, PersonUserId, [Type], FromValue, Reason, Remark, ByUserId, At, BranchId)
    SELECT c.TenantId, c.PersonUserId, 33, CAST(COUNT(*) AS nvarchar(100)), N'Duplicate closed by system',
           CONCAT(N'System closed ', COUNT(*), N' follow-up', CASE WHEN COUNT(*) = 1 THEN N'' ELSE N's' END, N' · because duplicate closed by system'),
           NULL, SYSUTCDATETIME(), c.BranchId
    FROM @closed c
    GROUP BY c.TenantId, c.PersonUserId, c.BranchId;

    EXEC sp_set_session_context N'IsPlatform', NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261203140100_CloseDuplicateOpenFollowUps'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261203140100_CloseDuplicateOpenFollowUps', N'10.0.14');
END;

COMMIT;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261203140200_TrialEndedEarlyAt'
)
BEGIN
    ALTER TABLE [Trials] ADD [EndedEarlyAt] datetime2 NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261203140200_TrialEndedEarlyAt'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261203140200_TrialEndedEarlyAt', N'10.0.14');
END;

COMMIT;
GO

