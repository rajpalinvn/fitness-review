# Form layout: Details edit and New lead, plus a locked-field style

**Branch:** `design/form-layout` `712a469`. It is made on top of `design/button-scale` (`701e240`), because both change the same Details forms. **Merge `design/button-scale` first.**

**Checks:** web build, full Playwright suite (66/66), and shots at 1280 and 1024.
- `before/` is integration `8fd54d1`.
- `after/` is this branch.
- `*-locked-*` are after shots only. Before this branch, the lead's Stage was a greyed-out select, and FF ID was a disabled input (see `before/ceo-client-details-edit-*`).

All shots are signed in as the CEO.

## Read-only (locked) fields: ready for the lock rules
New `LockedField` in `components/Field.tsx`:
```tsx
<LockedField label="Owner" value="Priya Sharma" />                // reason defaults to "Ask a manager to change"
<LockedField label="FF ID" value="FF-1042" mono why="…" />          // own reason
```
- The value shows as text on the line where the control would be, with a dashed border, a grey fill, and a lock icon on the right.
- On hover or keyboard focus, the reason shows as a dark tooltip under the field. The default reason is "Ask a manager to change".
- Screen readers get the label, the value, "read only" (`aria-readonly`) and the reason.
- For the lock rules: render `LockedField` in place of the input when a field is locked. It keeps the same height and grid cell, so the form doesn't move.

It is used now in two places:
- **Client Details, FF ID**, with its own reason: "Added once with Add FF ID; it can't be changed here".
- **Lead Details, Stage while a trial runs**, with its own reason: "Locked while a trial runs…".

## Layout
- **Details edit (lead):** fields come in pairs: Name | Mobile, Email | Gender, Source | Inquiry type, Temperature | Stage, then Birth date. Remarks spans the full row. Cancel and Save are in the footer row from `design/button-scale`.
- **Details edit (client):** Remarks spans the full row.
- **New lead:** Owner | Branch are now one row. Before, Branch sat alone under Owner. Temperature is its own row, because its pills are shorter than an input and didn't line up next to the Owner box. In More details, Remarks spans the full row. The footer is unchanged.
- **Hints:** they stay directly under their own field, and a long hint no longer shares its row with a tall textarea.

## Files
- `components/Field.tsx`: `LockedField`.
- `design/styles.css`: `.locked-value`, `.field-full`.
- `pages/leads/LeadProfile.tsx`, `pages/clients/ClientProfile.tsx` and `pages/leads/QuickLead.tsx`.
- `e2e/specs/trials.spec.ts`: Stage is now checked as read only (`aria-readonly`), with its reason, instead of as a disabled select.

There are no API or data changes, and no new colors or fonts.
