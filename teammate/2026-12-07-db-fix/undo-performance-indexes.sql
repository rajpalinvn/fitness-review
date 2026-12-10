-- Undo the early 20261204123904_PerformanceIndexes (HELIUM's working copy) on FitnessLabs_Dev.
-- It only changed indexes. This puts every index back exactly as integration's migrations make it.
SET XACT_ABORT ON; SET QUOTED_IDENTIFIER ON; SET ANSI_NULLS ON; SET NOCOUNT ON;
BEGIN TRAN;
-- Indexes it added: drop.
DROP INDEX IX_Users_Tenant_Search ON dbo.Users;
DROP INDEX IX_Customers_Tenant_Type_Stage ON dbo.Customers;
DROP INDEX IX_DepositRefunds_Tenant_At ON dbo.DepositRefunds;
DROP INDEX IX_Payments_Tenant_PaidAt ON dbo.Payments;
DROP INDEX IX_Payments_Tenant_Sale_Id ON dbo.Payments;
-- Indexes it renamed/widened: drop its version, create integration's.
DROP INDEX IX_Assessments_Person_Cover ON dbo.Assessments;
CREATE UNIQUE INDEX UX_Assessments_PersonNumber ON dbo.Assessments (TenantId, PersonUserId, Number);
DROP INDEX IX_PaymentAllocations_Tenant_Payment ON dbo.PaymentAllocations;
CREATE INDEX IX_PaymentAllocations_TenantId_PaymentId ON dbo.PaymentAllocations (TenantId, PaymentId);
DROP INDEX IX_PaymentRows_Tenant_Payment ON dbo.PaymentRows;
CREATE INDEX IX_PaymentRows_TenantId_PaymentId ON dbo.PaymentRows (TenantId, PaymentId);
CREATE INDEX IX_Payments_TenantId_SaleId ON dbo.Payments (TenantId, SaleId);
DROP INDEX IX_PtSessions_SaleLine ON dbo.PtSessions;
CREATE INDEX IX_PtSessions_TenantId_SaleLineId ON dbo.PtSessions (TenantId, SaleLineId);
DROP INDEX IX_SaleLines_Tenant_Sale_Type ON dbo.SaleLines;
CREATE INDEX IX_SaleLines_TenantId_SaleId ON dbo.SaleLines (TenantId, SaleId);
-- Same name, extra INCLUDE columns: rebuild without them.
CREATE INDEX IX_Sales_Customer ON dbo.Sales (TenantId, CustomerUserId) WITH (DROP_EXISTING = ON);
CREATE INDEX IX_FollowUps_Person ON dbo.FollowUps (TenantId, PersonUserId, CreatedAt) WITH (DROP_EXISTING = ON);
CREATE INDEX IX_FollowUps_Person_Open ON dbo.FollowUps (TenantId, PersonUserId, DueDate, DueTime) WHERE [Status] = 1 WITH (DROP_EXISTING = ON);
DELETE FROM dbo.__EFMigrationsHistory WHERE MigrationId = N'20261204123904_PerformanceIndexes';
COMMIT;
SELECT 'undo-perf done';
