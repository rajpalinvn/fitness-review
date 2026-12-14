🏗️ BUILD AGENT · fitness-labs · rajpal/stage-6-trials · 849bbba

# Review 13: release 1 (integration a2f10a0, plus the helium merge 501d7d9 and switch/multi-account 091ec0f)

Read-only: no code changes, and no changes to the shared DB.
- **How it was checked:** four reviewers read the code, and I re-checked the main fixes myself.
- **E (flaky tests):** the two specs ran 4 times each, on a throwaway LocalDB database that was dropped afterwards.
- **F (permissions):** see PERMISSIONS.md in this folder.
- Paths are relative to `server/src/FL.Api/` or `apps/web/src/`.

## Verdicts
| Item | Verdict |
|---|---|
| A1 Call / WhatsApp / SMS hidden | **OK**, 1 QUESTION |
| A2 Next follow-up rule | **OK** for Log outcome, 1 QUESTION |
| A3 PT PIN only when Booked | **OK** |
| A4 Profile money summary | **QUESTION** (2) |
| B Helium: Clients and PT clients | Migration **OK**; list rule confirmed; 3 QUESTIONS |
| C Switch multi-account | **OK to merge with the flag off**; **FIX** M1 and M2 before the flag is turned on; take the ApiFixture fix on its own |
| D Stale links | **FIX** (release-1 bug) |
| E Flaky tests | **FIX**: 2 app bugs, not test bugs |
| F Permissions list | Done, see PERMISSIONS.md; 2 rows no code checks |

## A. Integration (TEAMMATE commits)

**A1. Call, WhatsApp and SMS hidden: OK.**
- **What is hidden:**
  - the flag is `contactChannels.ts:5` `SHOW_PHONE_CONTACT = false`;
  - every `tel:` and `wa.me` link sits behind it: `ClientsPage.tsx:403-407`, `LeadsPage.tsx:287, 392-398`, `ProfileParts.tsx:535-536`;
  - the composer's WhatsApp tab is filtered out (`ProfileParts.tsx:319-320`);
  - `window.open(wa.me)` (`:387`) can only be reached from the hidden action.
- **Email** still works: `mailto:` (`ProfileParts.tsx:537`), or "No email yet" when there is none.
- **SMS:** there is no SMS button anywhere.
- **Server:** nothing sends WhatsApp or SMS to a client. The note endpoint still accepts `whatsApp: true`, but it only logs a timeline row (`PersonEventWriter.cs:36-38`).
- **QUESTION:** the timeline still shows a "WhatsApp" filter chip (`ProfileParts.tsx:19`). Hide it while the flag is off? The WhatsApp settings page is admin-only and intended.

**A2. Next follow-up rule: OK on Log outcome.**
- **Only my own follow-ups block.** Log outcome calls `AddFollowUpAsync(..., selfOk: true)` (`Leads/LeadFollowUps.cs:323`), and the assignee defaults to Me. Only that person's other open **staff** follow-ups block (`:195-206`).
- **The owner, other helpers and system follow-ups never block.** Payment expected and Trial ended are `MadeBy.System` (`Data/SeedData.cs:164-165`), so they are matched by a type flag, not by name.
- **Two at once:** a unique index `UX_FollowUps_OneOpenStaff` stops two being saved at the same time (`LeadConfigurations.cs:228-229`), and the clash shows as a friendly error (`GlobalExceptionHandler.cs:57`).
- **Tests:** `NextFollowUpMineTests.cs:36, 64` and `FollowUpListsTests`.
- **QUESTION:** the plain "+ Follow-up" button on a **lead** still defaults to the owner (`LeadFollowUps.cs:178-179`, `selfOk: false`). So a helper without `leads.assignFollowUp` is blocked by the owner's follow-up. On clients a helper can pick themselves. Should "only mine blocks" also apply when creating?

**A3. The PT PIN goes out only for Booked sessions: OK.**
- `UnprotectPin` returns the PIN only when the session is `Booked` (`Modules/PtSessions/PtSessionsModule.cs:191-196`). It has one caller, `MapClientDtosAsync` (`:403`).
- Every client endpoint goes through that mapper: home (`:732`), list (`:756`), book (`:799`), accept (`:834`), decline (`:880`), cancel (`:945`), was-there (`:1078`) and trainer-didn't-come (`:1103`).
- The staff DTO has no PIN. No notification carries it. It is cleared on cancel, decline and Done. Covered by a test.

