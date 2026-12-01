# Teammate report: design/staff-picker merged (2026-11-23)

## What merged

- Merged `design/staff-picker` (cdb2b6d, with the picker-overflow cherry-pick 0c179a8) into `integration` as merge commit **97b8d41 (progress note 3bb2581)**. `integration` is pushed and the branch is deleted.

## Changes (DESIGN)

- The new `StaffPick` component: a branch step, then the person, with a warning under it.
- Two-line rows in the list: the name, then "role · branches".
- It is wired into these pickers:
  - Owner and Assigned to (lead dialogs and follow-ups);
  - Sales rep (Convert);
  - the trainer (Convert, Buy PT, quote, PT trial).
- New `staff-picker.spec.ts`.

## Conflict

- **`SearchSelect.tsx`:** 0c179a8 is the same fix as 6e47176, which was merged yesterday. I checked that the two diffs are identical, then kept DESIGN's file, which is that fix plus the staff-picker rows.

## Tests

- Web typecheck OK.
- **Playwright full suite: 61/61, first run.**
- No server change, so .NET tests were not re-run.

## Migrations

None.
