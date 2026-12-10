# Release 1 fixes (BUILD review 13) — TEAMMATE

Integration: a2f10a0 → **711715f** (pushed). LAN restarted on 711715f.

Note: `build\2026-12-09-review-13\REVIEW.md` was not on disk; I worked from the item list in the request.

## Commits
| Commit | What |
|---|---|
| ed24fec | Items 1–3: person route, flaky-test web bugs, Rajpal decisions |
| 068fd7d | SWITCH fixes on top of switch/multi-account 091ec0f (Medium a + b, flag-off tests) |
| 7e4423c | Merge switch/multi-account into integration (flag off). Conflict: Layout.tsx imports only, kept both |
| f42bd1a | Role grid tests: SE PT clients Own is for new companies only |
| 711715f | e2e spec updates for the new behaviour |

No migration. `has-pending-model-changes`: none. Shared DB not touched, so no backup was needed.

## 1. Stale links → one person route
- New `GET /api/v1/people/{id}/open` → `open`: 1 lead, 2 client, 3 Collections, 0 nothing. It reuses the lead and client profile checks, so it copies no rule.
- Web `/people/:id` redirects to `/clients/:id`, `/leads/:id` or `/reports/collections?person=:id`, and keeps query flags such as `renew=1`.
- Links switched to the person route:
  - notification bell
  - Today rows (lead, client, trial, renew)
  - global search
  - Follow-ups page
  - PT sessions (trainer screens)
  - Collections entries
  - convert → client
  - the quick-lead "open existing"
  - cross-branch "follow-up added"
- **Finance** (Collections only): a person link opens Collections filtered to that person over the last year (new `PersonId` filter), with a person chip and Clear. No "No access".
- **Never an error page:** a lead or client profile that returns 404 or 403 shows a short message. Examples: "This person is a client now." or "This person isn't here any more, or your role can't open them." It also shows an **Open the person** link to `/people/:id`.
- **On convert:** the person's lead-only notices are marked read (`lead.transferredIn`, `lead.released`, `lead.releaseWarning`). This uses the new shared `INotifier.CloseAsync`. Every other notice stays and opens the client through the person route.
- **Not switched: profile next/previous.** It stays on the list route (`/leads/:id`, `/clients/:id`, `/pt-clients/:id`). Going through `/people` would remount the list page and lose its filters, which would break next/previous. A next or previous person who changed meanwhile gets the short message and link above. Tell me if you still want it switched.
- **Emails:** no email on integration links to a person yet (the email templates are not on integration), so there was nothing to switch.

## 2. Flaky-test web bugs
- **Today:** a lead create invalidated Today while an older request was still running. That older answer landed later and counted as fresh. The create now uses `refetchType: "all"`, which cancels and restarts the request even on a hidden page.
- **Shared staff picker** (`StaffPick`: owner, assignee, sales rep, trainer): while loading, it rendered the list alone; after load, inside the branch row. React mounted the list again, which closed it. It now has one stable tree (`.sp-solo` uses `display: contents`).
- **today.spec + followups.spec × 5 runs (`--repeat-each=5`): 15/15 passed.**

## 3. Decisions (Rajpal)
- **Lifetime:** paid on sales that are not cancelled, without key fob deposit lines.
- **Lead "+ Follow-up":** it is mine by default, and only my own open follow-up blocks it, as in Log outcome. The server takes the caller's own follow-up even without `leads.assignFollowUp`. The first and next follow-up after create or reopen still go to the owner.
- **PT clients:** a branch also sees PT it sold to another branch's client, in the list and the branch filter. That branch also opens the profile, read-only as a cross-branch client, with PT money shown. Nothing hid PT money from MXM before; the client's home branch was the only block.
- **No "PT only" status:** none exists in the code. The shared DB has **no client with PT and no membership** (checked read-only, all companies).
- **Timeline:** the WhatsApp filter is hidden while `SHOW_PHONE_CONTACT` is off.
- **SE "View PT clients" = Own:** this is a grid seed change for **new companies only**. There is no migration, so existing companies keep None. The CEO can tick it in the grid. The two role-grid tests know this one cell is for new companies only.

## 4. SWITCH (multi-account) — merged with `MultiAccount:Enabled = false`
- **Medium (a), tab race:**
  - Switch, park and add now rotate a token atomically (`AuthService.RotateForSwitchAsync`). A second tab gets 409 "Another tab of this browser has just changed the account. Reload the page." Nothing else ends.
  - A refresh with a token the switch rotated in the last minute gets a plain 401. Before, it ended every session of that person.
- **Medium (b), shared PC:**
  - The normal **Sign out** now also signs out every parked account in this browser.
  - The avatar menu has **Remove … from this browser** per parked account, which signs out that one only.
- **Tests:**
  - UI tests now run with the flag **off**.
  - `account-switch.spec` turns it on for its own requests with the header `X-FL-Multi-Account: on`. Only `MultiAccount:TestHeader` honours that header, and it is ignored in Production. LAN and production do not set it.
  - Took SWITCH's ApiFixture fix: test access token valid for 240 minutes.
  - New .NET tests cover the tab race (no session ends) and Sign out ending all accounts.

## 5. Migrations
None appeared; SWITCH uses the existing IntegrationSettings table.

## 6. Tests
- **.NET (full, Release): 551/551.** The first full run had 3 failures from the SE seed in the role-grid and delegation tests. After the test fix, Roles passed 18/18, then the full suite passed 551/551.
- **Playwright (full, flag off): 95/100 on the full run.**
  - 3 failures came from intended changes; the specs are updated: SE sees PT clients, no WhatsApp filter, and my person-links spec (the follow-up is under Done after convert).
  - 2 were not caused by my changes: packages ("Failed to fetch" on Save, a network blip) and pt-sessions (booking slot taken by clock time, 409).
  - All 5 specs passed on re-run (8/8). I did not re-run the whole suite a second time.
- New tests:
  - `PersonOpenTests` (2)
  - `Pt_sold_at_my_branch_…` and SE Own in `ClientsAndPtClientsTests`
  - fob Lifetime in `ItemsTests`
  - 2 in `AccountSwitchTests`
  - e2e `person-links.spec.ts`

## LAN
On 711715f:
- health 200
- CEO and MXM: sign-in 200; clients, pt-clients, pipeline 200; PT clients menu present
- `/people/{id}/open` 200 (client)
- `auth/accounts` says `enabled=false`
- web `/`, `/clients`, `/pt-clients`, `/people/1` 200
- sidebar build label 711715f

## For TUNNEL to test
1. Convert a lead that has a notice, a follow-up and a PT quote. Then open it from the bell, search, Follow-ups (Done), Today, and an old `/leads/<id>` bookmark. Each opens the client profile, or shows "This person is a client now" with a link.
2. Finance: Reports › Collections › click a name. It shows that person's entries with a chip, not "No access".
3. Profile money box: Lifetime leaves out the key fob deposit.
4. A CM or helper on a lead whose owner has an open follow-up: "+ Follow-up" works and is assigned to them. A second one is blocked.
5. PT sold at branch B to a branch A client: branch B's MXM sees them in PT clients and opens the profile read-only, with PT money.
6. Timeline: no WhatsApp filter chip.
7. Today: create two leads quickly, then open Today. Both show.
8. Pickers: open Owner or Assignee right away. The list stays open while it loads.
9. The tester API needs a restart to run 711715f. The multi-account switch stays OFF there.
