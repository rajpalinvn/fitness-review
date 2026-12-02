# Teammate report: review 3, Plans tab data, items and key fobs (2026-12-02)

Branch `teammate/review3-plans-fob`, merged into `integration` as 7c746bb and pushed. The branch is deleted.

- **Tests:** .NET 475/475: the full run had 473 passed and 2 failed; both were fixed and passed on the rerun. Playwright 72/72: the full run had 70 passed and 2 failed; both were fixed and passed on the rerun.
- **Migration:** `20261202130000_ItemsStockKeyFobs`, applied to the shared DB after a backup.
- **LAN:** restarted. The API answers 401 when signed out and the web answers 200.

## Per item

| # | Item | Result |
|---|---|---|
| 0 | Merge design/clients-plans (f7fda0d) | Done (22a0d4b). Three conflicts: `styles.css` kept both sides; `FollowUpsPage` uses the design's SearchSelect with the company's type list; `ClientProfile` dropped the import the design no longer uses. |
| 0 | No-next warning text | Done. It now says Today "Overdue or not set". |
| 1 High | Convert keeps fill-once | Done. See "Item 1 details" below. |
| 1 Medium | System follow-ups never count as "your open follow-up" | Done. See "Item 1 details" below. |
| 1 Medium | "All branches" package edited only with All scope | Done. See "Item 1 details" below. |
| 1 Lows | Review 3 lows | Not done. `build/2026-12-02-review-3/REPORT.md` was not found anywhere on D: or in the drop folder, so the lows could not be read. Please send its path. |
| 2 | Data for the Plans tab | Done. See "Item 2 details" below. |
| 3 9a | Items master | Done. See "Item 3 details" below. |
| 3 9b | Accessory stock | Done. See "Item 3 details" below. |
| 3 9c | Key fob stock | Done. See "Item 3 details" below. |
| 3 9d | Items in the bill | Done. See "Item 3 details" below. |
| 3 9e | Free items in packages | Done. See "Item 3 details" below. |
| 3 9f | Key fob actions on a client | Done. See "Item 3 details" below. |
| 3 9g | Transfer | Not built, as decided. |
| 4 | Tests, merge, LAN | Done. Details under "Tests". |

### Item 1 details

**High: Convert keeps fill-once.**
- A filled Email, Gender or Birth date changes only with `leads.editLocked` and a reason. The same rules as Edit details apply (`DetailChanges.FillOnce`).
- Without the permission the API returns 403; with it but no reason, it returns 400.
- The change is saved as a "Details edited" timeline event with the reason. Filling an empty field during Convert does not add an event.
- In the Convert form, a filled field is shown read-only to anyone without the permission. Anyone who changes a filled field must give a reason.

**Medium: system follow-ups.**
- One shared rule, `OwnOpenFollowUps`, counts only follow-ups whose type is made by Staff. Trial ended and Payment expected never count.
- The one-open rule and Log outcome's "Set a next follow-up" check both use it. The web dialog uses the same rule.
- Access checks (view, Log outcome on your own system follow-up) are unchanged, so the assignee can still work on it.

**Medium: "All branches" package.**
- `canEdit` is false for an "All branches" package unless the user's packages scope is All.
- A branch user who holds `settings.packages` cannot save, create or turn into "All branches" a package (403). They can still edit a package for selected branches.
- In the form, the "All branches" button is disabled for anyone other than the CEO.

### Item 2 details

- Each client sale now has:
  - `category` (1 Membership, 2 PT, 3 Premium PT);
  - `ptSessions`, `ptStart` and `ptEnd`.
- A PT sold on its own is now in the client's sales list, with its receipts. Its sales rep is the PT line's rep, which is the trainer.
- The client has `keyFob` (number, status, deposit, refunded, branch), `keyFobPending` and `freeItems`.
- The Plans tab now:
  - groups by category;
  - shows past and next PT as their own cards;
  - shows "Key fob & items" with the actions;
  - shows the fob number on the profile's ID line.

### Item 3 details

**9a Items master.** Settings › Items.
- New menu 28 "Items" with two grid rows: "Items · View" (CEO, RM, CM, SM) and "Items · Manage items" (CEO).
- A new company gets only "Key fob", with a deposit of ₹0.
- The Key fob row cannot be switched off. Names are unique.

**9b Accessory stock.**
- A Stock tab under `settings.stock` scope, showing my branches (or all for All scope).
- Stock in takes a quantity and a note. Each item has a history.
- Stock never goes below 0.

**9c Key fob stock.**
- A Key fobs tab. You can add one number or a range, such as FOB-001 to FOB-120, up to 500 at a time. Numbers that already exist are skipped and listed.
- Filter by branch, status and search. Each fob has a history.

