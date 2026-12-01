# Button sizes: one scale (v2)

**Branch:** `design/button-scale-v2` `2ec597e`, made from integration `fd59a0f`. Not merged.
- It replaces `design/button-scale`, which conflicts with integration now. Don't merge the old branch.
- `design/form-layout-v2` and `design/profile-left-v2` sit on top of this one, so merge it first.

**Checks:** web build, full Playwright suite (66/66), and shots at 1280 and 1024. `before/` is integration `fd59a0f`; `after/` is this branch. All are signed in as the CEO.

## Kept from v1
- **The scale:** `.btn-sm` 30px, `.btn` 38px (the height of a text input), `.btn-lg` 44px. The heights come from the tokens `--control-h-sm`, `--control-h-md` and `--control-h-lg`.
- **Details edit (lead and client):** Cancel and Save changes were boxes 93px tall. They are now normal-size buttons, right-aligned in a footer row (`.form-foot`) across the form.
- **Profile action stack:** the gaps are an even 8px (one used to be 16px). On the client profile, Buy PT, Renew and Book trial share one stack.
- **Quick actions at 1024:** the icon-only buttons are now 38px tall.

## New in v2
**Book PT trial** (client profile, new on integration): its two-line label ("Book PT trial" with "Assessment" under it) made it 49px tall, while every button around it is 38px. Its label now reads on one line: "Book PT trial · Assessment". The button's accessible name still starts with "Book PT trial".

## Button check (every button, 78 screens, both widths)
| | Flagged |
|---|---|
| Integration `fd59a0f` | Details edit Cancel / Save (93px tall, lead and client); Book PT trial (49px tall) |
| This branch | none |

## Conflict resolved
On the client profile, integration's `BookTrialButton pt={…}` now sits in the merged action stack.

## Files
- `design/tokens.css` and `design/styles.css`.
- `pages/leads/LeadProfile.tsx` and `pages/clients/ClientProfile.tsx`.

There are no API changes, and no new colors or fonts.
