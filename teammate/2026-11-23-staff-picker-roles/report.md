# Teammate report: Staff picker roleShort and assign gate (2026-11-23)

## What merged

- Merged `teammate/staff-picker-roles` into `integration` as merge commit **134b7db (progress note f3403fa)**. `integration` is pushed and the branch is deleted.

## What changed

- **`roleShort` on every option:** every `StaffPickOption` (the Owner, Assigned to, Sales rep and Trainer pickers) has the role's short name, such as "SE", "CM" or "MXM". It comes from `Roles.ShortName`, or the role name when that is empty. The convert's `SalesRepOption` has it too.
  - DESIGN can now show "Name (SE)" with the branch on line 2 (their P1 / P2).
- **`GET /api/v1/staff-picker` permission gate:**
  - Owner and Sales rep need `leads.assign`.
  - Assigned to needs `leads.assignFollowUp`.
  - Without the permission the call gets 403: "Your role can't pick staff here."
  - Trainer is not gated.
- **Convert sales rep:** without `leads.assign` (SE, MXM) the rep list is only me, on any sale, cross-branch or not. The web shows "Sales rep: You · locked" instead of the picker.

## Please check

- **The grid gives the SE "Assign a follow-up to another staff" = Own.** So an SE can still list staff for **Assigned to** on their own leads; only Owner and Sales rep are closed to them. The MXM has neither permission and is closed for all three.
- If the SE must not list staff for Assigned to either, it is a grid change: set the SE to None on that row. No code change is needed.

## Tests

- **.NET: 436/436** on run 2. On run 1 my new test assumed the SE was blocked for Assigned to; the grid says otherwise, and the test now follows the grid.
- **`Staff/StaffPickerTests`:**
  - option `roleShort` is "SE";
  - the MXM gets 403 for Owner, Assigned to and Sales rep;
  - the SE gets 403 for Owner and Sales rep, and 200 for Assigned to;
  - the SE's convert rep list is only themselves.
- **Playwright: 63/63.**

## Migration

None.
