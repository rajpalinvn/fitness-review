# Teammate report: Global search, option roles and 2 DESIGN branches (2026-11-24)

## What merged

| What | Commit | Merge |
|---|---|---|
| design/picker-short-role | 6e1b3a0 | a84a58c |
| design/ask-owner-branch | 5378e0d | 0ed1c6e |
| `teammate/option-roles` | — | **3f7d0cf** (progress note 9e37021) |

- Both DESIGN merges were clean.
- `integration` is pushed. The 2 design branches and the teammate branch are deleted.

## What changed

### Option roles

- These 3 option lists now carry `roleShort` and `branches` next to `roleName`, so DESIGN's `staffPickOptions` shows "Name (SE)":
  - `LeadOwnerOption` (`GET /leads/{…}/owner-options`);
  - `QuoteAskOption` (PT quote "Ask");
  - `TrialApproverOption` ("Approval asked from").
- They use the same lookup as the staff picker (`StaffPicker.FilterOptionsAsync`).

### Global search (top bar, Ctrl K)

**API: `GET /api/v1/search?q=`**
- **Leads and Clients:** searching starts at 2 characters. Each group shows the top 8 from the lists' own services, so the scope, the badges and the searched fields match the Leads / Clients pages:
  - leads by name, partial mobile and email;
  - clients by name, partial mobile, email, client no and FF ID.
- **Cross-branch:** this group comes from the Stage 8a exact match.
  - It shows only people I can't already see.
  - It needs a full mobile, email, FF ID or client no.
  - It follows the 8a settings switches.
- **Staff:** shown only to users who can view the Staff screen (`users.view`). Each person has the name, the role (full and short) and the branches.

**Web: `components/TopSearch.tsx`, which replaces the placeholder**
- It waits 250 ms after typing before it searches.
- Results are grouped as Leads, Clients, Other branches and Staff.
- Each row has an avatar, the name, the branch and mobile, and a stage or status badge.
- Keys: Up / Down, Enter or a click opens the item, and Esc clears and closes.
- Where a result goes:
  - a lead or client opens its profile drawer;
  - a Cross-branch hit opens `/leads?search=` or `/clients?search=`, which shows the existing Cross-branch card;
  - a staff member opens the Staff list filtered by name.
- **Recent searches:** the last 5 are kept in this browser and shown when the box is empty.
- **Empty states:** "Searching…", and "No match for "…"".
- **Speed:** the existing indexes cover it (exact mobile, email, client no and FF ID; `Users (TenantId, FullName)`), so no migration was needed.

## Tests

- **.NET: 437/437.** The new `Search/GlobalSearchTests` checks:
  - the user's own lead is found by name and by partial mobile;
  - another branch's name never crosses, but its full mobile does, as Cross-branch;
  - a partial mobile never crosses;
  - the CEO gets Staff with `roleShort` "SE", and an SE gets no Staff group;
  - owner-options carry `roleShort` and the branches.
- **Playwright: 66/66** on the second run. The new `global-search.spec.ts` covers:
  - Ctrl K;
  - finding a lead by partial mobile, with its stage and branch;
  - Enter opening the profile;
  - recent searches;
  - Staff "Priya Shah (SE)";
  - No match;
  - Esc.
- The first run failed one check in `trials.spec.ts`: the approver now reads "Karan Mehta (SM)", which is the intended result. I updated the expected value.

## Migration

None.

## Note

- A new `design/demo-polish` branch is on the remote. I didn't merge it, because it wasn't in the request.
