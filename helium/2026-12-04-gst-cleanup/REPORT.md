# GST 2.0 Cleanup — Report

- **Branch**: `helium/gst-cleanup`
- **Base**: `origin/integration` (`7b3ac8c`)
- **Commit**: `d3faa56`
- **Migration policy**: New migration created only (`20261204060153_DropTaxCategoriesAndCrudActions`); **not** applied to shared `FitnessLabs_Dev`. Verified against throwaway LocalDB instances (`FitnessLabs_Test_*` and `FitnessLabs_E2E_Helium`).

---

## 1. Permission Grid: Keep Only `View` for `"GST rates"`

- **What changed**:
  - Updated [SeedData.cs](file:///D:/fitnesslab-helium/server/src/FL.Api/Data/SeedData.cs) (`MenuActionRows`) to replace `.. Crud(TaxCategories)` with `Link(TaxCategories, View)` for `MenuIds.TaxCategories` (`13`, key `"tax-categories"`, name `"GST rates"`), removing `Create` (`2`), `Edit` (`3`), and `Delete` (`4`) actions for new tenants.
  - Updated [20261204060153_DropTaxCategoriesAndCrudActions.cs](file:///D:/fitnesslab-helium/server/src/FL.Api/Data/Migrations/20261204060153_DropTaxCategoriesAndCrudActions.cs) to delete `dbo.RolePermissions` rows where `MenuId = 13 AND ActionId IN (2, 3, 4)` (under `EXEC sp_set_session_context N'IsPlatform', 1`) and delete `(13, 2)`, `(13, 3)`, `(13, 4)` from `dbo.MenuActions`.
  - Updated [AppDbContextModelSnapshot.cs](file:///D:/fitnesslab-helium/server/src/FL.Api/Data/Migrations/AppDbContextModelSnapshot.cs) accordingly so only `MenuId = 13, ActionId = 1` remains.
  - Added assertion in [FixedRolesTests.cs](file:///D:/fitnesslab-helium/server/tests/FL.IntegrationTests/Roles/FixedRolesTests.cs) verifying only `tax-categories:view` exists under `tax-categories:*` in `/api/v1/permission-grid`, and added check in [gst.spec.ts](file:///D:/fitnesslab-helium/apps/web/e2e/specs/gst.spec.ts) verifying `/admin/permissions` renders `[data-perm="tax-categories:view"]` with `[data-perm^="tax-categories:"]` count `1`.

---

## 2. Audit & Drop of Old `dbo.TaxCategories` Table

### Proof of Non-Usage (Code, SQL, Reports, Seed)
Searched all server and web files (`git grep -n -E -i "tax-categor|taxcategor" server apps`):
- **Runtime API modules & SQL queries**: No production controller, service, or raw SQL reads or writes `dbo.TaxCategories`, `Package.TaxCategoryId`, `Item.TaxCategoryId`, or `SaleLine.TaxCategoryId`. Packages (`PackagesModule.cs`) and Items (`ItemsModule.cs`) read/write `GstRate` using fixed `GstSlabs` (`0`, `5`, `18`, `40`), and `CollectionsModule.cs` reads `SaleLines.GstRate` / `GstAmount` / `TaxableAmount`.
- **Audit display string kept**: `ActivityModule.cs` keeps `"TaxCategory"` in `Deactivated` solely to format historical `AuditLogs` records (`EntityName`); it does not query the dropped table.
- **Seed data**: `TenantService.CreateAsync` (`TenantsModule.cs`) does not seed `TaxCategories`; `SeedData.TaxCategoryDefaults` had zero callers.
- **Test callers only**: 17 `.NET` integration test/support files and 15 Playwright spec/support files still fetched `/api/v1/tax-categories/options` only to pass an ignored `taxCategoryId` field in `POST /api/v1/packages` / `POST /api/v1/items`. Removed those calls and `taxCategoryId` payloads so packages/items default to their GST slab (`5%` / `18%`).

### Migration (`20261204060153_DropTaxCategoriesAndCrudActions`)
Timestamped after `20261203160000_Collections`, extending `SnapshotMigration`:
- Drops foreign keys `FK_Items_TaxCategories_TenantId_TaxCategoryId`, `FK_Packages_TaxCategories_TenantId_TaxCategoryId`, `FK_SaleLines_TaxCategories_TenantId_TaxCategoryId`.
- Drops `[security].[TenantPolicy]` RLS filter and block predicates on `[dbo].[TaxCategories]`, then drops table `TaxCategories`.
- Drops indexes `IX_SaleLines_TenantId_TaxCategoryId`, `IX_Packages_TenantId_TaxCategoryId`, `IX_Items_TenantId_TaxCategoryId` and columns `TaxCategoryId` on `SaleLines`, `Packages`, `Items`.
- Deletes `RolePermissions` and `MenuActions` for `MenuId = 13`, `ActionId IN (2, 3, 4)`.

---

## 3. Dead Code & Regenerated API Types

- **Deleted**: [TaxCategory.cs](file:///D:/fitnesslab-helium/server/src/FL.Api/Data/Entities/TaxCategory.cs) entity class.
- **Removed dead mappings/properties**:
  - [AppDbContext.cs](file:///D:/fitnesslab-helium/server/src/FL.Api/Data/AppDbContext.cs): `DbSet<TaxCategory> TaxCategories` and its query filter.
  - [Package.cs](file:///D:/fitnesslab-helium/server/src/FL.Api/Data/Entities/Package.cs), [Items.cs](file:///D:/fitnesslab-helium/server/src/FL.Api/Data/Entities/Items.cs), [Sale.cs](file:///D:/fitnesslab-helium/server/src/FL.Api/Data/Entities/Sale.cs): nullable `TaxCategoryId` / `TaxCategory` navigation.
  - [SalesConfigurations.cs](file:///D:/fitnesslab-helium/server/src/FL.Api/Data/Configurations/SalesConfigurations.cs), [ItemConfigurations.cs](file:///D:/fitnesslab-helium/server/src/FL.Api/Data/Configurations/ItemConfigurations.cs): `TaxCategoryConfiguration` and FKs to `TaxCategory`.
  - [SeedData.cs](file:///D:/fitnesslab-helium/server/src/FL.Api/Data/SeedData.cs): `TaxCategoryDefaults`.
  - [TaxCategoriesModule.cs](file:///D:/fitnesslab-helium/server/src/FL.Api/Modules/TaxCategories/TaxCategoriesModule.cs): removed compatibility endpoint `GET /api/v1/tax-categories/options` while keeping `GET /api/v1/gst-rates`.
- **Regenerated OpenAPI + TypeScript schema**:
  - `pnpm.cmd api:export` → [openapi.json](file:///D:/fitnesslab-helium/server/openapi.json) (`-48` lines; `/api/v1/tax-categories/options` removed).
  - `pnpm.cmd api:generate` → [schema.d.ts](file:///D:/fitnesslab-helium/apps/web/src/generated/schema.d.ts) (`-39` lines).
- Kept active `MenuIds.TaxCategories` (`"tax-categories"`, `"GST rates"`, `/settings/tax-categories`) and [TaxCategoriesPage.tsx](file:///D:/fitnesslab-helium/apps/web/src/pages/TaxCategoriesPage.tsx) (`GST_SLABS`).

---

## 4. Tests & Build Verification

1. **`.NET` build & OpenAPI / TS generation**:
   - `dotnet build server/FL.sln`: succeeded (`0 Error(s)`).
   - `pnpm.cmd api:export` & `pnpm.cmd api:generate`: succeeded cleanly.
2. **Web build**:
   - `pnpm.cmd web:build` (`tsc --noEmit && vite build`): passed (`154` modules transformed, built in `333ms`).
3. **`.NET` tests (`dotnet test server/FL.sln --verbosity normal`)**:
   - `FL.IntegrationTests`: **507 total, 507 passed, 0 failed, 0 skipped** on fresh LocalDB instances migrated from scratch, including:
     - `FixedRolesTests` (verifies `tax-categories:view` only, and migration grid matches new-tenant seed grid).
     - `GstTests` (slabs/defaults for packages/items/key fob, sale lines taxable/GST calculations, `GET /api/v1/tax-categories/options` returns `404`, `dbo.TaxCategories` table and `TaxCategoryId` columns absent in SQL).
     - All Packages, Items, Sales, Leads, Role, and Collections tests.
   - `FL.UnitTests`: 0 tests defined in project.
4. **Playwright E2E (`FitnessLabs_E2E_Helium`, API port `5283`, web port `5293`)**:
   - Specs run: `gst.spec.ts`, `permissions.spec.ts`, `packages.spec.ts`, `items-fobs.spec.ts`, `collections.spec.ts`, `convert.spec.ts`.
   - Result: **9 passed (1.0m), 0 failed** (including `dotnet ef database update` cleanly migrating `FitnessLabs_E2E_Helium`).

---

## 5. Could Not Do / Notes

- Remaining Playwright specs unrelated to GST/permissions/packages/items/collections/convert were not run; all 507 `.NET` integration tests covering all modules passed.
- Shared database `FitnessLabs_Dev` was left untouched per Helium rules.
