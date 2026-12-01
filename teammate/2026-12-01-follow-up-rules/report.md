# Teammate report: follow-up rules (2026-12-01)

## What merged

| Branch | Commit | Merge |
|---|---|---|
| `teammate/follow-up-rules` | 8091477 | **7f9c68d** (progress note d21682a) |

- **No migration.**
- **API contract:** `LeadPermissions` gains `closeAnyFollowUp`. `openapi.json` and the web client are regenerated.

## Rules

- **One open follow-up per staff member per lead / client.**
  - Adding a second one, in the dialog or in the "Next follow-up" step of Log outcome, returns 400. The message is "You already have an open follow-up here. Log its outcome or cancel it first." When it is someone else's: "<name> already has an open follow-up here."
  - The cross-branch "follow-up for myself" follows the same rule.
  - **"Payment expected" doesn't count.** The system makes it for a balance, and it closes when the balance is paid.
  - Follow-ups the system makes (Payment expected, Trial ended, and the follow-ups moved on an owner change) are never blocked.
- **Web:** "Add follow-up" in Next step, the quick actions and the composer's Follow-up mode is disabled while the default assignee has an open follow-up. The reason shown is "Close your open follow-up first" or "<Owner> has an open follow-up · close it first".
  - Users who may pick another assignee (`assignFollowUp`) are not blocked in the web; the API checks the assignee they pick.
- **Only the assignee logs the outcome or cancels.**
  - **Managers** may close anyone's, with a reason. A manager here is someone with `leads.assign` covering the person's branch: CM, RM and CEO, plus SM if the grid gives SM that tick.
  - A manager who cancels someone else's follow-up must give a reason; the API returns 400 without one. A Log outcome always needs a note.
- **Web:** Log outcome and Cancel show only for the assignee or a manager: on the Next step box, the Timeline's open follow-ups, the client NEXT STEP, and the Follow-ups page. On the Follow-ups page, "manager" means holding `leads.assign`, and the API checks the branch.
- **Fix:** staff from another branch can no longer close someone else's follow-up. A manager counts only on their own branches.

## Tests

- **New `FollowUpRuleTests`:**
  - a second follow-up is refused, both own and cross-branch;
  - the owner can't cancel the cross-branch SE's follow-up, and that SE can't cancel the owner's;
  - the CM needs a reason, then can cancel;
  - `closeAnyFollowUp` is false for the SE and true for the CM;
  - the owner cancels their own without a reason and can then add a new one.
- **Updated for the new rules:**
  - `FollowUpsPageTests`: one lead per follow-up, and the outcome now sets the next follow-up.
  - `FollowUpTests`: the owner SE can't cancel a follow-up the CEO gave to someone else, but the CEO can. The second open follow-up is now the CEO's own.
- **Results:** .NET 38/38 in the affected classes; Playwright 66/66.

## Please check

1. **Today's "Log outcome" buttons** still show for rows whose follow-up belongs to someone else; the API refuses with 403 and the message. Should the web hide them there too?
2. **Should "Payment expected" count** toward the one-per-staff limit? I left it out.
