# Top-bar search polish (Ctrl K)

**Branch:** `design/search-polish` `e73d5cc`, made from integration `9e37021`. Not merged.

**Checks:** web build, full Playwright suite (66/66), and shots at 1280 and 1024. `global-search.spec.ts` now checks the formatted mobile, the key-hint footer, Create lead from a number, and Clear recent.

**Shots:** `before/` is integration `9e37021`; `after/` is this branch. All are signed in as the CEO.

| Shot | State |
|---|---|
| `search-empty` | Opened with nothing typed and no recent searches |
| `search-results` | "sh": Leads, Clients and Staff groups, with ↓ ↓ to the third row |
| `search-long` | "98765": many leads and a client |
| `search-nomatch` | No match for text |
| `search-nomatch-number` | No match for a number |
| `search-recent` | Opened again after a search: Recent searches |

## What changed (mockup `design/fitness` top-bar search)
- **Rows:** the mobile now reads "+91 98765 20011 · Sector 31", in the same format as the lead list and mobile first as in the mockup. Before, it was a raw "+919876520011" after the branch. Names and subtitles cut off with "…" instead of wrapping, and badges stay on one line.
- **Staff avatars:** they now show the person's initials ("KS"). Before, they showed "K(", because the initials were taken from "Kabir Shah (SE)".
- **Long lists:** the list scrolls inside the panel (at most 60% of the screen height, or 480px). The arrow keys keep the active row in view.
- **Footer:** the mockup's `.pal-foot` names the keys: ↑ ↓ move, Enter open, Esc close.
- **Empty state:** a search icon, "Type 2 or more letters" and "Name, mobile, email, client no or FF ID".
- **Recent searches:** the section has a "Clear" link. Recent rows use a muted search icon in place of an avatar.
- **No match for a number:** as in the mockup, a "Create lead with this number" button. It opens New lead with the mobile filled in (the last 10 digits). It shows only to staff who can create leads. Text with no match keeps the plain "No match for "…"." line.

## Files
- `components/TopSearch.tsx`.
- `components/Layout.tsx`: New lead can open with a mobile number. It reuses the existing `QuickLead` `mobile` prop.
- `styles.css`: `.tb-search-list` and the search rows.
- `e2e/specs/global-search.spec.ts`.

There are no new colors or fonts, and no API or data changes.

## Note
In my capture, pressing Ctrl K straight after a page load sometimes didn't open the panel, while clicking the box always did. The suite's Ctrl K test passes, so I didn't change the shortcut.
