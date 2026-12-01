# Plan (not built): Items, key fob stock, add-ons and Transfer (2026-11-24)

Plan only. Nothing is built until you say "yes".

## What I started from

- **Mockup decisions:**
  - #13 a fob only on a Paid membership, from the branch's stock;
  - #30 / #58 Return, Lost and Replace, and the deposit rules;
  - #45 Transfer is the first add-on;
  - #46 / #70 / #71 free items and "+ Add item";
  - #53–#55 one item list, the stock, the fob deposit and range add;
  - #62 / #96 who can act;
  - #75 a free fob;
  - #82 / #85 / #103 the payment allocation order;
  - #116 masters are company-wide, and stock follows `settings.stock`.
- **Rows already in the grid:**

  | Key | Name | CEO | RM | CM | SM | SE | MXM | Trainer | 8th |
  |---|---|---|---|---|---|---|---|---|---|
  | `settings.packages` | — | Y | N | N | N | N | N | N | N |
  | `settings.stock` | Accessory / key fob stock | A | B | B | N | N | N | N | N |
  | `clients.issueItems` | — | A | B | B | B | B | N | N | N |
  | `clients.waive` | — | A | B | B | B | N | N | N | N |
  | `payments.refund` | — | Y | N | N | N | N | N | N | N |

- **Already in the code:**
  - `SaleLineType` has Accessory, KeyFobDeposit and AddOn;
  - the payment allocation order (accessories, fob, packages) is built;
  - `PackageCategory.AddOn` exists.
- **Today's limits:**
  - "Key fob pending" is a constant: every client shows it, and it doesn't count toward Needs attention;
  - Packages has no `AddOnKind` column.
- **Your new rule:** Transfer moves a running membership or PT to another branch, for a fee, and the HOME branch does it.

## Sub-stages

Each sub-stage follows the same steps: build, then tests, then merge, then the migration, then a report.
Before each migration on the shared DB, I take a backup, and the report includes the SQL.
Every new table has `TenantId`, an EF filter and RLS. A migration that inserts rows sets the IsPlatform session context.

### 9a. Items master

- **What:** Settings > Items & stock > **Items**, one list:
  - name (unique);
  - kind: Accessory or Key fob;
  - cost price;
  - selling price including GST (for the Key fob, this is the refundable deposit);
  - tax category (default Goods 18%);
  - active.
- **Key fob row:** exactly one per tenant. It is a system row: it can't be deleted and its kind can't change.
- **Access:** edit = `settings.packages` (CEO).
- **Migration:** `Items` (Id, TenantId, Name, Kind, CostPrice, SellingPrice, TaxCategoryId, IsSystem, IsActive, stamps), plus a seed of the Key fob row per tenant (see Q1).

### 9b. Accessory stock (per branch)

- **What:** an Items & stock > **Stock** tab. Per branch it shows the current quantity, a Stock in action (quantity + note), and the movement history.
- **Access:** scope `settings.stock`, so RM / CM have their branches and the CEO has all.
- **Migration:** `ItemStock` (ItemId, BranchId, Qty; unique Item+Branch) and `StockMoves` (ItemId, BranchId, Qty ±, Kind, SaleLineId?, Note, At, ByUserId).

### 9c. Key fob stock

- **What:** an Items & stock > **Key fobs** tab.
  - Add one number or a range (same prefix, digits at the end, at most 500). Numbers that already exist are listed and skipped.
  - The list can be filtered by branch and status (In stock, Assigned, Lost, Returned).
  - Each fob has a history drawer.
- **Access:** `settings.stock` (scope).
- **Migration:**
  - `KeyFobs`:
    - Id, TenantId, BranchId, No (unique per tenant), Status;
    - PersonUserId?, DepositAmount, DepositRefunded;
    - IsComplimentary, ComplimentaryReason, SaleLineId?.
  - `KeyFobEvents`: KeyFobId, Kind, PersonUserId?, Amount?, Reason?, At, ByUserId.

### 9d. Items in the bill (Convert, Renew and Sell here)

- **"+ Add item":**
  - any active accessory, with qty;
  - the price is locked to the master;
  - the branch's stock is shown, and an item that is out of stock is disabled;
  - a "Free" switch with a short reason.
  - Stock goes down when the sale is saved.
- **Corporate entry, key fob:**
  - pick a fob from the sale branch's stock, or leave it Pending;
  - "Free (no deposit)" shows the fob at ₹0 and needs a reason;
  - the deposit line = the Key fob item's price.
