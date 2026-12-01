# Audit batch 7 · DataTable

**Branch:** `design/data-table` `ee4b748`, made from integration `b029126`. Not merged.

**Checks:** web build, full Playwright suite (63/63), and shots at 1280 and 1024.

**Shots:** `before/` is integration `b029126`; `after/` is this branch. They cover Activity, Activity → Details, Sales rules, Lost reasons, Staff and Branches.

## What changed
A new file, `components/DataTable.tsx`, holds two components taken out of `ResourcePage`:
- **`DataTable`:** the admin table. It draws the headers (a sort button when the column has a sort key), the rows and an optional actions column. It also draws one state row for loading, an error or an empty list, and that row's `colSpan` is always the real column count.
- **`Pager`:** Previous / "Page n of m" / Next, with the chevron icons, and an optional note after the page count.

Where they are used:
- **ResourcePage:** every admin and settings list. It looks the same as before.
- **Activity:** the table and the pager. The pager keeps its "· N total" note and now has the same chevrons as the other pagers.
- **Sales rules → Payment methods:** the table. The SuperAdmin view adds a Tenant column, and its empty, loading and error rows were 4 columns wide in a 5-column table. They now span all 5.

`Column` is now exported from `DataTable`. `ResourcePage` still exports it, so pages that import it from there are unchanged.

## Visible fix
On Activity, the Details button sat in a `td` that was itself `display: flex` (`td.row-actions`). The cell left the table layout: its row border was missing and the button sat at the top of the row (see `before/ceo-page-activity-1280.png`). The button now sits in `.row-actions` inside the cell, as on every other admin list. It is centered in the row, and the border is back.

There are no new colors or fonts, and no API or data changes.
