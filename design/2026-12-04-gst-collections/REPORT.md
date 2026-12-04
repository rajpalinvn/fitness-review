# Design · GST + Collections · 2026-12-04

Branch `design/gst-collections`, made from integration `fa7d75b`. UI only, no API or DB changes. Not merged.

The reference is mockup Part 13 and Part 15 (`rajpalinvn/fitness` at `eb37008`). The files compared are:
- `features/reports/collections.js`
- `features/settings/sales.js` and `items.js`
- `shared/convert.js`
- `shared/styles.css`

## Checks

- The web build passes.
- The full Playwright suite ran: **80 passed, 1 failed**.
  - The failure was `assessments.spec.ts`, at "PT trial booked for …" after booking a trial. This batch doesn't touch that screen.
  - I ran that spec once more by itself, and it passed. It looks like a timing flake.
- `collections.spec.ts` changed in one assertion. The GST cell now shows the amount with the rate under it, as in the mockup, so the check reads the cell (`[data-gst-cell]`) instead of the old "5% · ₹…" text.
- The new spec is `e2e/specs/gst-collections-layout.spec.ts`. At 1280 and 1024 it checks:
  - **Collections, Summary and All entries:** nothing spills out of the page, and no table scrolls sideways.
  - **Collections, colours and chips:**
    - Today is the picked chip.
    - Money in, Money out and Net have their colours.
    - The method cards are neutral.
    - All entries shows the GST cell ("5%", "Mixed rates").
  - **Collections, filters:**
    - Type = Refund out shows "No entries match these filters", and Clear filters brings the entries back.
    - The Branch dropdown is searchable and filters the list.
    - The Custom range still fits.
  - **Sales rules:** "Prices include GST" Yes and No sit on the same line.
  - **GST rates:** the slabs list the items that use each rate.
  - **Bill, at 1024:**
    - The item picker reads "Shaker bottle · ₹600 · GST 18%".
    - The added item shows "18% GST".
    - The bill shows "Taxable ₹508.47 · GST 18% ₹91.53" and the GST 18% total.
- Its data comes from `e2e/support/gst-seed.ts`:
  - two branches;
  - three sales today, by Cash, UPI and Card, made by the CEO and a Sales executive;
  - an 18% Shaker bottle and a 5% Gym towel.
  - All mobiles are in the +91 98765 range.

## Shots

There are 9 shots, each at 1280 and 1024. `before/` was taken on `fa7d75b` and `after/` on this branch.

| Shot | What |
|---|---|
| `col-summary` | Collections, Summary tab, as the CEO. |
| `col-entries` | All entries with the GST column. |
| `col-filters` | The Branch dropdown open. |
| `col-nomatch` | A search that matches nothing. |
| `col-se` | The Sales executive's view (Own scope). |
| `gst-rates` | Settings › GST rates. |
| `sales-rules` | Settings › Sales rules, with "Prices include GST". |
| `bill-items` | Convert step 4, with the item picker open. |
| `bill-gst` | The bill with an accessory added: the GST of each line and the total per rate. |

## Changed (UI only)

| Screen | Change |
|---|---|
| Collections · filters | **Before:** every dropdown was full width, one under another, and no date chip looked picked, because the page used the unstyled `chip active` class.<br>**Now:** one wrapping filter row as in the mockup: the date chips (the picked one shows), then Branch (searchable), Method, Collected by (searchable, hidden for Own scope), the new **Type** filter, the search box and Clear filters. The API's existing `Type` parameter does the filtering. Custom dates use the app's date field. |
| Collections · head | A scope line under the title ("All branches", "Only what you collected" or "Your branches: …"), and Export CSV gets the download icon. |
| Collections · cards | The mockup's `col-card`s:<br>• **Money in:** green, with "GST included ₹x".<br>• **Money out (refunds):** red, with "Refunds paid back". It reads "₹0" instead of "−₹0" when there were no refunds.<br>• **Net:** blue, red below zero, with "Money in − money out" or the deposits kept.<br>• **Method cards:** neutral, with "In by …".<br>At 1280 there is one card per column; at 1024 there are 4 per row. |
| Collections · Summary | The amounts are right-aligned. In is green, Out is red when there is any, and Net is blue and bold. A Total row appears when there is more than one row. The Branch column shows only when there is more than one branch. |
| Collections · All entries | The mockup's columns: Date & time (the time under it), Receipt / refund no. (monospace), Person with mobile, Type, Method & reference, Amount ("+ ₹x" green, "− ₹x" red), **GST** (amount with the rate under it, or "Mixed rates"), Collected by with a role badge, and Branch. It fits at 1024 without a sideways scroll. |
| Bill · item picker | Each item shows its rate: "Shaker bottle · ₹600 · GST 18%". The added item's line reads "₹600 each · 18% GST · 19 in stock". The bill's per-line "Taxable ₹x · GST r% ₹y" and its GST total per rate were already built and are unchanged. |
| Settings › GST rates | Read only, with the mockup's columns: GST rate · Packages (count) · Items (count and the first names) · Default for. The note says whether prices include GST and links to Packages, Items and Sales rules. |
| Settings › Sales rules | New "Prices include GST" card, Yes / No, on the Discount limits tab above "Coming soon". It reads and saves the existing `pricesIncludeGst` value through `/api/v1/settings-values`, so the change also lands in the Activity log. If the user can't edit the value, it shows as text. Yes and No stay side by side at the right at 1024. |
| CSS | The mockup's Collections and #144 rules (`col-cards`, `col-card`, `amt-in` / `amt-out` / `amt-net`, `num`, `tfoot`, `[data-gst-incl] .seg`, `bill-gstline`) are copied into `design/styles.css`. The app's old `pipe-card` Collections rules are gone. |

## Not changed: API gaps (for TEAMMATE)

| What | Mockup | App |
|---|---|---|
| Cash drawer tab | Cash in, cash out and net cash to hand over, per branch per day. | No API. The tab is not shown. |
| Close day | The Club Manager closes a branch day with a note; the row then shows "Day closed by name · time · note". | No API and no table for closed days. |
| Summary per method | Cash / UPI / Card / Bank transfer columns per day. | `CollectionDay` has only In / Out / Net / GST, so the Summary keeps those columns. |
| Collected by role | The dropdown reads "Name · ROLE". | `CollectionOption` has no role. The dropdown shows the name; the entries table has the role (`byRoleShort`). |
| GST rate per entry | One rate per ledger line; a refund carries its line's rate. | A receipt with lines at different rates comes as `gstRate: null`, shown as "Mixed rates". A per-rate split per receipt would need the API. |
| States | A debug bar with Empty / Loading / Error, and "No collections yet" when nothing has ever been collected. | The app tells "no collections in this period" apart from "no match", but has no "ever" flag. |
| Prices include GST for SuperAdmin | — | The card reads the user's own company value. A SuperAdmin (no company) doesn't see it here; they use Roles & permissions › Settings values. |
| Bill line GST position | "Taxable … · GST r% …" under each bill line. | The app lists the same text per line in the GST block under the lines. Moving it under each line means changing the Convert, Renew and Buy PT bills; I left that for a later batch. |

## Notes

- `e2e/visual/gst.spec.ts` (the capture script) is local and not committed.
- New `download` icon, from the mockup's `shell.js`.
