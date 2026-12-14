# Review 11: release-1 candidate, integration 1cf0bf5 vs 394eda1

🏗️ BUILD AGENT · fitness-labs · rajpal/stage-6-trials · 849bbba

Read-only: no code changes, no commits.
- **Scope:** cash drawer, GST clean-up and CSV exports, GST collections design, review 10 fixes, data fixes, server-ready, and the helium security fixes.
- **How it was checked:**
  - two reviewers read the code;
  - I checked the deploy package, environment variable names, paths and SuperAdmin myself, and re-checked both Highs;
  - the empty-database test ran on a throwaway LocalDB, which was dropped afterwards;
  - on the shared DB I ran SELECTs only.
- Paths are relative to `server/src/FL.Api/` unless they start with `deploy/` or `tools/`.

## Verdict
**Not ready for the first server deploy.** `migrations.sql` fails on an empty database (H1). Everything else that could block the first deploy looks right.

## Shared DB facts (SELECT only)
- All new migrations are applied (CashDrawer, DropTaxCategoriesAndCrudActions, BugReports, SecurityFixesReview9). The shared DB was built migration by migration, not from the release script, so it doesn't show H1.
- There are no duplicate assigned key fobs, so the new fob unique index went in cleanly.

## High

**H1. The release `migrations.sql` fails on an empty database.** Confirmed by running it.
- What I ran:
  - generated the script with `dotnet-ef 10.0.15`, the same command as `tools/release.ps1:63`;
  - ran it with `sqlcmd -b -I` on a new, empty LocalDB database.
- What happened: 24 migrations applied, then it stopped at `20261118131746_FixedTenantRoles` with Msg 207 "Invalid column name" (`ValueType`, `RoleKey`, `IsTopRole`). A second run stops at the same place, so re-running never gets past it.
- Why:
  - in the idempotent script, each migration's statements sit in `IF NOT EXISTS (...) BEGIN ... END` blocks inside one batch;
  - SQL Server checks the whole batch before running any of it, so a `migrationBuilder.Sql(...)` that uses a column added earlier in the **same** migration fails to compile;
  - tests and dev databases never see this, because `Migrate()` sends each statement on its own.
- The same pattern:
  - confirmed in `Data/Migrations/20261121120000_SourceInquiry.cs` (`SourceDetails` is added at :44 and used at :101);
  - likely in `20261202120000_FollowUpTypes.cs` (`TypeId`, `TypeName`);
  - possibly more behind these. A run without `-b` also showed errors on `Label`, `SortOrder`, `Scope`, `TenantId` and foreign keys to Sales, Packages and SaleLines.
- Fix, either:
  - **A (simplest):** ship an EF **migration bundle** (`dotnet ef migrations bundle --self-contained -r win-x64`) instead of the SQL script, and run `efbundle.exe --connection "..."` on deploy. It applies only pending migrations and runs each statement separately, as tests do. Update `release.ps1` and `deploy/README.md`.
  - **B:** wrap every Sql block that uses a newly added column in `EXEC(N'...')`. Then regenerate, and rerun the empty-database test twice until it is clean. This touches old migrations, so it needs care.
- Either way, add the empty-database test to the release checklist, or to `pnpm release`.

**H2. A failed script run leaves the database half-done and marked as done.**
- Without `-b`, failed batches still write their history rows. In the test run, 32 migrations were recorded as applied after only partly running.
- `deploy/README.md:38, 49` says only "Run `migrations.sql`".
- Fix:
  - take a backup first;
  - run with `sqlcmd -b -I` (`-I` is needed for the filtered indexes);
  - stop on any error and restore the backup.
- With fix A from H1, this goes away.

## Medium
- **M1. Anyone can keep a person from signing in** (`Modules/Auth/AuthService.cs:137-151`, and the client mobile login from :207). Confirmed by reading.
  - The new per-account delay counts failures from all addresses. While it runs, the password isn't even checked, so one wrong try every few minutes from anywhere keeps the real user out with "Too many failed attempts".
  - Fix: still check the password during the delay and let a correct one in. Or count the delay per account **and** address, and use the per-account count only for the alert. This needs your decision.
- **M2. No `nosniff` header, and screenshots open inline** (`Modules/BugReports/BugReportsModule.cs:140-145`).
  - Uploads are checked by their first bytes only, so an image-headed file with HTML after it is stored as an image.
  - The risk is low, because the type is `image/*` and only the SuperAdmin views them.
  - Fix: add `X-Content-Type-Options: nosniff` for the whole API, and `Content-Security-Policy: default-src 'none'` plus a download name on this response.
- **M3. Cash dated in an already-closed day drops out of the drawer** (`Modules/Reports/CashDrawerModule.cs:132-146, 253`).
  - A payment or refund dated on or before a closed day never appears in an open day.
  - A skipped day can never be closed once a later day is closed.
  - Whether payments can be back-dated isn't confirmed (`PaymentIntake.cs:88`).
  - Fix: block writes dated in a closed day, or show them as "after close" on the next open day.
- **M4. The README doesn't say the site must be able to write to its folders.** Logs (`..\logs`) and uploads (`..\private-uploads`) need write rights for the IIS app pool identity. Without them, file logs fail silently, and bug report uploads give 500. Fix: add one step to `deploy/README.md` ("give `IIS AppPool\<site>` Modify on both folders").
- **M5. The README says "Passwords and tokens are never written" to the logs** (`deploy/README.md:66`). The project rule is the opposite: request bodies are logged **without** masking, except on the masked paths. Fix: correct the sentence, so whoever runs the server knows the log folder holds sensitive data and needs protecting.

