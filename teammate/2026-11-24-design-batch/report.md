# Teammate report: DESIGN batch merged (2026-11-24)

## What merged

The batch is merged into `integration`; the progress note is **c87e44e**. `integration` is pushed, and the 5 remote branches are deleted.

| Branch | Commit | Merge |
|---|---|---|
| design/drawer-widths | 8216b32 | baf014f |
| design/staff-filters | bb42758 | db3e981 |
| design/field | 28dad4d | 02a7fd9 |
| design/page-head-filters | 2c21167 | e682bda |
| design/data-table | ee4b748 | 50e5f25 |

## Conflicts fixed by hand

- **`pages/PackagesPage.tsx` (field):**
  - DESIGN's new `<Field label="People" hint=...>` replaces the old `div.field`.
  - The hint uses the Buddy wording ("Buddy PT: both must be clients…") from the pt-buddy rename.
  - No "Couple" text is left in `apps/web/src`.
- **`components/ResourcePage.tsx` (data-table):**
  - The imports keep `FilterBar` and `PageHead` from page-head-filters, and `DataTable`, `Pager` and `Column` from data-table.
  - The `TableState` import is dropped, because the table now lives in `DataTable.tsx`.

## Tests

- **Typecheck:** clean.
- **Playwright:** 64/64.

## Migration

None.