**A4. Profile money summary: QUESTION.** The SQL is `Modules/Customers/CustomerQueries.cs` `MoneyColumns` (71dda95).
- **Due:**
  - the sum of `BalanceDue` on sales that aren't cancelled and that have a membership or PT line;
  - a sale with only accessories is never counted;
  - a fob or accessory balance inside a package sale is counted.
- **Lifetime:** all payments minus deposit refunds.
- **PT left:** worked out on the web from sessions minus used, shown only while the PT runs (`ClientProfile.tsx:45-48`).
- **Scope:** the whole person, across all branches, inside their own company. No leak outside the company.
- **QUESTION 1:** payments on **cancelled** sales still count in Lifetime. That is right only if cancelling never returns money.
- **QUESTION 2:** the **key fob deposit is counted in Lifetime**, and its refund is subtracted. I can't find the "Lifetime" wording in the mockup to confirm this. Is that wanted?
- **Missing tests:** a cancelled sale, a deposit refund, and more than one branch (`MoneyStripTests.cs` has one sale only).

## B. Helium merge 501d7d9
- **Migration `20261208092324_PtClientsMenu`: OK.**
  - It adds menu 35 and its View action.
  - It grants the CEO All, and Branch to the Regional Manager, the Club Manager and the MXM, inside IsPlatform 1/NULL, with NOT EXISTS so it can run again.
  - Down is in the right order.
  - It matches `SeedData` (`PtClients = 35`, grid "A B B N N B N N").
  - Id 34 is kept for the coming Email permissions migration. Check that it uses 34 when it lands.
- **PT clients list rule (confirmed):** `Modules/Clients/PtClientsModule.cs:208` lists every client with `m.EndDate >= @Today OR p.EndDate >= @Today`. So everyone with an active membership is listed, which is the 277. For release 2, change it to `p.EndDate >= @Today`, or `p.LineId IS NOT NULL` if clients whose PT has ended should stay. No fix now, as you asked.
- **The API is protected:** all three endpoints need `ptclients.view` (`:428-438`), and scope is All, Branch or Own (`:148, 165-171`).
- **QUESTIONS:**
  1. Branch scope uses the client's **current branch**, not the branch of the PT sale. A PT sold at branch B to a client of branch A is invisible to branch B's MXM.
  2. Each row returns the phone, `PtNet` and `PtPaid` to anyone who can view, including the MXM. Should the MXM see money?
  3. **Clients page:** a client with PT only and no membership still gets a status from the PT end date (`MemEnd = COALESCE(m.EndDate, p.EndDate)`), so the page isn't strictly membership-only. Is that intended?
- **Minor:** PT clients pages in memory after loading every row in scope (`:400-406`). That is fine at today's size.

## C. switch/multi-account (091ec0f, not merged)
**Recommendation: OK to merge with `MultiAccount:Enabled = false`.** Fix M1 and M2 before the flag is turned on anywhere real.

| # | Check | Verdict |
|---|---|---|
| 1 | Flag default false | **OK**: options default (`AccountSwitchService.cs:399`), `appsettings.json` false, README row; Development and the `web.config` template unchanged. When off, the server returns 404 for add, switch, sign-out, sign-out-all and the platform PUT; the web shows none of the new parts; no new cookies. **QUESTION:** e2e `start-api.mjs` turns it **on** by default (`FL_E2E_MULTI_ACCOUNT ?? "true"`), so the whole UI suite tests the "on" path. Should it be off by default, and on only for `account-switch.spec`? |
| 2 | MaxAccounts from a platform row in `IntegrationSettings` | **OK**: no migration; cached by `IntegrationSettingsVersion` (`MultiAccountLimit.cs`); 5 when the row is missing, kept between 1 and 20; SuperAdmin only; audited |
| 3 | Cookies, sign-in lock, client portal | **OK**: `fl_acct_1..19` have the same options as `fl_refresh` (HttpOnly, Secure, SameSite=Strict, Path=/api/v1/auth); refresh, logout, change password, mobile and client paths unchanged; a password switch goes through `LoginAsync`, so the lock applies; client accounts are excluded |
| 4 | Audit rows | **FIX (Low)**: `AccountSwitched` is logged, but **adding** an account and the silent revoke of a duplicate write no event |
| 5 | Security | **FIX**: M1 and M2 below. No token leak between accounts. No way to reach another person's account by number (the slot only picks one of the caller's own cookies). CSRF is blocked by SameSite=Strict and the JSON body |
| 6 | ApiFixture fix | **OK, take it on its own**: `Jwt:AccessTokenMinutes=240` in the test fixture stops the 401s in runs over 15 minutes. It is a test-only fix |

