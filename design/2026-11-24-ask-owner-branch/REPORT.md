# P5 · Ask to own: one branch choice

**Branch:** `design/ask-owner-branch` `5378e0d`, made from integration `78e155b`. Not merged.

**Checks:** web build, full Playwright suite (64/64, including 1 new test), and shots at 1280 and 1024.

**Shots:** `rm-ask-to-own-*`, signed in as a Regional Manager of Sector 31 and Golf Course Road, asking to own a Cyber Hub lead.
- `before/` is integration `78e155b`.
- `after/` was taken with P1 applied too, so the rows also read "Name (RM)".

## What changed
Before, a manager with several branches saw two branch choosers: "Your branch", then the staff picker's own branch step.

Now there is one:
- **With leads.assign** (CM, RM, CEO): the staff picker's branch step is the only branch choice. The branch it lists is sent as the new branch (`toBranchId`). Changing it clears the picked owner, as before.
- **Without leads.assign** (SE, MXM with several branches): the owner is always "You", so the "Your branch" select stays the only choice.
- **One branch:** no branch choice, as before.

## Files
- `components/StaffPick.tsx`: new optional `onBranch(branchId)`. It is called with the listed branch when there is a branch step.
- `pages/leads/OwnerChangeDialogs.tsx`: "Your branch" shows only without leads.assign; otherwise the branch comes from `onBranch`.
- `e2e/specs/owner-change.spec.ts`: new test. An RM of Golf Course and Cyber Hub sees one branch select, picks Cyber Hub and a Cyber Hub SE, and the request waits for Cyber Hub.

There are no CSS, API or data changes. This branch merges cleanly with `design/picker-short-role`.
