# Teammate report: Filter lists show the role and branches (2026-11-24)

## What merged

- Merged `teammate/filter-staff-labels` into `integration` as merge commit **40b7c3d (progress note 44928b7)**. `integration` is pushed and the branch is deleted.

## What changed

- **API:** the people in these filter lists now come back as a `StaffFilterOption`:
  - `GET /api/v1/leads/owners`
  - `GET /api/v1/clients/owners`
  - `GET /api/v1/clients/sales-reps`
  - `GET /api/v1/follow-ups/assignees` (in `people`)
- **`StaffFilterOption` fields:** `id`, `fullName`, `roleName`, `roleShort` and `branches`.
  - `roleShort` comes from `Roles.ShortName`, or the role name when that is empty.
  - `branches` lists the person's active branches. It is empty for a company-wide role, and the web shows "All branches".
- **Where it comes from:** the new `StaffPicker.FilterOptionsAsync` uses the same role and branch lookup as the staff picker. The old `ClientPersonOption` and `FollowUpAssigneeOption` records are removed.
- **Web:**
  - The Clients **Owner** filter now uses `staffOptions`, like the other lists, so it shows the role and branch too.
  - The OpenAPI file and the TS client are regenerated.
- **For DESIGN:** `staffSub` shows `roleName · branches` today. `roleShort` is in the data if DESIGN wants "Name (SE)".

## Tests

- **.NET: 436/436.** New checks on `roleShort`, `roleName` and `branches` for:
  - Leads owners (`StaffPickerTests`);
  - Clients owners and sales reps (`ClientTests`);
  - Follow-ups assignees (`FollowUpsPageTests`).
- **Playwright: 64/64.** Run 1 failed in `followups-page.spec.ts`, because the assignee option now reads "Priya Shah" with "Sales Executive · Sector 31" under it. That is the intended result, so the expected text was updated, and run 2 passed.

## Migration

None.