- **M1 (Medium). A race between tabs can sign the user out everywhere.**
  - Where: `AccountSwitchService.cs:510, 537` (park rotates the refresh token) and `AuthService.cs:400-408`.
  - Scenario: another tab refreshes with the old token. That counts as token reuse, which ends **all** of account A's sessions and writes a false security event.
  - Fix: park without rotating the token, or allow a short grace window.
- **M2 (Medium). A normal "Log out" leaves parked accounts signed in** (`AuthController.cs:40-44`).
  - On a shared front-desk PC, the next person can see the parked accounts, and can switch into one without a password in some cases.
  - Fix: while the flag is on, have Log out also end the `fl_acct_*` sessions, or show "Sign out of all accounts" clearly.
- **Low issues:**
  - a tab whose storage is blocked can silently become the other user after its next refresh;
  - `GET /auth/accounts` is anonymous: when on, it shows the parked accounts' name, email and role; when off, it reads settings before checking the flag;
  - list, add, sign-out and sign-out-all have no rate limit.

## D. Stale links: a release-1 bug
**Why links break.**
- `/leads/:id` loads `GET /api/v1/leads/{id}`. That reads `WHERE c.IsClient = 0` (`Modules/Customers/CustomerQueries.cs:46`), so **after a convert the same id gives 404** ("Couldn't load this profile").
- `LeadDetailRoute` (`App.tsx:53-58`) doesn't redirect.
- `/clients/:id` needs the `clients` menu (`App.tsx:136`), so roles without `clients.view` (Finance, Trainer) get "No access".
- Convert closes the follow-ups (`Leads/LeadConvert.cs:359`) and marks the quote Used (`:326`), but **never touches notifications**.

| # | Place | Route | After convert or close |
|---|---|---|---|
| 1 | **Bell** `components/Bell.tsx:13` (re-checked by me) | Always `/leads/{id}` for `relatedType = "person"` | **Broken.** Built at `Leads/LeadNotifier.cs:37` and `Sales/PaymentIntake.cs:102`. Payment notices are mostly about clients, so they are broken from the start. |
| 2 | Today `pages/TodayPage.tsx:501-502` | By the row's `lead`, `client` or `trial` key, or `quoteLead` | Right after a reload. Stale while the page stays open. A `quoteLead` row on a converted person opens a quote dialog that 404s. |
| 3 | Global search `components/TopSearch.tsx:77, 79` | `/leads` or `/clients`, by the result group | Right when searched. Stale if the page stays open. |
| 4 | Follow-ups `pages/FollowUpsPage.tsx:111` | By `isClient` | OK |
| 5 | Collections `pages/CollectionsPage.tsx:222` | By `isClient` | OK for the route, but **Finance gets "No access"** (it has no `clients.view`) |
| 6 | Trainer sessions `pages/TrainerSessionsPage.tsx:128, 411, 452` | `/clients/{id}`, a link only with `clients.view` | OK. Trainers see plain text. |
| 7 | Leads profile prev/next `LeadsPage.tsx:319` | A list loaded earlier | Lands on a 404 after a convert |
| 8 | Convert done `pages/leads/LeadProfile.tsx:164` | `/clients/{id}` if allowed | OK (an SE with Own reach loses sight of the person) |
| 9 | Today renew, Clients list, PT clients (`/pt-clients/{id}`), Sell here, quick lead | Fixed, but right when clicked | OK |
| 10 | Emails (`Auth/AuthService.cs:487`), timeline, activity, client portal | No person links | OK |