**9d Items in the bill.** Applies to Convert and Renew, including Sell here.
- **"+ Add item":** accessories at the master price, showing the branch's stock. Items out of stock are disabled. "Free" needs a reason.
- **Key fob:** pick one from the sale branch's stock, or leave it "Pending". "Free (no deposit)" needs a reason.
- **Payment:** accessories and the deposit are paid in full first. The minimum is the item total plus the % of the package.
- **Key fob pending** now means a paid membership with no fob assigned. It counts in Needs attention and in the Pending filter.
- **Trials and Buy PT:** unchanged; they have no items.

**9e Free items in packages.**
- The package form has a Free items list: item, quantity, and Once per client (the default) or Every sale.
- On the bill, each free item is "Issue now" or "Later". It becomes Pending if there is no stock or no issue permission. An item already given once is Skipped.
- On the client: Issue (`clients.issueItems`) and Waive with a reason (`clients.waive`).

**9f Key fob actions on a client.**
- **Assign:** only for a client with a paid membership. The deposit is taken in full on its own receipt; "Free" needs a reason.
- **Return:** the fob becomes Returned and the deposit can be refunded.
- **Lost:** needs a reason; the deposit is forfeited.
- **Replace:** "Damaged" moves the deposit to the new fob with no payment. "Lost" forfeits the old deposit and takes a new one.
- **Refund deposit:** only after Return. It can be full or part, needs a reason, and happens once.
- Who can do these: anyone with `clients.issueItems` over the client (decision Q8).
- Every action is on the timeline (new event type 32) and in the fob's history.

## Choices I made (please confirm)

1. **Refund records.** Refund deposit is recorded on the fob and the timeline only. No money-out record exists yet, so no payment row is made.
2. **Part refund.** A part refund closes the deposit, and the rest is kept.
3. **Reusing returned fobs.** A Returned fob goes back into stock only when its deposit is closed: refunded, or there was nothing to refund.
4. **Fob branch.** Profile actions take fobs from the client's home branch. In a sale, they come from the branch that sells.
5. **"Paid membership".** This means any membership sale with money paid. Premium PT counts, PT on its own does not.
6. **Needs attention.** It now counts key fob pending. This was the 2026-11-20 plan once stock existed. The Clients card counts go up.
7. **Manage items label.** "Manage items" is the Edit action with its own grid label. No new action was added.

## Shared DB

- **Backup:** `FitnessLabs_Dev_before_items_keyfobs_20261202.bak` (COPY_ONLY, CHECKSUM, INIT; 3002 pages).
- **Applied:** `20261202130000_ItemsStockKeyFobs`, with `dotnet ef database update`.
- **Check after applying:**
  - last migration is ItemsStockKeyFobs;
  - 2 companies, each with 1 Key fob item;
  - 10 grants on menu 28 (per company: CEO View and Manage, plus View for RM, CM and SM);
  - 14 RLS predicates (7 tables, filter and block on each).
- **SQL:** `migrations.sql` in this folder, which is the full script that was applied. In summary:
  - `SaleLines`: new columns `ItemId` and `KeyFobId`, each a foreign key using (TenantId, Id);
  - new tables `Items`, `ItemStock`, `StockMoves`, `KeyFobs`, `KeyFobEvents`, `PackageFreeItems` and `SaleFreeItems`, with check constraints and unique indexes:
    - one Key fob item per company;
    - one fob number per company;
    - one assigned fob per client;
  - `ALTER SECURITY POLICY [security].[TenantPolicy]`: filter and block predicates on all 7 tables;
  - under `sp_set_session_context N'IsPlatform', 1`:
    - insert the "Key fob" item per company (Goods 18% tax);
    - grant menu 28 (actions 1 and 3 to the top role; action 1 to REGIONAL_MANAGER, CLUB_MANAGER and SALES_MANAGER);
    - check that every company has a Key fob item;
  - then reset the session context to NULL;
  - insert Menus row 28 and its MenuActions rows (1, and 3 labelled "Items · Manage items").

## Tests

**.NET: 475/475.** The full run had 473 passed and 2 failed. Both were fixed, and those tests (with ReviewThreeTests) were rerun and passed. New and changed tests:
- New `ReviewThreeTests` (3): Convert fill-once; a system follow-up not counting; All branches package.
- New `ItemsTests` (3): items, stock and fob ranges; Convert bill with items, a fob and free items; fob actions.
- `BuyPtTests`: asserts the PT-only sale in the sales list.
- `ClientTests`: Needs attention now includes key fob pending.

**Playwright: 72/72.**
- New `items-fobs.spec.ts` covers:
  - Settings › Items: items, stock in and a fob range;
  - Convert with a fob and an accessory;
  - Plans tab: Return and Refund deposit.
- On the full run, 2 tests failed:
  - `followup-lists`: it still used `selectOption` on Inquiry type, which the design merge changed into a SearchSelect;
  - `renew`: my summary text had changed "Stay the same".
- Both were fixed, and the rerun of those two specs passed.
