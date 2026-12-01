# Button sizes: one scale

**Branch:** `design/button-scale` `701e240`, made from integration `8fd54d1`. Not merged.

**Checks:** web build, full Playwright suite (66/66), and shots at 1280 and 1024. `before/` is integration `8fd54d1`; `after/` is this branch. All are signed in as the CEO.

## The scale
| Size | Height | Use |
|---|---|---|
| `.btn-sm` | 30px | Buttons inside cards and rows: Log outcome, Add follow-up, Create PT quote |
| `.btn` (md) | 38px, the same as a text input | Page, form and dialog buttons |
| `.btn-lg` | 44px | New; not used yet |

The heights come from the new tokens `--control-h-sm`, `--control-h-md` and `--control-h-lg`. Icon-only buttons (`.icon-btn`, `.btn-xs`) keep their own square size. There are no new colors or fonts.

## Fixed
- **Details edit (lead and client):** Cancel and Save changes were stretched into boxes 93px tall that shared one form cell. Now they sit in a footer row across the form, right-aligned, at normal size, with a line above them. A form error spans the full row.
- **Profile action stack:** the gap between Convert to Client and Book trial was 16px, but the gap between Book trial and More was 8px. Every gap is now 8px. On the client profile, Buy PT, Renew and Book trial are now in one stack. Before, they were three separate blocks, each with its own top padding.
- **Quick actions (Call, WhatsApp, Email, Follow-up):** at 1024 they show only an icon and were 36px tall, against 38px with labels. They are now 38px at both widths.

## Other buttons checked
I added a check to the screenshot capture that measures every button on all 78 screens at both widths. It flags any button taller than 46px, shorter than 28px, or wider than 420px (apart from full-width ones).
- **Before:** only the Details edit Cancel and Save on the client profile were flagged (93px tall).
- **After:** nothing is flagged.

## Files
- `design/tokens.css`: the size tokens.
- `design/styles.css`: the size scale, `.form-foot`, and a removed extra margin in `.pd-bottom`.
- `pages/leads/LeadProfile.tsx` and `pages/clients/ClientProfile.tsx`.
