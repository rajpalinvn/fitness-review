# Review 10: integration 394eda1 vs fa7d75b

🏗️ BUILD AGENT · fitness-labs · rajpal/stage-6-trials · 849bbba

Read-only: no code changes, no commits.
- **Scope:** mxm-b3, the pt-sessions merge (b34d7c8), the review 8 fixes (d0a60de), the client portal PT pages (f5bd490), the B3 gaps (1d2885f), and migrations 20261204090000, 100000 and 110000.
- **How it was checked:** two reviewers read the code, and I re-checked the dummy-login flag, the refresh path and the migrations myself. On the shared DB I ran SELECTs only.
- **Left out on purpose:** items already queued for the teammate (PIN brute force, client self-Done, sweep per company, CSV escape, per-account sign-in cap, refund #1, fob unique index).
- Paths are relative to the repo root.

## Shared DB facts (SELECT only)
- All three new migrations are applied: `20261204090000_PtSessions`, `100000_TrialNotAttendedSystem` and `110000_TrialDayBodyValues`. The `PtSessions` table exists.
- The old id `20261203150000_PtSessions` is **not** in the history, so the shared DB is not affected by M2 below.
- Companies 1 and 2 each have exactly one row with `SystemKey = trialNotAttended`, and it is now `IsSystem = 1`.

## High
None found.

## Medium

**M1. A wrong client sign-in code starts a session refresh, and can quietly switch the browser to a staff token.** Confirmed by reading.
- Where: `apps/web/src/api.ts:80`. Only URLs containing `/api/v1/auth/login` skip the refresh on a 401. The client paths are `/api/v1/auth/client/login` and `client/mobile/login` (`AuthController.cs:83, 100`), so they don't match. A wrong code returns 401 (`AuthService.cs:220, 238`).
- What happens:
  - With no session cookie, the refresh fails and `onSessionEnded()` runs during a sign-in attempt.
  - If a staff session cookie exists in the same browser, the refresh succeeds and the in-memory token becomes the **staff** token. Every `/client/*` call then gets 403. A front-desk PC that is also used for client sign-in hits exactly this case.
  - The request is retried only once, so there is no loop.
- Fix: skip the refresh for every sign-in path, for example `/\/api\/v1\/auth\/(client\/)?(mobile\/)?login/`, or mark sign-in requests so they never refresh. Add a UI test: a wrong client code while a staff cookie exists.

**M2. Trial day numbers in the list don't match the timeline line.** Reported by a reviewer; not re-checked line by line.
- Where: `server/src/FL.Api/Modules/Leads/LeadTrialDays.cs:100-113`. The days list doesn't filter out cancelled days, and numbers rows with `i + 1`. `DayRankAsync` and `total` (`:153`) leave cancelled days out.
- Scenario: a 3-day trial with day 1 cancelled. The list shows "Day 2" and "Day 3", but the timeline logs "PT trial day 1 of 2" for the same row. Two days on the same date and start time also both get rank 1.
- Fix: number only the days that aren't cancelled, and add `DayNo` as the tiebreak in `DayRankAsync`, matching the list order (`Date, StartTime, DayNo`).

**M3. Any database that applied the old PtSessions id breaks on update.** Confirmed: the files were renamed with only the `[Migration]` id changed.
- Where: `server/src/FL.Api/Data/Migrations/20261204090000_PtSessions.cs` (it used to be `20261203150000_PtSessions`).
- Scenario: a dev or test database migrated from hydrogen/pt-sessions has the old id. EF treats the new id as pending, runs CREATE TABLE PtSessions again and fails, so TrialNotAttendedSystem and TrialDayBodyValues never run.
- The shared DB is fine. Fresh and throwaway databases are fine too.
- Fix: on each such database, take a backup and get approval first, then run `UPDATE __EFMigrationsHistory SET MigrationId = '20261204090000_PtSessions' WHERE MigrationId = '20261203150000_PtSessions'`. Tell the teammate who ran the branch locally.

## Low
- **L1. "Closed by" can name the wrong person** (`server/src/FL.Api/Modules/Leads/LeadAssessments.cs:~70-79`).
  - `closers.FirstOrDefault(c => c.Reason == label)` has no ordering, and it uses an inner join on `ByUserId`.
  - A round closed again after reopening, or a nightly close (no user), can show an older staff closer.
  - Fix: order by `At` descending, and show "System" when `ByUserId` is NULL.
- **L2. Body values with 2 decimals are rounded silently.**
  - `[Range]` accepts 100.25, and `decimal(5,1)` stores 100.3 (`LeadTrialDays.cs:31-32`).
  - Weight and waist already worked this way.
  - Fix, if wanted: reject more than 1 decimal place.
- **L3. "Book trial waits for free slots" is enforced only on the web** (`TrialMode.tsx`). The API still accepts a booking without slots. Confirm that this is intended.
- **L4. TrialNotAttendedSystem's Down resets `IsSystem` but not `IsActive`.** The data change is harmless.
- **L5. The client sign-in switch returns 403 "switched off"** (`AuthService.cs:183`). It tells a caller the feature exists, which is acceptable for a dummy flow. Note it for the real OTP login.

## Checked and OK
- **`ClientAuth:DummyLoginEnabled` defaults to off:**
  - it is a `bool` with no default value, so it is false (`AuthService.cs:25`);
  - `appsettings.Development.json` sets it to `false`, and `appsettings.json` leaves it out;
  - it works only when the flag is true **and** the environment is Development, Test or Testing (`:274-276`);
  - only `ApiFixture` and the e2e `start-api.mjs` switch it on;
  - a test covers "Development + code + flag off gives 403";
  - refresh also refuses client sessions once the flag is off (`:505`).
- **Client portal auth:**
  - every `/client/*` action uses `Authorize(Policy = Client)` (`ClientPortalModule.cs:191`, `PtSessionsModule.cs:1303-1330`). The merge changed the 10 plain `[Authorize]` actions to this policy;
  - the policy needs `user_type=Client`, so staff tokens get 403;
  - the default and fallback policies need `user_type=Staff`, so client tokens get 403 on staff endpoints, and `auth/me` handles both types.
- **Own data only:**
  - the client comes from the token (`LoadClientUserAsync :296-304`);
  - lists filter on `PersonUserId` (`:730`, `:751`);
  - every action by id returns 404 for another client's session (`:829`, `:875`, `:940`, `:1013`, `:1022`, `:1047`);
  - free slots use the client's own PT line.
- **401 vs 403:**
  - a token with no `user_type` fails in `OnTokenValidated`, which gives 401 (`Program.cs:307-313`); a test covers `/auth/me` and `/leads`;
  - the web refreshes only on 401, retries once and shares one refresh call;
  - a real 403 passes through untouched;
  - a client token on a staff endpoint gets 403, which doesn't trigger a refresh.
- **pt-sessions merge vs 0975bf3:**
  - no code was lost: the module changed only in the client policy, the sweep job is unchanged and still registered, and the entities, filters and services are the same;
  - the tests now use `CreateClientAccessToken`;
  - menu ids 30, 31 and 32 don't collide;
  - the migration snapshot matches the Designer;
  - RLS and RolePermissions are set inside IsPlatform 1/NULL, and NOT EXISTS keeps re-runs safe;
  - the H2 id clash from review 9 is fixed.
- **Trial not attended migration:**
  - the earlier `TrainerAvailabilityTrialDays` migration already gave every company exactly one keyed row (renamed rows keep the key; a clash gets inserted as "(system)");
  - this one only sets `IsSystem` and `IsActive` by `SystemKey`, inside IsPlatform;
  - new companies get it from `SeedData`, and the service blocks switching it off;
  - the MXM can still pick it.
- **Trial day body values:**
  - 4 new columns, nullable `decimal(5,1)`, with no backfill needed (existing rows stay NULL);
  - Up and Down are symmetric, and the precision matches the snapshot;
  - the ranges are chest/hips 30-250, arms 10-100 and thighs 20-150;
  - the values are cleared when the person didn't come;
  - `CanLogDayAsync` and the RowVersion check run before the write.
- **B3 gaps:**
  - no new Dapper SQL; the new LINQ (closers, billed by, form edits) runs on tenant-filtered sets;
  - the form edits list runs after the round's scope check and shows field names only, never health values.

## Missing tests
- A wrong client sign-in code with and without a staff session cookie (M1).
- Trial day numbering with a cancelled day, and two days at the same time (M2).
- "Closed by" after a nightly close, and after closing again (L1).
- A booking without free slots, through the API (L3).

## Open questions
1. Did anyone apply the old `20261203150000_PtSessions` to a local or test database? (M3)
2. Should "Book trial waits for free slots" also be enforced by the server? (L3)
