🏗️ BUILD AGENT · fitness-labs · rajpal/stage-6-trials · 849bbba

# Review 14: teammate release-1 fixes (origin/integration a2f10a0..8ed918a)

- **Read-only:** I changed no code and no database.
- **Teammate report:** `inbox\teammate\2026-12-09-release1-fixes\REPORT.md` is not on this PC, so I reviewed from the commits.
- **Commits:** 10 commits, 61 files.
- **Tests:** none run in this review. I read the diffs and the new tests.
- **Paths** are at 8ed918a, under `server/src/FL.Api/` unless they start with `apps/`.

## 1. Person route `/people/{id}`: OK, with one Low note
- **Server:** `GET /api/v1/people/{id}/open` (`Modules/Customers/PersonOpen.cs:31-56`). It calls the real `clients.GetAsync` or `leads.GetAsync` and treats a 403 or 404 as "can't see". Scope rules are reused, not copied.
- **The response** is only `{ id, open }`, with no name or data. The redirect is a client-side `<Navigate>` (`apps/web/src/pages/PersonPage.tsx:20-37`), so no data leaks.
- **Finance** gets `Collections` and lands on `/reports/collections?person=id`. The `PersonId` filter is applied after Collections' own scope (`Modules/Reports/CollectionsModule.cs:168`), so it can't widen scope.
- **Links:** the bell (`Bell.tsx:14`), quick lead, Today, top search, Follow-ups, PT sessions, Collections, and the Clients and Leads pages all moved to `personPath`. The person-links e2e spec covers the Follow-ups Done path.
- **Low (L1):** `PersonOpen.cs:40-41` returns `Collections` for **any existing** person whenever the caller has `collections.view`, at any scope.
  - This includes an SE with Own collections and a person they have no payments with.
  - The result tells them "this id exists" (`Collections`) as opposed to `None`.
  - The page they land on is empty, so no data leaks.
  - Fix, optional: return `Collections` only if the person has a payment row inside the caller's Collections scope.

## 2. Notifications on convert: OK, with one question
- `LeadConvert.cs:375` closes only `TransferredIn`, `Released` and `ReleaseWarning` (`LeadNotifier.cs:23`), inside the convert transaction, before the commit. All other notices stay, and the test checks this.
- **Shared code change:** a new `INotifier.CloseAsync` (`Modules/Notifications/NotificationsModule.cs:82-87`).
  - It is additive.
  - It filters by related type and id plus the event keys, and only unread rows.
  - RLS applies.
  - **Verdict: safe.**
- **QUESTION (Q1):** `CloseAsync` uses `ExecuteUpdateAsync`, so the audit interceptor does not see it. If Notifications are audited, this breaks the "all writes via EF so audit captures them" rule. Is skipping the audit for notification read flags acceptable?

## 3. Today refetch and staff picker: OK
- **Today:** `Layout.tsx:334` uses `invalidateQueries({ refetchType: "all" })`. This cancels the hidden page's old in-flight request and restarts it, so a stale answer can't land as fresh. That is the fix I proposed in review 13.
  - No new race: the four keys are independent, and a double refetch is at worst one extra request.
- **Staff picker:** `StaffPick.tsx:66-74` keeps one tree (`sp-row` / `sp-solo`), so the `select` is not remounted when the branch row appears, and the open list stays open.
  - **Check:** the `sp-solo` class was added to `styles.css`, so the layout should be unchanged.

