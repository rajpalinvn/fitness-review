🏗️ BUILD AGENT · fitness-labs · rajpal/stage-6-trials · 849bbba

# Review 15: three branches from integration 4c23165

- **Read-only:** I changed no code and no database. One read-only SELECT on the shared DB: migration history, and whether `CustomerStats` exists.
- **Not done:** I didn't run any tests. Verdicts come from the diffs and the code.
- **Paths:** at each branch head, under `server/src/FL.Api/` unless they start with `apps/`.

| Branch | Verdict |
|---|---|
| switch/release1-prep 9738ac9 | **FIX:** the screen rule (below); the rest is OK |
| hydrogen/pt-trial-rename 26d0769 | **OK** (2 nits) |
| helium/performance 0bbabd7 | **OK**, 1 QUESTION (shared DB) |

## 1. switch/release1-prep (Release 1)

### Cancelled requests → 499: OK
- **How:** `Infrastructure/Logging/GlobalExceptionHandler.cs:21-26, 56-69` returns 499 only when `RequestAborted` is set **and** the exception chain holds an `OperationCanceledException` or SQL "cancelled by user".
  - `Program.cs:279-283` also silences the framework's own diagnostic line.
- **Real errors still log:** a server-side timeout without an aborted request still logs as an error. 4 unit tests cover this.
- **Note:** the api log shows 499 because the status is set. Nothing is written to the body, which is right.

### Token refresh: OK, one Low
- **Only 401 signs out:** `apps/web/src/api.ts:123` calls `onSessionEnded` only when `lastRefresh === "expired"`.
- **No endless retry:** each refresh is at most 3 tries (now, +1 s, +3 s) (`api.ts:47-58`). Then it gives up with "failed", and the request shows its error.
- **Tabs take turns:** `navigator.locks.request("fl-session-refresh")` (`api.ts:64-67`).
  - A second tab refreshes only after the first one's new cookie has arrived, so it sends the fresh token, not the used one.
  - **No token reuse.** The server's "reused token → end all sessions" rule (`AuthService.cs`) stays as it was.
  - Browsers without `navigator.locks` (very old ones) fall back to the old behaviour.
- **Refusal logs:** the reason (none, unknown, switch-rotated, reused, expired) is logged with the UserId, never the token. OK.
- **Low:** after a "failed" refresh the app stays on screen with a dead access token. Every next request tries 3 more refreshes, which counts against the per-IP refresh limit (point a) and could keep a busy office at 429.
  - Fix, optional: after "failed", wait 30 s before the next refresh try (`api.ts:58`).

### Version label: OK
- `Layout.tsx:106-110`, `vite.config.ts:19`, `tools/release.ps1:30, 52, 63`.
- A release build shows "Release 1 · date · commit"; a local build is unchanged.
- The `FL_RELEASE_NAME` env overrides "Release 1", and the label is written into `version.json`.

### Key fob test: OK
- `apps/web/e2e/specs/items-fobs.spec.ts:111-112` checks "Key fob pending" in Next step after the return. It's a small addition.

### Screen rule: FIX
The corrected rule against the branch:

| Rule | Branch today | Must change |
|---|---|---|
| **Web ≥ 768 px: every role, Trainer and Client included, gets the normal sidebar layout. Only the menu items differ.** | **Trainer:** still gets `.app.trainer-app` at every width (`Layout.tsx:121, 239`). From 768 px that is a different, collapsed-rail layout (`styles.css:750-759`) and a separate menu (`Layout.tsx:172-187`, "My clients", "PT sessions", ...). **Client:** `/client` is its own page with no sidebar (`App.tsx:127`, `ClientHomePage`). | 1. Add `trainer-app` only below 768 px: `trainerLike && phone` with `useMedia("(max-width: 767px)")`. Then drop the special ≥768 CSS at `styles.css:750-759`. 2. At ≥ 768 the trainer's sidebar is the normal one; its items come from the permissions (Today, PT sessions, My clients, Availability, as menu entries). 3. **Client ≥ 768:** wrap the client pages in the normal `Layout` shell with a client menu (Home, Sessions, ...). This is **new work**: the client has no sidebar shell today. Size *est.* 1-2 days. QUESTION Q1: is this needed for Release 1, or is the client web Release 2? |
| **Phone < 768 px:** Trainer and Client get their mobile screens; staff get the responsive staff layout | Trainer: the bottom tabs at 390 (OK). Client: the mobile page (OK). Staff: the responsive layout (OK). | Keep it. The `role-screens.spec` 1280 check for the trainer must change to "normal sidebar, no `trainer-app` class". |
| **MXM has no own sessions; remove "My sessions"** | Added: `Layout.tsx:172-174` (`me.roleShort === "MXM" && has("pt","sessions")` → "My sessions" → `/pt/trainer`). The spec asserts it (`role-screens.spec.ts:44-50`). | Remove those lines and the spec lines. Also stop checking a role name in the web (`roleShort === "MXM"`): CLAUDE.md contract 1.5 says flags, not role names. |
| **MXM gets "Trainer sessions":** pick a trainer → past, today, upcoming → assign | **Most of it exists.** `TrainerSessionsPage.tsx:28-45` has a trainer picker (`useTrainerPick`) and `TrainerDay` takes `trainerId`. The server has `GET pt-sessions/trainer-day` and `trainer-counts`. | 1. A sidebar entry "Trainer sessions" → `/pt/trainer` for anyone with `pt.sessions` at Branch or All who is not a trainer. Use a scope flag from `/auth/me`, not the role name. 2. **Past and upcoming:** `TrainerDay` shows one date. Add a date range or a "past / today / upcoming" switch (the API takes a date; it needs `from`/`to`, or the page loops over days. Check the API). 3. **Assign:** there is **no "assign a session to a trainer" endpoint**. What exists: `POST pt-sessions/people/{personId}/request` (`PtSessionsModule.cs:1399`, `StaffRequestOrBackupBookAsync`), where staff book or request a session for a client with a trainer (incl. a backup trainer), plus accept, decline, cancel and decide. If "assign" means booking a client's session with the chosen trainer, **reuse that** from the page. If it means moving an existing session to another trainer, it **does not exist** (Q2). |

### (a) Refresh rate limit 30/min per IP: proposal
- **Where:** `Infrastructure/RateLimiting/AuthRateLimits.cs`. Refresh is anonymous (cookie only), so "per account" means per refresh token.
- **Proposal: two limits, both must pass.**
  1. **Per session:** the partition key is the SHA-256 of the refresh cookie (or the body token for mobile), cut to 16 chars. Allow **10 per minute**. One session never needs more, even with tabs.
  2. **Per IP**, as a flood guard only: raise to **600 per minute**. A whole office behind one IP stays far below it.
  3. A request with no token uses the IP limit only (it is refused anyway).
- Keep the login limit per account + IP as today.
- **Tests:** `RateLimitTests`: 11 refreshes with one token → 429; 40 sessions from one IP → all OK.

### (b) integrations.spec: after Sign out, /login still shows SuperAdmin signed in
- **Cause** (found in the code, not proven by a run):
  - `apps/web/src/auth.tsx:89-92` `logout()` first **awaits** `POST /auth/logout`, then clears the session.
  - The spec clicks "Sign out" and at once calls `submitLogin`, which runs `page.goto("/login")` (`apps/web/e2e/specs/integrations.spec.ts:32-33, 77-80`).
  - The page change **aborts the logout request** before the server deletes the cookie.
  - `/login` loads, `refreshSession()` runs at start (`auth.tsx:49-52`) with the still-valid cookie, and the SuperAdmin is signed in again.
  - Multi-account is not the cause: the flag is off in the UI tests. The same happens on 4c23165.
