# Teammate report: Stage 8d owner change by request and approval (2026-11-23)

## What merged

- Merged `teammate/8d-owner-change-requests` into `integration` as merge commit **e860a5c (progress note c5e2d77)**. `integration` is pushed and the branch is deleted.

## Changes (answers 9, 10, 12)

### The request

- **Endpoint:** `POST /api/v1/owner-change-requests/people/{id}`.
- **Cross-branch only.** In my own branch the request is refused with "the branch manager assigns the owner".
- **Who may ask:** anyone with `leads.crossBranchFollowUp`.
- **The new owner:** me by default. With `leads.assign` (CM, RM), a `leads.own` staff member of my branch, picked with the staff picker.
- **What it needs:**
  - a reason;
  - `query` (the exact value) when the person isn't already in my list;
  - only one open request per person (a unique index; a second one gets 409).
- **Two approvals or one:** a running membership, PT or paid line anywhere means both branches approve (`needsBothBranches`); otherwise only the new branch does.
- **Cancel:** the requester only, `POST /{id}/cancel`.
- **Reject:** `POST /{id}/reject` needs a reason. The requester may ask again with a new reason.
- **Expiry:** the nightly job cancels (Expired) an open request after `ownerChangeRequestExpiryDays` (7), and tells the requester: "…cancelled: no decision in 7 days. You can ask again."

### The approval

