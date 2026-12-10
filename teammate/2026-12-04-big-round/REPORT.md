# TEAMMATE · Big round · 2026-12-04

Branch: `integration`, 394eda1 → **1cf0bf5**. Everything is pushed. Nothing went to `main`.

Shared DB `FitnessLabs_Dev`:

- Every migration and the data fix ran only after a backup made with `COPY_ONLY, CHECKSUM, INIT`.
- Each change was applied only after its tests passed.
- The SQL is in `migrations.sql` and `part3-data-fix.sql`, next to this report.
- The tester env was not touched.

**Final tests, after the last fix:**

- .NET: **528 / 528**.
- Playwright, full suite: **87 / 87**.
- `pnpm release` built the package, and a local smoke run passed:
  - `/api/health` returned 200 and `/api/v1/version` returned the release;
  - `/` and `/clients/12` returned `index.html`;
  - an unknown `/api` path returned 404.

## Migrations applied (in order)

| Migration | Backup file (on the SQL server) |
|---|---|
| 20261204120000_CashDrawer | FitnessLabs_Dev_before_20261204120000_CashDrawer.bak |
| 20261204130000_DropTaxCategoriesAndCrudActions | FitnessLabs_Dev_before_20261204130000_DropTaxCategories.bak |
| *(Part 3 data fix, not a migration)* | FitnessLabs_Dev_before_part3_datafix.bak |
| 20261204140000_BugReports | FitnessLabs_Dev_before_20261204140000_BugReports.bak |
| 20261204150000_SecurityFixesReview9 | FitnessLabs_Dev_before_20261204150000_SecurityFixesReview9.bak |

`has-pending-model-changes` reported "No changes" after each merge.

## Part 1 · Merges

| | Commit | Notes |
|---|---|---|
| a) hydrogen/cash-drawer (2797675) | ce13e86 | The migration is renamed to `20261204120000_CashDrawer`. It no longer has a Designer file and uses the `SnapshotMigration` pattern. Its actions are renumbered to **45 cashDrawer / 46 closeDay**, because 44 was already PT sessions. Default grants: Cash drawer view CEO All, RM / CM Branch. Close day CEO All, CM Branch. Both were checked on the DB for both companies. |
| b) helium/gst-cleanup (d3faa56) | 57d3036 | The migration is renamed to `20261204130000_DropTaxCategoriesAndCrudActions`, and its security-policy change is guarded. **Before it was applied**, the old data was exported to the CSVs next to this report: `taxcategories-before-drop.csv` (8 rows), and `TaxCategoryId` of Packages (56), Items (18) and SaleLines (387). The `.bak` files are on the SQL server's own disk, which this PC can't write to, so the CSVs are here. The PtSessions tests and the `pt-client` e2e seed still called the removed `tax-categories/options` endpoint. Both are fixed. |
| c) design/gst-collections (68e825a) | 3978b68 | Collections keeps the design layout, and the **Cash drawer tab is shown again**, gated by the grid rows. CSS keeps both sides. |

Tests: related .NET tests 46/46, then 93/93. The e2e specs for cash-drawer, collections, gst and gst-collections-layout all passed.

## Part 2 · Review 10 fixes · c2732ce

The Review 10 folder was **not in the drop** (not in `build/` or `inbox/`), so I built from the items in your message.

- **No session refresh on any sign-in path.** A 401 from staff `/auth/login`, `/auth/client/login`, `/auth/client/mobile/login` or `/auth/mobile/login` no longer starts a refresh. The client-login e2e checks that no refresh call is made after a wrong code.
- **Trial day numbers.**
  - The list, the timeline, Today and the trainer screen all number the days by date, among **all** of the trial's booked days. A day freed by a cancel or an early end keeps its number and shows "Cancelled".
  - This way, a timeline line written earlier still matches the list after a later cancel. Before, a log edited after the round closed said "day 1 of 1" while the list said "Day 1 of 3".
