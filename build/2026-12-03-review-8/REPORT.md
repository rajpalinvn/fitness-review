# Review 8: integration e7b3835 (since 6df911e) + helium/client-dummy-login (44dde51)

🏗️ BUILD AGENT · fitness-labs · rajpal/stage-6-trials · 849bbba

Read-only: no code changes, no migrations, no commits.
- Three reviewers read the code. I re-checked every High myself.
- I ran read-only SELECTs on the shared DB, under platform session context only to see the rows.
- Paths are relative to `server/src/FL.Api/`.

## Part 1: merge round (helium/fp-actions, hydrogen/bugfix-1203, hydrogen/pt-session-policy)

### Shared DB facts (SELECT only)

**Migrations applied:** all of these are already applied: 105050 PtSessionPolicy, 120000–120300, 130000 FitnessForms, 140000 KeyFobAssignments, 140100 CloseDuplicateOpenFollowUps, 140200 TrialEndedEarlyAt. The 2 companies come through fine:
- **No sale reason keys:** every company has all 7 keys. No system reason was renamed.
- **Duplicate open follow-ups:** none are left (0 duplicate open staff pairs).
- **PT session policy:** every company has version 1.
- **Key fobs:** 93 fobs, 20 assignments. No held fob is missing an assignment.

**One bad money row: refund #1** (company 1, fob 65, ₹300 refunded, ₹200 kept, 2026-12-03 10:19):
- It has `KeyFobAssignmentId = NULL`.
- Fob 65 and its assignment #12 show `DepositRefunded = 0`, `DepositForfeited = 200`, `DepositClosed = 0`.
- So the ₹300 refund is on record, but the deposit still looks open, and the same ₹300 could be refunded a second time.
- It was probably made by the code before the assignment change, during testing.
- **Fix:** a data fix, which needs your approval: link refund #1 to assignment #12, set refunded to 300, and close the deposit. Or delete it, if it is only test data.

### High

**H1. The sign-in lock can be avoided by changing IP.** Confirmed by reading.
- Where: `Modules/Auth/AuthService.cs:92-115`. Failures are counted per (email, IP) only. The old per-account lock is gone.
- Scenario: an attacker with many IPs gets 5 guesses per IP every 15 minutes against any company account, with no limit across IPs.
- Fix: keep the (email, IP) delay, and add a cap per account across all IPs (for example 20 failures in an hour). That cap should give a growing delay and a notice, not a hard lock, so nobody can lock everyone out.

**H2. Any `pt.quote` holder can now open, and quote on, any lead in their branch that has PT activity.** Confirmed by reading.
- Where: `Modules/Leads/LeadQuotes.cs:68-80` (`QuoteAccessAsync`, "tester bug #3").
- What changed: the `AskedUserId == Me` and `CreatedByUserId == Me` filters were removed. Now any open request, any open quote, or any round in TrialBooked, TrialRunning, FormPending or Assessed opens the lead to every MXM, CM and RM with `pt.quote` over that branch.
- It grants writes too: create and send quote load through `seen || QuoteAccess`.
- Assessed can last for weeks.
- Still blocked: other branches, other companies, Lost leads, and lists and search.
- Fix: if "anyone at the branch with pt.quote" is the decided rule, record it in the mockup. If not, restore the "me" filters, and for rounds allow only `MxmUserId == Me` or the trial trainer.

**H3. If the server is behind a proxy, every user shares one IP.** Likely; it depends on the deploy.
- Where: `AuthService.cs:92` reads the IP through `ClientInfo.Read(…, Audit:ClientIpHeader)`. If the API sits behind a reverse proxy and that header isn't set, every user has the proxy's IP.
- Scenario: one attacker sends 5 bad attempts for a manager's email, and that email is locked for everyone. The 50/min per-IP limit also becomes a limit for the whole company.
- Fix: confirm the production setup. If there is a proxy, set `Audit:ClientIpHeader` (CLAUDE.md allows it only behind a trusted proxy) and add it to the deploy checklist.

### Medium
- **M1. Sign-in counting is not atomic, and one guess can count several times** (`AuthService.cs` ~108-160).
  - The count is read first and the event written later, so a burst of parallel requests can pass 5.
  - An email that exists in several companies writes one failure per company, so the lock comes after fewer tries.
  - Fix: use an applock on email+IP, and count one per request (TraceId).
- **M2. Every sign-in scans the whole sign-in events table.** The AuthEvents queries filter on `e.Email.ToLower() == …`, which can't use an index, so a flood of attempts gets expensive. Likely. Fix: save a normalised email column, with an index on (EmailNorm, IpAddress, OccurredAt).
- **M3. Only the permission grid stops other roles from saving the PT session policy** (`Modules/PtSessions/PtSessionPolicyModule.cs:196`, `RequirePermission("settings","ptSessionPolicy")`).
  - The seed gives it to CEO only. But the CEO can tick it for an RM or CM, and they could then change the company-wide policy.
  - Fix: in `SaveAsync`, allow only the top role or SuperAdmin. Or make the cell top-role-only in the grid.
