# Release 1 — last fixes (BUILD review 14)

Branch: integration. Code commit 2c007c7, progress commit 4c23165 (head). Pushed.
**TUNNEL: test 4c23165** (code is 2c007c7; 4c23165 adds only docs/PROGRESS.md).

## What changed

1. **"+ Follow-up" server default is the caller.** `LeadFollowUps.AddFollowUpAsync` (public lead endpoint) now passes `mineByDefault: true`. A request with no assignee (API, phone app) is assigned to the caller. Only the caller's own open follow-up blocks it, the same rule as the web.
   - New API test `PersonOpenTests.A_follow_up_with_no_assignee_is_the_callers_own`. The owner SE has an open follow-up. The CM posts with no assignee and gets their own. A second post by the CM gets 400.
2. **Multi-account test header: Development only.** `MultiAccountGate.On` uses `environment.IsDevelopment()`, replacing `!IsProduction()`. The header now does nothing in Test (the LAN and tester API) or Production. UI tests start the API in Development, so the switch spec still works.
3. **Person route does not reveal people outside Collections scope.** `GET /api/v1/people/{id}/open` returns Collections only when the caller sees at least one payment of that person in Collections (last 365 days, the same window the page opens with). Otherwise it returns None (0), the same as a missing id.
   - The test now checks two more cases, both None: Finance before the person has any payment, and a Branch B Club Manager for a Branch A client.
4. **Key fob "Next step" bug (CL-1007).** The client profile Next step card had the line "Key fob pending · Assign comes with fob stock" hard-coded, so it showed for every client. It now shows "Key fob pending" only while the server's `keyFobPending` is true, and that flag already reads the current fob (Assigned means not pending).
   - The list row (Needs attention chip and pending filter) already used the live fob status in SQL. `ItemsTests` now also checks the list row after a fob is assigned.
   - The outdated hint "Assign comes with fob stock" is gone. Assigning is done in the key fob box on the Plans tab.
5. **Decisions kept as Rajpal said.** Lead notices are still marked read on convert with no audit row. The branch that sold the PT still sees the client's whole money summary, read-only. No code change.

## Migration / DB

No migration. The shared DB was not touched, so no backup was needed.

## Tests

- .NET full: **552/552 passed**.
- Playwright on the touched specs (account-switch, person-links, client-profile-left): **7/7 passed**.
  - The first try failed before any test ran: the LAN API was running from the same build output and locked it. I stopped the LAN API; the second try passed.
- Web typecheck clean.

## LAN

Restarted on 4c23165:
- API `/api/health` 200.
- CEO and MXM sign-in 200; Clients, PT clients, pipeline and people/open all 200.
- Multi-account `enabled=false`.
- Web `/`, `/clients` and `/people/1` 200.

## For TUNNEL to check (on 4c23165)

1. Open client CL-1007 (KF-MN01-50 Assigned). Next step shows no "Key fob pending".
2. On a client with a paid membership and no fob, Next step shows "Key fob pending", with no "Assign comes with fob stock" text.
3. As Finance, open `/people/<id>` for a lead with no payments. You see the "Not available" message, the same as for an id that doesn't exist.
4. On a lead owned by someone else (CM or helper), click "+ Follow-up" and save. The follow-up is yours. A second one is blocked with "You already have an open follow-up here".
5. On the tester API, the multi-account switch stays off. The test header has no effect there.

The tester API needs a restart to run 4c23165.
