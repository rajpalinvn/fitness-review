# Teammate report: Home branch rule, 8b / 8d rework (2026-11-23)

## What merged

- Merged `teammate/home-branch-rule` into `integration` as merge commit **7b3c8bd (progress note b029126)**. `integration` is pushed and the branch is deleted.

## The rule

A client's home branch is the branch of the membership running now.

- **When it moves:** a later membership sold at another branch moves the home branch AND the owner (its seller) on the day it starts.
  - The nightly job "Home branch follows membership" does this, in `LeadService.FollowRunningMembershipsAsync`.
  - A sale whose membership starts today applies it at once.
- **What doesn't move it:** PT never does. A Premium PT's membership line counts as a membership.
- **On a move:**
  - the timeline gets BranchMoved ("Home branch follows the membership …") and OwnerChanged (reason `HomeBranch`);
  - the old owner and the old branch's managers (`leads.assign`, branch scope) get the new notice `lead.homeBranchMoved`;
  - sales, receipts and incentives stay with the branch that made them.

## Cross-branch lead convert (8b rework)

- The sale is at my branch, as before.
- Now the home branch and owner become my branch and me **at once**, with no approval.
- The old owner and their CM are told, and all open follow-ups close ("Client converted").
- A running trial ends or is adjusted as usual.
- The Convert summary shows "You · the lead moves to <branch>".

## Another branch's client (8b rework)

- **The card:** "Sell here" (`POST /clients/{id}/sell-here`, with query and remark) adds my "Visit planned" follow-up. That puts the client in my list with the Cross-branch tag, and the profile opens Renew.
- **What I can sell at MY branch** (my packages, receipts and trainers), with `sales.sellCrossBranch` and no approval:
  - **a membership:**
    - while the client is active, the next one starts after the current end;
    - when renewal is due or the membership has expired, it works as Renew;
  - **PT:** needs an active membership.
- **Branch choice:** Renew and Buy PT take `atBranchId` when I work in more than one branch. A picker shows in the Renew and Buy PT screens.
- **Who is told:** the home branch (owner and CM) gets `lead.crossBranchWork`: "X (Golf Course) sold a membership (…) from <date> to <name>".
- **Until the home branch changes:** the client stays in my list with the tag while my sale, follow-up or trial runs, as in 8c. A balance's "Payment expected" follow-up goes to me, the seller.

## 8d trimmed

- "Ask to own" is now for **leads with no sale** only, and my branch's CM or RM approves.
  - A client is refused: "A client's home branch follows their running membership."
  - A lead with a sale (for example a paid trial) is refused.
- Removed:
  - the client transfer on approval;
  - two-branch approval;
  - the approver picking a PT trainer.
- The Review dialog lost its trainer field.
- The client profile no longer offers "Ask to own".

## Decided by me (please check)

1. **The old owner's open follow-ups when the home branch moves (nightly or renew):** they close "Home branch moved", except "Payment expected". A balance on the old branch's sale stays with it.
2. **The owner after a move is the sale's `SoldBy`,** not the line's sales rep.
3. **The membership-starts-today check runs after every Renew and Premium PT sale,** including home-branch ones, where it changes nothing.
4. **"Sell here" for a client opens Renew.** For PT, use Back, then Buy PT.
5. **Cross-branch PT direct:** `sales.sellPTDirect` is CEO-only in the default grid, and the CEO is never cross-branch. So by default a cross-branch PT sale needs a PT quote.

## Tests

- **.NET: 434/434** on run 2. Run 1 had one failure: `SellHereTests` still asserted the old "owner stays" rule, and that test was updated.
- **New `Leads/HomeBranchTests`:**
  - a cross convert moves home and owner at once; the old owner's follow-up is closed; the old owner and CM A are notified;
  - a client of A:
    - refused "Ask to own";
    - the card offers Sell here;
    - Sell here puts them in SE B's list;
    - Renew in advance sells at B, while home and owner stay A and CM A is told;
    - the nightly job does nothing the day before the start, moves them on the start day (only once), and notifies the old owner;
    - the old sale stays at A.
