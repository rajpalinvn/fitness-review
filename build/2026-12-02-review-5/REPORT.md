# Review 5: Plans data, items, stock, key fobs (integration 7c746bb, since ff59810)

🏗️ BUILD AGENT · fitness-labs · rajpal/stage-6-trials · 849bbba

Read-only: no app code changed, no commits.
- **Scope:** 7d3b22a, 95ad91a, fa24469, a7159a5 (the review-3 fixes) and f7fda0d (the Plans tab), merged in 7c746bb. Nothing was merged after it.
- **How it was checked:** one reviewer read the diff. I re-read H1 and M2 myself. Everything comes from reading the code, not running it.
- Paths are relative to `server/src/FL.Api/`.

## High

**H1. A key fob deposit refund leaves no money record, and a part refund forfeits the rest.** Confirmed by reading.
- Where: `Modules/Clients/ClientItems.cs:184-201` (`RefundDepositAsync`).
- What happens:
  - It only adds to `fob.DepositRefunded`, sets `DepositClosed = true`, and writes a fob event and a timeline event.
  - It writes no refund or payment row, no method (cash or UPI), no branch, no receipt or voucher number, and no reversal of the deposit sale line.
- Scenario 1: a ₹500 deposit is refunded. Cash and collection reports still show ₹500 collected and nothing paid out, so the cash drawer doesn't balance.
- Scenario 2: the deposit line carries GST (`FobLineAsync` sets `GstAmount`), and that GST is never reversed.
- Scenario 3: a part refund (₹300 of ₹500) still closes the deposit, so the last ₹200 can never be refunded. There is no field saying it was kept.
- Fix:
  - record the refund as a money row against the deposit's `SaleLine`, with method, branch and receipt or voucher number, in the same transaction;
  - when the amount is below `open`, either refuse it or record the rest as kept, with a reason;
  - decide whether a refundable deposit should carry GST (usually it doesn't), and check the mockup.

## Medium

**M1. Anyone who can issue items can bill accessories free or skip the fob deposit by typing a reason.** Confirmed by reading.
- Where: `Modules/Items/ItemsModule.cs:416-419` (`BillItem.Free`) and `:337-339` (`BillKeyFob.Free`, `AssignKeyFobRequest.Free`).
- It is gated only by `clients:issueItems`. There is no check of `clients.waive` or `sales:discountMax`.
- Scenario: a sales rep bills 5 accessories at ₹0 with the reason "x".
- Fix: require the waive or discount right for `Free`, unless the mockup's permissions.md says otherwise (Q2).

**M2. `bill-options` shows any branch's stock, fob numbers and free items to any signed-in staff member.** Confirmed by reading.
- Where: `Modules/Items/ItemsModule.cs:513-516`. It has only `[Authorize]`, and takes any `branchId` and `personId`. The logic is at `:365-381`.
- What leaks: other branches' accessory stock, the fob numbers in stock, whether a given person has a fob, and the free items they were given. Row-level security stops this only between companies.
- Fix: require reach over the branch (sell or issue) and visibility of `personId`.

## Low
- **L1. Waive has no branch check** (`ClientItems.cs:219-233`), while Issue checks one (`:209`). A user can waive a free item sold at another branch.
- **L2. The same item as a paid accessory and as a free item on one bill can fail the whole sale** (`ItemsModule.cs:409-444`, `ApplyAsync :463`).
  - Scenario: stock 2, the accessory ×2 plus the same item free ×1. Convert or Renew fails with a confusing "out of stock".
  - Fix: count the accessory qty before deciding the free item's status, or mark the free item Pending.
- **L3. "Once per client" free items are checked outside a lock** (`ItemsModule.cs:391-396`). Two different sales at the same moment can both add the same item. Likely, but rare. Fix: a filtered unique index.
- **L4. There is no sale cancel or refund path yet.** When one is added, it must return accessory and free-item stock and the fob, and close the deposit. Note this in the plan.
- **L5. The fob comes from the client's home branch, not the selling branch** (`ClientItems.cs:95`). A cross-branch renewal takes the fob from the other branch's stock. Check this with the mockup.

## Review-3 fixes: status
- **Convert fill-once:** fixed. `FillOnce`, a reason, and `details.Write` inside the transaction.
- **System follow-ups don't count as the owner's open one:** fixed. Both call sites use `OwnOpenFollowUps`, filtered on `MadeBy == Staff`. Not checked: whether every system type is seeded as `MadeBy = System`.
- **Editing an "All branches" package needs All scope:** fixed. It covers create, editing an All package, and turning one into All. Free items are synced only on that guarded save.

## Checked and OK
- **Prices:**
  - item and fob prices come from the server;
  - the request sends only ids, qty and `Free`;
  - accessories and the deposit are paid in full first (`MinimumFirstPayment` / `Allocate`).
- **Stock:**
  - can't go below 0 (`MoveAsync`);
  - `ItemStock`, `KeyFob` and `SaleFreeItem` have RowVersion, so a double click on Issue fails, not double-issues;
  - `UX_KeyFobs_Person_Assigned` allows one assigned fob per client.
- **Fob refunds and replacement:**
  - the amount is checked against what is still open, and a second refund fails;
  - a Lost or Replaced fob can't be refunded;
  - a Returned fob can't be given out again until its deposit is closed;
  - on Replace, the old fob is released first and can't be reused, and a damaged fob carries the rest of its deposit.
- **Branch and company checks:**
  - free-item Issue checks reach over the selling branch, and the stock moves at that branch;
  - a fob must belong to the bill's branch or the client's branch;
  - stock, fob lists and history are filtered by `settings:stock` branch reach;
  - item and tax ids are checked against the company.

## Missing tests
- **Refund:**
  - an amount above the deposit;
  - a second refund;
  - a refund after Lost or Replace;
  - a part refund;
  - the money row and receipt (after H1).
- **`bill-options`:** a branch-scoped user asking about another branch.
- **Paid and free of the same item** on one bill with low stock.
- **A free accessory or fob** from a user without the waive right.
- **Waive at another branch.**
- **Issuing the same free item twice at once:** a conflict error, and stock reduced once.
- **A once-per-client item** in Convert and then Renew: Renew shows it as Skipped.

## Open questions
1. **Refunds:** how should a fob deposit refund be recorded (method, receipt or voucher), and does the deposit carry GST? Is a part refund allowed, and if so, is the rest kept by the club?
2. **Free items:** who may bill items free or skip the deposit, anyone with `issueItems` or only users with the waive right?
3. **Fob source:** for a cross-branch renewal, does the fob come from the selling branch or the home branch?
