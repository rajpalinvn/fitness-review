# Teammate report: UI audit merge and tester bugs (2026-12-02)

Merged into integration: `teammate/ui-audit-bugs` (design/ui-audit-dec1 + fixes), commit ceea733, merge 6a86c62, progress note 9ec3409. Pushed. No migration.

## 1. design/ui-audit-dec1

Merged. No text conflicts with Batch 0. The Follow-ups default filter (Everyone for CEO / RM / CM) and the sidebar user card both kept.
`roleShort` added to `MeResponse` (`/auth/me`) and `UserDto` (staff list and user detail); the short name, or the full role name when a role has none. `roles.ts` no longer has its own role map: it shows `roleShort` from the API.

## 2. Tester bugs

| # | Bug | Result |
|---|---|---|
| a | Owner gets Log outcome / Cancel on someone else's follow-up | **Fixed.** Log outcome was already refused by the API since Batch 0. Cancel was still allowed for an owner whose `leads.assign` is Own. Now only the assignee logs or cancels; closing someone else's follow-up needs `leads.assign` at Branch / All on that branch (CM, RM, CEO). Lead and client profiles use `can.closeAnyFollowUp`. |
| b | Follow-up button active while I already have an open follow-up | **Fixed.** My own open follow-up disables Follow-up (quick action and composer) for everyone, managers too. Tooltip: "Close your open follow-up first". |
| c | CEO assigns an unassigned lead to Neha: no notice | **Fixed.** New notice `lead.ownerAssigned` to the new owner on Assign and bulk Change owner (leads and clients): "{who} assigned lead {name} to you". |
| d | Premium PT sale: "Sales rep: Not set yet", no "No incentive" | **Fixed.** The client sale sends `ptTrainerName`; the profile shows "PT: {trainer} · Membership: {credit or No incentive}". |
| e | Converted client still shows "Membership trial · Approval pending" | **Fixed.** Convert cancels a running free membership trial with the reason "Converted to client", so the badge and the pending approval go away. A paid trial was already adjusted. Existing clients converted before this fix keep their old trial row. |

## 3. Kept as is

A manager may still close a "Payment expected" with a reason.

## Tests

- .NET: **465/465**. New `TesterBugTests` (a, c, roleShort), `TrialTests.Converting_ends_a_running_free_trial_and_its_pending_approval` (e), `PremiumPtConvertTests.The_client_sale_names_the_PT_trainer` (d).
- Playwright: **67/67 in one run**. `profile.spec`: Follow-up disabled with the tooltip after my follow-up is saved (b).

## LAN

- API restarted on integration: answers 401 when signed out.
- Web: LAN URL answers 200.