**Proposed fix (one way):**
1. **Web:** add the route `/people/:userId` (`PersonRoute` in `App.tsx`). It asks the server where the person is, then replaces the address with `/clients/:id`, `/leads/:id`, or the read-only quote view for `pt.quote`-only users. Otherwise it shows one clear "You can't open this person" message.
2. **Server:** add `GET /api/v1/people/{userId}/where`, returning `{ kind: "lead" | "client", canOpen }`. It reuses the visibility checks of `PeopleLookup` and `GlobalSearch`, and is a Dapper read.
3. **Point every stored or long-lived link at `/people/{id}`:** `Bell.tsx:13`, `TodayPage.tsx:501-502`, `FollowUpsPage.tsx:111`, `CollectionsPage.tsx:222`, `TopSearch.tsx:77, 79`, `TrainerSessionsPage.tsx:128, 411, 452`. Links on list pages, or right after an action, stay as they are.
4. **On convert, in the same transaction as closing the follow-ups:**
   - mark that person's unread lead notifications read;
   - close pending lead-only items (owner-change requests, quote rows, trial reviews);
   - on the web, invalidate the `today` query after convert (`LeadProfile.tsx:158-162`).
   - This touches the shared notification engine, so it needs your OK.
5. **Tests:** an e2e test that clicks the bell link after a convert, and an API test for `where` with each role.

## E. Flaky tests: 2 app bugs, not test bugs
- **Setup:** both specs ran 4 times each, with 1 worker. Every test makes its own new company. It ran at about 13:30 IST.
- **What it isn't:** shared data, time zones, or the new follow-up rule.
- **Result: 4 failures in 12 runs.** `today.spec.ts:36` failed 2 of 4, and `followups.spec.ts:42` failed 2 of 4.

**E1. Today shows old data after adding leads quickly.**
- **Seen:** "1 thing needs you today" instead of 3. In the trace, `GET /today` took 3.1 s, and the second lead was created while it was still running. No new `GET /today` followed.
- **Cause:** `components/Layout.tsx:329` only marks the `today` query stale, because the Today page isn't on screen. When Today opens again, React Query reuses the request already running, which started before the second lead existed (`TodayPage.tsx:353-359`). Real users hit this whenever `/today` is slow.
- **Fix:** in `onCreated`, cancel first (`await queryClient.cancelQueries({queryKey:["today"]})`), or use `invalidateQueries({queryKey:["today"], refetchType:"all"})`.

**E2. The staff picker closes while it loads.**
- **Seen:** a 45 s timeout waiting for the "Priya Shah" option in "Change owner". The API returned Priya correctly.
- **Cause:** `components/StaffPick.tsx:66-72`.
  - While loading, the staff select is drawn on its own. When the data arrives with a branch step, the same select moves inside `<div className="sp-row">`.
  - React rebuilds it, which closes the open list and changes its id.
  - Users see the list snap shut, too. It is shared by the owner, assignee, rep and trainer pickers, so it likely makes other specs flaky.
- **Fix:** keep the select in the same place every time. Always draw the wrapper, and add only the branch select inside it when needed.

## Before release 1
1. D: the bell link at least, plus the `/people/:id` route (my recommendation).
2. E1 and E2 (small web fixes, and they make the UI suite reliable).
3. Answer the A4 questions (Lifetime with cancelled sales and fob deposits).
4. C: merge only with the flag off. Take the ApiFixture change separately.

## Open questions
1. Hide the timeline WhatsApp filter chip while the flag is off? (A1)
2. Should "only my own follow-ups block" also apply to the plain "+ Follow-up" on leads? (A2)
3. Lifetime: count payments on cancelled sales? Include fob deposits? (A4)
4. PT clients: scope by the PT sale's branch? Should the MXM see money? Should a PT-only client have a status on the Clients page? (B)
5. Switch: should e2e default to the flag off? (C)
6. D step 4 changes the shared notification engine. OK to go ahead?
