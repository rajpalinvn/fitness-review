# Teammate report: Stage 8e lead move rules (2026-11-23)

## What merged

- Merged `teammate/8e-lead-move` into `integration` as merge commit **f30a51c (progress note 1867ec3)**. `integration` is pushed and the branch is deleted.

## What changed (lead move only)

- **New endpoint `GET /api/v1/leads/{id}/move-targets`:**
  - lists the active branches the lead can move to;
  - each branch has `canPick`, which says whether I may pick its staff now.
- **Who may pick:**
  - `leads.assign` covering the new branch, which means the CEO, or an RM within their own branches;
  - a single-branch manager only when the setting `moveSingleBranchPick` is On.
- **`POST /leads/{id}/move`:**
  - With a follow-up person but no right to pick in the new branch, it returns 403: "<branch> picks the follow-up person ("Transferred in")".
  - New `makeOwner`: the picked person also becomes the owner, and the old owner's open follow-ups move (handover #99).
  - When the move hands the lead to a branch I can't see, the response is `gone`, and the profile closes.
- **Web Move dialog:**
  - the branch list comes from move-targets;
  - the follow-up person, due date and "Make them the owner" show only when `canPick` is true;
  - otherwise the hint says the new branch's Club Manager picks ("Transferred in").

## Dropped (user 2026-11-23)

- **The client move through approval:** endpoints, `Kind` and the nullable owner. A client's home branch now follows the running membership; that is the next step.
- **Migration `20261123170000_ClientMoves`:** deleted with the WIP branch and never applied.

## The earlier stop, and the fix

- **Cause:** a branch-scoped CM who moves their own lead to branch B can no longer see it, so the API correctly returns `gone`.
- **Fix, in the test only:** it now checks `gone` on the CM's response, then checks as the CEO that the lead is in branch B with "Transferred in" set.

## Tests

- **.NET: 434/434.** `Leads/MoveRulesTests` covers the CM without the setting (403, then Transferred in), the CM with the setting On (picks the owner), and the RM within their branches (picks).
- **Playwright: 63/63.**

## Migration

None.