- **M4. Two migrations were edited after they had already been applied** (`20261203120200_NoSaleReasonKeys.cs`, `20261203120300_TrainerAvailabilityTrialDays.cs`, changed in 9937b85).
  - The shared DB already has the result (all 7 keys exist), so it isn't hurt.
  - But any other database that applied the old version won't get the new fallback logic.
  - Fix: from now on, put such changes in a new migration. Ask teammates to check their local databases.
- **M5. The fallback in NoSaleReasonKeys tags reasons by sort order.** For an older database, sort 7 becomes `trialNotAttended` and sort 8 becomes `other`, even if a company's own reason sits there. Also, `trialNotAttended` is saved with `IsSystem = 0` (confirmed on the shared DB), so the CEO can switch it off. Fix: make it IsSystem = 1, in a new migration.
- **M6. CloseDuplicateOpenFollowUps** (`20261203140100_CloseDuplicateOpenFollowUps.cs` ~24-45):
  - it keeps the StaffMade row, which may be the older one, against its own comment;
  - two StaffMade=1 duplicates are never closed;
  - no Outcome, no audit row, and the event type number is hard-coded.
  - On the shared DB the result is clean (0 pairs left), so this only matters for other databases. Note it in the PR.
- **M7. The key fob backfill keeps only the current holder** (`20261203140000_KeyFobAssignments.cs` ~116-145).
  - Earlier holders get no assignment, and their refunds stay unlinked. Refund #1 above is an example.
  - On another database, the migration also fails outright if a person holds two Status-2 fobs, or if refunded + kept > deposit.

### Low
- **L1. A refundable fob deposit can be reused while still open.** A Returned fob with an open deposit can be given out again (`Modules/Items/ItemsModule.cs:324, 431`), and there is no unique index on `KeyFobId WHERE Status = 2`. Two sales at once could assign the same fob, unless the fob's RowVersion stops it. Fix: add a filtered unique index.
- **L2. A failed policy save always says "a newer version exists"** (`PtSessionPolicyModule.cs:150-157`). The 409 catch also catches CHECK and foreign-key errors, so their message is wrong. Fix: filter on SQL errors 2601 and 2627.
- **L3. Policy versions are protected by code only.** No API changes them, but nothing in the database stops an UPDATE. Optional fix: a trigger or a DENY.
- **L4. The PT session policy isn't cached.** It is read from the table on every GET. That's fine until bookings read it on every request (B4).
- **L5. Ending a trial early keeps its end date.** `EndTrialEarlyAsync` (`Modules/Leads/LeadTrials.cs:105-119`) only sets `EndedEarlyAt`. A future report that uses only `EndDate` would still count the trial as running.
- **L6. Sign-in, smaller points:**
  - `ChangePasswordAsync` doesn't count failures; it needs a valid token, so the risk is low;
  - the SuperAdmin alert event repeats on every failure from the 5th on;
  - an unknown email still answers faster, because no password is hashed (same as before).

### Checked and OK
- **Sign-in:**
  - SuperAdmin is never hard-locked; it gets a growing delay plus an alert event;
  - the delay compares timestamps, with no Task.Delay;
  - the same 401 and the same text are returned whether or not the email exists;
  - a successful sign-in resets that (email, IP) pair, and a password change or reset clears all.
- **PT session policy:**
  - no PUT or DELETE; each save adds MAX+1, with a unique (TenantId, Version);
  - a new company gets version 1 in the same transaction (`TenantsModule.cs:74`);
  - reads are filtered by company.
- **Health:**
  - the fitness form GET returns no Health or HealthOther when the user's `trials.logDay` scope is None;
  - the timeline says only "Health";
  - `AuditInterceptor.cs:27` leaves out Health and HealthOther, so the activity feed never shows them;
  - trial day logs carry no health text.
- **Key fob refunds:**
  - each refund is tied to the client's newest Returned, still-open assignment;
  - the branch check uses the assignment's branch;
  - the amount can't exceed what is still open.
- **Complimentary:** a seller acknowledging their own line gets 403, and their own lines are left out of the Today queue.
- **Trainer slots:**
  - a slot within `ptSlotMinutes` of a booked one isn't offered, and booking it gives 409;
  - booking and moving take a lock per trainer;
  - branch managers replace only the slots in branches they share with the trainer;
  - leave changes need all of the trainer's branches.
- **Early trial end:**
  - it can't run twice;
  - it cancels the days not yet logged and closes the "Trial ended" follow-up;
  - when every day is "didn't come", the trial ends and the round closes as No sale.