- **No free slot, refused by the server.** You chose to keep "no availability set → days are booked without a time".
  - A trainer who has weekly slots but no free one in the trial's days now gets a 409: "No free slot for this trainer in these days. Pick another trainer or other dates."
  - New `GET /api/v1/trainers/{id}/slots-set`. The web uses it to tell "no availability" from "all taken", and blocks Book with the same message.
- **"Closed by".** A round that closes automatically, because every trial day was missed, is now closed by the system. Before, it showed the trainer who logged the last day.
- **Body values.** Values with more than 1 decimal are refused with a clear message: "Weight: use at most 1 decimal, e.g. 72.5." This applies to the server and the web, on both the day log and the fitness form. The columns keep 1 decimal, so this needed no schema change.

Tests: `ReviewTenTests` 2/2, related .NET 37/37, Playwright 86/86 at that point.

## Part 3 · Data on the shared DB · backup `FitnessLabs_Dev_before_part3_datafix.bak`

- **Refund #1 (fob 65 TFG-001, ₹300 refunded, ₹200 kept)** belongs to client user 608 (sale line 182). Review 8 said to use assignment #12, but #12 is a **different client** (user 620, line 193). With your OK:
  - I inserted the missing assignment for user 608, which is now **#58**: returned, ₹500 deposit, ₹300 refunded, ₹200 kept, deposit closed. Refund #1 is linked to it, so the ₹300 can't be refunded again.
  - Assignment #12 had wrongly taken the ₹200 "kept" amount. I reset it to 0, so client 620's ₹500 deposit stays open.
- **Key fob item GST is now 18%** in both companies. Prices include GST (the company setting is Yes, the default). Sold lines keep the rate they were saved with.
- **The duplicate active key fob query** from HELIUM's report returned **no rows**, so the unique index was created with no data fix.

## Part 4 · Server-ready · f7ab2bd

1. **Hosting.** The API serves `wwwroot`, and any non-`/api` path falls back to `index.html`, so direct links work. The site doesn't need URL Rewrite. Hashed assets are cached for a year, and `index.html` is `no-cache`.
2. **`tools\release.ps1`** (`pnpm release`). It builds a win-x64 API with the web in `site\wwwroot`, writes `version.json` (`1.0.<commit count>`, the commit and the build time), and writes an idempotent `migrations.sql` with dotnet-ef 10.
   - The package has **no** `web.config`, `appsettings.Development/Production.json` or user secrets. A final scan fails the build if anything secret-looking is found.
   - The old `deploy\publish.ps1`, which copied `appsettings.Production.json` secrets, is deleted, along with `deploy\secrets.example`.
3. **Environment variables.**
   - `deploy\web.config.template` has placeholders only. `deploy\README.md` covers every variable, the first install and the update steps.
   - Relative folders resolve from the site's content root.
   - `MultipleActiveResultSets` is **not needed**: the app and all tests run without it.
4. **Logs.** Logs roll daily in the configured folder.
   - **Passwords and tokens are never logged** now, on any path (`LogMasking:AlwaysFields`): password, currentPassword, newPassword, temporaryPassword, accessToken, refreshToken and token. The client sign-in `code` is hidden on `/api/v1/auth`.
   - This replaces the old "log passwords unmasked" decision. CLAUDE.md is updated.
   - Only `/api` calls go to the api log.
5. **Error ID.** An unhandled error answers "Something went wrong. Error ID: ERR-7F3A". The ID is also written to the exception log entry (`ErrorId`), and the web shows the title.
6. **Version and health.**
   - `GET /api/v1/version` returns `{version, commit, builtAt}`, and `GET /api/health` returns 200. Both work without signing in.
   - The sidebar footer reads "v1.0.430 · c2732ce · Build 2026-12-04".
