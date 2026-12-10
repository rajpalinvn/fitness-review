-- Part 3 data fixes on FitnessLabs_Dev (user 2026-12-04). Backup: FitnessLabs_Dev_before_part3_datafix.bak (COPY_ONLY, CHECKSUM).
SET XACT_ABORT ON; SET QUOTED_IDENTIFIER ON; SET ANSI_NULLS ON;
EXEC sp_set_session_context N'IsPlatform', 1;
BEGIN TRAN;

-- 1. Refund #1 (company 1, fob 65 TFG-001, Rs 300 refunded, Rs 200 kept) belongs to client user 608 (sale line 182), whose
--    holding was made before assignment rows existed. Add that missing assignment (returned, deposit closed) and link the refund.
DECLARE @assignedAt datetime2 = (SELECT [At] FROM dbo.PersonEvents WHERE Id = 1698 AND PersonUserId = 608);
DECLARE @returnedAt datetime2 = (SELECT [At] FROM dbo.PersonEvents WHERE Id = 1699 AND PersonUserId = 608);
IF EXISTS (SELECT 1 FROM dbo.DepositRefunds WHERE Id = 1 AND KeyFobId = 65 AND PersonUserId = 608 AND KeyFobAssignmentId IS NULL)
BEGIN
    INSERT dbo.KeyFobAssignments (TenantId, KeyFobId, BranchId, PersonUserId, SaleLineId, Status, DepositAmount, DepositRefunded,
        DepositForfeited, DepositClosed, IsComplimentary, ComplimentaryReason, AssignedAt, ReturnedAt)
    VALUES (1, 65, 1, 608, 182, 4, 500, 300, 200, 1, 0, NULL, @assignedAt, @returnedAt);
    UPDATE dbo.DepositRefunds SET KeyFobAssignmentId = SCOPE_IDENTITY() WHERE Id = 1;
END;
-- Assignment #12 (client user 620) got the Rs 200 "kept" from the fob totals; that client's Rs 500 was never refunded.
UPDATE dbo.KeyFobAssignments SET DepositForfeited = 0 WHERE Id = 12 AND PersonUserId = 620 AND DepositForfeited = 200 AND DepositRefunded = 0;

-- 2. Key fob item GST rate 18% (prices include GST: the price stays the bill amount). Sold lines keep their stored rate.
UPDATE dbo.Items SET GstRate = 18 WHERE Kind = 2 AND GstRate <> 18;

COMMIT;

SELECT r.Id, r.KeyFobAssignmentId, a.PersonUserId, a.SaleLineId, a.Status, a.DepositRefunded, a.DepositForfeited, a.DepositClosed
FROM dbo.DepositRefunds r LEFT JOIN dbo.KeyFobAssignments a ON a.Id = r.KeyFobAssignmentId WHERE r.Id = 1;
SELECT Id, TenantId, GstRate FROM dbo.Items WHERE Kind = 2;
SELECT Id, PersonUserId, DepositForfeited FROM dbo.KeyFobAssignments WHERE Id = 12;
EXEC sp_set_session_context N'IsPlatform', NULL;

