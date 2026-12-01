# Teammate report: Stage 8b cross-branch actions (2026-11-23)

## What merged

- Merged `teammate/8b-cross-branch-actions` into `integration` as merge commit **262b5b8 (progress note 02aae36)**. `integration` is pushed and the branch is deleted.

## Changes

- **Book a trial at MY branch for another branch's lead:**
  - **Endpoints:** the existing trial endpoints take `crossQuery` (the exact value that found the lead) and `atBranchId` (my branch, needed only when I work in more than one):
    - `GET /trials/people/{id}/context?crossQuery=&atBranchId=`
    - `POST /trials/people/{id}`
  - **Needs:** the grid tick `trials.crossBranchTrial` and the setting `crossBranchTrial`. Kinds: membership with `trials.book`, PT with `pt.quote` (so the MXM can book PT trials).
  - **At my branch:** the packages, approvers, trainers, receipt series and `Trials.BranchId` are my branch's.
  - **Limits (answer 6):** the existing free-trial limits apply. The trial counts for the person company-wide (2) and for my branch (1 per branch). A running trial blocks another one at any branch.
  - The "Trial ended" follow-up goes to me (the booker), not the owner.
  - The event says "trial booked at <my branch>". The home branch's managers and the owner are notified ("Cross-branch work").
- **Sell here, also while a trial runs**, then Convert **at MY branch**: its packages, receipt series and trainers. The owner and branch stay.
- **Sales rep on a cross-branch sale (answer 5):**
  - Without `leads.assign` (the SE), the list is only me, and the save refuses anyone else.
  - With it (CM, RM, CEO, SM), I may pick my own branches' staff through the staff picker.
  - The PT line's rep is still the trainer.
- **A client card:** view and **my own follow-up** only, through `POST /clients/{id}/cross-branch-follow-up` (exact value required). The owner and branch stay.
- **Web:**
  - The read-only drawer gets "Book trial at my branch", which opens the normal Book trial mode on my branch's context.
  - Clients get "Add a follow-up for myself".

## Decided by me (please check)

1. **A cross-branch CLIENT gets no Buy PT.** Answer 7 says "Renew, add-ons, freeze, transfer etc. are ALWAYS done by the person's home branch only". I read PT as an add-on, so the client card has view and my own follow-up only. If Buy PT at my branch is wanted, it is a small change.
2. **A cross-branch lead sale is at MY branch** (my receipt, packages, incentive), while the client's home branch stays the lead's branch. This matches "a package I sold is running" and answer 10 ("sales stay with the branch that made them").
3. **"May pick own-branch staff" means having `leads.assign`.** That lets CM, RM and CEO pick, as you said, but also the SM (SM has `leads.assign` Branch by default). The SE is locked to self. No role names are used in code.
4. **A cross-branch trial's "Trial ended" follow-up is the booker's**, so it shows in their list.

## Tests

- **.NET: 427/427 on run 2.**
  - New `Leads/CrossBranchActionsTests` (3 tests):
    - SE B books a free trial at branch B: receipt series B, B's approver, `Trials.BranchId` = B, the follow-up is SE B's, the owner and branch stay. A second trial is blocked. Sell here works while the trial runs; the rep list is only SE B; another rep is refused; the receipt is B's; the client stays in A with its owner.
    - CM B sees own-branch staff in the rep list, not branch A's.
    - A client card: follow-up only; the exact value is the gate; the owner and branch stay.
  - Run 1 failed twice:
    - The architecture rule: the Leads module must read customers through `LeadsAndClients()`.
    - My test compared branch names, which are all "Branch" in tests; it now checks the receipt code and the database.
- **Playwright: full suite 62/62, first run**, with the new `cross-branch-trial.spec.ts`.

## Migrations

None.
