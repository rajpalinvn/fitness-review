BEGIN TRANSACTION;
ALTER TABLE [Assessments] ADD CONSTRAINT [AK_Assessments_TenantId_Id] UNIQUE ([TenantId], [Id]);

CREATE TABLE [FitnessForms] (
    [Id] int NOT NULL IDENTITY,
    [TenantId] int NOT NULL,
    [AssessmentId] int NOT NULL,
    [PersonUserId] int NOT NULL,
    [Goals] int NOT NULL,
    [HeightCm] decimal(5,1) NOT NULL,
    [WeightKg] decimal(5,1) NOT NULL,
    [BodyFatPct] decimal(4,1) NULL,
    [WaistCm] decimal(5,1) NULL,
    [ChestCm] decimal(5,1) NULL,
    [HipsCm] decimal(5,1) NULL,
    [ArmsCm] decimal(5,1) NULL,
    [ThighsCm] decimal(5,1) NULL,
    [Health] int NOT NULL,
    [HealthOther] nvarchar(200) NULL,
    [Level] tinyint NOT NULL,
    [Routine] nvarchar(200) NULL,
    [Remark] nvarchar(500) NOT NULL,
    [SuggestedPackageId] int NULL,
    [FilledByUserId] int NOT NULL,
    [FilledAt] datetime2 NOT NULL,
    [CreatedAt] datetime2 NOT NULL,
    [CreatedBy] int NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] int NULL,
    [RowVersion] rowversion NOT NULL,
    CONSTRAINT [PK_FitnessForms] PRIMARY KEY ([Id]),
    CONSTRAINT [CK_FitnessForms_Body] CHECK ([HeightCm] > 0 AND [WeightKg] > 0),
    CONSTRAINT [CK_FitnessForms_Goals] CHECK ([Goals] > 0),
    CONSTRAINT [CK_FitnessForms_Health] CHECK ([Health] > 0),
    CONSTRAINT [CK_FitnessForms_Level] CHECK ([Level] BETWEEN 1 AND 3),
    CONSTRAINT [CK_FitnessForms_Remark] CHECK (LEN([Remark]) > 0),
    CONSTRAINT [FK_FitnessForms_Assessments_TenantId_AssessmentId] FOREIGN KEY ([TenantId], [AssessmentId]) REFERENCES [Assessments] ([TenantId], [Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_FitnessForms_Customers_TenantId_PersonUserId] FOREIGN KEY ([TenantId], [PersonUserId]) REFERENCES [Customers] ([TenantId], [UserId]) ON DELETE NO ACTION,
    CONSTRAINT [FK_FitnessForms_Packages_SuggestedPackageId] FOREIGN KEY ([SuggestedPackageId]) REFERENCES [Packages] ([Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_FitnessForms_Users_FilledByUserId] FOREIGN KEY ([FilledByUserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
);

CREATE INDEX [IX_FitnessForms_FilledByUserId] ON [FitnessForms] ([FilledByUserId]);

CREATE INDEX [IX_FitnessForms_Person] ON [FitnessForms] ([TenantId], [PersonUserId]);

CREATE INDEX [IX_FitnessForms_SuggestedPackageId] ON [FitnessForms] ([SuggestedPackageId]);

CREATE UNIQUE INDEX [UX_FitnessForms_Assessment] ON [FitnessForms] ([TenantId], [AssessmentId]) WHERE [TenantId] IS NOT NULL AND [AssessmentId] IS NOT NULL;

EXEC(N'ALTER SECURITY POLICY [security].[TenantPolicy]
    ADD FILTER PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[FitnessForms],
    ADD BLOCK PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[FitnessForms]');

INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
VALUES (N'20261203130000_FitnessForms', N'10.0.14');

COMMIT;
GO