- **Approvers:** `leads.assign` covering the branch.
  - A lead: the new (requester's) branch approves.
  - Active anywhere: both branches approve.
  - The CEO approves both sides alone.
  - An RM covering both branches approves once for both.
- **Endpoint:** `POST /{id}/approve`. The last approval applies the old owner's open follow-ups choice: move, close and set one new follow-up, or keep (#99).
- **On full approval, owner AND branch move**, for leads and clients:
  - BranchMoved and OwnerChanged events appear in the timeline, and "Transferred in" is cleared.
  - Existing sales, receipts and incentives stay with the old branch.
  - **A running PT** whose trainer isn't a PT trainer of the new branch must get one. The new branch's approver picks it when approving; without it the approval is refused. The line's trainer changes, with a new **TrainerChanges** row (from, to, ChangedOn, who, request) for the session payout split later.

### Seeing it

- **Endpoints:**
  - `GET /api/v1/owner-change-requests`: the requests I may decide, or that I asked.
  - `GET /people/{id}`: the person's open request.
- **The view text:** "Owner change requested by X · waiting for <branch>", plus the expiry date, `needsTrainer`, and the old owner's open follow-up count.
- **Events:**
  - OwnerChangeRequested (28);
  - OwnerChangeDecided (29: Approved, Rejected, Cancelled or Expired);
  - TrainerChanged (30).
- **Notices:**
  - `lead.ownerChangeAsked` goes to the approvers;
  - `lead.ownerChangeDecided` goes to the requester, and on approval also to the old and new owner.
- **Web:**
  - "Ask to own" on the Cross-branch card and on a cross-branch profile;
  - a profile callout with Cancel / Review;
  - a Review dialog: Approve (follow-up choice, PT trainer) or Reject (reason);
  - a new Today section, "Owner change requests".

## Decided by me (please check)

1. **The trainer is picked by the new branch's leads.assign approver (CM / RM / CEO), not the MXM.** The MXM isn't an owner-change approver by default (no `leads.assign`). If the MXM should pick, it can become a separate step.
2. **The requester may also be the approver.** A CM asking for their own branch approves their own request, since "my branch's CM / RM approves".
3. **"Active anywhere"** = any non-cancelled sale line (membership, PT or paid trial) running today.
4. **The requested owner and branch are fixed when the request is made.** The approval doesn't re-pick them.

## Tests

- **.NET: 433/433, first run.** New `Leads/OwnerChangeTests` (4 tests):
  - **A lead:** the card offers it; reason, gate, self-only for an SE and same-branch refusal are checked; a duplicate gets 409; the SE and the old branch can't approve; CM B approves with Move → branch B, owner SE B, the follow-up moved, events 28 and 29, and the old owner loses access.
  - **Cancel, reject, again, expiry:** only the requester can cancel; reject needs a reason; asking again works; expiry happens at day 7, not 6, with the notice; the lead never moved.
  - **An active client with a running PT:** both branches approve. The new branch must pick a trainer of its own branch (none, or branch A's, is refused). After branch A approves: the client is in branch B with owner SE B, the PT line's trainer is branch B's, there is one TrainerChanges row (A to B, today), and all sales stay at branch A.
  - **The CEO** approves both sides alone.
- **Playwright: full suite 63/63, first run.** New `owner-change.spec.ts`: SE asks from the Cross-branch card (reason required) → the CM reviews in Today and approves → the lead is in Golf Course, owned by the SE.

## Migration on the shared DB

- **Backup first:** `FitnessLabs_Dev_before_owner_change_requests.bak` (COPY_ONLY, CHECKSUM, INIT).
- **Applied:** `20261123150000_OwnerChangeRequests`.
- **Checked after applying:**
  - RLS FILTER and BLOCK on all three tables;
  - `UX_OwnerChangeRequests_OpenPerPerson` exists;
  - 6 check constraints exist.

```sql
BEGIN TRANSACTION;
CREATE TABLE [OwnerChangeRequests] (
    [Id] int NOT NULL IDENTITY,
    [TenantId] int NOT NULL,
    [PersonUserId] int NOT NULL,
    [RequestedByUserId] int NOT NULL,
    [ToOwnerUserId] int NOT NULL,
    [ToBranchId] int NOT NULL,
    [FromBranchId] int NOT NULL,
    [FromOwnerUserId] int NULL,
    [Reason] nvarchar(500) NOT NULL,
    [NeedsBothBranches] bit NOT NULL,
    [Status] tinyint NOT NULL,
    [NewTrainerUserId] int NULL,
    [RequestedAt] datetime2 NOT NULL,
    [DecidedAt] datetime2 NULL,
    [DecidedByUserId] int NULL,
    [DecisionRemark] nvarchar(500) NULL,
    [CreatedAt] datetime2 NOT NULL,
    [CreatedBy] int NULL,
    [UpdatedAt] datetime2 NULL,
    [UpdatedBy] int NULL,
    [RowVersion] rowversion NOT NULL,
    CONSTRAINT [PK_OwnerChangeRequests] PRIMARY KEY ([Id]),
    CONSTRAINT [CK_OwnerChangeRequests_Branches] CHECK ([ToBranchId] <> [FromBranchId]),
    CONSTRAINT [CK_OwnerChangeRequests_Decided] CHECK (([Status] = 1 AND [DecidedAt] IS NULL) OR ([Status] > 1 AND [DecidedAt] IS NOT NULL)),
    CONSTRAINT [CK_OwnerChangeRequests_Reason] CHECK (LEN([Reason]) > 0),
    CONSTRAINT [CK_OwnerChangeRequests_Rejected] CHECK ([Status] <> 3 OR LEN([DecisionRemark]) > 0),
    CONSTRAINT [CK_OwnerChangeRequests_Status] CHECK ([Status] BETWEEN 1 AND 5),
    CONSTRAINT [FK_OwnerChangeRequests_Branches_TenantId_FromBranchId] FOREIGN KEY ([TenantId], [FromBranchId]) REFERENCES [Branches] ([TenantId], [Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_OwnerChangeRequests_Branches_TenantId_ToBranchId] FOREIGN KEY ([TenantId], [ToBranchId]) REFERENCES [Branches] ([TenantId], [Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_OwnerChangeRequests_Customers_TenantId_PersonUserId] FOREIGN KEY ([TenantId], [PersonUserId]) REFERENCES [Customers] ([TenantId], [UserId]) ON DELETE NO ACTION,
    CONSTRAINT [FK_OwnerChangeRequests_Users_DecidedByUserId] FOREIGN KEY ([DecidedByUserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_OwnerChangeRequests_Users_FromOwnerUserId] FOREIGN KEY ([FromOwnerUserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_OwnerChangeRequests_Users_NewTrainerUserId] FOREIGN KEY ([NewTrainerUserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_OwnerChangeRequests_Users_RequestedByUserId] FOREIGN KEY ([RequestedByUserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_OwnerChangeRequests_Users_ToOwnerUserId] FOREIGN KEY ([ToOwnerUserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
);

CREATE TABLE [OwnerChangeApprovals] (
    [Id] int NOT NULL IDENTITY,
    [TenantId] int NOT NULL,
    [RequestId] int NOT NULL,
    [BranchId] int NOT NULL,
    [ApprovedByUserId] int NOT NULL,
    [ApprovedAt] datetime2 NOT NULL,
    CONSTRAINT [PK_OwnerChangeApprovals] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_OwnerChangeApprovals_Branches_TenantId_BranchId] FOREIGN KEY ([TenantId], [BranchId]) REFERENCES [Branches] ([TenantId], [Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_OwnerChangeApprovals_OwnerChangeRequests_RequestId] FOREIGN KEY ([RequestId]) REFERENCES [OwnerChangeRequests] ([Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_OwnerChangeApprovals_Users_ApprovedByUserId] FOREIGN KEY ([ApprovedByUserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
);

CREATE TABLE [TrainerChanges] (
    [Id] int NOT NULL IDENTITY,
    [TenantId] int NOT NULL,
    [SaleLineId] int NOT NULL,
    [FromTrainerUserId] int NOT NULL,
    [ToTrainerUserId] int NOT NULL,
    [ChangedOn] date NOT NULL,
    [ChangedByUserId] int NOT NULL,
    [OwnerChangeRequestId] int NULL,
    [CreatedAt] datetime2 NOT NULL DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT [PK_TrainerChanges] PRIMARY KEY ([Id]),
    CONSTRAINT [CK_TrainerChanges_Different] CHECK ([FromTrainerUserId] <> [ToTrainerUserId]),
    CONSTRAINT [FK_TrainerChanges_OwnerChangeRequests_OwnerChangeRequestId] FOREIGN KEY ([OwnerChangeRequestId]) REFERENCES [OwnerChangeRequests] ([Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_TrainerChanges_SaleLines_SaleLineId] FOREIGN KEY ([SaleLineId]) REFERENCES [SaleLines] ([Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_TrainerChanges_Users_ChangedByUserId] FOREIGN KEY ([ChangedByUserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_TrainerChanges_Users_FromTrainerUserId] FOREIGN KEY ([FromTrainerUserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_TrainerChanges_Users_ToTrainerUserId] FOREIGN KEY ([ToTrainerUserId]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
);

CREATE INDEX [IX_OwnerChangeApprovals_ApprovedByUserId] ON [OwnerChangeApprovals] ([ApprovedByUserId]);

CREATE UNIQUE INDEX [IX_OwnerChangeApprovals_RequestId_BranchId] ON [OwnerChangeApprovals] ([RequestId], [BranchId]);

CREATE INDEX [IX_OwnerChangeApprovals_TenantId_BranchId] ON [OwnerChangeApprovals] ([TenantId], [BranchId]);

CREATE INDEX [IX_OwnerChangeRequests_DecidedByUserId] ON [OwnerChangeRequests] ([DecidedByUserId]);

CREATE INDEX [IX_OwnerChangeRequests_FromOwnerUserId] ON [OwnerChangeRequests] ([FromOwnerUserId]);

CREATE INDEX [IX_OwnerChangeRequests_NewTrainerUserId] ON [OwnerChangeRequests] ([NewTrainerUserId]);

CREATE INDEX [IX_OwnerChangeRequests_RequestedByUserId] ON [OwnerChangeRequests] ([RequestedByUserId]);

CREATE INDEX [IX_OwnerChangeRequests_TenantId_FromBranchId] ON [OwnerChangeRequests] ([TenantId], [FromBranchId]);

CREATE INDEX [IX_OwnerChangeRequests_TenantId_Status_ToBranchId] ON [OwnerChangeRequests] ([TenantId], [Status], [ToBranchId]);

CREATE INDEX [IX_OwnerChangeRequests_TenantId_ToBranchId] ON [OwnerChangeRequests] ([TenantId], [ToBranchId]);

CREATE INDEX [IX_OwnerChangeRequests_ToOwnerUserId] ON [OwnerChangeRequests] ([ToOwnerUserId]);

CREATE UNIQUE INDEX [UX_OwnerChangeRequests_OpenPerPerson] ON [OwnerChangeRequests] ([TenantId], [PersonUserId]) WHERE [Status] = 1;

CREATE INDEX [IX_TrainerChanges_ChangedByUserId] ON [TrainerChanges] ([ChangedByUserId]);

CREATE INDEX [IX_TrainerChanges_FromTrainerUserId] ON [TrainerChanges] ([FromTrainerUserId]);

CREATE INDEX [IX_TrainerChanges_OwnerChangeRequestId] ON [TrainerChanges] ([OwnerChangeRequestId]);

CREATE INDEX [IX_TrainerChanges_SaleLineId] ON [TrainerChanges] ([SaleLineId]);

CREATE INDEX [IX_TrainerChanges_TenantId_SaleLineId_ChangedOn] ON [TrainerChanges] ([TenantId], [SaleLineId], [ChangedOn]);

CREATE INDEX [IX_TrainerChanges_ToTrainerUserId] ON [TrainerChanges] ([ToTrainerUserId]);

EXEC(N'ALTER SECURITY POLICY [security].[TenantPolicy]
    ADD FILTER PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[OwnerChangeRequests],
    ADD BLOCK PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[OwnerChangeRequests],
    ADD FILTER PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[OwnerChangeApprovals],
    ADD BLOCK PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[OwnerChangeApprovals],
    ADD FILTER PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[TrainerChanges],
    ADD BLOCK PREDICATE [security].[fn_TenantAccess]([TenantId]) ON [dbo].[TrainerChanges]');

INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
VALUES (N'20261123150000_OwnerChangeRequests', N'10.0.14');

COMMIT;
GO
```
