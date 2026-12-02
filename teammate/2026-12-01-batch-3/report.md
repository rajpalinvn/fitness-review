# Teammate report: FollowUpSale applied, payment duplicates, L3, L10, All-branches packages (2026-12-01, batch 3)

Merged into integration: `teammate/batch-12-01b`, commit b190c77, merge 23319c9 (progress note a8b9c21). Pushed.

## 1. Migration FollowUpSale on FitnessLabs_Dev

**Duplicate check first.** There are 5 open "Payment expected" rows (ids 44, 46, 47, 98, 107). Each one:
- belongs to a different client;
- has exactly one sale with a balance;
- names a receipt of that sale.

No sale would get two, so nothing was closed.

**Applied:**
- Backup `FitnessLabs_Dev_before_followup_sale.bak` (`COPY_ONLY, CHECKSUM, INIT`).
- `20261201120000_FollowUpSale` applied with the approved SQL.
- `FollowUps.SaleId` and `UX_FollowUps_SaleId_OpenPayment` are present.

```sql
BEGIN TRANSACTION;
ALTER TABLE [FollowUps] ADD [SaleId] int NULL;

CREATE INDEX [IX_FollowUps_TenantId_SaleId] ON [FollowUps] ([TenantId], [SaleId]);

CREATE UNIQUE INDEX [UX_FollowUps_SaleId_OpenPayment] ON [FollowUps] ([SaleId]) WHERE [SaleId] IS NOT NULL AND [Status] = 1 AND [Type] = 5;

ALTER TABLE [FollowUps] ADD CONSTRAINT [FK_FollowUps_Sales_TenantId_SaleId] FOREIGN KEY ([TenantId], [SaleId]) REFERENCES [Sales] ([TenantId], [Id]) ON DELETE NO ACTION;

INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
VALUES (N'20261201120000_FollowUpSale', N'10.0.14');

COMMIT;
GO
```

**LAN check:**
- The API is back up: follow-up endpoints answer 401 when signed out, not 500, and there are no exception logs.
- I could not open the signed-in screens, because I don't have a LAN password. Please open Follow-ups once.

**Link code, made safe:**
- When Collect links an old row (no sale), it keeps one open row per sale.
- An old row belongs to a sale when its note names one of that sale's receipts, or when no other sale has a balance.
- Every other old row that belongs to the sale closes as "Duplicate payment follow-up".
- If two saves still collide, the unique index answers 409. It is never a 500.

## 2. L3

A "Payment expected" stays open while its sale's balance is due. The rule sits in the shared close step, so it covers:
- convert (cross-branch or not);
- owner change "Close and new";
- release;
- lost.

Only the payment itself closes it, as "Payment received". An old row with no sale stays open while any sale of the person has a balance.

## 3. L10

**A follow-up gives its assignee only:**
- view;
- Log outcome / Cancel on that follow-up;
- Back from Sell here.

**What the assignee no longer gets:**
- Convert;
- edit details or stage;
- add a follow-up;
- book a trial;
- Move pick person;
- Take.

**Cross-branch selling** (Convert on a lead, Renew / Buy PT on a client) now needs my own Sell here, done through the exact search. That means an open follow-up I made myself, at or after my SellHereStarted. A follow-up someone else assigned me never counts.

**Changed behaviour to confirm:**
- **Edit locks (2026-11-24):** a same-branch assignee could fill empty fields. That is now refused, as part of "no other write rights".
- **Cross-branch follow-up:** my own exact-search cross-branch follow-up no longer shows Convert. Selling starts with Sell here.

## 4. Packages: All branches

- **Same pattern as lead sources:** no branch rows means every branch of the company, including branches added later. No migration was needed.
- **Existing packages:** each one keeps its branch list.
- **Form:** a segmented "All branches / Selected branches" control. The default for a new package is All. The list shows "All branches".
- **API:**
  - An empty `branchIds` means All.
  - Selling, Convert, Renew, PT and trial options include All packages.
  - So do the package list, the branch filter and branch-limited viewers.

## 5. Tests

**.NET: 455/455.**
- **New:** `ReviewTwoBatch3Tests`, with four tests:
  - duplicate close on Collect;
  - L3;
  - L10, in-branch and cross-branch, then Sell here, then Convert;
  - an All package sold in a branch created afterwards.
- **Updated for the new rules:**
  - `PackageTests`: empty branches is now valid.
  - `CrossBranchListTests`: a cross-branch follow-up gives no Convert.
  - `EditLockTests`: the assignee can't fill empty fields.

**Playwright: 67/67 in one run.** `packages.spec` checks the All-branches default, the Selected-branches error and the chip.

**LAN:**
- API restarted on a8b9c21: follow-up endpoints answer 401 when signed out.
- Web: LAN URL answers 200.
