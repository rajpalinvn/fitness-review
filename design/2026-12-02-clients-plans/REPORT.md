# Design · clients-plans · 2026-12-02

Branch `design/clients-plans` at `f7fda0d`, made from integration `08ed1f4`. UI only. Not merged.

**Reference:** mockup Part 9 is not in the repo or in this drop: `design/fitness` is at `4152711`, and `mockup/` has only `part8`. I followed the request text, plus the synced mockup's `features/clients` and `shared/profile.js`.

**Checks:** web build passes. Full Playwright suite: 69/69 passed (one fix and a re-run, below).

The shots use made-up clients: the browser fakes the list and profile responses. They show expired, renewal-due, on-hold PT, Premium PT and 3-pending cases. `before/` and `after/` use the same file names, at 1280 and 1024.

## A. Clients list

The table scrolled sideways by 721px at 1280 and 809px at 1024. Now it fits at both widths (measured by the capture).

| Change | Result |
|---|---|
| Ends on | Date, then "N days left" / "Ends today" / "Expired N days ago". Amber at 15 days or fewer, red once expired. The old second line ("Membership … · PT …") and the badge are gone. |
| Membership | The package name, plus the client's status badge. This is the only place the badge shows. |
| Pending | Chips stacked. Two show, then "+N". The rest are in a tooltip and an aria-label. |
| Sales rep · branch | One column, with the branch as a grey second line. The Branch column is dropped. |
| Actions | Call, WhatsApp and one main button: Collect (balance), Renew (Renewal due or Expired) or Follow-up. Below 1100px it shows only its icon, with the name as a tooltip. |
| Cross-branch | A small tag under the name. It was a chip in Pending, but it isn't a pending item. |

Shots: `clients-list`, `clients-list-pending-tip`, `clients-list-action-tip`.
- The browser's tooltip doesn't appear in screenshots.
- At 1024, `clients-list` shows the icon-only main button.

## B. Profile card

Under the mobile: "FF ID FF-55120 · Key fob Pending".
- When a value is missing on a membership with any payment, it shows "Pending" in amber. Otherwise it shows "Not set".
- Key fob is always Pending, because the API has no key fob (see below).

## C. Plans tab

The Membership tab is now **Plans**.
- **Sub-tabs with counts:** All · Membership · PT · Premium PT · Corporate.
- **Status-count line:** for example "Membership 1 active · 2 past · PT 1 active".
- **All:** one card per package, running first, then next, then past.
- **Each card has:**
  - a state badge: Running, On hold, "Next · renewed in advance" or Past;
  - its own payment badge: "Paid in full" or "Balance ₹X";
  - price, trainer, sales rep and payments with receipts.
- **Past cards:** folded, with "Show details".
- **PT sessions:** one bar of Usable now / On hold / Locked (unpaid), with "12 of 24 unlocked". The bar has room for a "Used" part later.

Shots:
- `profile-kabir`: three memberships plus PT with a balance.
- `profile-kabir-plans-scrolled`: further down the same list.
- `profile-nikhil-onhold`: PT on hold, and a folded past membership.
- `profile-zoya-premium`: Premium PT.

- `profile-kabir-pt` and `profile-kabir-membership`: the PT and Membership sub-tabs selected.
- In `before/`, `profile-kabir-membership` shows the old Membership tab. `profile-kabir-pt` has no before-shot, because the old profile had no sub-tabs.

### Data the API doesn't give (API not changed)

| Missing | Effect now |
|---|---|
| Package category on a client sale (`ClientSale`) | The UI guesses: a sale with a PT trainer is Premium PT, every other sale is Membership. A Premium PT sold without a trainer would show as Membership. |
| PT bought on its own, as a sale | `sales` holds only sales with a membership line. The PT card is built from the client's PT fields: total and paid only, no receipts, no sold date, no sales rep. |
| Past and next PT packages | Only the current PT is in the API, so the PT tab never shows past or next PT. |
| Corporate packages | No data, so the Corporate tab is always 0 and shows "No corporate plans for this client." |
| Key fob number and status | Not in `ClientDetail`, so the line always says "Key fob Pending". The list has `keyFobPending` only. |
| PT sessions used | Not tracked, so the bar has no "Used" part yet. |
| Per-package status from the server | Running, next and past come from start and end dates in the browser. The server doesn't send a package-level status. |

## D. Dropdowns

Every remaining native select now uses the shared dropdown. Add follow-up and Log outcome were not touched: they had no native selects.

| Page | Controls |
|---|---|
| Clients | Status filter, Pending item (More filters), profile Details Gender and Inquiry type |
| Leads | Stage filter; Temperature, Follow-up and Unassigned reason (More filters); profile Stage, Gender, Inquiry type, Temperature |
| New lead | Country code, Inquiry type, Gender |
| Convert | Gender, Discount reason |
| Renew / Buy PT / PT quote | Discount reason |
| Change owner | Open follow-ups handover |
| Follow-ups | Type filter |
| Packages, Staff | Status filter |
| Activity | Type filter |
| Integrations | Yes / No / level-above fields |
| SuperAdmin | Tenant filter (always with search: it grows) |

- None of these lists has more than 7 options, so none shows a search box.
- The keys still work: up / down, Enter, Escape, and typing a letter.
- The `dd-*` shots show the closed native select before, and the open list after.

## Tests

- **Shared helper:** `pick()` now tries an exact option name first, so "Male" doesn't pick "Female".
- **13 specs** moved from `selectOption` to `pick()`.
- **Changed expectations:**
  - tab names end with "Plans";
  - the payment badge reads "Balance ₹11,600";
  - the next plan reads "Next · renewed in advance".
- **leads.spec:** the Stage options are read from the open list now. This was the only failure in the first run. The second full run passed 69/69.

## Notes

- `dd-packages-status` was captured on a second pass, because the first pass used the wrong path.
- The capture spec `e2e/visual/clients-plans.spec.ts` is local and not committed, as with earlier batches.
