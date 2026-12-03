# Design · Clients sticky · 2026-12-03

Branch `design/clients-sticky` at `fab377a`, made from integration `6df911e`. UI only. Not merged.

The reference is mockup Part 14, `features/clients` at commit `c6e9b3a` (decision #143).

**Checks**
- The web build passes.
- Full Playwright suite: 76/76 passed on the first run, the new spec included. No existing spec needed changes.
- New spec `e2e/specs/clients-sticky.spec.ts`. It runs at 1280 and 1024 and checks:
  - the table scrolls inside its box, and the page itself doesn't scroll sideways;
  - Name & mobile and Ends on stay put when scrolled, and the other columns pass under them;
  - no badge, title, line or button spills out of its cell;
  - pending chips stack;
  - Ends on has no badge, and each row has one status badge in Membership;
  - the words "N days left" and "Ends today";
  - one "PT work" label, above its cards and not inside a card grid;
  - the filter chip "PT · Never assessed".
- Its data comes from `e2e/support/clients-seed.ts`: a new company with two branches and four clients, all on +91 98765 numbers.

## About the shots

- 3 shots at 1280 and 1024, in `before/` and `after/` with the same names:
  - `list`: the list at the start;
  - `list-scrolled`: the table scrolled to the far right;
  - `ptwork-filter`: Never assessed picked.
- The shots use real e2e data:
  - Active: Annual Membership Gold Plus, 364 days left;
  - a part payment, so a balance and Payment due;
  - Renewal due: 10 Day Pass, 9 days left;
  - Ends today: 3 Day Pass.
- Every mobile is in the +91 98765 range.

## Changed (UI only)

| Area | Change | Shots |
|---|---|---|
| Table scroll | The table has a fixed layout with a 1360 px minimum width, as the mockup's `.table-scrollx`. It scrolls sideways inside its own box. Name & mobile (210 px) and Ends on (170 px) stay fixed on the left, with a soft shadow at their edge. The other columns pass under them. | `list-scrolled` |
| Column widths | Fixed widths, the mockup's numbers: Membership 190, PT 190, Balance due 150, Pending 160, Sales rep 150, Branch 120. Actions is 150. The widths are set by class, not by column number, because the app leaves out the Branch column when one branch is picked. Text wraps at words inside each cell and nothing spills out. Pending chips stay stacked. | `list` |
| Status badge | The status badge moved from Ends on to the Membership column, under the package name: **Active** (green), **Membership renewal due · N days** or **Membership ends today** (amber), **Expired** (red, as the mockup) or **Ex-client** (grey). | `list` |
| Ends on | The date, then plain words, with no badge: "364 days left", "Ends today", "Ended 5 days ago". The "Membership … · PT …" line for different end dates stays. | `list` |
| PT work | The five PT cards now have "**PT work**" on its own line above them. Before, they had no label. Each card has its mockup sub-label, for example "Never assessed · no PT trial yet". The filter chip reads "**PT · Never assessed**"; it was "Never assessed". | `list`, `ptwork-filter` |

## Not changed: gaps (for TEAMMATE)

| What | Mockup | App |
|---|---|---|
| Renewal lines per package | Ends on shows one line per package that needs renewal ("PT renewal due · 3 days", "Membership expired · PT on hold"). | `ClientListItem` has one status and one `daysLeft`. Ends on shows "N days left" and the Membership badge says "Membership renewal due · N days". |
| Meta badge | A "Meta" badge after the name for synced people. | There is no synced flag in `ClientListItem`. |
| Expired and Ex-client in the shots | Seeded in the mockup. | The server back-dates a sale only within this month, so the e2e data can't make them. The code paths are there: "Ended N days ago", a red Expired badge and a grey Ex-client badge. |
| Pending issue | The "Pending issue · item" chip. | The API has FF ID, key fob and payment only. |

## Notes

- The capture spec `e2e/visual/clients-sticky.spec.ts` is local and not committed, as with earlier batches.
- The shots are taken with a 1100 px tall window, not as full-page shots. A full-page shot at 1280 drew the page shifted left. The live page doesn't do that: the new spec checks that the page has no sideways scroll.
- The status badge colours (`listBadge`) are local to the list. The profile's `statusBadge`, where Expired is amber, is not changed.