- **Pending key fob becomes real:** a Paid membership without a fob counts as pending, and the constant is removed.
- **Trials and PT-only sales:** no fob and no items (#72, #13).
- **Access:** `clients.issueItems` for the fob and items, plus the existing `sales.*` rows for selling.
- **Migration:** `SaleLines.ItemId?` and `SaleLines.KeyFobId?`, if the columns are not already there.

### 9e. Free items in packages

- **Packages form:** free items, each with a quantity and a rule: Once per client (the default) or Every sale.
- **In the bill:** each free item is "Issue now" or "Later". Out of stock forces Pending issue. An item the client already got once shows Skipped.
- **On the profile:**
  - Issue item (`clients.issueItems`);
  - Waive with a reason (`clients.waive`).
- **Migration:** `PackageFreeItems` (PackageId, ItemId, Qty, Rule) and `SaleLineFreeItems` (SaleLineId, ItemId, Qty, Status, Reason?, IssuedAt?).

### 9f. Key fob actions on a client

- **Actions:**
  - **Assign from stock**, which takes a new deposit;
  - **Return**, which sets the status to Returned and makes the deposit refundable;
  - **Lost**, which forfeits the deposit;
  - **Replace:** if the old fob is damaged, the deposit moves to the new fob; if it is lost, the client pays a new deposit;
  - **Refund deposit**, full or part, with a reason, only after Return.
- **Migration:** none. 9c's tables cover it.

### 9g. Add-ons and Transfer

- **Packages:** a new **Add-on** category choice with the kind fixed in code (Transfer). It has a price (₹0 allowed) and branches.
- **Client profile, "Transfer" action (home branch):**
  - pick the target branch;
  - pick the running lines to move: membership, PT or both;
  - the fee = the Transfer add-on's price at the home branch, as an AddOn sale line;
  - Save.
- **Effect:**
  - the moved lines continue at the target branch with their remaining days and sessions;
  - because the running membership's branch changed, the home-branch rule moves the home branch;
  - the old owner's follow-ups close with ClosedBySystem / ClientTransferred (except Payment expected);
  - the old owner and the CM / RM of both branches are notified;
  - a `PersonEvents` entry records the transfer.
- **Migration:**
  - `Packages.AddOnKind tinyint NULL` (1 = Transfer);
  - `ClientTransfers` (Id, TenantId, PersonUserId, FromBranchId, ToBranchId, SaleLineId of the fee, NewOwnerUserId?, At, ByUserId);
  - `ClientTransferLines` (TransferId, SaleLineId, FromBranchId);
  - `SaleLines.BranchId`, if a line can't move its branch today;
  - a new grid row for the Transfer permission (Q7).

## Order and size

- 9a then 9b then 9c (masters and stock), then 9d (selling), then 9e and 9f, then 9g.
- About 7 merges and 5–6 migrations.
- 9a–9c can go in one migration if you want fewer.

## Questions

1. **Items access and seed.**
   - The mockup has a "View Items" row (SM / CM / RM Branch, CEO All). Our grid doesn't.
   - Should I add an Items menu with a View row, which means a migration and seed, or reuse "View Packages"?
   - For a new tenant: should I seed only the Key fob row, with deposit ₹0 until the CEO sets it, and leave accessories empty?
2. **Fob after a Transfer.** Does the client keep the same fob, so its branch changes to the target, or does it go back to the old branch's stock with a new fob from the target branch?
3. **What moves.** Can the home branch pick membership and PT separately, or must both always move together?
4. **Money.**
   - Does the already-paid sale stay with the old branch's revenue, so only the remaining days and sessions continue at the target?
   - Is there any refund or price difference between branches? I propose none.
5. **Owner after a Transfer.** Two options:
   - (a) the target branch's CM picks the follow-up person and owner ("Transferred in" on Today, like leads #98); or
   - (b) the home branch picks the new owner from the target branch while doing the transfer.
6. **PT trainer.**
   - Does the PT wait for the target branch's MXM to pick a trainer (Today item plus a notice)?
   - Do the remaining sessions pay the new trainer at their own type's rate?
7. **Who transfers, and the fee rules.**
   - Should there be a new row "Transfer membership / PT" with defaults CEO A, RM B, CM B, others N?
   - The fee: no discount, paid in full on the day, sales rep = me?
8. **Deposit refund.** Does it go through `payments.refund` (CEO only today) or `clients.issueItems`?
9. **Free items (9e).** Build them in this round, or later?
10. **Target branch check.** May a transfer go to a branch that doesn't sell that package? I propose yes, with no check.
