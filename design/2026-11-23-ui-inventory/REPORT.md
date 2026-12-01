# UI inventory: modals, drawers and pickers

This is a report only. No code was changed.

**App:** integration `c5e2d77` (it has the staff picker; `design/staff-keys` is not merged yet).

**Seed:**
- One company with 3 branches: Sector 31, Golf Course Road and Cyber Hub.
- Logins (each signed in, password changed):

  | Role | Name | Branches |
  |---|---|---|
  | CEO | Priya Sharma | all |
  | RM | Arjun Reddy | Sector 31 + Golf Course Road |
  | CM | Deepak Chaudhary | Sector 31 |
  | SE | Neha Kapoor | Sector 31 |
  | MXM | Meera Nair | Sector 31 |

- Extra staff, including two "Rohit Sharma · Sales Executive" (one in Sector 31, one in Golf Course Road), and a Trainer with no trainer type.
- People: Ravi (lead with a follow-up), Ishaan (free trial), Vivaan (client with ₹14,000 still to pay) and Meera Iyer (lost).

**Files in this folder:**
- `shots/<role>-<screen>-<1280|1024>.png`: 95 shots.
- `sheets/s1024-*.png`: contact sheets of all the 1024 shots, for a quick look.
- `role-scope.json`: what each picker API returns for each role.
- `capture-log.txt`: screens the capture could not open (see "Not captured" below).

**Ratings:**
- **Fine:** no change needed.
- **Cramped:** too little room for the content.
- **Too wide:** a few fields stretched across a wide panel.
- **Too short:** the content scrolls inside a short box.

## 1. Modals and drawers

### Daily work: lead and client profile

| # | Screen · how to open | Who sees it | 1280 / 1024 | Proposed fix |
|---|---|---|---|---|
| M1 | Lead profile drawer: Leads → a row | Leads menu: CEO, RM, CM, SE. Not MXM. | Fine | Nothing |
| M2 | Set first follow-up (after Save lead) | Anyone who adds a lead | Fine | Nothing |
| M3 | Add follow-up: NEXT STEP "+ Add follow-up", the composer's Follow-up tab, or the client "+" | Leads / Clients | Fine. Assigned to has a branch step for RM and CEO. | Nothing |
| M4 | Log outcome (Follow-ups page and profile) | Follow-up owner / assignee | Fine (`followups-outcome-*`) | Nothing |
| M5 | Cancel follow-up | Same | Fine | Nothing |
| M6 | Change owner / Assign owner: Owner "Change" | CEO, RM, CM. SE has no Change link. | Fine since picker-overflow. The list floats and shows 5+ rows at 1024. | Rows need the short role (P1) |
| M7 | Change owner, step 2 (open follow-ups) | Same | Fine | Nothing |
| M8 | Change owner of N leads (bulk): Leads → tick rows → Change owner | CEO, RM, CM | Fine | Nothing |
| M9 | Move to another branch: More → Move | By permission. CEO checked. | Fine | Nothing |
| M10 | Mark as Lost: More → Mark as lost | Leads | Fine | Nothing |
| M11 | Re-open (lost lead) | Leads | Not captured | Check after the fixes |
| M12 | Create PT quote / Request PT quote | CEO, CM, MXM create; SE requests | Fine. The trainer has a branch step. | Nothing |
| M13 | Cancel this PT quote? | Quote maker | Not captured | — |
| M14 | Trial approval · person (Review) | The approver | Not captured | — |
| M15 | Cancel free trial? | Leads | Fine | Nothing |
| M16 | Book trial / Convert to client / Renew / Buy PT (wide drawer modes) | Leads / Clients | Fine at both widths: stepper, summary card, footer. | Nothing |
| M17 | Client profile drawer | Clients | Fine | Nothing |
| M18 | Collect payment · client | Clients, with a balance | Fine | Nothing |
| M19 | Client Change owner | Clients | Fine | Nothing |
| M20 | Add FF ID / Mark payment reviewed | Clients | Not captured (no data case) | — |
| M21 | Close assessment #N? | PT trial trainer | Not captured | — |
| M22 | Ask to own · Sell here · Add a follow-up for myself (cross-branch card) | Another branch's staff | Not captured. Stage 8 is coming from the TEAMMATE. | See P5 |
| M23 | Owner change · person (Today "Owner change requests") | The lead's branch managers | Not captured (Stage 8) | Looks after Stage 8 |

