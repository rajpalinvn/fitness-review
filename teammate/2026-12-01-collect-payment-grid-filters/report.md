# Teammate report: Collect payment fixes, and design/grid-filters merged (2026-12-01)

## What merged

| Branch | Commit | Merge |
|---|---|---|
| `teammate/collect-payment` | 6bf87fc | **b295fae** (progress note a58fc74) |
| `design/grid-filters` (DESIGN) | f19ba0f | **a28d152** (progress note c6d327d) |

- **Both are web-only.** No migration.
- **The grid-filters merge was clean:** Today summary cards fill whole rows, and the Clients filter placeholder fits.

## Collect payment

- **The total can't exceed the balance due.**
  - **Web:** while the rows add up to more than the balance, a red message reads "The total is more than the balance due (₹X). Lower an amount.", and Save is disabled.
  - **Server:** it already returned 400 "More than the balance (₹X)". No change was needed.
- **Split rows:**
  - A new row starts with the amount still left.
  - The other rows never change on their own.
  - A new line under the totals shows "Remaining ₹X", or "₹X over" in red.
- **Fresh data:** the dialog now loads the sale every time it opens, with no cached copy (`gcTime 0`, `refetchOnMount: "always"`). Its rows are filled only from that fresh load, so an old balance or row version is never used.
- **After saving:** the dialog waits until the Clients list, client profile, Today, timeline and follow-up lists have refreshed, then closes. So the list row shows the new balance right away.

## Tests

- **`convert.spec.ts`:**
  - first row ₹11,000, then "Remaining ₹600";
  - Add payment row is prefilled 600, and the first row stays 11000;
  - changing it to 1000 shows "₹400 over", the error and a disabled Save;
  - back to 600, then Save.
- **Playwright run 1** (before grid-filters): 66/66.
- **Playwright run 2** (final integration, with grid-filters): 66/66.
