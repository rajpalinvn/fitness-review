# Teammate report: Stage 8c cross-branch people in my list (2026-11-23)

## What merged

- Merged `teammate/8c-cross-branch-list` into `integration` as merge commit **a8da1ec (progress note 4873fe5)**. `integration` is pushed and the branch is deleted.

## Changes (answers 7 and 8)

- **In MY list while** I have one of these on another branch's person:
  - an open follow-up assigned to me;
  - a running trial I booked (not cancelled, not adjusted, end date today or later);
  - a running package I sold (a membership or PT line on a sale I made, not cancelled, end date today or later).
  - It ends when that ends; there are no extra days.
  - One SQL rule, `CustomerQueries.CrossReachSql`, is shared by the Leads and Clients lists (and their cards). The same rule in EF, `CrossReachAsync`, covers the profile and the save checks.
- **The "Cross-branch" tag:** `crossBranch` on list rows and on the lead and client detail. It shows only when the person's branch isn't one of mine and I'm not the owner. The CEO, who sees every branch, never gets it.
- **Read only, except my own actions:**
  - **Lead:** `can` is cut down to Convert (Sell here, with `sales.sellCrossBranch`). I may log an outcome on or cancel only my own follow-ups. Editing, other people's follow-ups, Mark lost, Move and Assign return 403 ("This person belongs to another branch: you can only do your own work on them.").
  - **Client:** only my own follow-ups and Collect payment on a sale I made. Renew and Buy PT are off; editing and adding follow-ups return 403. Renew, add-ons, freeze and transfer stay with the home branch.
  - The renewal, PT and assessment work lists don't include cross-branch clients.
- **When my last cross-branch work ends** (for example I cancel my follow-up), the change is saved and the API returns `gone: true` instead of a 404. The web then closes the profile.
- **A cross-branch lead already in my list** books its next trial at my branch without the exact value.
- **Same-branch #97 is unchanged** (answer 8).
- **Web:** a "Cross-branch" badge on Leads and Clients rows, and a "Cross-branch · read only" badge on both profiles.

## Decided by me

1. **"A package I sold"** = a sale where I am the seller (`SoldByUserId`), with a running membership or PT line. A sale where I am only the sales rep doesn't count.
2. **A running trial includes one booked to start later**, since it hasn't ended.
3. **The owner is never "cross-branch"**, even if their lead is in another branch, so their full actions stay.

## Tests

- **.NET: 429/429 on run 2.**
  - New `Leads/CrossBranchListTests` (2 tests):
    - my follow-up lists the lead with the tag; `can` is cut down; adding a follow-up and cancelling the owner's follow-up return 403; cancelling mine works and returns `gone`; then the lead is out of my list (404);
    - a package I sold keeps the client in my Clients list with the tag, no Renew or Buy PT, edits refused, owner and branch unchanged, and the owner's own view without the tag.
  - Run 1: cancelling my last follow-up then reading the profile gave 404. It now returns `gone`.
- **Playwright: full suite 62/62**, first run. `cross-branch-trial.spec` now also checks the tag in my list and on the profile.

## Migrations

None.
