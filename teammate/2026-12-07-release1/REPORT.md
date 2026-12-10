# TEAMMATE · Release-1 round · 2026-12-07/08

Branch `integration`, c8151a7 → **12f7353**. Everything is pushed after each part. Nothing went to `main`.

- **No migrations this round.** The shared DB `FitnessLabs_Dev` was not changed.
- The tester env was not touched.
- **Review 11 was not in the drop** (not in `build/` or `inbox/`), so I built the fixes from the items in your message.

**Final tests:**

- .NET: **530 / 531** on the full run. The one failure was `RateLimitTests.The_limits_are_set_in_appsettings`, which still expected the old cap of 50. Updated to 300 (9a5a90a), and the class then passed 8/8. Nothing else changed after that run.
- Playwright, full suite: **91 / 91**, first run.
- `pnpm release` passed: release 1.0.456 (9a5a90a). The **released** `efbundle.exe` on a fresh empty LocalDB applied 77 migrations, and a second run applied none. The `site` folder has no `web.config` and no Development / Production settings files.

| Part | Commit | Result |
|---|---|---|
| 1a Migration bundle | 00ebd1f | The release ships `efbundle.exe` (win-x64, self-contained) in place of `migrations.sql` |
| 1b Sign-in delay | 44250a4 | A right password always gets in; the delay only slows the answer |
| 1c Cash drawer | 2450c95 | Cash taken after a day's close counts in the next day (your choice) |
| 1d Screenshots | 970a072 | `X-Content-Type-Options: nosniff` + `Content-Disposition: attachment` |
| 1e README | 00ebd1f | Folder rights for the logs and uploads folders, and what the logs mask |
| 2 Per-IP cap | 7a53f55, 9a5a90a | 300 per 15 min (was 50). The per-account delay is unchanged |
| 3 design/trainer-screens | f247190 | Merged. 2 conflicts resolved, below |

Also merged: `design/mockup-01aa865` (c5038b3), which was pushed to integration during the round. It contains only the `design/` folder.

## 1a · Migration bundle

**Why not the SQL script:** I reproduced the failure on an empty LocalDB. SQL Server compiles each batch before it runs it, including batches wrapped in "IF this migration isn't applied yet". Some batches use columns that an earlier batch adds, and those columns don't exist yet when the batch is compiled. The first errors are `Invalid column name 'ValueType'` and `Invalid column name 'RoleKey'`. The bundle runs one migration at a time, so this can't happen.

**The bundle:**

- `tools/release.ps1` now builds `deploy\publish\efbundle.exe` with:
  `dotnet ef migrations bundle --configuration Release -r win-x64 --self-contained`
- The server needs neither .NET nor dotnet-ef to run it.
- `migrations.sql` is gone from the release.

**New design-time `DbContext` factory** (`Data/DesignTimeDbContextFactory.cs`):

- Without it, the bundle started the whole API and failed. It needed `integrations.json`, the keys and the other settings.
- Now the bundle and `dotnet ef` only need a connection string:
  - from `--connection`, or
  - from `ConnectionStrings__Default`, or
  - from `appsettings.Development.json` when nothing is set. That is this PC's LocalDB, so a developer's `dotnet ef` still never touches the shared DB.
- `has-pending-model-changes` still reports "No changes".

**Proof, on a brand-new empty LocalDB (`FL_BundleProof`), with no settings files next to the exe:**

| Run | Result |
|---|---|
| 1st | Exit 0. All 77 migrations applied, then `Done.` |
| 2nd | Exit 0. `No migrations were applied. The database is already up to date.` |
| Schema check | Identical to a database built from integration with `dotnet ef`. I compared every table, column, index, constraint, trigger, RLS predicate and the migration history |

**README:** a new section "Run the migrations":

1. Back up first. The section has a `BACKUP … COPY_ONLY, CHECKSUM, INIT` example.
2. Run `efbundle.exe --connection "<connection string>"`, or set `ConnectionStrings__Default` in the window first.
3. What it prints. Each migration runs in its own transaction. On an error, fix the cause or restore the backup, then run it again.
4. Running it again is safe.

The connection string is never saved in a file in the release folder.

## 1b · Sign-in delay

- **Before:** during the growing delay (after 5 fails: 2s, 5s, 15s, 1m, 5m), even the right password was refused with "Too many failed sign-in attempts".
- **Now:**
  - The server waits out the rest of the delay **before answering**, then checks the password as usual. A right password always gets in, and a wrong one gets the usual "Invalid email or password".
  - The wait does not hold the database lock or transaction.
  - It is refused only if new failures keep restarting the delay while it waits. That means someone is guessing at that moment; after 2 such waits it answers "Too many failed sign-in attempts".
- The same rule applies to the client sign-in code.
- **Tests:** `RateLimitTests` and `ClientAuthTests` now check that a right password or code during the delay gets **200** and that the answer came only after the delay. They also check that a wrong password during the delay is answered after it.

## 1c · Cash drawer: closed days

The rules you confirmed (2026-12-08):

