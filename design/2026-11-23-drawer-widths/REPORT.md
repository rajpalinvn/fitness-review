# D1 · Form drawer widths

**Branch:** `design/drawer-widths` `8216b32`, made from integration `c5e2d77`. Not merged.

**Checks:** web build, full Playwright suite (63/63), and shots at 1280 and 1024.

**Shots:** `before/` is integration `c5e2d77`; `after/` is this branch. Names are `ceo-<drawer>-<width>.png`.

## What changed
Form drawers had the profile drawer's width: 880px at 1280, and 92% of the screen at 1024. Short forms stretched; for example, the Lost reason Name box was 860px wide.

They now size to their form:
- **560px, one column:** Add lead source, Add lost reason, Add trainer type, and any other plain settings form.
- **760px, two columns:** New lead, New package, Add branch, and Add staff member (any form with titled sections).
- **Both are capped at 92vw**, so on a narrow tablet they never cover the whole screen.

Profile drawers (Lead, Client, Convert, Renew, Buy PT, Book trial) are unchanged. They still follow the Display width setting.

## Files
- `components/Form.tsx`: `Drawer` takes `size` ("narrow" by default, or "wide"). A `FormModal` with sections opens wide.
- `QuickLead.tsx` and `PackagesPage.tsx` use `size="wide"`.
- `design/tokens.css`: `--drawer-form-narrow: 560px` and `--drawer-form-wide: 760px`.
- `design/styles.css`: `.drawer-narrow` and `.drawer-wide`.

There are no new colors or fonts, and no API or data changes.

## Notes
- Not shot: Add role. Its button didn't match in the capture.
- The staff form's "two children with the same key" warning is still in integration. `design/staff-keys` fixes it.
