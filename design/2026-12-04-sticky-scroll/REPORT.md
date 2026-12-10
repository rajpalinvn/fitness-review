# Sticky timeline + modern scrollbars

- Branch: `design/sticky-scroll`, made from integration `c2732ce`. It is pushed and not merged.
- Scope: UI only. No API or DB changes.
- Widths checked: 1280 and 1024.
- Test data: mobiles only in the +91 98765 range.

## 1. Timeline tab: sticky filters and legend

This applies to the lead profile and the client profile.

- **Top:** the filter chips (All / Follow-ups / Notes / WhatsApp / Milestones) and the "Filter by role" row stick to the top of the timeline scroll area. Both sit in one new `.tl-head` block.
- **Bottom:** the colour legend (Follow-up, PT / trial, Sale / message, Note, Owner / system, Lost) sticks to the bottom of the scroll area, just above the note / follow-up composer.
- **Between them:** only the events list scrolls. The open follow-ups block is part of that list.
- **Short timeline:** the legend still sits at the bottom, above the composer, not in the middle of the panel.
- **How it works:**
  - The scroll area (`.pd-scroll`) drops its top and bottom padding only when it holds a timeline, so both blocks stick flush.
  - Both blocks have a solid surface background, so entries pass under them.
  - Other tabs (Tasks, Details, Docs, Plans) are unchanged.

Files changed:
- `apps/web/src/pages/leads/ProfileParts.tsx` (the `TimelinePanel` markup)
- `apps/web/src/styles.css`

## 2. Scroll areas in the app

| # | Area | Class | Direction | Look |
|---|---|---|---|---|
| 1 | Main page (every list and settings page) | document (`html`) | vertical | **Page** |
| 2 | Lead / client profile, left column | `.pd-left` | vertical | Inner |
| 3 | Lead / client profile, tab content (Timeline, Tasks, Details, Docs, Plans) | `.pd-scroll` | vertical | Inner |
| 4 | Side drawers (forms, filters) | `.drawer-body` | vertical | Inner |
| 5 | Drawer-mode screens (Convert, Renew, Buy PT, Book trial) | `.dm-body` | vertical | Inner |
| 6 | Modals | `.modal-body` | vertical | Inner |
| 7 | Dropdown menus (More, user menu) | `.dd-menu` | vertical | Inner |
| 8 | Searchable dropdown lists | `.ss-list` | vertical | Inner |
| 9 | Top search results | `.tb-search-list` | vertical | Inner |
| 10 | Pick lists (branch / item pickers) | `.pick-list` | vertical | Inner |
| 11 | Permissions grid | `.perm-wrap` | both | Inner |
| 12 | Tables | `.table-wrap` | horizontal | Inner |
| 13 | Activity: change list and value boxes | `.change-list`, `.change-row pre` | vertical | Inner |
| 14 | Text areas (composer, notes) | `textarea` | vertical | Inner |

The sidebar does not scroll on its own. It is `100vh` with no overflow.

## 3. The two scrollbar styles

The colours come from design tokens (`--color-primary`, `--color-text-muted`, `--color-text`) through new `--sb-*` tokens on `:root`.

| | **Page** (main window) | **Inner** (panels, drawers, modals, dropdowns, tables) |
|---|---|---|
| Size | 12px, 6px visible thumb | 8px, 4px visible thumb |
| Thumb | Brand blue, 45% | Grey (muted text), 28% |
| Area hovered | (always) | Thumb darkens to 55%, which shows which area scrolls |
| Scrollbar hovered | Thumb grows to 8px and goes 75% blue; a light blue track shows | Thumb grows to 6px; a light grey track shows |
| Dragging | 75% blue | Grey 75% |
| Track | Invisible until hovered | Invisible until hovered |
| Shape | Pill | Pill |

**Light and dark theme**
- The app has no dark theme today.
- The `--sb-*` tokens are built from the colour tokens, so a dark theme that redefines those gets matching scrollbars.
- A `:root[data-theme="dark"]` block already raises the opacity, because light thumbs on a dark surface need more weight.

**Browsers**
- **Chromium, Edge, Safari:** styled with `::-webkit-scrollbar`.
- **Firefox:** uses `scrollbar-width` (page `auto`, inner `thin`) and `scrollbar-color`, inside `@supports not selector(::-webkit-scrollbar)`.
  - That guard matters: Chromium 121+ ignores the `::-webkit-scrollbar` rules on any element that has `scrollbar-color` set.
  - Firefox can't set the shape, so there the two looks differ by width and colour only.
- **Not tested:** no Firefox build is installed for Playwright on this machine, so Firefox was not run. Only Chromium was checked.

## Tests

- **Web build:** passes.
- **New `e2e/specs/timeline-sticky.spec.ts`:**
  - Covers the lead and client Timeline at 1280 and 1024, scrolled to the top, the middle and the end.
  - Checks that the filters stay flush at the top of the scroll area and the legend stays flush at the bottom.
  - Checks that the chips, "Filter by role" and the legend items stay in view.
  - Checks that the legend sits directly above the composer, and that entries pass under the filters rather than over them.
- **New `e2e/support/timeline-seed.ts`:** the GST seed plus 18 notes on a lead and on a client, so the timeline scrolls.
- **Full suite:** 87 of 87 passed.

## Shots

Both folders hold 8 views at 1280 and 1024. Real scrollbars are shown; Playwright hides them by default.

- `lead-timeline-top`, `lead-timeline-scrolled`, `lead-timeline-end`, `client-timeline-scrolled`: sticky filters and legend, plus the inner scrollbar.
- `lead-left-column`: the profile's left column scrollbar.
- `page-scroll`: Activity, the main page scrollbar.
- `dropdown-list`: the Collections branch dropdown.
- `convert-scroll`: the Convert to client screen.

## Gaps / notes

- **Firefox not run:** there is no Firefox build for Playwright here, so the CSS is written to spec but has not been looked at.
- **No dark theme yet:** the dark scrollbar values can't be seen until one exists.
- **Stacked filters at 1024:** at 1024 the two rows of filters take about 80px at the top of the timeline. A future option is to fold "Filter by role" into one dropdown.
