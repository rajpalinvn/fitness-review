BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    DROP INDEX [IX_Sales_Customer] ON [Sales];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    DROP INDEX [IX_SaleLines_TenantId_SaleId] ON [SaleLines];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    DROP INDEX [IX_PtSessions_TenantId_SaleLineId] ON [PtSessions];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    DROP INDEX [IX_Payments_TenantId_SaleId] ON [Payments];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    DROP INDEX [IX_PaymentRows_TenantId_PaymentId] ON [PaymentRows];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    DROP INDEX [IX_PaymentAllocations_TenantId_PaymentId] ON [PaymentAllocations];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    DROP INDEX [IX_FollowUps_Person] ON [FollowUps];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    DROP INDEX [IX_FollowUps_Person_Open] ON [FollowUps];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    DROP INDEX [UX_Assessments_PersonNumber] ON [Assessments];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    CREATE TABLE [CustomerStats] (
        [UserId] int NOT NULL,
        [TenantId] int NOT NULL,
        [NextDueDate] date NULL,
        [NextDueTime] time NULL,
        [LastActivityAt] datetime2 NOT NULL DEFAULT (SYSUTCDATETIME()),
        [MembershipEnd] date NULL,
        [PtEnd] date NULL,
        [HasBalanceDue] bit NOT NULL,
        [HasPaidMembership] bit NOT NULL,
        [HasAssignedKeyFob] bit NOT NULL,
        [HasPendingIssue] bit NOT NULL,
        CONSTRAINT [PK_CustomerStats] PRIMARY KEY ([UserId]),
        CONSTRAINT [FK_CustomerStats_Customers_TenantId_UserId] FOREIGN KEY ([TenantId], [UserId]) REFERENCES [Customers] ([TenantId], [UserId]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    EXEC(N'CREATE INDEX [IX_Users_Tenant_Search] ON [Users] ([TenantId], [UserType], [FullName]) INCLUDE ([PhoneNumber], [Email], [NormalizedEmail], [IsActive]) WHERE [IsDeleted] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    CREATE INDEX [IX_Sales_Customer] ON [Sales] ([TenantId], [CustomerUserId]) INCLUDE ([Status], [BranchId], [SoldByUserId], [BalanceDue], [BalanceDueDate], [PaidAmount]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    CREATE INDEX [IX_SaleLines_Tenant_Sale_Type] ON [SaleLines] ([TenantId], [SaleId], [LineType]) INCLUDE ([EndDate], [StartDate], [Description], [PackageId], [SalesRepUserId], [TrainerUserId], [Sessions], [NetAmount], [PaidAmount], [GstRate]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    CREATE INDEX [IX_PtSessions_SaleLine] ON [PtSessions] ([TenantId], [SaleLineId]) INCLUDE ([Status], [PolicyVersion]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    CREATE INDEX [IX_Payments_Tenant_PaidAt] ON [Payments] ([TenantId], [PaidAt]) INCLUDE ([SaleId], [BranchId], [ReceivedByUserId], [ReceiptNo], [TotalAmount]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    CREATE INDEX [IX_Payments_Tenant_Sale_Id] ON [Payments] ([TenantId], [SaleId], [Id]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    CREATE INDEX [IX_PaymentRows_Tenant_Payment] ON [PaymentRows] ([TenantId], [PaymentId]) INCLUDE ([PaymentMethodId], [Amount], [Reference]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    CREATE INDEX [IX_PaymentAllocations_Tenant_Payment] ON [PaymentAllocations] ([TenantId], [PaymentId]) INCLUDE ([SaleLineId], [Amount]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    CREATE INDEX [IX_FollowUps_Person] ON [FollowUps] ([TenantId], [PersonUserId], [CreatedAt]) INCLUDE ([ClosedAt]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    EXEC(N'CREATE INDEX [IX_FollowUps_Person_Open] ON [FollowUps] ([TenantId], [PersonUserId], [DueDate], [DueTime]) INCLUDE ([TypeName]) WHERE [Status] = 1');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    CREATE INDEX [IX_DepositRefunds_Tenant_At] ON [DepositRefunds] ([TenantId], [RefundedAt]) INCLUDE ([BranchId], [PersonUserId], [PaymentMethodId], [RefundedByUserId], [SaleLineId], [RefundNo], [Reference], [Amount], [Forfeited], [Reason]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    CREATE INDEX [IX_Customers_Tenant_Type_Stage] ON [Customers] ([TenantId], [IsClient], [Stage], [CurrentBranchId]) INCLUDE ([OwnerUserId], [FfId], [ClientNo], [LeadSourceId], [Temperature], [UnassignedReason], [LostReasonId], [CreatedAt], [JoinedAt], [OwnerSince], [TransferredInAt], [TransferredFromBranchId], [TransferredByUserId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    CREATE UNIQUE INDEX [UX_Assessments_PersonNumber] ON [Assessments] ([TenantId], [PersonUserId], [Number] DESC) INCLUDE ([Status], [ClosedAt]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    CREATE UNIQUE INDEX [UX_CustomerStats_Tenant_User] ON [CustomerStats] ([TenantId], [UserId]) INCLUDE ([NextDueDate], [NextDueTime], [LastActivityAt], [MembershipEnd], [PtEnd], [HasBalanceDue], [HasPaidMembership], [HasAssignedKeyFob], [HasPendingIssue]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    IF OBJECT_ID(N'[security].[TenantPolicy]', N'SP') IS NOT NULL
    EXEC(N'ALTER SECURITY POLICY [security].[TenantPolicy]
        ADD FILTER PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[CustomerStats],
        ADD BLOCK PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[CustomerStats]');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    CREATE OR ALTER PROCEDURE dbo.usp_RebuildCustomerStats
        @TenantId int = NULL
    AS
    BEGIN
        SET NOCOUNT ON;
        DECLARE @PrevPlatform sql_variant = SESSION_CONTEXT(N'IsPlatform');
        DECLARE @StartedTran bit = 0;

        IF COALESCE(TRY_CAST(@PrevPlatform AS bit), 0) <> 1
            EXEC sp_set_session_context N'IsPlatform', 1;

        BEGIN TRY
            IF @@TRANCOUNT = 0
            BEGIN
                BEGIN TRANSACTION;
                SET @StartedTran = 1;
            END;

            SELECT c.UserId, c.TenantId,
                   nf.DueDate AS NextDueDate,
                   nf.DueTime AS NextDueTime,
                   COALESCE((
                       SELECT MAX(v) FROM (VALUES
                           ((SELECT MAX(e.[At]) FROM dbo.PersonEvents e WHERE e.TenantId = c.TenantId AND e.PersonUserId = c.UserId)),
                           ((SELECT MAX(x.[At]) FROM dbo.FollowUps f2 CROSS APPLY (VALUES (f2.CreatedAt), (f2.ClosedAt)) x([At]) WHERE f2.TenantId = c.TenantId AND f2.PersonUserId = c.UserId)),
                           (c.CreatedAt)
                       ) m(v)), c.CreatedAt) AS LastActivityAt,
                   (SELECT MAX(l.EndDate) FROM dbo.Sales s JOIN dbo.SaleLines l ON l.TenantId = s.TenantId AND l.SaleId = s.Id AND l.LineType = 1 WHERE s.TenantId = c.TenantId AND s.CustomerUserId = c.UserId AND s.Status <> 3) AS MembershipEnd,
                   (SELECT MAX(l.EndDate) FROM dbo.Sales s JOIN dbo.SaleLines l ON l.TenantId = s.TenantId AND l.SaleId = s.Id AND l.LineType = 6 WHERE s.TenantId = c.TenantId AND s.CustomerUserId = c.UserId AND s.Status <> 3) AS PtEnd,
                   CASE WHEN EXISTS (SELECT 1 FROM dbo.Sales s WHERE s.TenantId = c.TenantId AND s.CustomerUserId = c.UserId AND s.Status <> 3 AND s.BalanceDue > 0) THEN CAST(1 AS bit) ELSE CAST(0 AS bit) END AS HasBalanceDue,
                   CASE WHEN EXISTS (SELECT 1 FROM dbo.Sales s JOIN dbo.SaleLines l ON l.TenantId = s.TenantId AND l.SaleId = s.Id AND l.LineType = 1 WHERE s.TenantId = c.TenantId AND s.CustomerUserId = c.UserId AND s.Status <> 3 AND s.PaidAmount > 0) THEN CAST(1 AS bit) ELSE CAST(0 AS bit) END AS HasPaidMembership,
                   CASE WHEN EXISTS (SELECT 1 FROM dbo.KeyFobs kf WHERE kf.TenantId = c.TenantId AND kf.PersonUserId = c.UserId AND kf.Status = 2) THEN CAST(1 AS bit) ELSE CAST(0 AS bit) END AS HasAssignedKeyFob,
                   CASE WHEN EXISTS (SELECT 1 FROM dbo.SaleFreeItems sfi WHERE sfi.TenantId = c.TenantId AND sfi.PersonUserId = c.UserId AND sfi.Status = 1) THEN CAST(1 AS bit) ELSE CAST(0 AS bit) END AS HasPendingIssue
            INTO #Stats
            FROM dbo.Customers c
            OUTER APPLY (
                SELECT TOP (1) f.DueDate, f.DueTime
                FROM dbo.FollowUps f
                WHERE f.TenantId = c.TenantId AND f.PersonUserId = c.UserId AND f.Status = 1
                ORDER BY f.DueDate, CASE WHEN f.DueTime IS NULL THEN 1 ELSE 0 END, f.DueTime, f.Id
            ) nf
            WHERE (@TenantId IS NULL OR c.TenantId = @TenantId);

            DELETE cs
            FROM dbo.CustomerStats cs
            WHERE (@TenantId IS NULL OR cs.TenantId = @TenantId)
              AND NOT EXISTS (SELECT 1 FROM #Stats s WHERE s.TenantId = cs.TenantId AND s.UserId = cs.UserId);

            UPDATE cs
            SET NextDueDate = s.NextDueDate,
                NextDueTime = s.NextDueTime,
                LastActivityAt = s.LastActivityAt,
                MembershipEnd = s.MembershipEnd,
                PtEnd = s.PtEnd,
                HasBalanceDue = s.HasBalanceDue,
                HasPaidMembership = s.HasPaidMembership,
                HasAssignedKeyFob = s.HasAssignedKeyFob,
                HasPendingIssue = s.HasPendingIssue
            FROM dbo.CustomerStats cs
            JOIN #Stats s ON s.TenantId = cs.TenantId AND s.UserId = cs.UserId;

            INSERT INTO dbo.CustomerStats (
                UserId, TenantId, NextDueDate, NextDueTime, LastActivityAt,
                MembershipEnd, PtEnd, HasBalanceDue, HasPaidMembership, HasAssignedKeyFob, HasPendingIssue
            )
            SELECT s.UserId, s.TenantId, s.NextDueDate, s.NextDueTime, s.LastActivityAt,
                   s.MembershipEnd, s.PtEnd, s.HasBalanceDue, s.HasPaidMembership, s.HasAssignedKeyFob, s.HasPendingIssue
            FROM #Stats s
            WHERE NOT EXISTS (SELECT 1 FROM dbo.CustomerStats cs WHERE cs.UserId = s.UserId);

            DROP TABLE #Stats;

            IF @StartedTran = 1
                COMMIT TRANSACTION;
        END TRY
        BEGIN CATCH
            IF @StartedTran = 1 AND XACT_STATE() <> 0
                ROLLBACK TRANSACTION;
            EXEC sp_set_session_context N'IsPlatform', @PrevPlatform;
            THROW;
        END CATCH;

        EXEC sp_set_session_context N'IsPlatform', @PrevPlatform;
    END;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    CREATE OR ALTER PROCEDURE dbo.usp_SetCustomerStatsTriggers
        @Enabled bit
    AS
    BEGIN
        SET NOCOUNT ON;
        DECLARE @Verb nvarchar(10) = CASE WHEN @Enabled = 1 THEN N'ENABLE' ELSE N'DISABLE' END;
        DECLARE @Sql nvarchar(max) =
            @Verb + N' TRIGGER dbo.TR_Customers_StatsInit ON dbo.Customers;' +
            @Verb + N' TRIGGER dbo.TR_PersonEvents_CustomerCache ON dbo.PersonEvents;' +
            @Verb + N' TRIGGER dbo.TR_FollowUps_CustomerCache ON dbo.FollowUps;' +
            @Verb + N' TRIGGER dbo.TR_Sales_CustomerCache ON dbo.Sales;' +
            @Verb + N' TRIGGER dbo.TR_SaleLines_CustomerCache ON dbo.SaleLines;' +
            @Verb + N' TRIGGER dbo.TR_KeyFobs_CustomerCache ON dbo.KeyFobs;' +
            @Verb + N' TRIGGER dbo.TR_SaleFreeItems_CustomerCache ON dbo.SaleFreeItems;';
        EXEC sp_executesql @Sql;
    END;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    EXEC dbo.usp_RebuildCustomerStats;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    CREATE OR ALTER TRIGGER dbo.TR_Customers_StatsInit
    ON dbo.Customers
    AFTER INSERT
    AS
    BEGIN
        SET NOCOUNT ON;
        IF COALESCE(TRY_CAST(SESSION_CONTEXT(N'SkipCustomerStats') AS bit), 0) = 1 RETURN;
        INSERT INTO dbo.CustomerStats (UserId, TenantId, LastActivityAt, HasBalanceDue, HasPaidMembership, HasAssignedKeyFob, HasPendingIssue)
        SELECT i.UserId, i.TenantId, i.CreatedAt, 0, 0, 0, 0
        FROM inserted i
        WHERE NOT EXISTS (SELECT 1 FROM dbo.CustomerStats cs WHERE cs.UserId = i.UserId);
    END;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    CREATE OR ALTER TRIGGER dbo.TR_PersonEvents_CustomerCache
    ON dbo.PersonEvents
    AFTER INSERT
    AS
    BEGIN
        SET NOCOUNT ON;
        IF COALESCE(TRY_CAST(SESSION_CONTEXT(N'SkipCustomerStats') AS bit), 0) = 1 RETURN;
        UPDATE cs
        SET LastActivityAt = CASE WHEN s.MaxAt > cs.LastActivityAt THEN s.MaxAt ELSE cs.LastActivityAt END
        FROM dbo.CustomerStats cs
        JOIN (
            SELECT TenantId, PersonUserId, MAX([At]) AS MaxAt
            FROM inserted
            GROUP BY TenantId, PersonUserId
        ) s ON s.TenantId = cs.TenantId AND s.PersonUserId = cs.UserId;
    END;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    CREATE OR ALTER TRIGGER dbo.TR_FollowUps_CustomerCache
    ON dbo.FollowUps
    AFTER INSERT, UPDATE, DELETE
    AS
    BEGIN
        SET NOCOUNT ON;
        IF COALESCE(TRY_CAST(SESSION_CONTEXT(N'SkipCustomerStats') AS bit), 0) = 1 RETURN;
        ;WITH Affected AS (
            SELECT TenantId, PersonUserId FROM inserted
            UNION
            SELECT TenantId, PersonUserId FROM deleted
        )
        UPDATE cs
        SET NextDueDate = nf.DueDate,
            NextDueTime = nf.DueTime,
            LastActivityAt = COALESCE((
                SELECT MAX(v) FROM (VALUES
                    ((SELECT MAX(e.[At]) FROM dbo.PersonEvents e WHERE e.TenantId = c.TenantId AND e.PersonUserId = c.UserId)),
                    ((SELECT MAX(x.[At]) FROM dbo.FollowUps f2 CROSS APPLY (VALUES (f2.CreatedAt), (f2.ClosedAt)) x([At]) WHERE f2.TenantId = c.TenantId AND f2.PersonUserId = c.UserId)),
                    (c.CreatedAt)
                ) m(v)), c.CreatedAt)
        FROM dbo.CustomerStats cs
        JOIN dbo.Customers c ON c.TenantId = cs.TenantId AND c.UserId = cs.UserId
        JOIN Affected a ON a.TenantId = cs.TenantId AND a.PersonUserId = cs.UserId
        OUTER APPLY (
            SELECT TOP (1) f.DueDate, f.DueTime
            FROM dbo.FollowUps f
            WHERE f.TenantId = cs.TenantId AND f.PersonUserId = cs.UserId AND f.Status = 1
            ORDER BY f.DueDate, CASE WHEN f.DueTime IS NULL THEN 1 ELSE 0 END, f.DueTime, f.Id
        ) nf;
    END;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    CREATE OR ALTER TRIGGER dbo.TR_Sales_CustomerCache
    ON dbo.Sales
    AFTER INSERT, UPDATE, DELETE
    AS
    BEGIN
        SET NOCOUNT ON;
        IF COALESCE(TRY_CAST(SESSION_CONTEXT(N'SkipCustomerStats') AS bit), 0) = 1 RETURN;
        ;WITH Affected AS (
            SELECT TenantId, CustomerUserId FROM inserted
            UNION
            SELECT TenantId, CustomerUserId FROM deleted
        )
        UPDATE cs
        SET MembershipEnd = (SELECT MAX(l.EndDate) FROM dbo.Sales s JOIN dbo.SaleLines l ON l.TenantId = s.TenantId AND l.SaleId = s.Id AND l.LineType = 1 WHERE s.TenantId = cs.TenantId AND s.CustomerUserId = cs.UserId AND s.Status <> 3),
            PtEnd = (SELECT MAX(l.EndDate) FROM dbo.Sales s JOIN dbo.SaleLines l ON l.TenantId = s.TenantId AND l.SaleId = s.Id AND l.LineType = 6 WHERE s.TenantId = cs.TenantId AND s.CustomerUserId = cs.UserId AND s.Status <> 3),
            HasBalanceDue = CASE WHEN EXISTS (SELECT 1 FROM dbo.Sales s WHERE s.TenantId = cs.TenantId AND s.CustomerUserId = cs.UserId AND s.Status <> 3 AND s.BalanceDue > 0) THEN CAST(1 AS bit) ELSE CAST(0 AS bit) END,
            HasPaidMembership = CASE WHEN EXISTS (SELECT 1 FROM dbo.Sales s JOIN dbo.SaleLines l ON l.TenantId = s.TenantId AND l.SaleId = s.Id AND l.LineType = 1 WHERE s.TenantId = cs.TenantId AND s.CustomerUserId = cs.UserId AND s.Status <> 3 AND s.PaidAmount > 0) THEN CAST(1 AS bit) ELSE CAST(0 AS bit) END
        FROM dbo.CustomerStats cs
        JOIN Affected a ON a.TenantId = cs.TenantId AND a.CustomerUserId = cs.UserId;
    END;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    CREATE OR ALTER TRIGGER dbo.TR_SaleLines_CustomerCache
    ON dbo.SaleLines
    AFTER INSERT, UPDATE, DELETE
    AS
    BEGIN
        SET NOCOUNT ON;
        IF COALESCE(TRY_CAST(SESSION_CONTEXT(N'SkipCustomerStats') AS bit), 0) = 1 RETURN;
        ;WITH LineSales AS (
            SELECT TenantId, SaleId FROM inserted
            UNION
            SELECT TenantId, SaleId FROM deleted
        ),
        Affected AS (
            SELECT DISTINCT s.TenantId, s.CustomerUserId
            FROM dbo.Sales s
            JOIN LineSales ls ON ls.TenantId = s.TenantId AND ls.SaleId = s.Id
        )
        UPDATE cs
        SET MembershipEnd = (SELECT MAX(l.EndDate) FROM dbo.Sales s JOIN dbo.SaleLines l ON l.TenantId = s.TenantId AND l.SaleId = s.Id AND l.LineType = 1 WHERE s.TenantId = cs.TenantId AND s.CustomerUserId = cs.UserId AND s.Status <> 3),
            PtEnd = (SELECT MAX(l.EndDate) FROM dbo.Sales s JOIN dbo.SaleLines l ON l.TenantId = s.TenantId AND l.SaleId = s.Id AND l.LineType = 6 WHERE s.TenantId = cs.TenantId AND s.CustomerUserId = cs.UserId AND s.Status <> 3),
            HasPaidMembership = CASE WHEN EXISTS (SELECT 1 FROM dbo.Sales s JOIN dbo.SaleLines l ON l.TenantId = s.TenantId AND l.SaleId = s.Id AND l.LineType = 1 WHERE s.TenantId = cs.TenantId AND s.CustomerUserId = cs.UserId AND s.Status <> 3 AND s.PaidAmount > 0) THEN CAST(1 AS bit) ELSE CAST(0 AS bit) END
        FROM dbo.CustomerStats cs
        JOIN Affected a ON a.TenantId = cs.TenantId AND a.CustomerUserId = cs.UserId;
    END;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    CREATE OR ALTER TRIGGER dbo.TR_KeyFobs_CustomerCache
    ON dbo.KeyFobs
    AFTER INSERT, UPDATE, DELETE
    AS
    BEGIN
        SET NOCOUNT ON;
        IF COALESCE(TRY_CAST(SESSION_CONTEXT(N'SkipCustomerStats') AS bit), 0) = 1 RETURN;
        ;WITH Affected AS (
            SELECT TenantId, PersonUserId FROM inserted WHERE PersonUserId IS NOT NULL
            UNION
            SELECT TenantId, PersonUserId FROM deleted WHERE PersonUserId IS NOT NULL
        )
        UPDATE cs
        SET HasAssignedKeyFob = CASE WHEN EXISTS (SELECT 1 FROM dbo.KeyFobs kf WHERE kf.TenantId = cs.TenantId AND kf.PersonUserId = cs.UserId AND kf.Status = 2) THEN CAST(1 AS bit) ELSE CAST(0 AS bit) END
        FROM dbo.CustomerStats cs
        JOIN Affected a ON a.TenantId = cs.TenantId AND a.PersonUserId = cs.UserId;
    END;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    CREATE OR ALTER TRIGGER dbo.TR_SaleFreeItems_CustomerCache
    ON dbo.SaleFreeItems
    AFTER INSERT, UPDATE, DELETE
    AS
    BEGIN
        SET NOCOUNT ON;
        IF COALESCE(TRY_CAST(SESSION_CONTEXT(N'SkipCustomerStats') AS bit), 0) = 1 RETURN;
        ;WITH Affected AS (
            SELECT TenantId, PersonUserId FROM inserted
            UNION
            SELECT TenantId, PersonUserId FROM deleted
        )
        UPDATE cs
        SET HasPendingIssue = CASE WHEN EXISTS (SELECT 1 FROM dbo.SaleFreeItems sfi WHERE sfi.TenantId = cs.TenantId AND sfi.PersonUserId = cs.UserId AND sfi.Status = 1) THEN CAST(1 AS bit) ELSE CAST(0 AS bit) END
        FROM dbo.CustomerStats cs
        JOIN Affected a ON a.TenantId = cs.TenantId AND a.PersonUserId = cs.UserId;
    END;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209120000_PerformanceIndexes'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261209120000_PerformanceIndexes', N'10.0.14');
END;

COMMIT;
GO

