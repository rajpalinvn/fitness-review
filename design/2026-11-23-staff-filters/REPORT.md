# P3 · Staff filters

**Branch:** `design/staff-filters` `bb42758`, made from integration `1867ec3`. Not merged.

**Checks:** web build, full Playwright suite (64/64, including 1 new test), and shots at 1280 and 1024.

**Shots:** `before/` is integration `1867ec3`; `after/` is this branch. Names are `<role>-<screen>-<width>.png`.

## What changed
- **Leads → Owner filter:** each person now has their role on a small grey second line (for example, "Priya Sharma", then "CEO"). Filters keep the full role name.
- **Follow-ups → Assigned to:** this is now a searchable select (type to narrow), not a native select. "Assigned to me" and "Everyone" stay at the top.
- **At 1024, hidden filters are now in More filters.** Below 1024 the filter bar hides some filters to save room, and before this change you couldn't reach them on a tablet. They now appear at the top of More filters, and only at tablet width:
  - Leads: Owner, Source and Branch.
  - Clients: Sales rep and Branch.
- **Clients → Sales rep** uses the same staff-row helper. It still shows the name only (see below).

## Needs the TEAMMATE (API), so not done
The grey "role · branch" line needs data that these filter APIs don't send:

| Endpoint | Sends today | Needed |
|---|---|---|
| `GET /api/v1/leads/owners` (`LeadOwnerOption`) | id, fullName, roleName | + branches |
| `GET /api/v1/clients/owners` and `/clients/sales-reps` (`ClientPersonOption`) | id, fullName | + roleName, branches |
| `GET /api/v1/follow-ups/assignees` (`FollowUpAssigneeOption`) | id, fullName | + roleName, branches |

Once they send these fields, the screens show them with no further UI change, because `staffOptions` already renders role · branches. Until then, two people with the same name and role still look the same in a filter.

## Files
`LeadsPage.tsx`, `ClientsPage.tsx`, `FollowUpsPage.tsx`, `e2e/specs/leads.spec.ts` (new tablet test) and `e2e/specs/followups-page.spec.ts` (the searchable filter). There are no CSS, API or data changes; the change uses the existing `.tablet-only-filter` class.