## 4. Decisions
| Decision | Verdict |
|---|---|
| **Lifetime** leaves out cancelled sales and key fob deposits | **OK.** `Modules/Customers/CustomerQueries.cs:31-34` sums `PaymentAllocations` on lines of sales not cancelled, with `LineType <> 3`. Deposit refunds drop out with it, which is consistent. Tested (`ItemsTests`: 24600). |
| **"+ Follow-up"** blocks only on my own open follow-up, server too | **FIX: `Modules/Leads/LeadFollowUps.cs:155`** (details below) |
| **Cross-branch PT,** read-only, with PT money | **OK.** `ClientsModule.cs:337-350`: `PtSoldHereAsync` needs `ptclients.view` at Branch or All, and a PT line on a non-cancelled sale in a covered branch. It applies only when the client is outside my branches, and the client stays `crossBranch` (read-only). The list (`PtClientsModule.cs:169, 206`) uses `p.SaleBranchId`. Tested both ways. **Note:** the profile shows **all** the client's sales and Lifetime, not only the PT money (the test asserts 36000 = membership + PT). Q2. |
| **WhatsApp filter** hidden | **OK.** `apps/web/src/pages/leads/ProfileParts.tsx:20-21` filters it out with `SHOW_PHONE_CONTACT`. Old WhatsApp lines still show under All. |
| **SE PT clients Own,** new companies only | **OK.** `Data/SeedData.Permissions.cs:141` changes the seed only, with no migration, so existing companies keep "–". `FixedRolesTests` and `NewRoleDefaultsTests` were updated for this. **Note:** existing companies (including the test server's) will not get it unless the CEO ticks it. That is intended, per the brief. |

**Details: "+ Follow-up" (LeadFollowUps.cs:155)**
- The comment says "the caller's own by default", but the call passes `mineByDefault: false`.
- So a request with no `assignedToUserId` defaults to the **owner**, and `RequireNoOpenFollowUpAsync` blocks a helper on the owner's open follow-up.
- Only the web fixes it, by sending the assignee (`FollowUpDialogs.tsx:62`, `mine`). The Flutter app and API callers keep the old rule.
- Fix: `mineByDefault: true`. Add an API test: a helper with no assignee, while the owner has an open follow-up, gets 200 and the row is the helper's.

## 5. SWITCH merge (flag off)
| Check | Verdict |
|---|---|
| **"Sign out"** ends all accounts | **OK.** `AuthController` logout loops every slot cookie when the flag is on, revoking each one and deleting its cookie. |
| **"Remove from this browser"** ends one | **OK:** `accounts/sign-out`, unchanged from 091ec0f. |
| **Tab-race fix** | **OK.** `AuthService.RotateForSwitchAsync` takes the token with an atomic `ExecuteUpdate ... WHERE RevokedAt IS NULL`. A second tab gets 409 and no mass revoke. `RefreshAsync` treats a token rotated in the last minute (`SwitchRotations.IsRecent`) as a plain 401, not as theft. **Low:** `SwitchRotations` is in memory, so with 2 or more API instances the race could still hit. That is fine for one test server. |
| **Test header ignored in Production and Test** | **FIX: `Modules/Auth/AccountSwitchService.cs:30`.** It checks `!environment.IsProduction()` only. The test server runs `ASPNETCORE_ENVIRONMENT=Test` (`deploy/README.md:92`), so the header would work there if `MultiAccount__TestHeader=true` were ever set. Today it is safe only because `TestHeader` defaults to false and is set only in `apps/web/e2e/support/start-api.mjs`. Fix: `environment.IsDevelopment()`, which the UI tests already use (`start-api.mjs`: `ASPNETCORE_ENVIRONMENT: "Development"`). |
| **Flag default false everywhere** | **OK.** `appsettings.json:15-19` `Enabled: false`; the options default is false; `start-api.mjs` sets false; `deploy/README.md:100` says default false. No `appsettings.*.json` override. |
| **ApiFixture change** is test-only | **OK:** `server/tests/.../Support/ApiFixture.cs`, 2 lines (`Jwt:AccessTokenMinutes`). |

## 6. Release blockers for the test server
- **None that block.** Both FIX items are small. Fix them before or right after the release:
  - the test header is off by config today;
  - the follow-up default is correct from the web.
- **Not verified here:**
  - the full integration and UI test runs on 8ed918a. Please confirm the teammate's results (their report isn't on this PC);
  - the release script vs bundle question (review 11 H1). This range has no new migration, so it adds nothing to that risk.

## Verdicts
| # | Item | Verdict |
|---|---|---|
| 1 | Person route | OK (L1 optional) |
| 2 | Notifications | OK, Q1 |
| 3 | Today and picker | OK |
| 4a | Lifetime | OK |
| 4b | + Follow-up | **FIX** `LeadFollowUps.cs:155` |
| 4c | Cross-branch PT | OK, Q2 |
| 4d | WhatsApp filter | OK |
| 4e | SE PT clients Own | OK |
| 5 | Switch merge | OK, plus **FIX** `AccountSwitchService.cs:30` |
| 6 | Blockers | none |

## Questions
1. **Q1:** may the notification "mark read on convert" skip the audit log (`ExecuteUpdate`)?
2. **Q2:** a cross-branch PT viewer sees the client's whole profile money (membership too), not only PT. Is that OK?

**Release 1: GO.** Condition: the two FIX lines land, or are accepted as follow-ups, and the teammate's test runs on 8ed918a are green.
