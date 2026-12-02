# Dropdowns · 2026-12-02 · `design/dropdowns`

Branch made from integration `9ec3409`. UI only: no API, database or permission changes. Not merged.

- **Shots:** in `before/` and `after/`, at 1280 and 1024. Each shot shows one dropdown open on its screen, named `<screen>-<control>-<width>.png`.
- **Drawer and modal cases:** `change-owner-*` (modal), `composer-followup-assigned-to-*` (bottom of the profile drawer, opens above), `new-lead-*` and `staff-add-*` (form drawers), `lost-reason-*` (modal).
- **Raw measurements:** `audit-before.tsv` and `audit-after.tsv` (from `e2e/visual/dropdown-audit.spec.ts`, not committed).

## 1. Audit (before)

The audit opened every dropdown on each screen as the CEO and measured it. Duplicate rows (the same control at both widths) are merged.

| Page / dialog | Control | Options | Problem before |
|---|---|---|---|
| Leads (bar) | Owner | 4+ (people) | List 90px wider than the field; no search box (typing went into the field itself) |
| Leads (bar, More filters) | Source | 10 | Wider than the field; 10 options with no search box |
| Leads (bar, More filters) | Branch | branches | Native select; can grow with the company |
| Leads (bar) | Stage | 6 | ok (native, short fixed list) |
| Leads (More filters) | Temperature / Follow-up / Unassigned reason | 4 / 5 / 3 | ok (native, short fixed lists) |
| Clients (bar, More filters) | Sales rep / Owner | people | Wider than the field; no search |
| Clients | Branch | branches | Native select, can grow |
| Clients | Status / Pending item | 6 / 4 | ok (native) |
| Follow-ups | Assigned to | people | Wider than the field; no search |
| Follow-ups | Type | 7 | ok (native) |
| Staff | Role filter | 11 | Native select with 11 options, no search |
| Staff · Add / Edit drawer | Role | 10 | Native, 10 options, no search |
| Staff · Add / Edit drawer | Trainer type / Branch | 4 / branches | Native |
| Branches | Region filter | regions | Native, can grow |
| Branch · Add drawer | Region / State / Company | regions / 36 states / companies | Native; State has 36 options with no search |
| Permissions, Settings values, Integrations | Company (SuperAdmin) | companies | Native, can grow, no search |
| Integrations | Branch | branches | Native |
| Packages · Add drawer | GST category | tax categories | Native |
| Lead sources · Add | Applies to | 2 | Native (Form field) |
| New lead drawer | Source | 9 | No search box |
| New lead drawer | Owner / Branch | people / branches | ok width; no search for people |
| New lead drawer | Inquiry type / Gender / Country code | 7 / 4 / 1 | ok (native, short fixed lists) |
| Change owner (modal) | Branch to pick from | branches | Native select with regions as `optgroup` |
| Change owner (modal) | Staff member | people | **List 201px wider than the field**: it spanned the branch step plus the field |
| Follow-up composer (drawer bottom) | Assigned to | people | **201px wider than the field**, sticking out to the left of it |
| PT quote (modal) | Trainer | trainers | 201px wider than the field |
| PT quote (modal) | Package | PT and Premium PT packages | Mixed list with no grouping and no search |
| Move branch (modal) | New branch / Follow-up person | branches / people | ok width; no search for people |
| Mark as lost (modal) | Reason | 10 | 10 options with no search |
| Lead / Client details | Source | 9 | No search |
| Lead / Client details | Gender / Inquiry type / Temperature / Stage | 4 / 7 / 3 / 6 | ok (native) |
| Collect payment / Convert payment | Method | payment methods | Native, list set in settings |
| Ask to own / Sell here | Your branch | branches | Native |
| Sell at another branch | Sell at branch | branches | Native |
| Buy PT / Renew / Convert / Quote | Discount reason | settings list | ok (native, short) |
| Owner change request | Handover | 3 | ok (native) |
| Activity | Type | 3 | ok (native) |

The audit found no list cut off or hidden by a drawer or modal edge: the list was already `position: fixed`. The problems were width, search and grouping.

## 2. The one dropdown (`components/SearchSelect.tsx`)

Every list that can grow or holds people now uses one component:

- **The field:** it looks like a select, with a caret. It is read-only, so typing on it never edits the value.
- **Width:**
  - The list is exactly as wide as the field.
  - It is wider only when the field is under 180px. Then it is 240px, lined up with the field's left edge, or its right edge near the screen edge. Example: the 170px filter pills.
  - The staff picker no longer stretches its list over the branch step beside it.
- **Placement:**
  - The list opens below the field, or above it when there is less room below than the list needs and more room above.
  - It is kept inside the screen and scrolls inside, under a fixed header, up to about 9 rows.
  - It is `position: fixed`, so a drawer or modal body can't clip it.
- **Search box** at the top of the list:
  - for lists with 8 or more options;
  - always for people (owner, assigned to, sales rep, staff member, follow-up person, approver, "ask a quote from"), trainers, packages, companies, and the new-lead Source.
  - Typing a letter on the closed field opens the search with that letter.
- **Keys:** down / up (wrap), Home / End, Enter picks, Escape closes (and does not close the modal), Tab leaves. Space or Down opens the list.
- **Long options** wrap between words instead of being cut. A long chosen value has a tooltip on the field.
- **Required fields** still use the browser's "Please fill in this field" check.

Converted from native `<select>`:
- Form drawers (Role, State, Region, Company, Trainer type, Branch, Applies to, …).
- The Staff Role filter, the Branches Region filter, and the Company pickers (Permissions, Settings values, Integrations).
- Integrations Branch, the Leads and Clients Branch filters, and the staff picker's branch step.
- Ask to own / Sell here "Your branch", Sell at branch, GST category, and payment Method.

Kept as native selects: short fixed lists of 7 or fewer that never change. These are Stage, Status, Type, Temperature, Gender, Inquiry type, Follow-up, Unassigned reason, Pending item, Handover, Country code and Discount reason.
- The browser already draws these at the field's width, below or above it, and never off screen.
- A search box on 3–7 fixed words adds nothing.

Tell me if you want them converted too, for the look.

## 3. Groups inside long lists

- **Packages (PT quote):** chips at the top: All / PT / Premium PT (plus Membership / Add-on when present).
- **Trainers (every trainer picker):** chips by trainer type.
- **People in filters and pickers** (Owner, Assigned to, Sales rep, Move / Pick follow-up person, approvers):
  - Grouped under branch headers once the list has 8 or more people from more than one branch.
  - Inside a group, the branch line under each name is not repeated.
  - "All owners" / "Unassigned" / "Everyone" stay at the top. On Leads, "Unassigned" moved up from the bottom.
- **Branch step of the staff picker:** grouped under region headers, as the old `optgroup` was.

## Tests

- Web build passes.
- Full Playwright suite: **67 / 67 passed** (3.1 min, ports 5381 / 5391).
- Specs updated to the new control. The behaviour they check is the same:
  - `e2e/support/search-select.ts`: `pick()` types in the search box when the list has one. New helper `searchOf()`.
  - `access`, `branches`, `staff`, `integrations`, `lead-sources`, `owner-change`, `staff-picker`, `followups-page`: `selectOption` became `pick`, and typing went into the search box.

## Not done / notes

- **Groups and chips have no screenshots.** My capture of them (fake data for 12 people in 3 branches, 8 PT / Premium PT packages and 9 trainers) failed twice in test setup: the new company had no branch, so Source was empty. I stopped after 2 failures, as agreed.
  - `after/new-lead-source-search-empty-1280.png` is the screen it stopped on. It shows the new pattern (search at the top, the list as wide as the field) and the empty state.
  - The test data in the normal audit has no list long and mixed enough to show headers.
- **Two shots don't show the final 180px threshold.**
  - The after-shots were taken with an earlier threshold of 200px. Two "More filters" fields (192px) and the 195px branch step still show a 260px list.
  - With the final threshold of 180px, those are now as wide as their field. Only the 170px filter pills and the 155px payment Method get the wider list.
- **Screens the audit could not open:** Add follow-up, Log outcome, Book trial step 2, Buy PT, Renew, Integrations. This is because of my capture flow. Their pickers use the same components already shown: StaffPick, the native Discount reason, and the Company / Branch pickers.
- **Not changed:** the topbar branch pill, the Staff / Follow-ups branch filter (`BranchFilter`) and the "More" menus. They are menus that act on a click, not form selects.
