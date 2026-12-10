# HELIUM · Clients Membership-Only & PT Clients CRM Page

- **Branch**: `helium/clients-pt-pages` (from `origin/integration` `12f7353`, commit `e8217cd`)
- **Workspace**: All code/repo edits inside `D:\fitnesslab-helium` only (plus this report in `D:\fitness-review-drop\inbox\helium\2026-12-08-clients-pt-pages\REPORT.md`).

## What Changed

### A) Clients page — membership only (#151)
- **API ([ClientsModule.cs](file:///D:/fitnesslab-helium/server/src/FL.Api/Modules/Clients/ClientsModule.cs))**:
  - Added `MembershipStatusSql` using membership end date (`me.MemEnd`) for `/api/v1/clients` and `/api/v1/clients/pipeline` (so PT expiry/renewal no longer puts an active-membership client into `Renewal due` on `/clients`; `RenewalLinesOf` emits membership lines only; `ClientDetail` / `Renew` keep existing `StatusSql`).
  - Added `ClientPending.PendingIssue = 4` (`SaleFreeItems.Status = 1`), `IssuePending` flag on `ClientListItem`, `IssuePendingSql` into `AttentionSql`, reason counts (`KeyFobPending`, `PaymentDue`, `IssuePending`, `FfIdPending`) on `ClientPipeline`, and key fob number (`KeyFobs.No`) matching in `Search`.
- **Web ([ClientsPage.tsx](file:///D:/fitnesslab-helium/apps/web/src/pages/clients/ClientsPage.tsx), [styles.css](file:///D:/fitnesslab-helium/apps/web/src/styles.css))**:
  - Removed page/More-filters Branch dropdowns (header switcher only), Status dropdown, separate `Balance due` checkbox (`?balance=1` maps to `Payment due`), `PT work` label/cards, and the `PT` table column.
  - Placed `"Needs attention"` in its own row with 4 clickable reason chips (`Key fob pending`, `Payment due`, `Pending issue`, `FF ID pending`), above the 4 membership cards (`Active`, `Renewal due`, `Expired`, `Ex-client`) with active card indicator (`"Filter on · click to clear"`).
  - Filter row: search (including key fob), Owner, Pending (`Pending: any`, `Key fob pending`, `Payment due`, `Pending issue`, `FF ID pending`), More filters (`Sales rep`, `Joined from`, `Joined to`), and `"Showing X of Y clients · filters: …" + Clear all`.
  - Replaced PT column with a small `PT` badge next to the client's name.

### B) New PT clients CRM page (#152)
- **Permission & Menu ([SeedData.cs](file:///D:/fitnesslab-helium/server/src/FL.Api/Data/SeedData.cs), [SeedData.Permissions.cs](file:///D:/fitnesslab-helium/server/src/FL.Api/Data/SeedData.Permissions.cs), [PermissionsModule.cs](file:///D:/fitnesslab-helium/server/src/FL.Api/Modules/Permissions/PermissionsModule.cs))**:
  - Added menu `ptclients` (`"PT clients"`, route `/pt-clients`) under CRM and grid row `ptclients:view` (`"View PT clients"`, defaults: `CEO` All, `RM`/`CM`/`MXM` Branch, others None) grouped under `Clients`.
- **Migration**: [20261208092324_PtClientsMenu.cs](file:///D:/fitnesslab-helium/server/src/FL.Api/Data/Migrations/20261208092324_PtClientsMenu.cs) inserts `Menus` (`Id = 34`, `ptclients`), `MenuActions` (`MenuId = 34`, `ActionId = 1`), and `RolePermissions` grants (`CEO` All; `RM`/`CM`/`MXM` Branch) using `sp_set_session_context N'IsPlatform', 1`. Applied ONLY to throwaway LocalDB (`FitnessLabs_E2E_Helium` / `FitnessLabs_Test_*`), never to the shared DB (`FitnessLabs_Dev`).
- **API ([PtClientsModule.cs](file:///D:/fitnesslab-helium/server/src/FL.Api/Modules/Clients/PtClientsModule.cs), [Program.cs](file:///D:/fitnesslab-helium/server/src/FL.Api/Program.cs))**:
  - Added `GET /api/v1/pt-clients`, `GET /api/v1/pt-clients/pipeline`, `GET /api/v1/pt-clients/trainers` gated by `ptclients:view`, scoped to active clients only across the 8 statuses (`NeverAssessed`, `TrialRunning`, `QuoteSent`, `StartingSoon`, `PtActive`, `LowOrRenewal`, `OnHold`, `ReassessDue`), with unified loader so card counts match filtered totals, and filters for `Search`, `Status`, `TrainerId`, `LowSessions`, `BranchId`, `RegionId`.
- **Web ([PtClientsPage.tsx](file:///D:/fitnesslab-helium/apps/web/src/pages/clients/PtClientsPage.tsx), [App.tsx](file:///D:/fitnesslab-helium/apps/web/src/App.tsx), [Layout.tsx](file:///D:/fitnesslab-helium/apps/web/src/components/Layout.tsx), [TodayPage.tsx](file:///D:/fitnesslab-helium/apps/web/src/pages/TodayPage.tsx), [PtTrainerDialog.tsx](file:///D:/fitnesslab-helium/apps/web/src/pages/clients/PtTrainerDialog.tsx), [QuoteBox.tsx](file:///D:/fitnesslab-helium/apps/web/src/pages/leads/QuoteBox.tsx))**:
  - Built CRM `/pt-clients` page with 8 status cards, Trainer/PT status/Low sessions/Search filters, progress bar (`used · unlocked · left`), PT ends, next session, assessment status, and up to 3 row actions (`Book PT trial`, `Create quote`, `Ask a session`, `Change trainer`).
  - Added `.sb-nav` internal scroll & adjusted `.table.table-scrollx` `min-width` to `1180px` in `styles.css`.
  - Regenerated `server/openapi.json` and `apps/web/src/generated/schema.d.ts`.

## Files Changed / Added
- Server: `SeedData.cs`, `SeedData.Permissions.cs`, `PermissionsModule.cs`, `ClientsModule.cs`, `PtClientsModule.cs` (new), `Program.cs`, `20261208092324_PtClientsMenu.cs` + `.Designer.cs` (new), `AppDbContextModelSnapshot.cs`, `openapi.json`, `ClientsAndPtClientsTests.cs` (new).
- Web: `schema.d.ts`, `App.tsx`, `Layout.tsx`, `TodayPage.tsx`, `ClientsPage.tsx`, `PtClientsPage.tsx` (new), `ClientProfile.tsx`, `PtTrainerDialog.tsx`, `QuoteBox.tsx`, `styles.css`.
- E2E: `clients-pt-pages.spec.ts` (new), `clients-sticky.spec.ts`, `assessments.spec.ts`, `premium-pt.spec.ts`, `sidebar.spec.ts`.

## Checks & Results
- **`dotnet test server/FL.sln`** (LocalDB throwaway per-run DBs): **533 passed, 0 failed, 0 skipped** (includes new `ClientsAndPtClientsTests` + `FixedRolesTests`, `NewRoleDefaultsTests`, `ClientTests`, `AssessmentTests`, `LeadQueriesTests`, etc.).
- **`pnpm.cmd web:build`**: **Passed** (`tsc --noEmit && vite build`).
- **Playwright (`FitnessLabs_E2E_Helium`, ports `5283`/`5293`)**:
  - Updated & new batch (`clients-pt-pages.spec.ts`, `clients-sticky.spec.ts`, `assessments.spec.ts`, `premium-pt.spec.ts`, `sidebar.spec.ts`, `theme.spec.ts`): **9/9 passed**.
  - Earlier full 92-test run before the 4 test/CSS fixes had 87 passed / 5 failed; those 5 specs all passed after the fixes (the remaining 87 were not re-run individually after the 2 CSS tweaks in `styles.css`).

## Not Done
- Did not apply `20261208092324_PtClientsMenu` to the shared DB (`FitnessLabs_Dev`) per rules (TEAMMATE applies).
- Did not re-run the full 92-spec Playwright suite after the final `styles.css` tweaks (`sb-nav` / `table-scrollx`); only the 6 affected/new specs (9 tests) were re-run.