## Low
- **L1. Cash drawer, other issues** (`CashDrawerModule.cs`):
  - cash is found by the method name `N'Cash'` (:92, :100), so renaming the method drops all cash;
  - payments on cancelled sales still count (check this against the mockup);
  - each request loads every payment since the start (:87-113).
- **L2. The sign-in lock check loads every failed attempt since the last good one, with no cap.** The daily alert compares `Email.ToLower()`, which can't use an index. Fix: `Take(n)`, and compare on a stored lowercase value.
- **L3. Bug report upload has no rate limit** (`BugReportsModule.cs:130`). A signed-in user can fill the disk 6 MB at a time. Fix: add a rate-limit policy.
- **L4. `GET /api/v1/version` is open to anyone** (`Modules/AppInfo/AppInfoModule.cs:12`) and shows the commit and build time. Fix: drop the commit, or require sign-in.
- **L5. `ERR-XXXX` has only 65,536 values** (`Infrastructure/Logging/GlobalExceptionHandler.cs:48`). This is fine, because the trace id is logged next to it.
- **L6. The fob unique index migration stops with `THROW 51000` if duplicates exist.** That is right, but run the duplicate SELECT on a live copy before deploying. Live has no data yet, so it doesn't apply now.
- **L7. The SuperAdmin password stays in `web.config` until someone clears it.** The README says to clear it (step 7). Make it a checklist item.

## Checked and OK
- **Secrets never in the package:**
  - `release.ps1` deletes `web.config`, `appsettings.Development/Production/Test.json` and `secrets.json` from the publish output;
  - it scans every `.json`, `.config` and `.xml` file for `Password=`, `User Id=`, `MasterKey` and long `Key` values, and fails if it finds one;
  - `appsettings.json` has no secret;
  - `deploy/publish/` and `deploy/secrets/` are ignored by git.
- **Environment variable names match the code:**
  - `ConnectionStrings__Default`, `Jwt__Key`, `Secrets__MasterKey` (`SecretProtector.cs:24`), `SuperAdmin__Email` / `__Password` (`SuperAdminSeeder.cs:14-15`);
  - `ClientAuth__DummyLoginEnabled` / `__DummyCode`, `PasswordReset__WebBaseUrl`, `FileLogs__RootPath`, `Storage__PrivateRoot`;
  - `ForwardedHeaders__Mode` / `__KnownProxies` (`ServerHosting.cs:19-34`);
  - the template has dummy login `false`, and forwarded headers `None`.
- **SuperAdmin first sign-in:**
  - it is created at startup only if the email doesn't exist, with `MustChangePassword = true` (`SuperAdminSeeder.cs`);
  - it is skipped when either value is empty;
  - a weak password stops startup with a clear error;
  - the app never migrates on its own (there is no `Migrate()` call), so the script (or bundle) must run before the first start.
- **Relative paths:** `FileLogs:RootPath` (`Program.cs:58`) and `Storage:PrivateRoot` (`Program.cs:69`, `ServerHosting.cs:14`) are resolved from the site folder, not `inetsrv`. Uploads are outside `wwwroot`.
- **Report a bug upload:**
  - PNG, JPEG, GIF and WebP only, checked by content type **and** the first bytes;
  - 5 MB in code, and a 6 MB request limit (also in `web.config`);
  - the user's file name is never used; files are stored as `bug-reports/yyyy/MM/<guid>.<ext>`, and reads check that the path stays inside the root;
  - the file is deleted if the save fails;
  - only the SuperAdmin can see reports (a platform-only menu);
  - multipart bodies are never written to file logs.
- **Health and errors:**
  - `/api/health` returns only Healthy or Unhealthy;
  - error responses carry the title, trace id and error id; details go to the log only.
- **Helium security fixes:**
  - **PIN lock:** a per-trainer lock, the session locks after 5 wrong tries, and the MXM is told once. There is also a cap of 15 wrong tries per trainer per hour. A correct PIN resets the count.
  - **Sweep:** runs per company, with its own error handling and its own save.
  - **GST rate history:** has checks and foreign keys.
  - **Key fob:** the unique index refuses duplicates clearly.
  - **Sign-in counting:** serialised per identity.
- **Cash drawer:**
  - a closed day can't be edited (a unique index per branch and day, and a lock per branch);
  - branch scope is checked when listing and when closing;
  - future dates are refused;
  - the counted amount has at most 2 decimals;
  - a difference needs a reason.

## Before the first deploy
1. Fix H1 (a bundle, or EXEC wrapping) and prove it on an empty database twice.
2. Update `deploy/README.md`: how to run migrations (H2), folder rights (M4), the log sentence (M5), clearing the SuperAdmin password (L7).
3. Decide M1 (the sign-in delay).

## Missing tests
- An empty database: apply the release migrations twice (H1).
- The sign-in delay with a correct password (M1).
- Bug report: a disguised file, too big, an unsupported type, and a non-SuperAdmin read.
- A payment back-dated into a closed cash day (M3).

## Open questions
1. For H1: a migration bundle (my recommendation), or fix the SQL script?
2. For M1: should a correct password get in while the sign-in delay is running?
3. For M3: may payments or refunds be dated in a closed cash day?