- **Migrations:** IsPlatform is set and reset around every RLS write; PtSessionPolicies and KeyFobAssignments have RLS predicates.

### Missing tests
- **Sign-in:**
  - attempts spread over several IPs (H1);
  - a parallel burst;
  - one email in several companies;
  - SuperAdmin delay and alert;
  - unknown vs known email after the lock.
- **MXM access (H2):**
  - an MXM with no part in the lead is refused;
  - access ends when the request or round closes;
  - quote-only access can't write.
- **Policy:**
  - an RM given the grid tick gets 403;
  - two saves at once give one 409.
- **Key fobs:**
  - a refund on an old assignment after the fob was given out again;
  - two sales assigning the same fob at once;
  - the backfill with a person who held two fobs.
- **Health:** Finance and SE get no health on the form GET.
- **Trials:** ending early twice, and before the start; a 409 for an overlapping (not identical) slot.

## Part 2: security review of helium/client-dummy-login (44dde51, not merged)

**Verdict:** I found no way for a client to reach staff endpoints or another client's data. Fix the Medium below and check the first Low before merging.

### How access works
- **Staff endpoints:** `Program.cs:119-126` makes the staff policy both the `DefaultPolicy` and the `FallbackPolicy`, and it needs claim `user_type=Staff`. So every bare `[Authorize]` endpoint, and every endpoint with no attribute, is closed to a client token (403) before any permission check.
- **What a client token can reach:** only `GET /auth/me`, `GET /client/me`, and the existing anonymous routes.
- **What the client token carries:** `user_type=Client` and `tenant_id`, but no `role_id`, so `PermissionService` is never reached.
- **No IDOR:** `ClientPortalModule.cs:66-72` takes the user and company from the token only. The endpoint has no input.
- **No upgrade to staff:** a client can't get a staff token. The token type comes from `UserType` in the database.

### Medium
**C-M1. Only the environment name stops the dummy code from working.**
- Where: `Modules/Auth/AuthService.cs:142` allows the dummy code in Development, "Test" and "Testing". `appsettings.Development.json` sets it to "1234".
- What holds: Production returns 403, even if `ClientAuth__DummyCode` is set by environment variable, and a test covers that (`ClientAuthTests.cs:102`).
- What doesn't: any staging or demo server running with `ASPNETCORE_ENVIRONMENT=Development` or `Test` lets anyone sign in as any client who has a mobile number, with 1234.
- Fix:
  - add an explicit `ClientAuth:Enabled` flag, false by default and never in a published config;
  - map the route only when it is on;
  - optionally refuse to start if a DummyCode is set outside Development.

### Low
- **C-L1. Staff tokens issued before the deploy get 403, not 401.** They have no `user_type` claim. The web may not refresh on a 403, so staff could see errors until their token expires. Likely. Fix: accept a token with `role_id` and no `user_type` as staff for one release, or test the web's 403 handling.
- **C-L2. A real client's mobile can be found out** (non-Production only).
  - Unknown mobile and wrong code get the same message.
  - But only a real client gets "Too many wrong codes…" after the limit, and the timing differs.
  - It is slow, because of the per-IP-per-mobile limit.
  - Revisit this when real OTP comes.
- **C-L3. Client token refresh has no environment gate** (`AuthService.cs` `RefreshAsync` → `IssueAsync`). It only matters if C-M1 fails first.
- **C-L4. A leftover attribute:** `[Authorize(Policy=AnyUser)]` sits next to `[AllowAnonymous]` on `ClientLogin`. `[AllowAnonymous]` wins, so it is harmless.

### Checked and OK
- **Sign-in checks:**
  - the code is compared in constant time;
  - the lockout reuses the staff counting, with its own detail;
  - the rate limit is keyed on mobile;
  - only active, converted clients in an active company can sign in;
  - the company choice shows only after a correct code.
- **Config:** `appsettings.json` has no DummyCode.
- **Web:** the `/client` route needs `userType === 1`, and staff routes send clients away. That's only for convenience; the server enforces it.

### Must fix before merge
1. C-M1: an explicit off-by-default flag, or no route outside Development and Test.
2. C-L1: check that staff signed in before the deploy aren't shut out by 403s.

## Open questions
1. **Refund #1 (fob 65):** fix the data (link it to assignment #12, refunded 300, deposit closed), or delete it as test data?
2. **MXM access (H2):** is "anyone at the branch with pt.quote sees and quotes PT leads" the decided rule (tester bug #3)?
3. **Production setup:** is the API behind a reverse proxy? If yes, which header carries the client IP?
4. **Sign-in:** should there also be a cap per account across all IPs, with a growing delay and a notice (H1)?
