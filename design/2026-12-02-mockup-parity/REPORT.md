# Design · mockup parity (Part 11) · 2026-12-02

Branch `design/mockup-parity` at `0b0b186`, made from integration `7c746bb`. UI only. Not merged.

The mockup is updated to `6ae141d` (Part 11, latest main) in its own commit, `7a90639`.

**Checks**
- The web build passes.
- Full Playwright suite: 72/72 passed. The first run had 3 failures; they were fixed and the second full run passed.

## How I compared

I put the app and the mockup side by side, screen by screen, at 1280 and 1024:
- Today, as CEO, RM, CM, SE, MXM and Trainer;
- Leads list and lead profile;
- client profile and its Plans tab;
- the Follow-ups page;
- Settings: Follow-ups, Packages, Items and Staff.

The clients list and the timeline were left alone, because they are on other branches.

**About the shots**
- `before/` and `after/` are app shots only, with the same file names.
- Mockup shots are not included because they show the mockup's dummy phone numbers. The mockup is in the repo at `design/fitness/features/…`.
- All lead mobiles in the app shots are in the +91 98765 test range. Clients are faked, on +91 98765 43210.
- **Packages:** `before/set-packages` is an empty company. `after/` has 4 test packages, so the rows can be compared with the mockup.

## Fixed (UI only)

| Screen | Change |
|---|---|
| Today | The date reads "Wed, 2 Dec" (it was "Wednesday, 2 Dec"), as in the mockup. |
| Sidebar (all pages) | Name on the first line; the role short name and branches on the second line ("SE · Sector 31", "CEO · All branches"). It was "Name (SE)" with the branches below. |
| Leads list | Next follow-up reads "Sun, 22 Nov, any time" (the time is on the date line), then the badge with the type beside it on one line. Rows are one line shorter. |
| Lead profile | **At most 3 badges.** Lead, then the stage (or "Membership trial" while a trial runs), then one flag in the mockup's order (cross-branch, release, transferred in, re-opened, follow-up from, trial approval, trial ended, assessment), else the temperature. The source badge is gone; Source is already in the list below. "Created Wed, 2 Dec" instead of "Created 2 Dec 2026". |
| Client profile | **At most 3 badges.** Client, then one status (Expired / Ex-client, PT on hold, "Membership · renewal due", or the package state), then one flag (cross-branch, assessment, running trial), else the source. The separate status badge and "PT · active" are gone; the PT state is on its Plans card. |
| Client profile IDs | "FF ID …" and "Key fob …" sit side by side with a gap (no "·"), and never break inside. "Pending" is an amber badge, as in the mockup. |
| Plans · Key fob box | "Pending" is a badge, with a gap before "Assign" (it read "PendingAssign"). |
| Follow-ups page | The note is under the type (the Note column is gone). In Due, the badge comes first and the date under it. The person line reads "Lead · +91 … · Sector 31", without the Lead / Client badge. |
| Settings › Follow-ups | Columns are Name (bold), Icon (round), Channel, Made by (Staff / System), Used on and Status. System types get a "🔒 Locked" badge (it was "System"). "Off" now reads "Switched off". Tabs show counts ("Types 6", "Outcomes 7"). The button reads "Add type" / "Add outcome". The table is edge to edge, not inside a padded card. |
| Settings › Items | The breadcrumb reads "Items & stock" and the tab "Accessory stock". The hint is on the left and "+ Item" on the right. It used to sit in the middle of the hint line. Columns are Item, Kind, Cost price, Selling price incl. GST, GST category. The key fob row says "Selling price = refundable deposit" (no System badge). "Off" now reads "Inactive". Tables are edge to edge. |
| Dropdowns | 15 native selects that came in with the items / key fob / follow-up lists work now use the shared dropdown, so every dropdown looks the same. They are in Items (tax, branch, key fob filters, add fobs), Bill items (key fob, add item), Key fob assign, Follow-up type and outcome forms, and package free items (rule, add free item). No `<select` is left in the app. |

**Tests changed**
- `followup-lists` and `items-fobs` pick from the shared dropdown, and read "Switched off" and the "Accessory stock" tab.
- `premium-pt` reads "Running" on the PT plan card instead of the "PT · active" badge.
- `trials` reads "Membership trial" among the profile badges.

## Not changed: behaviour or data gaps (for TEAMMATE)

| Screen | Mockup has | App |
|---|---|---|
| Sidebar | Tasks menu; Follow-ups count badge for managers | No Tasks; the Follow-ups badge counts my own follow-ups only. Branches / Staff / Roles / Permissions are in an Administration group (the mockup has them under Settings). |
| Today | Part 11 cards: PT interest, Assessments, Trials today, Forms pending, Ready to quote, Quotes expiring, PT session issues, My open tasks, Quotes to bill, Ownership requests, Clients with pending items. MXM and Trainer have their own PT sections. | These cards and sections don't exist (no API). The Trainer gets "All caught up". |
| Today strip | Every card the same size; empty cells are left as they are | The first card spans the leftover cells (an earlier decision in `TodayPage.tsx`; not changed). |
| Profiles | "1 of 36" with ‹ › to move through the list | Not there (behaviour). |
| Profiles | Owner "Arjun Nair (SE)" | Owner name only. The lead / client detail sends no owner role. |
| Lead profile | PT assessment card (Book PT trial, Create quote) | A "PT quote" card (Part 11 assessment flow not built). |
| Client Plans | Compact cards in two columns, a "Payments" summary line, "Renew in advance" under the cards | Full-width cards with every field (from clients-plans), plus the Key fob & items box. This is a layout change, bigger than a UI tweak; I left it for a decision. |
| Follow-ups page | Heading "Follow-ups · 35 open follow-ups · everyone you can see"; Whose (Assigned to me / Everyone) and When (All / Overdue / Due today / Upcoming) chips; "Assigned to" with role and "Made by the system"; an Open button | Tabs Overdue / Today / Upcoming / Done with filters (behaviour). `FollowUpRow` has no assignee role and no "made by the system" flag. |
| Settings › Packages | Add-on category; Branches column; "Sold N times" | No Add-on category and no sold count in the API. |
| Settings › Items | Tax categories as a fourth tab | Tax categories is its own page (`/settings/tax-categories`). The top bar title still reads "Items" (the route title comes from the menu name). |
| Settings › Staff | Branches & staff page with Branches / Staff / Regions tabs | Separate Staff, Branches and Regions pages (different structure). |
| Settings › Follow-ups | Page name "Follow-ups" | Kept "Follow-up types and outcomes": the Settings tile and a spec use that name, and "Follow-ups" is also the daily page. |

## Notes

- The capture spec `e2e/visual/parity.spec.ts` is local and not committed, as with earlier batches.
- The earlier report `2026-12-02-list-v2-timeline` now has its lead shots retaken with a +91 98765 test number. Its REPORT.md says so.
