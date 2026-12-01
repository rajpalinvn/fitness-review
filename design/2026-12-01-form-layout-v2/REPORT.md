# Form layout and locked fields (v2, wired to the edit locks)

**Branch:** `design/form-layout-v2` `7f99a99`. It is made on top of `design/button-scale-v2` (`2ec597e`), which is made from integration `fd59a0f`. **Merge `design/button-scale-v2` first.** This branch replaces `design/form-layout`.

**Checks:** web build, full Playwright suite (67/67, including 1 new test), and shots at 1280 and 1024.
- `before/` is integration `fd59a0f`; `after/` is this branch.
- `se-*` shots: a Sales Executive edits her own new lead, with the mouse over a locked field.
- `ceo-*` shots: signed in as the CEO.
- `ceo-lead-stage-locked-*` and `ceo-client-details-locked-*` are after shots only.

## How a locked field looks
- The value shows as plain text in a grey box with a dashed border and a lock icon. It has the same height and grid cell as the input, so the form doesn't move.
- On hover or keyboard focus, a dark tooltip under the field gives the reason.
- Screen readers get the label, the value, "read only" and the reason.
- **Before:** a locked field was a greyed-out input. Some, such as Source, looked fully editable. A long hint under it named the right ("changing it needs 'Edit locked lead fields'").

## Wired to the real rules (`editLocks`, unchanged)
| Field | When it is read only | Tooltip |
|---|---|---|
| Mobile, Source and its extra field, Inquiry type | Filled, and the user lacks "Edit locked lead fields" | Ask a manager to change |
| Email, Gender, Birth date (fill once) | Filled, and the user lacks that right | Ask a manager to change |
| Name, Temperature, Remarks | Not the owner or a manager (Temperature and Remarks only when filled) | Ask the owner or a manager to change |
| Stage (Details read view) | A trial is running | Locked while a trial runs. It unlocks when the trial ends. |
| FF ID (client) | Always | Added once with Add FF ID; it can't be changed here |

- **Fill once when empty:** an empty Email, Gender or Birth date stays a normal input, with the note "Fill once · after that, ask a manager to change it". The note shows only to users without the right. After saving, the field shows as locked (see `after/se-details-filled-*`).
- **Users with the right** (CEO, RM, CM) see normal inputs. Changing a filled locked field still asks for "Reason for the change", which now spans the full row.

## Layout (kept from v1)
- **Details edit (lead):** Name | Mobile, Email | Gender, Source | Inquiry type, Birth date | Temperature. Remarks and the reason span the full row. Cancel and Save are in the footer from `button-scale-v2`.
- **New lead:** Owner | Branch on one row, then Temperature on its own row. Remarks spans the full row.

## Files
- `components/Field.tsx`: `LockedValue` and `LockedField`.
- `pages/leads/EditLocks.tsx`: only text was added. It now has `ASK_MANAGER`, `ASK_OWNER`, `FILL_ONCE_HINT` and `canLocked`; the rules are unchanged.
- `pages/leads/SourceFields.tsx`: `LockedExtraFields`.
- `pages/leads/LeadProfile.tsx`, `pages/clients/ClientProfile.tsx` and `pages/leads/QuickLead.tsx`.
- `design/styles.css`: `.locked-value` and `.field-full`.
- Tests:
  - New `e2e/specs/edit-locks.spec.ts`. A Sales Executive sees Mobile, Source and Inquiry type read only with "Ask a manager to change", fills an empty Email, saves, and sees Email locked.
  - `trials.spec.ts`: Stage is now checked as read only with its reason, instead of as a disabled select.

The `.form-contents` fieldset is no longer used. Its CSS rule in `styles.css` can go. There are no API or rule changes.

## For the TEAMMATE (not fixed: app logic)
`useAction` in `LeadProfile.tsx` never sets `busy` back to false after a request succeeds, and integration does the same (see `before/se-details-filled-*`).
- After one save, "Save changes" stays disabled the next time Details edit opens.
- After one Stage change, the Stage select stays disabled until the profile reloads.
