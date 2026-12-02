# UI audit · 2026-12-01 · `design/ui-audit-dec1`

Branch made from integration `a8b9c21`. Presentation only: no API, database or permission changes. The timeline is not touched. Not merged.

The shots are in `before/` and `after/`, at 1280 and 1024 for each screen.

To make the released-lead shots, the capture fakes the API response in the browser: no owner, released two days ago from Neha Kapoor. The app has no way to release a lead on demand.

## 1. Short role wherever a person is shown

Every person now shows as "Name (SE)", with the branches on the line below. Branch names wrap instead of being cut ("Golf Course Ro…").

| Where | Before | After |
|---|---|---|
| Follow-ups "Assigned to" filter | Name, with "Sales Executive · Sector 31" below | "Name (SE)", with "Sector 31" below |
| Leads and Clients owner and sales-rep filters | The same | The same as above |
| Staff list, Role column | "Sales Executive", wrapping to 2 lines | A short tag (SE, CM, RM, CEO). Hovering it shows the full role name |
| Sidebar user card | "Priya Sharma" / "CEO" | "Priya Sharma (CEO)" / "All branches" (or the user's branch names). Hovering the name shows the full role |
| Account menu | Name / full role | "Name (CEO)" / branches |
| Top search, Staff results | Full role · branches | "Name (SE)" / branches |

- Shared code: `src/roles.ts` (`shortRole`, `withRole`). Every staff picker and filter (`staffOptions` and `staffPickOptions`) now uses the same label.
- Some lists don't send `roleShort`: the signed-in user (`MeResponse`) and the staff list (`UserDto`). For those, the web maps the fixed role names to their short tags (from `SeedData.FixedRoles`). An unknown role keeps its full name.
  - **For the TEAMMATE (optional):** adding `roleShort` to `MeResponse` and `UserDto` would remove that map.
- `ss-sub` (line 2 in a picker) now wraps instead of cutting. The filter menus are 260px wide, up from 220px.

## 2. A lead with no owner (Released or Unassigned)

- One amber box under the badges:
  - **Released:** "**No owner** · released 29 Nov (was Neha Kapoor (SE))". The date and the old owner come from the timeline's release event, and the short role from `/leads/owners`.
  - **New and unassigned:** "**No owner** · new lead".
  - The Take this lead and Assign buttons are inside the box.
- One hint line below the box: "Follow-ups and trials need an owner: take or assign this lead first." A user with neither right sees "…: ask a manager to assign this lead."
- The hint was removed from three places:
  - NEXT STEP: the text beside "Add follow-up", which squeezed the button onto 3 lines.
  - Book trial: the text inside the button, which made it 2 lines.
  - The note composer: the line beside the tabs.
- The blocked buttons (Follow-up, Add follow-up, Book trial, the Follow-up tab) are full size and disabled. Each one gives its reason only in its tooltip (`title`), plus `aria-description` for screen readers.
- The Owner row under the facts keeps the "Unassigned · Released" badge, without the buttons, because they are in the box now.
- A **lost** lead with no owner shows no box. Its Owner row keeps Take / Assign, as before.
- Book trial without the inline reason also applies to the client profile.

## 3. 1024 layout

- **Leads:** the Owner filter stays in the filter bar at 1024. Before, it moved into More filters. Source and Branch still move into More filters.
- **Collapsed sidebar:** the "What's new" count now has the same red pill as the Today badge. Before, it showed as a loose, unstyled digit at the icon corner.
- **"Unassigned · Released":** badges never wrap (`.badge { white-space: nowrap }`). The profile's Owner badge was on 2 lines at 1024.

## 4. Red (danger) buttons on hover

`.btn:hover` (class + `:hover`) outranked `.btn-danger`, so a red button turned grey with white text on hover. The fix adds `.btn-danger:hover:not(:disabled) { background: var(--color-danger); filter: brightness(0.92) }`, which uses no new colour. See `danger-hover-*` ("Mark as Lost").

## Tests

- Web build passes.
- Full Playwright suite: 67/67 passed (3.5 min), ports 5381 and 5391.
- Three specs were updated to the new labels:
  - `leads.spec.ts`: at 1024 the Owner filter is in the bar and shows "Asha (CEO)".
  - `followups-page.spec.ts`: the option reads "Priya Shah (SE)Sector 31".
  - `access.spec.ts`: the sidebar role reads "TR".

## Not done / notes

- In the Follow-ups "Assigned to" shot, the list only has "Assigned to me" and "Everyone", because my capture had no other staff with follow-ups. Seeding a follow-up failed twice, so I stopped. `followups-page.spec.ts` checks the new label instead.
- The Today "Role" detail (`DashboardPage`) still shows the full role, because it is a labelled role field and not a person.