- **A closed cash day never changes.** Its rows can't be edited or deleted. That is the Part 13 lock, and mockup decision #146 says the same.
- **New cash taken or refunded after the close is accepted** and counts in the **next day's** cash drawer. Before, it was refused with a generic 409.
  - Payments and refunds are always stamped with the current time, so this only happens later on the same day as the close.
  - The cash is physically in the drawer after the count, so it belongs in tomorrow's expected cash.
- New cash dated inside a closed day, before its close time, is still refused. The app can't create that today.
- The receipts and the All entries tab still show the real time.
- **Tests:**
  - `CashDayFor` unit test: before the close, after the close, the next day closed later, and a different branch.
  - Closed-day test: a cash sale and a cash refund after today's close return 200, and today's closed row keeps its totals.
  - `cash-drawer.spec` checks the same through the API.
- **To know:** the cash taken after today's close shows in tomorrow's row. Today's report doesn't show it, because the report only goes up to today.
- **Not built (mockup #146):** "Days close in order (an earlier open day must be closed first)". Today the server only refuses to close a day that is earlier than a closed day. Say if you want the stricter rule.

## 1d · Bug report screenshots

`GET /api/v1/bug-reports/{id}/screenshot` now answers with `X-Content-Type-Options: nosniff` and `Content-Disposition: attachment; filename=bug-report-<id>.<ext>`.

The SuperAdmin page loads it as a blob into an `<img>`, so it still shows in the modal.

Tested in `ServerReadyTests`.

## 1e · README

- **Folder rights:** the pool identity needs **Modify** on the log folder and the private uploads folder. The site folder needs only Read & execute. The README has `icacls` examples.
- **New section "What the logs contain":**
  - Request and response bodies are logged.
  - Passwords and tokens are always masked, on every path and at any depth. The fields are password, currentPassword, newPassword, temporaryPassword, accessToken, refreshToken and token. This can't be switched off.
  - More fields are masked on the sign-in, PT and integration paths.
  - URLs are logged as they are.
  - Access to the log folder should be limited.
- An existing test (`FileLoggingTests`) already proves that a password in a request body never reaches the log file.
- **Fixed:** the README named a setting that doesn't exist (`RateLimiting__LoginPerIpPerMinute`). It now says `RateLimiting__LoginPerIpLimit`.

## 2 · Per-IP sign-in cap

`RateLimiting:LoginPerIpLimit` is now **300 per 15 min**, both as the code default and in `appsettings.json`. The per-account growing delay and the 20-fails-a-day alert are unchanged.

## 3 · design/trainer-screens (0d47f98)

Two conflicts, resolved:

- **`TrainerSessionsPage.tsx`:**
  - I took DESIGN's cards. They keep the pre-release rules: the PIN box shows only for Booked, and a PIN-locked session shows a callout.
  - DESIGN's text for a Requested session was "Waiting for <name> to accept.". I changed it to **"Waiting for client · <name> hasn't accepted yet."**, to keep your wording and the `data-waiting-client` hook that the e2e checks.
- **`styles.css`:** add-only on both sides, so both were kept: the scrollbar and sticky-timeline rules, and the trainer and client-portal card rules.

Typecheck is clean.

## For TUNNEL

**Test commit 12f7353** on `integration`. 9a5a90a has the same code; 12f7353 adds only `docs/PROGRESS.md`.

- **No migrations this round.** The shared DB doesn't need any change, so updating the tester env to 12f7353 is enough.
- **Before restarting the tester API:** add the 2-line `ConnectionStrings__Default` fix from `inbox/teammate/2026-12-07-db-fix/REPORT.md` to `tunnel-start.local.ps1`. Without it, the API has no database.
- **Changed behaviour to re-check:**
  - **Sign-in:** the per-IP cap is now 300 per 15 min (the `429` fails in your regression).
  - **Sign-in during the delay:** a right password during the growing delay now **succeeds** after a short wait, and a wrong one answers "Invalid email or password" after the wait. "Too many failed sign-in attempts" appears only while someone keeps failing.
  - **Cash drawer:** after a branch's day is closed, a **cash** payment or cash refund there is now **accepted** (it was 409). It counts in tomorrow's drawer, and today's closed row keeps its totals.
  - **Trainer screens** (DESIGN phase 1): sessions are cards, not a table. `data-trainer-session-row` stays on each card. A requested session reads "Waiting for client · <name> hasn't accepted yet." (`data-waiting-client`). The client portal header and status chip and the Clients list actions are new layouts.
  - **Bug report screenshot:** still opens in the SuperAdmin modal. The file now downloads instead of opening as a page.
- Then re-run the regression from Fri 18:17 on (the shared DB was fixed on 2026-12-07).

## Not done / to know

- **LAN:** the API was stopped during the round, because it locks the build output. It was restarted on 12f7353 code and checked: health 200, staff sign-in 200, and Packages, Items, Convert, trial context and Today 200. Web 200.
- **Mockup #146 "days close in order":** not built (see 1c).
