# Night batch · 2026-12-03

Integration: `e7b3835` → `fa7d75b` (pushed after each part). Tester env not touched.

## Part 1 · Merges
| Item | Commit | Notes |
|---|---|---|
| a) design/clients-sticky (fab377a) | e436800 | Clean. clients-sticky e2e passes. |
| b) helium/client-dummy-login (44dde51) | 493e6d8 | Conflict in AuthService resolved: the staff lock is now one helper and client sign-in uses it. Failures are counted per mobile + address; growing delay (LoginDelayCsv), hard lock, reset on a good sign-in, generic errors ("Invalid mobile number or code." / "Too many failed sign-in attempts…"). Kept: dummy code only in Development / Test, 403 in Production, client tokens blocked from staff APIs. Portal read now goes through ClientsOnly() (architecture test). ClientAuthTests updated to the new lock + new test for delay and reset; ClientAuthTests + RateLimitTests + Auth: 30/30. client-login e2e passes. |

## Part 2 · Clients list "Ends on" renewal lines
Commit f42ac23. API `ClientListItem.renewalLines`: one line per package that needs renewing (Membership / Premium PT / PT), e.g. "PT renewal due · 3 days", "Membership expired · PT on hold"; a booked next membership drops the membership line; a Premium PT's own PT line isn't repeated. Shown in the Ends on column (else the days-left text). Meta flag and pending chip skipped as asked. Tests: RenewalLinesTests, clients-sticky e2e (Sameer now "Membership renewal due · today").
Also: test helper mobiles are now +91 98765xxxxx.

## Part 3 · GST 2.0 (decision #144)
Commit 87ac37e. Migration **20261203150000_GstSlabs** (backup `FitnessLabs_Dev_before_night_gst_20261203.bak`, applied).
- Slabs 0 / 5 / 18 / 40 (`GstSlabs`); `Packages.GstRate` (default 5), `Items.GstRate` (default 18, key fob 0), checked by constraints.
- Existing data mapped: 0 → 0, up to 12 → 5, up to 28 → 18, above → 40. Key fob 0% unless the company billed the deposit with its category. Shared DB result: 55 packages 5%, 6 accessories 18%, 2 key fobs 0%.
- Old tax-category edit screens and endpoints removed; Settings shows a read-only "GST rates" list (same route / grid row, renamed). Old `TaxCategories` table and the `TaxCategoryId` columns are kept (now nullable); drop them in a later migration.
- "Prices include GST" (Settings › Sales rules, per company, default Yes). No = the stored price is the taxable value; package / item options and bills use price + GST.
- Each sale line stores GstRate, TaxableAmount and GstAmount, filled on every save from the bill amount. Old lines backfilled.
- Bills (Convert, Renew, Buy PT) show "Taxable ₹x · GST r% ₹y" per line (items and the deposit at their own rate) and GST per rate; the Plans card shows the stored lines.
- The deposit GST setting is gone (the Key fob item's rate replaces it).
- Tests: GstTests (slabs, defaults, stored split, Prices include GST = No); gst.spec + convert.spec GST lines.

## Part 4 · Reports › Collections
Commit 1d8eabc. Migration **20261203160000_Collections** (backup `FitnessLabs_Dev_before_night_collections_20261203.bak`, applied).
- `GET /api/v1/reports/collections`: one entry per receipt row (per method) and per key fob refund / deposit kept, with type, method, reference, amount, GST rate (Mixed when a receipt pays lines of several rates) and GST from each line's own rate; Money in (GST included), Money out, Net (+ deposits kept), per-method totals, Summary per day and branch.
- Filters: dates (Today / Yesterday / This week / This month / Custom, max 1 year, no future), branch, collected by, method, search (name, mobile, receipt / refund no., reference). CSV export of the current filter.
- Grid row "Collections report" (collections.view): CEO All, RM / CM Branch, SE Own. **SM Own too — not in the mockup**: without it an SM could no longer give the SE role (delegation rule), and SMs collect payments. Confirm or change.
- Shared DB grants: CEO / RM / CM / SM / SE on both companies.
- The migration also repairs sale lines written by older code (taxable value); 0 left wrong.
- Tests: CollectionsTests (amounts, GST split, filters, Own scope, 403 for trainer, future date 400); collections.spec e2e (cards, summary, entries, search, CSV download, SE Own).

## Tests at the end
- .NET 506/506.
- Web build OK.
- Playwright full suite 78/79 on the final code. The failure was `access.spec` adding a test menu named "reports", which now exists; the spec now uses "Insights" and its file passes 8/8.

## Not done / to confirm
- Collections: Cash drawer tab and Close day (mockup #142) not built; Type filter is in the API, not in the screen.
- Refunds other than key fob deposits don't exist yet (sale cancel / refund path), so only deposit refunds appear as money out.
- Lines billed tonight by older code on the tester env keep the GST rate that code used (old category); their taxable value was repaired.
- Drop of the old TaxCategories table / columns: a later migration.
- The GST rates grid row still shows Create / Edit / Delete cells (they do nothing now); removing them needs a migration on RolePermissions.
- SM Collections scope (see Part 4).