7. **Report a bug.** The button is in the sidebar.
   - The person writes a text (required) and can add an optional image of up to 5 MB (PNG, JPG, GIF or WebP; the type and file signature are checked).
   - The app adds the page and version. The server adds the user, role, company, time and browser.
   - The image is saved under `<Storage__PrivateRoot>\bug-reports\yyyy\MM\`.
   - The SuperAdmin sees Administration › Bug reports (a platform-only menu), newest first, can filter Open / Done, view the screenshot, and mark each report Done or Reopen it.
   - The `BugReports` table is platform data that only the SuperAdmin reads, so it has no tenant filter or row-level security. The person is kept by `UserId`, and their name, role and company are a snapshot.
   - Migration `20261204140000_BugReports`.

- **Client dummy sign-in.** It now works in any environment except `Production`, when `ClientAuth__DummyLoginEnabled=true`. Before, only Development or Test allowed it, so the variable did nothing on a server. Use `ASPNETCORE_ENVIRONMENT=Test` for the test site.
- **Tests:**
  - `ServerReadyTests` (health/version, error ID, bug report, web fallback);
  - updated `LogMaskerTests` and `FileLoggingTests`;
  - new `bug-report.spec.ts`;
  - updated `sidebar.spec.ts`;
  - .NET 522/522 at this commit.

### Server environment variables

| Variable | Required |
|---|---|
| `ASPNETCORE_ENVIRONMENT` (`Production` / `Test`) | yes |
| `ConnectionStrings__Default` (MARS not needed) | yes |
| `Jwt__Key` | yes |
| `Secrets__MasterKey` (keep a copy) | yes |
| `SuperAdmin__Email`, `SuperAdmin__Password` (one-time; must change at first sign-in; clear afterwards) | first start |
| `ClientAuth__DummyLoginEnabled`, `ClientAuth__DummyCode` (test site only) | no |
| `PasswordReset__WebBaseUrl` (public base URL for reset links) | yes |
| `FileLogs__RootPath` | yes |
| `Storage__PrivateRoot` (private uploads root) | yes |
| `ForwardedHeaders__Mode` (`None` / `Proxy`), `ForwardedHeaders__KnownProxies` | no |
| `Audit__ClientIpHeader` (leave empty) | no |

## Part 5 · helium/security-fixes (1ccd5ff) · 3e6d907

- The migration is renamed to `20261204150000_SecurityFixesReview9`, and its security-policy change is guarded. It was applied after a backup and after the duplicate fob check (no rows).
- On the DB: `UX_KeyFobAssignments_Fob_Assigned` exists (filter `[Status]=2`), and Finance has Collections All in both companies.
- Conflicts were resolved by keeping both sides:
  - collections and gst e2e;
  - `AppDbContext`;
  - the Finance grid cell plus the cash drawer rows;
  - `GstTests`.
- **Changed from HELIUM's branch.** HELIUM added a `ForwardedHeaders:Mode = Cloudflare` that trusts `CF-Connecting-IP`. CLAUDE.md says "No Cloudflare", and Part 4 already has `ForwardedHeaders` with `None` / `Proxy`. I kept `None` / `Proxy` and removed the Cloudflare trust. Its test now checks that the header is ignored.
- Also fixed:
  - `TodayTests` called the removed `tax-categories` endpoint;
  - UTF-8 BOMs that my earlier edits had added. `client-login.spec` failed on the BOM in `appsettings.Development.json`.

## Not done / to know

- **Review 10 document:** not found in the drop. I built the 4 items from your message. If the document has more, send its path.
- **Collections CSV:** HELIUM's formula escaping also prefixes negative amounts (`-300` becomes `'-300`). Refund rows will show as text in Excel.
- **New companies:** HELIUM's change already makes new companies start the Key fob item at 18%.
- **LAN:**
  - The API is restarted (see the reply for its status).
  - The client dummy sign-in is still off on LAN.
  - The design merges were not screenshot-reviewed by me.
- **Earlier open item:** "Book PT trial inside the card" (from the day batch) is still not built.
