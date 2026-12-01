# Teammate report: DESIGN v2 merges, busy fix, follow-up decisions, M1, fresh-DB migrations, missing tests (2026-12-01, batch 2)

## What merged into integration

All of this is pushed together after the final test run. The order was:

1. `design/button-scale-v2`
2. `design/form-layout-v2`
3. `design/profile-left-v2`
4. `teammate/batch-12-01` (steps 2–6)

| Item | Commit | Merge |
|---|---|---|
| design/button-scale-v2 | 2ec597e | f4949c7 |
| design/form-layout-v2 | 7f99a99 | a8a2133 |
| design/profile-left-v2 | 4971268 | 01dbf26 |
| teammate/batch-12-01 | 655a73c, 0f7f3bf | 014c3ed (progress note 6b975bc) |

- **The DESIGN v2 merges were clean** against c6d327d, with no conflicts, and tsc is clean.
- **The old v1 remote branches are deleted:** `design/button-scale`, `design/form-layout` and `design/profile-left`.
- **The v2 branches are still on the remote** (merged). Deleting them was not asked for.

## 2. Busy bug (useAction / useSave)

- **Cause:** `setBusy(false)` ran only on an error, so a form that stays open after a successful save kept its button disabled.
- **Fixed in every copy:**
  - `useAction` in `LeadProfile.tsx` (Save changes, Stage select);
  - `useAction` in `LeadDialogs.tsx`;
  - `useSave` in `ClientDialogs.tsx`.

  Each now resets busy in a `finally`.
- **Playwright** (`leads.spec.ts`) checks that, after a save:
  - the Stage select is enabled;
  - Edit details → Save changes is enabled;
  - after Cancel, the Stage select is still enabled.

## 3. Follow-up decisions

**(1) Follow-ups that are not mine**

- **Web:** they show no Log outcome and no Cancel. A manager (`leads.assign` on that branch) sees **Close** instead. It opens "Close follow-up?" with a required reason and the line "This is X's follow-up…". This applies on:
  - the lead NEXT STEP;
  - the client NEXT STEP;
  - the Timeline's open follow-ups;
  - the Follow-ups page.
- **Today:** "Log outcome" shows only when I hold an open follow-up on the lead. The API adds `myFollowUpOpen` to the lead row for this, and the dialog acts on my own follow-up.
- **API:**
  - Log outcome works for the assignee only. A manager gets 403 "Only the assignee logs the outcome of this follow-up."
  - Cancel works for the assignee, or for a manager with a reason.

**(2) "Payment expected"**

- **It stays outside the one-open limit, with one open per sale:**
  - **New column `FollowUps.SaleId`:** nullable, with a composite FK to Sales.
  - **Filtered unique index:** one open type-5 row per sale.
  - **Convert, Renew and Buy PT** create the row with its sale.
  - **Collect payment** moves that sale's row to the new date, or closes only that sale's row when it is paid in full.
- **Old rows have no sale:**
  - **Collect payment:** the next collect on that client links the row to its sale.
  - **Paid in full:** an old row closes once no sale of the client has a balance left.
- **Only a system "Payment expected" is exempt from the limit.** One typed in by hand counts.

**Migration `20261201120000_FollowUpSale`:** NOT applied to FitnessLabs_Dev. Please approve the SQL below. I will then take the backup (`COPY_ONLY, CHECKSUM, INIT`) and apply it.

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

## 4. M1: quote access after the request / quote closes

- **Confirmed by a new test:** access ends when the quote is billed (Used), cancelled (already tested), expired (valid-till date passed, before the nightly run) and when the lead is marked lost. No code change was needed beyond the 2026-12-01 re-check.

## 5. L5: every migration on a new empty database

- **Fresh-DB run:** `dotnet ef database update` on a throwaway LocalDB (`FL_FreshMigrations_Teammate`) applied all 54 (the 53 plus FollowUpSale) without errors. The DB was then dropped. The test fixtures also migrate a fresh LocalDB on every run.
- **The real L5 risk** was an existing MXM `clients.view` row below Branch, which made `20261121170000_PtTrialsAssessments` throw. That migration now raises such rows to Branch before its check.
  - The shared DB already has this migration, so the change matters only for databases that haven't run it.

## 6. Missing tests, now added

| Item | Test |
|---|---|
| M1 | `PtQuoteTests.Quote_access_ends_when_the_quote_is_billed_or_expires_or_the_lead_is_lost` |
| M8 | `ReviewTwoFixTests.A_home_branch_move_with_an_inactive_seller_leaves_the_client_unassigned` |
| M9 | `ReviewTwoFixTests.A_lead_past_its_release_day_is_warned_first_and_released_at_the_next_run` |
| M12 | `PtQuoteTests.A_quote_with_an_inactive_trainer_is_refused…` (400 "trainer no longer…") |
| M13 | `ReviewTwoFixTests.A_sales_rep_from_another_branch_is_refused` |
| L1 | `ReviewTwoFixTests.Two_asks_at_once_give_409…` (two Asks in parallel: one 200, one 409) |
| L4 | same test: the master setting Off refuses a cross-branch follow-up (404) |
| L9 | same test as M12, second part |

- **L9 finding:** a Premium PT price with no reference price can't reach the line that crashed. Convert doesn't offer such a package, so the answer is 400 "Choose a package.", never a 500. The `?? 0` fix stays as a guard.
- **Step-3 test:** `FollowUpRuleTests.Payment_expected_is_one_per_sale_and_a_manager_only_closes_others`.

## 7. Final runs

- **.NET:** 451/451 (full suite).
- **Playwright:** run 1: 66 passed, 1 failed. The new follow-up "Close" buttons clashed with the dialog's Close button in `getByRole({ name: "Close" })`. Fix: those buttons are named "Close follow-up", and the specs use `exact: true`. Run 2: 67/67.
- **LAN:** restarted on 6b975bc. **API 401, web 200.** Until FollowUpSale is applied, the shared DB has no `FollowUps.SaleId`, so the LAN API fails (500) on anything that loads follow-ups through EF..
