# P1 + P2 · Picker rows "Name (SE)"

**Branch:** `design/picker-short-role` `6e1b3a0`, made from integration `78e155b`. Not merged.

**Checks:** web build, full Playwright suite (63/63), and shots at 1280 and 1024.

**Shots:** `before/` is integration `78e155b`; `after/` is this branch. Names are `<role>-<screen>-<width>.png`, signed in as the CEO, RM or CM.

## P1 · Staff picker rows (done)
Every `StaffPick` row now reads:
```
Rahul Sharma (SE)          ← line 1, bold: name + short role
Golf Course Road           ← line 2, grey: branches ("All branches" for a company-wide role)
```
- This covers Owner (profile and bulk), Assigned to, Sales rep, and Trainer (Convert, Book trial, Buy PT, PT quote, Change trainer).
- For trainers, line 2 also shows the trainer type, for example "Sector 31 · PT Level 2 (L2)".
- The "lead owner" note in Assigned to now follows the name with a dot: "Neha Kapoor (SE) · lead owner". Before, it was a second set of brackets.
- The picked name shows in the field as "Rahul Sharma (SE)". Typing "SE" filters by role.

Filters are unchanged: they keep the full role name (the rule from the inventory).

## P2 · Older pickers (wired, needs the TEAMMATE to show)
New lead → Owner, Move → Follow-up person, Pick the follow-up person, PT quote → Ask, and Book trial → Approval asked from now use the same row helper (`staffPickOptions`). They show "Name (SE)" + branch as soon as their API sends the fields; until then they show the name, with the full role on line 2, as before (see `after/rm-move-person-1280.png`).

**API change needed (TEAMMATE):**

| Endpoint / DTO | Sends | Add |
|---|---|---|
| `GET /api/v1/leads/owner-options` (`LeadOwnerOption`): New lead Owner, Move, Pick person | id, fullName, roleName | `roleShort`, `branches` |
| `QuoteAskOption` (PT quote → Ask) | id, fullName, roleName | `roleShort`, `branches` |
| `TrialApproverOption` (Book trial → Approval asked from) | id, fullName, roleName | `roleShort`, `branches` |

No UI change is needed after that.

## Files
- `components/SearchSelect.tsx`: new `staffLabel` and `staffPickOptions`. `staffOptions` stays for filters.
- `components/StaffPick.tsx`: rows use `staffLabel`.
- `LeadDialogs.tsx`, `QuickLead.tsx`, `QuoteBox.tsx`, `TrialMode.tsx` and `FollowUpDialogs.tsx`.
- `e2e/specs/staff-picker.spec.ts` checks "Priya Shah (SE)" and "Sector 31".

There are no CSS, API or data changes.

## Merge note
This branch merges cleanly with `design/ask-owner-branch`, `design/staff-filters`, `design/page-head-filters`, `design/data-table` and `design/drawer-widths`.
