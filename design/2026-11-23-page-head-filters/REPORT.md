# Audit batch 6 · PageHead and FilterBar

**Branch:** `design/page-head-filters` `2c21167`, made from integration `b029126`. Not merged.

**Checks:** web build, full Playwright suite (63/63), and shots at 1280 and 1024.

**Shots:** `before/` is integration `b029126`; `after/` is this branch. There are 12 pages at both widths: Leads, Clients, Follow-ups, Packages, Activity, Roles & permissions, Sales rules, Display, Settings values, Lost reasons, Staff and Branches.

This is a refactor, so the pages should look the same. They do: some files differ byte for byte, but only because each capture run seeds its own data (emails, codes and times).

## What changed
A new file, `components/PageHead.tsx`, has three components:
- **`PageHead`:** the mockup's `.page-head`. It takes a breadcrumb (`crumbs`), a muted note such as the count (`note`, `noteId`), and buttons at the right (`actions`). Anything else, such as the `.page-actions` slot that a tab fills, goes in `children`.
- **`Crumbs`:** "Settings / <page>". It replaces the same hand-written `<nav>` in 11 pages.
- **`FilterBar`:** the mockup's `.filter-bar`. With `onSubmit` it is a search form (ResourcePage, so Enter applies the typed text); otherwise it is a plain row.

Where they are used:
- **PageHead:** Leads, Clients, Packages, Activity, Roles & permissions, Sales rules, Display and Settings values, plus every ResourcePage screen (Branches, Staff, Roles, Lead sources, Lost reasons, Regions, Tax categories, Trainer types, Companies, Menus).
- **FilterBar:** Leads, Clients, Follow-ups, Packages, Activity, Roles & permissions (both bars), Sales rules, Settings values and ResourcePage.

The old `.toolbar` and `.search` styles are removed from `styles.css`. The last `.toolbar` (the Reset button's place on Settings values before its slot is ready) now uses `FilterBar`.

There are no new colors or fonts, and no API or data changes.