### Lists

| # | Screen | Who | Look | Fix |
|---|---|---|---|---|
| M24 | New lead drawer: "+ Lead" | Anyone with Leads; MXM gets no Leads menu | **Too wide.** The panel is 880px at 1280 and 92% at 1024 (`new-lead-*`), with lots of empty space under the form. The CEO's branch defaults to "Cyber Hub", the first one alphabetically. | D1. The branch default is a TEAMMATE question. |
| M25 | Leads "More filters" panel | Leads | Fine | Nothing |
| M26 | Clients "More filters" panel | Clients | Fine | Nothing |
| M27 | What changed (Activity → Details) | Activity menu (CEO) | Fine | Nothing |
| M28 | What's new | Everyone | Not captured (no unread items) | — |

### Settings and admin: all form drawers

| # | Screen | Who | Look | Fix |
|---|---|---|---|---|
| M29 | Add staff member / Edit | Staff menu (CEO; Admin) | **Too wide.** Two columns across 880px. "Role and branches" shows twice (fixed in `design/staff-keys`, not merged). | D1 |
| M30 | Add branch | Branches | **Too wide**, but it is a long form, so it is acceptable | D1 (two-column size) |
| M31 | New package | Packages | Too wide, long form | D1 (two-column size) |
| M32 | Add lead source | Lead sources | **Too wide**: 4 fields in one column 860px wide | D1 (narrow size) |
| M33 | Add lost reason | Lost reasons | **Too wide**: 3 fields. The Name box is 860px wide and the Order box 120px. | D1 (narrow size) |
| M34 | Add trainer type | Trainer types | **Too wide**: 3 fields | D1 (narrow size) |
| M35 | New region / New tax category (modals) | Regions / Tax categories | Fine. The 520px modal size is right for 2–3 fields. | Nothing. This is the model for D1. |
| M36 | Add role | Roles | Not captured (the button name differs) | Check with D1 |
| M37 | Reset all to defaults? (Permissions) · Save N changes? | CEO / Admin | Fine | Nothing |
| M38 | Reset settings values · Save N changes? | Settings values | Fine | Nothing |

## 2. Dropdowns, pickers and searchable selects

**Rule to check:**
- Staff **pickers** show "Name (SHORT ROLE)" on line 1, for example "Rahul Sharma (SE)", and the branch on line 2.
- **Filters** keep full role names.

**Result: no picker follows the rule yet.**
- Today pickers show "Name" on line 1 and "Sales Executive · Sector 31" on line 2.
- The API sends only the full `roleName`. `Roles.ShortName` exists in the database but is in no picker DTO: not in `StaffPickOption`, `LeadOwnerOption`, `TrialApproverOption` or `QuoteAskOption`.
- **This needs a TEAMMATE change first:** add `roleShort` (`Roles.ShortName`) to those four DTOs, then I switch the rows.

### Staff pickers

| Picker (where) | Lists | Role scope (API `role-scope.json` + screens) | Clear? | Fix |
|---|---|---|---|---|
| Owner: Change owner, bulk, client owner (`StaffPick` Owner) | Staff with `leads.own` in the listed branch | Correct. CEO: any branch, branch step. RM: own 2 branches, branch step. CM / SE / MXM: Sector 31 only, no branch step. MXM is not listed (no `leads.own`). | Two lines, but the full role; the two "Rohit Sharma" are told apart only by branch | P1 short role |
| Assigned to (composer, Add follow-up) | `leads.view` | Correct, same as Owner. CM sees the RM "(Golf Course Road, Sector 31)". | Same | P1 |
| Sales rep (Convert) | `sales.rep` | Correct | Same | P1 |
| Trainer (Convert, Buy PT, PT trial, PT quote) | Staff whose trainer type can take PT | Correct. 0 in the seed, because the Trainer has no type; the hint explains it. | Adds "Elite (E)" | P1 |
| New lead → Owner (`QuickLead`, old `owner-options`) | `leads.own` of the chosen branch, plus "(me)" and "Unassigned" | Correct per branch | **Line 2 has the role only, no branch.** It is not the staff picker. | P2: switch to `StaffPick`, branch fixed to the form's Branch |
| Move → Follow-up person, Pick the follow-up person (old `owner-options`) | `leads.own` of the new branch | Correct | Role only, no branch (the branch is in the label) | P2 short role only |
| Approval asked from (Book trial) | Trial approvers of the lead's branch | Lead's branch (user decision: no branch step) | Role only | P1 short role |
| Ask (Request PT quote) | Quote makers of the lead's branch | Same | Role only | P1 |
| Ask to own → New owner (Stage 8) | Owner purpose, with a separate "Your branch" select above it | — | **Two branch choosers** when the caller has several branches: "Your branch" plus StaffPick's own branch step | P5: one branch step |

