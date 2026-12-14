🏗️ BUILD AGENT · fitness-labs · rajpal/stage-6-trials · 849bbba

# Review 18: origin/vishal/email at **4540d99** (vs origin/integration 8bab5cb)

- **Reviewed commit: 4540d99** (14 Dec, 11:30). If Vishal pushes more test fixes, review only the commits after it.
- **Read-only:** I changed no code and no database. I ran **no** tests.
- **Shared DB:** read-only SELECTs on `FitnessLabs_Dev`. The connection string was not printed.
- **Paths** are under `server/src/FL.Api/` unless they start with `apps/`.

| # | Check | Verdict |
|---|---|---|
| 1 | Conflict resolution | **OK.** Nothing from integration was lost. |
| 2 | Migrations | **OK.** The IDs match the shared DB. 2 more are new. |
| 3 | Email features | **OK** (no attachments: see 3) |
| 4 | Secrets | **OK** |
| 5 | Test safety | **FIX** (Vishal). It relies on a setting only, with no code guard. |
| 6 | Permissions and menu 34 | **OK.** One **FIX** when combined with switch/r2-superadmin-today (not Vishal's). |
| 7 | Tests | Suites exist and none are skipped. **Not run by me.** |

## 1. Conflict resolution: OK
- `8bab5cb` is an ancestor of 4540d99 (merge 9208162). I checked every line that differs from integration with a `-` (removed or changed) in the shared files.
- All of them are deliberate edits that add email. None are lost fixes:
  - `App.tsx`, `Layout.tsx`: email and WhatsApp access split (`canManageEmail` / `canManageWhatsApp`).
  - `AuthService.cs`: the reset email uses the company's look.
  - `ApiLoggingMiddleware.cs`: hides the unsubscribe token in the query.
  - `PtSessionsModule.cs:432,514`: the booked event carries `ptSessionId`, and SaveChanges is split inside the same transaction.
  - `Program.cs`: the `AutoEmailInterceptor` is added after Audit.
  - `ClientProfile.tsx` and `LeadProfile.tsx`: adds the Email button.
  - `deploy/README.md`: one line reworded.
- **Still present:**
  - multi-account and the switch test header (`IsDevelopment`);
  - the screen rule (`useMedia.ts` is untouched);
  - sign-out with keepalive;
  - ICU;
  - the hydrogen rename (Assessment, `ClientsModule`, `LeadsModule`);
  - helium performance (`PerformanceIndexes` and the snapshot indexes);
  - the refresh limits (`AuthRateLimits.cs`: only the Unsubscribe policy is added).
- **No file where integration's change was lost.**

## 2. Migrations: OK

| Migration | On the shared DB |
|---|---|
| `20261208090207_EmailPermissions` | **applied**, the ID matches exactly |
| `20261208110543_EmailTemplates` | **applied**, the ID matches exactly |
| `20261210102442_CustomerEmailOptOut` | **new**: one column, `Customers.EmailMarketingOptOut bit NOT NULL DEFAULT 0` |
| `20261211120614_EmailTemplateCategory` | **new**: one column, `EmailTemplates.Category tinyint NOT NULL DEFAULT 1` |

- **The shared DB already has:** Menu 34 `email`, Actions 47 `send` and 48 `configure`. Menu 35 `ptclients` doesn't clash.
- **EmailPermissions:**
  - it sets and resets `IsPlatform`;
  - it is re-run safe (`NOT EXISTS`);
  - SuperAdmin is excluded.
- **EmailTemplates:** adds RLS to both new tables.
- **Order:** EmailPermissions comes *before* PtClientsMenu by its ID, and EmailTemplates before PerformanceIndexes. EF applies every migration that is missing, in ID order, even an older one. That is how the shared DB got them.
- **crm-test (release-1.1, 78 migrations):** at the next deploy the bundle adds:
  - the 4 email migrations;
  - PerformanceIndexes;
  - (after r2) SuperAdminPlatformRights.
- Each of these only adds something: menus, rows, tables, or columns with defaults. **Safe.**
- **Back up the DB first** (repo rule).

## 3. Email features: OK
- **Account settings:** SMTP with host, port, SSL, user, password, From, Reply-to and Background. The values are resolved branch → company → platform.
  - The API field definitions (ApiKey / ApiSecret) are for other channels. Email is SMTP only, which covers Amazon SES SMTP.
- **Templates:**
  - `/settings/email-templates`: blocks plus HTML mode, Service and Marketing categories, branch-limited, starter templates, and "Send me a test".
- **Profile Email button:** opens the popup, **never mailto:** (`ProfileParts.tsx:768,785`).
  - Send: `POST /leads/{id}/email` and `/clients/{id}/email`.
  - It writes a timeline event; the body is not kept in the log.
- **Queue and retry:**
  - **Background sends:** an in-memory channel worker with `MaxAttempts` (default 2).
  - **Automatic emails:** queued from saved events (`AutoEmailInterceptor`), and they survive a restart.
  - **Daily job** (first week, renewal, ended, birthday): runs every hour, sends 10:00–20:00 in the company's time, at most 200 per company per run.
    - It never sends the same email twice (it checks the timeline), and it catches up missed days for up to 2 days.
  - **Retry:** failed emails can be retried from Email history.
- **Also included:** unsubscribe (a one-click header and a public page with a rate limit), and a marketing opt-out per person.
- **Attachments: not built.** There is no attachment field anywhere. **QUESTION Q1:** is that intended for this release?

## 4. Secrets: OK
- **Storage:**
  - `Username` and `Password` are `IsSecret` (`Modules/Integrations/Settings/IntegrationDefinitions.cs:33-34`).
  - They are saved encrypted through `ISecretProtector`. With no `Secrets:MasterKey`, saving is refused (`IntegrationSettingsModule.cs:167`).
  - The API returns only a hint, never the value (`:252-262`).
- **Logs:**
  - `LogMasking.Paths` contains `/api/v1/integrations`, which covers the real route `api/v1/integrations/settings` (and `/test`).
  - Secrets travel in their own `secrets` map, which is masked.
  - The email **body** is never logged. The DevMailbox exists only in Development.
- **Repo:** no secret in `integrations.json` or `appsettings*.json`.
- **Note:** the log does contain the recipient's address and the subject (`SmtpEmailSender`, "Email sent to {To}"). That is allowed under the repo log rules.

## 5. Test safety: FIX (Vishal)
**Today:**
- The only guard is the **platform setting** "Test mode: send every email to" (`RedirectToAddress`, `PlatformOnly: true`, `IntegrationDefinitions.cs:58`).
- Companies can't override it, and with it set, CC and BCC are dropped (`SmtpEmailSender.cs:40,83`).

**The problem:** it is a value in the DB, not tied to the environment.
- On the Test server, suppose SuperAdmin forgets the field, or clears it, or the DB is refreshed. Then a CEO who enters a real SMTP account sends to the real addresses in the data.
- The **daily job and the automatic emails send without anyone clicking**.

**FIX (Vishal):** when the environment is **not Production**, send only if a redirect is set.
- Read it from `Email__RedirectToAddress`, an env var or user-secret that has priority over the DB setting, or else the platform setting.
- With neither set, don't send, and return `NotSetUp`, or "Test mode: no redirect address".
- **Where:** `Modules/Integrations/Email/Providers/Smtp/SmtpEmailSender.cs:40`, or in `EmailSender` before delivery so it also covers `SendNowAsync`.
- **Test:** environment Test with no redirect → nothing is sent, and the timeline shows the reason.
- **DEPLOY:** on crm-test, set `Email__RedirectToAddress` to a team inbox.

## 6. Permissions and menu 34: OK, with one merge FIX
- **Menu 34 `email`:** no route; it is a group in the grid.

| Key | Type | Seeded defaults: CEO / RM / CM / SM / SE / MXM / FIN / TR |
|---|---|---|
| `email:send` | Scope | A / B / B / B / **O** / B / – / – |
| `email:configure` | Tick | CEO only |

- **Server:**
  - Sending, the address check, opt-out and the CC list need `[RequirePermission("email","send")]`.
  - Sending also uses `LoadForEmailAsync`, which applies the **`email.send` scope** to that lead or client (Own = mine, Branch, All).
  - Templates, history, upcoming and the template test need `email:configure`.
  - Settings need `email:configure` or SuperAdmin (`IntegrationSettingsModule.cs:61-64`).
- **Branch limits:** history, upcoming and templates use `BranchScope` (403 "own branches").
- **Tenant isolation:** `EmailTemplates` and `EmailTemplateBranches` have `TenantId` plus RLS. Settings are checked by company and branch (`CheckLevelAsync`). Delegation includes the new rows (`DelegationService.cs`).
- **Web:** `canManageEmail` = SuperAdmin, or `email:configure`. The button is disabled without `email:send`.

**FIX (when switch/r2-superadmin-today is merged on top; owner: the r2 branch, not Vishal):**
- After r2, SuperAdmin no longer holds every key, and r2's migration doesn't give it `email:configure`.
- The web still shows SuperAdmin the Email pages (`me.isPlatform`), but these calls return **403**:
  - `/email/templates`;
  - `/email/history` (and `failed-summary`);
  - `/email/upcoming` (`IntegrationsPage.tsx:488,540,757`).
- Only the settings themselves keep working, because they check `IsPlatform`.
- **QUESTION Q2 for Rajpal:** under "SuperAdmin = system only", should SuperAdmin see company templates and history?
  - **Yes:** add `email` / `configure` to r2's `SuperAdminPlatformRights` key list.
  - **No:** hide those parts for `isPlatform` on the web. The platform account, test mode and the reset email stay.

## 7. Tests
- **.NET** (`server/tests/FL.IntegrationTests/Integrations/`):
  - `PersonEmailTests` (11), `EmailTemplateTests` (9), `EmailFollowUpTests` (7), `DailyEmailTests` (4), `EmailUnsubscribeTests` (3), `IntegrationSettingsAdminTests` (11);
  - plus additions to `PtSessionsTests`, `RoleDelegationTests` and `PermissionTests`;
  - `FakeSmtpServer` is the support class.
- **Playwright:** `email-settings` (3), `email-templates` (3), `profile-email` (1), `unsubscribe` (1). `integrations.spec` was updated.
- **Skipped:** no `Skip=`, `.skip`, `.fixme` or `.only` found.
- **Pass or fail: not verified by me.** Please attach Vishal's run on 4540d99, or run it at merge step 4.

## Other
- **Q3:** the branch adds `docs/email/PLAN.md` (459 lines) to the repo. Keep it, or move it out after merge, the way plans are archived?
- After merging r2, regenerate `server/openapi.json` and `schema.d.ts` (both merged automatically): `pnpm api:export` and `pnpm api:generate`, and check there is no diff.

## Safe merge steps for TEAMMATE (email first, then r2)
1. `git fetch`; `git switch integration`; `git pull` (at 8bab5cb).
2. Confirm `origin/vishal/email` is still at **4540d99**. If not, review only the new commits.
3. Merge email: `git merge --no-ff origin/vishal/email`. Integration is its ancestor, so there are no conflicts.
4. Build with 0 warnings, then:
   - `dotnet ef migrations has-pending-model-changes`: none;
   - the full .NET suite;
   - `pnpm test:ui`.
5. Merge r2: `git merge --no-ff origin/switch/r2-superadmin-today`. Only `docs/PROGRESS.md` conflicts; keep both sides.
   - Apply the Q2 decision. Then run `pnpm api:export`, then `pnpm api:generate`, and rebuild.
   - Run the tests again: `PermissionTests`, `R2SuperAdminTodayTests`, `TodayTests`, the `Integrations/*` email tests, and `pnpm test:ui`.
6. Shared DB: back up into `backups/`, then apply the migrations. Pending:
   - `CustomerEmailOptOut`;
   - `EmailTemplateCategory`;
   - `SuperAdminPlatformRights`.
7. Before deploying to crm-test:
   - the Section 5 FIX is merged;
   - `Email__RedirectToAddress` is set on the server;
   - back up the DB.
   The bundle then applies 4 email migrations + PerformanceIndexes + SuperAdminPlatformRights.
8. Smoke test:
   - SuperAdmin: Tenants, create a CEO, the Email settings page, test mode;
   - CEO: templates and a test email;
   - SE: Email button only for their own lead;
   - Trainer: no Email button.
9. Push integration. Tag only after 5 and 6 are green.

## Verdict
**Merge after the FIX in 5 (Vishal) and the answer to Q2 (the r2 side).** Nothing from integration was lost, and the migrations are safe.

**Questions:**
- **Q1:** attachments are not built. Is that intended?
- **Q2:** should SuperAdmin see company templates and history?
- **Q3:** what happens to `docs/email/PLAN.md` in the repo?

## Re-check: 4540d99 → **c5247df** (2026-12-14)
I reviewed only commit c5247df, "fix(email): no email outside Production without a test mode address". Read-only: I changed nothing and ran no tests.

| # | Check | Verdict |
|---|---|---|
| 1 | Test-mode fix | **OK** |
| 2 | Nothing else changed; conflicts with 8bab5cb | **OK** |
| 3 | Merge steps | **OK**, updated below |
| 4 | Deploy notes | **OK** |

**1. Test-mode fix: OK.**
- **The guard:** `Modules/Integrations/Email/Providers/Smtp/SmtpEmailSender.cs:31-50`. When the environment is not Production and the platform test address is empty, it logs a warning, sends nothing, and returns `NoTestAddress`. Production is unchanged.
- **Every send passes it:** `SmtpDelivery.TrySendAsync` is the only place an `SmtpClient` is created (`:76`). Every send path reaches it:
  - profile emails, template test, settings test and password reset (`SendNowAsync` / `SendAsync`);
  - the background queue (`:203`);
  - automatic event emails and the daily emails (through `EmailSender`).
- **The tests:**
  - `EmailSafetyTests` (2 tests) checks the guard itself:
    - Test and Development are blocked;
    - with a test address, Production, or the switch on, the email goes on;
    - the API as it is registered refuses.
  - They do **not** start an event email or a daily email separately. Because both go through the same guard, I accept that; it is a note, not a FIX.
- **Note 1:** the bypass `EmailSafety:AllowRealRecipientsOutsideProduction` is set only in `ApiFixture`. It is not in `appsettings*.json`, `deploy/` or the e2e files. DEPLOY must never set it.
- **Note 2:** an automatic email refused with `NoTestAddress` is retried up to `MaxAttempts` (`AutoEmail.cs:83` treats only `NotSetUp` and `InvalidAddress` as final). Harmless: once the address is filled in, any retry goes to the test inbox.

**2. Scope: OK.**
- Only 5 files changed: the guard, the test, `ApiFixture`, 1 line in `deploy/README.md`, and `docs/email/PLAN.md`.
- Integration 8bab5cb is still an ancestor, so there is no conflict.
- `switch/r2-superadmin-today` is now at **20c7384** (it has the review 17 fixes). On top of email, only `docs/PROGRESS.md` conflicts.

**3. Merge steps for TEAMMATE (confirmed):**
1. Merge `integration` ← `origin/vishal/email` (**c5247df**) with `--no-ff`. Build with 0 warnings and run the full .NET suite plus `pnpm test:ui`.
2. **Shared DB:**
   - EmailPermissions and EmailTemplates are **already applied**: skip them.
   - Back up into `backups/`, then apply **CustomerEmailOptOut** and **EmailTemplateCategory**.
3. Merge `origin/switch/r2-superadmin-today` (**20c7384**) with `--no-ff`. Keep both sides of `docs/PROGRESS.md`.
4. **A follow-up commit is needed after step 3.** r2 was built before the email pages existed, so it does not hide them yet.
   - **What to hide (Rajpal: SuperAdmin = system only):** for `me.isPlatform`, hide Email templates, Email history, Upcoming and the failed-summary parts of the Email settings page.
   - **What to change:**
     - the `settings/email-templates` and `settings/email-history` routes in `App.tsx`;
     - the queries in `IntegrationsPage.tsx:488,540,757`;
     - `canManageEmail` should no longer return true for `isPlatform` on those parts.
   - **What SuperAdmin keeps:** the platform account and the test-mode address.
   - Without this commit, SuperAdmin gets 403 errors on those parts.
   - Add one e2e check.
   - Then run `pnpm api:export` and `pnpm api:generate`, and rebuild.
5. Run the tests again (`R2SuperAdminTodayTests`, `PermissionTests`, `Integrations/*`, `pnpm test:ui`). Then back up the shared DB and apply `SuperAdminPlatformRights`.

**4. Deploy notes (later): OK.**
- **`PasswordReset__WebBaseUrl`:** required in `web.config`. It is in `deploy/README.md`.
- **Email stays off** until it is set up in Settings › Integrations › Email:
  - `Integrations:Email:Enabled` defaults to off;
  - `EmailSender` returns `NotSetUp` when it is off or has no host / From.
- **crm-test also needs:**
  - `ASPNETCORE_ENVIRONMENT=Test`;
  - SuperAdmin fills in "Test mode: send every email to" with a team inbox before turning email on.
- **Never set** `EmailSafety__AllowRealRecipientsOutsideProduction`.

**Re-check verdict: OK. Ready for TEAMMATE merge**, using step 4 above for the SuperAdmin email parts after r2.