- **Updated:** `OwnerChangeTests` (the client and PT tests removed), `CrossBranchActionsTests`, `CrossBranchListTests`, `SellHereTests`.
- **Playwright: 63/63.** `sell-here.spec.ts` now expects "the lead moves to Golf Course", and the client in Golf Course owned by Priya Rao.

## Migration on the shared DB

- **Backup first:** `FitnessLabs_Dev_before_home_branch_rule.bak` (COPY_ONLY, CHECKSUM, INIT).
- **Applied:** `20261123190000_HomeBranchRule`. It cancels any open owner-change request on a client (in a platform session), then drops `OwnerChangeRequests.NeedsBothBranches`, `OwnerChangeRequests.NewTrainerUserId` and `TrainerChanges.OwnerChangeRequestId`.
- **Checked after applying:** 0 of the dropped columns are left, and there are 0 open client requests.

```sql
BEGIN TRANSACTION;
EXEC sp_set_session_context N'IsPlatform', 1;
UPDATE r SET r.Status = 4, r.DecidedAt = SYSUTCDATETIME(), r.DecisionRemark = N'Cancelled: a client''s home branch follows the membership'
FROM dbo.OwnerChangeRequests r
JOIN dbo.Customers c ON c.TenantId = r.TenantId AND c.UserId = r.PersonUserId
WHERE r.Status = 1 AND c.IsClient = 1;
EXEC sp_set_session_context N'IsPlatform', NULL;

ALTER TABLE [OwnerChangeRequests] DROP CONSTRAINT [FK_OwnerChangeRequests_Users_NewTrainerUserId];

ALTER TABLE [TrainerChanges] DROP CONSTRAINT [FK_TrainerChanges_OwnerChangeRequests_OwnerChangeRequestId];

DROP INDEX [IX_TrainerChanges_OwnerChangeRequestId] ON [TrainerChanges];

DROP INDEX [IX_OwnerChangeRequests_NewTrainerUserId] ON [OwnerChangeRequests];

DECLARE @var nvarchar(max);
SELECT @var = QUOTENAME([d].[name])
FROM [sys].[default_constraints] [d]
INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
WHERE ([d].[parent_object_id] = OBJECT_ID(N'[TrainerChanges]') AND [c].[name] = N'OwnerChangeRequestId');
IF @var IS NOT NULL EXEC(N'ALTER TABLE [TrainerChanges] DROP CONSTRAINT ' + @var + ';');
ALTER TABLE [TrainerChanges] DROP COLUMN [OwnerChangeRequestId];

DECLARE @var1 nvarchar(max);
SELECT @var1 = QUOTENAME([d].[name])
FROM [sys].[default_constraints] [d]
INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
WHERE ([d].[parent_object_id] = OBJECT_ID(N'[OwnerChangeRequests]') AND [c].[name] = N'NeedsBothBranches');
IF @var1 IS NOT NULL EXEC(N'ALTER TABLE [OwnerChangeRequests] DROP CONSTRAINT ' + @var1 + ';');
ALTER TABLE [OwnerChangeRequests] DROP COLUMN [NeedsBothBranches];

DECLARE @var2 nvarchar(max);
SELECT @var2 = QUOTENAME([d].[name])
FROM [sys].[default_constraints] [d]
INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
WHERE ([d].[parent_object_id] = OBJECT_ID(N'[OwnerChangeRequests]') AND [c].[name] = N'NewTrainerUserId');
IF @var2 IS NOT NULL EXEC(N'ALTER TABLE [OwnerChangeRequests] DROP CONSTRAINT ' + @var2 + ';');
ALTER TABLE [OwnerChangeRequests] DROP COLUMN [NewTrainerUserId];

INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
VALUES (N'20261123190000_HomeBranchRule', N'10.0.14');

COMMIT;
GO
```
