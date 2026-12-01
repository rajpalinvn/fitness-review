# Today card grid and the Clients filter box

**Branch:** `design/grid-filters` `f19ba0f`, made from integration `8fd54d1`. Not merged.

**Checks:** web build, full Playwright suite (66/66), and shots at 1280 and 1024. `before/` is integration `8fd54d1`; `after/` is this branch. All shots are signed in as the CEO.

## Today: an even grid
**Before:** the cards were laid out by `auto-fit`. At 1280, 11 cards made rows of 5, 5 and 1, so "Flagged payments" sat alone. At 1024, they made rows of 3, 3, 3 and 2.

**Proposed and applied:**
- The page picks the number of columns that leaves the fewest empty cells: 5 or 4 on a desktop, 3 or 4 on a tablet.
- The first card fills any cells that are left over. It is always the most urgent one, "Overdue or not set".

| Cards | 1280 | 1024 |
|---|---|---|
| 11 (CEO) | 3 rows of 4; Overdue spans 2 | 4 rows of 3; Overdue spans 2 |
| 10 | 2 rows of 5 | 4 columns; Overdue spans 3 |
| 9 | 5 columns; Overdue spans 2 | 3 rows of 3 |
| 8 | 2 rows of 4 | 4 columns |

Roles see different numbers of cards, so the layout is worked out from the count, not fixed to 11. Every row is full, and the most urgent card gets the extra room. If the mockup should instead use a fixed 6 columns (2 rows of 6, with narrower cards), that is a small change.

## Clients filter box
**Before:** "Filter: name, mobile, email, client no, FF ID" was cut off at 1280 ("…email, clie"). The box is only about 230px wide there, next to four filters.

**After:** the placeholder reads "Name, mobile, client no, FF ID" and fits. Hovering the box shows the full list ("Filter by name, mobile, email, client no or FF ID"). Search by email still works.

I also tried a wider box (240px+). It pushed "Clear all" onto a second line at 1280, so I kept the shorter text instead.

## Noticed, not changed
The Clients summary cards are two groups of 5. At 1024 each group makes rows of 3 and 2. I didn't change that, because it is two separate groups and not part of this item.

## Files
- `pages/TodayPage.tsx`: `fit` and `stripStyle`.
- `design/styles.css`: `.today-strip`.
- `pages/clients/ClientsPage.tsx`.

There are no API changes, and no new colors or fonts.