### Staff filters (full names, no role)

| Filter | Lists | Scope | Clear? | Fix |
|---|---|---|---|---|
| Leads → Owner (`filter-ss`, hidden at 1024 under "tablet-hide") | Owners in my branches | Correct (RM / CM shots) | Name only. The two "Rohit Sharma" look the same. | P3: add a grey full role · branch, or the branch only for duplicate names |
| Clients → Sales rep, → Owner (More filters) | Staff with sales / ownership | Correct | Name only | P3 |
| Follow-ups → Assigned to (native select) | "Assigned to me", "Everyone", then people | CEO / RM / CM have it; SE does not (it only sees their own) | Name only, native select, no search | P3: a searchable select with full role |

### Other pickers: fine, no change

- **Searchable:** Source (new lead, lead / client details), Branch (new lead, Move), Lost reason (Mark lost, Log outcome), Package (Create PT quote). One line each, scoped to the user's branches.
- **Native selects:** Stage, Temperature, Type, Status, Gender, Inquiry type, Discount reason, Payment method rows, Branch filters, Company / Tenant (SuperAdmin), Region, State, GST category, Role filter (Staff, full names: matches the rule).
- **Branch pill and filter (top bar):** grouped by region. Fine.

### Scope notes for the TEAMMATE (API, not design)

- `GET /api/v1/staff-picker` answers MXM and SE for any lead in their branch, even though their screens never show Change owner or Assigned to. It is read-only and the save checks again, but it is an extra way to list staff. Decide whether purposes 1–3 need `leads.assign` or a similar permission.
- The Leads "Owner" filter is hidden at 1024 (`tablet-hide`), so tablet users can't filter by owner. Move it into "More filters" at 1024.

## 3. Proposed fixes, in priority order (daily-use first)

| # | Fix | Screens | Needs | Size |
|---|---|---|---|---|
| **P1** | Picker rows: "Neha Kapoor (SE)" on line 1, branch (or "All branches") on line 2, trainer type after the branch | Owner, Assigned to, Sales rep, Trainer, Approver, Ask | **TEAMMATE:** `roleShort` in the 4 DTOs | Small, after the API |
| **P2** | New lead Owner, Move → Follow-up person and Pick the follow-up person use the same two-line rows. New lead Owner uses `StaffPick` with the branch fixed. | New lead, Move, Pick person | P1 | Small |
| **P3** | Staff filters show a grey full role · branch, so duplicate names can be told apart. Follow-ups "Assigned to" becomes a searchable select. Leads Owner filter moves into "More filters" at 1024. | Leads, Clients, Follow-ups | — | Small |
| **D1** | Form drawer sizes. Narrow forms (one column, ≤ 5 fields: lead source, lost reason, trainer type, role) are 560px; two-column forms (New lead, staff, branch, package) are 760px; both cap at 92vw. Profile drawers keep the user's Display setting. Fields stay full width inside. | M24, M29–M34 | No | Small (CSS + a `size` on `Drawer`) |
| **P5** | Ask to own: one branch choice. Hide StaffPick's own step and pass the chosen branch. Rest of Stage 8 looks when the TEAMMATE's screens arrive. | Stage 8 | Stage 8 merged | Small |
| — | Recheck the screens that weren't captured (M11, M13, M14, M20–M23, M28, M36) after D1, with data for each case | — | — | — |

**Order:** D1 and P3 can start at once. P1 and P2 wait for `roleShort`. P5 waits for Stage 8.

## Not captured (and why)

- **Re-open, Trial approval, Add role, What's new:** the button name or state didn't match in the seed.
- **Add FF ID, Mark payment reviewed, Close assessment:** these need a specific data case.
- **Cross-branch card dialogs and Owner change review:** Stage 8.
- **SE and MXM Change owner / Assigned to:** correctly absent. SE has no Change link and no Assigned-to field; MXM has no Leads menu ("No access").
- **Log outcome and Cancel on the profile:** the seed follow-up didn't save; both were captured from the Follow-ups page instead.