- **The same can hit a real user** who closes the tab or types a URL right after Sign out.
- **Fix (both):**
  1. App: send the logout with `keepalive: true`, which survives a page change, and clear the local session **before** waiting: `endSession()` first, then `fetch("/api/v1/auth/logout", { method: "POST", keepalive: true })`.
  2. Spec: after "Sign out", wait for the sign-in page (`await expect(page).toHaveURL(/\/login/)`, or the Log in button) before `submitLogin`.

**Release 1 verdict for this branch:** FIX the screen rule (rows 1, 3, 4; row 2 only changes the test), plus (b). (a) can follow, but is low risk to do now.

## 2. hydrogen/pt-trial-rename (Release 2 step 1): OK
**Wording:** user-visible text is renamed:
- `KindOf` → "PT trial" (`Data/Entities/Assessment.cs`);
- errors "PT trial not found / already closed" (`LeadAssessments.cs`, `LeadTrials.cs`);
- the setting "Offer a PT trial again after" / "PT trial again due" (`Settings/Keys/PtSettingKeys.cs`);
- status 4 "Form done" (`apps/web/src/pages/leads/Assessments.tsx:13`);
- Today, the PT clients chips "No PT trial yet" and "PT trial again due", and the Convert/BuyPt hints.

Code names, tables, routes, keys and `assess=6` are unchanged, as asked. My search for remaining visible "Assess…" text found only comments, type names and query keys.

**Nits** (not user-visible):
- `apps/web/src/pages/leads/ProfileParts.tsx:597` and `design/styles.css:45`: comments still say "Assessment line under it". Check that the small line under "Book PT trial" doesn't still render the word. I saw only the comment.
- `ClientPt.cs:19, 124` comments say "Assessments to do". The Today **label** is from the web and already renamed.
- **Old stored timeline rows** keep "Assessment #1" (`PersonEvent.Reason`). That's fine with no real data. New rows say "PT trial #n".

**The running-PT rule** (`LeadTrials.cs`, `HasRunningPtAsync`: a PT line on a non-cancelled sale with `EndDate >= today`, which includes PT bought but not started):
- **Lead or client "Book PT trial":** the button is hidden (`why = "Already has a running PT"`) and the server refuses with 400.
- **PT trial from a quote request** (`askedPt`): refused.
- **`pt` show flag** for the MXM card: false while PT is running.
- **Convert:** doesn't book a trial (it sells), so there is no path to block. A trial already open when PT is bought is closed by `AssessmentConvertedAsync`.
- **Tests:** `PtTrialForAnyoneTests` (+61) covers a lead, a client and an ex-client with running PT, plus the e2e in `buy-pt.spec`.
- **Edge (QUESTION Q3):** a PT **on hold or frozen** past its end date still counts as running only if `EndDate` moves with the hold. If a hold doesn't move `EndDate`, a held PT could allow a trial. Check against the hold rules.

## 3. helium/performance (Release 2): OK, 1 QUESTION
**Review 12 fixes:**
- **M1, search:** the list screens use *contains* (`LeadsModule`, `ClientsModule`), and Ctrl+K allows the *contains* fallback for each type (`GlobalSearch.cs`). Fixed. **Not re-checked:** the exact-match case "client no. / email out of scope → 0 rows" (review 12 M1 point 2).
- **M2, rebuild and triggers on/off:**
  - `dbo.usp_RebuildCustomerStats @TenantId` and `dbo.usp_SetCustomerStatsTriggers @Enabled`, with import steps in `deploy/README.md:95-108`;
  - each trigger starts with `IF SESSION_CONTEXT('SkipCustomerStats') = 1 RETURN`.
- **M3, cache tests:** `ScalePerformanceTests` +375 lines, including the trigger-off, load and rebuild path.
- **Migration re-timestamped** to `20261209120000_PerformanceIndexes`, after `20261208092324_PtClientsMenu`.
- **Vite proxy keep-alive off:** dev only (`apps/web/vite.config.ts`). OK.

**Triggers and the SESSION_CONTEXT bypass: OK.**
- `SkipCustomerStats` only skips the cache. It doesn't touch RLS.
- The app never sets it: it appears only in `deploy/README.md` and a test.
- `TenantSession.cs:11` sets `TenantId` and `IsPlatform` per connection, not read-only, and pooled connections are reset, so a skip flag can't leak into app requests.
- **Risk:** someone who sets it by hand and forgets the rebuild leaves the cache wrong. That is documented.

**Tenant safety of the procedures: OK.**
- `usp_RebuildCustomerStats` sets `IsPlatform = 1` only inside itself and restores the old value (also in CATCH).
- Every join is on `TenantId`, and `@TenantId` limits all three writes (DELETE, UPDATE, INSERT).
- The final `INSERT ... NOT EXISTS (cs.UserId = s.UserId)` has no `TenantId`. It's safe, because UserId is unique across companies (Users PK).
- **Who can run it:** anyone with EXECUTE, which is the app login (db_owner). That login can already set `IsPlatform`, so there is no new escalation. No API calls the procedures.
- `usp_SetCustomerStatsTriggers` is DDL for all companies, meant for ops only. Fine.

**Migration on an empty DB: OK by design** (not run here).
- The release now uses the **migration bundle** (`tools/release.ps1:63-67`), which works.
- **Low:** the 2 procedures and 7 triggers are still **not** wrapped in `EXEC(N'...')`, so `dotnet ef migrations script --idempotent` would still fail (review 12 H1). This no longer blocks a release, since the bundle is used. Wrap them anyway, or record "release = bundle only" in CLAUDE.md.

**Migration on the shared DB: safe, one QUESTION.**
- Shared DB history (read-only check): the latest rows are `20261208110543_EmailTemplates`, `20261208092324_PtClientsMenu` and `20261208090207_EmailPermissions`.
- **`CustomerStats` doesn't exist** there, so the old `20261204160000` name was never applied, and the re-timestamp is safe.
- **Q4:** `EmailPermissions` and `EmailTemplates` are on the shared DB but **not on integration** (4c23165 ends at `PtClientsMenu`). Someone applied a branch's migrations to the shared DB.
  - The bundle applies only the missing ones, so helium will still apply.
  - But the shared DB schema is ahead of integration, and a later email branch with a different timestamp would fail.
  - Whose branch is it, and will it be merged with those exact migration IDs?

## Safe merge order for TEAMMATE
1. **switch/release1-prep** after the screen-rule fix and (b): `trainer-app` only below 768; no MXM "My sessions"; a "Trainer sessions" entry; the client shell per Q1; the logout keepalive.
   - Run the full API and UI suites → **tag Release 1** → release to the test server (bundle).
2. **hydrogen/pt-trial-rename:**
   - it touches `TodayPage.tsx` and `PtClientsPage.tsx`, which switch also touches (Today);
   - rebase on 1, rerun `assessments`, `buy-pt` and `settings-values`.
3. **helium/performance:**
   - **largest** (25 files, migration plus triggers), so rebase last;
   - before merging, take a **backup** of the test DB, then apply with the bundle;
   - run `ScalePerformanceTests` and the cache tests;
   - its `ClientsModule` and `PtClientsModule` changes overlap with hydrogen's text changes, so expect small conflicts.

No other order is safer. Merging helium before 1 would put an unreleased migration into Release 1.

## Questions
1. **Q1:** must the Client's ≥ 768 sidebar layout be in Release 1, or is the client web page Release 2? (It's new shell work.)
2. **Q2:** MXM "assign sessions": is it booking a client's session with the chosen trainer (exists: `POST pt-sessions/people/{id}/request`), or moving an existing session to another trainer (doesn't exist)?
3. **Q3:** does a PT hold or freeze move the PT line's `EndDate`? If not, a held PT allows a PT trial.
4. **Q4:** the shared DB has `EmailPermissions` and `EmailTemplates` migrations that integration doesn't have. Whose are they?
