# HELIUM AGENT Report — `query-binding` (Full API List & Query Binding Audit)

- **Branch**: `helium/query-binding` (from `origin/integration` at `6df911e`, no code changes required)
- **Date**: 2026-12-03

## Summary

Audited every `[HttpGet]` list, count, pipeline, and lookup endpoint across `server/src/FL.Api/` (and their callers in `apps/web/src/`) for ASP.NET Core `[FromQuery]` prefix-collision bugs (like `[FromQuery] PageQuery page` clashing with `PageQuery.Page`), silently ignored `Search` / `PageSize` / filter parameters, or list-vs-counts mismatches.

- **Result**: `GET /api/v1/follow-ups` (`FollowUpsController.List`, fixed separately in commit `e51914e` on `helium/fp-actions`) was the **only** endpoint in the API with `[FromQuery] PageQuery page` or any parameter-name/property-name collision. All other list, count, pipeline, and lookup endpoints are **OK**.

## Endpoints Checked

| Endpoint | Controller / Action | Query Parameters | Status |
| --- | --- | --- | --- |
| `GET /api/v1/follow-ups` | `FollowUpsController.List` | `[FromQuery] FollowUpListQuery query, [FromQuery] PageQuery page` | Already fixed in `e51914e` (`helium/fp-actions`); unmerged in `origin/integration` |
| `GET /api/v1/follow-ups/counts` | `FollowUpsController.Counts` | `[FromQuery] FollowUpListQuery query, [FromQuery] string? search` | OK |
| `GET /api/v1/follow-ups/assignees` | `FollowUpsController.Assignees` | None | OK |
| `GET /api/v1/users` | `UsersController.List` | `[FromQuery] int? tenantId, PageQuery query, UserListFilter filter` | OK (`PageQuery` & `UserListFilter` have no `Query`/`Filter` property) |
| `GET /api/v1/branch-options` | `BranchOptionsController.List` | `[FromQuery] int? tenantId` | OK |
| `GET /api/v1/role-options` | `RoleOptionsController.List` | `[FromQuery] int? tenantId` | OK |
| `GET /api/v1/leads` | `LeadsController.List` | `[FromQuery] LeadListQuery query` | OK (`LeadListQuery` has no `Query` property) |
| `GET /api/v1/leads/pipeline` | `LeadsController.Pipeline` | `[FromQuery] int? branchId, int? regionId` | OK (card counts match `List` visibility & attention/stage rules) |
| `GET /api/v1/leads/owners` | `LeadsController.Owners` | None | OK |
| `GET /api/v1/leads/branch-options` | `LeadsController.BranchOptions` | None | OK |
| `GET /api/v1/leads/owner-options` | `LeadsController.OwnerOptions` | `[FromQuery] int branchId` | OK |
| `GET /api/v1/leads/check-mobile` | `LeadsController.CheckMobile` | `[FromQuery] string? countryCode, string mobile, int? exceptId` | OK |
| `GET /api/v1/leads/referrers` | `LeadsController.Referrers` | `[FromQuery] string? search` | OK |
| `GET /api/v1/clients` | `ClientsController.List` | `[FromQuery] ClientListQuery query` | OK (`ClientListQuery` has no `Query` property) |
| `GET /api/v1/clients/pipeline` | `ClientsController.Pipeline` | `[FromQuery] int? branchId, int? regionId` | OK (card counts match `List` status & attention rules) |
| `GET /api/v1/clients/assessment-counts` | `ClientPtController.Counts` | `[FromQuery] int? branchId, int? regionId` | OK (matches `List` `Assess` filter `Status <> 4`) |
| `GET /api/v1/clients/owners`, `sales-reps` | `ClientsController.Owners`, `SalesReps` | None | OK |
| `GET /api/v1/activity` | `ActivityController.List` | `[FromQuery] int? userId, int? tenantId, string? kind, DateOnly? fromDate, DateOnly? toDate, PageQuery query` | OK |
| `GET /api/v1/branches` | `BranchesController.List` | `[FromQuery] int? tenantId, int? regionId, PageQuery query` | OK |
| `GET /api/v1/packages` | `PackagesController.List` | `[FromQuery] int? tenantId, PackageListQuery query` | OK (`PackageListQuery` has no `Query` property) |
| `GET /api/v1/packages/options` | `PackagesController.Options` | `[FromQuery] int branchId, bool renewal` | OK |
| `GET /api/v1/items`, `/stock`, `/stock/moves`, `/key-fobs`, `/bill-options` | `ItemsController` | Primitive `[FromQuery]` params only | OK |
| `GET /api/v1/lead-sources`, `/options` | `LeadSourcesController` | `[FromQuery] int? tenantId, PageQuery query` / primitive params | OK |
| `GET /api/v1/lost-reasons`, `/options` | `LostReasonsController` | `[FromQuery] int? tenantId, PageQuery query` / `[FromQuery] int? tenantId` | OK |
| `GET /api/v1/no-sale-reasons` | `NoSaleReasonsController.List` | None | OK |
| `GET /api/v1/notifications`, `/unread-count` | `NotificationsController` | `[FromQuery] PageQuery query` / None | OK |
| `GET /api/v1/regions`, `/options` | `RegionsController` | `[FromQuery] int? tenantId, PageQuery query` / `[FromQuery] int? tenantId` | OK |
| `GET /api/v1/roles` | `RolesController.List` | `[FromQuery] int? tenantId, PageQuery query` | OK |
| `GET /api/v1/tax-categories`, `/options` | `TaxCategoriesController` | `[FromQuery] int? tenantId, PageQuery query` / `[FromQuery] int? tenantId` | OK |
| `GET /api/v1/tenants` | `TenantsController.List` | `[FromQuery] PageQuery query` | OK |
| `GET /api/v1/trainer-types`, `/options`, `/trainers` | `TrainerTypesController` | `[FromQuery] int? tenantId, PageQuery query` / primitive params | OK |
| `GET /api/v1/trainers/availability`, `/{id}/availability`, `/{id}/free-slots` | `TrainerAvailabilityController` | None / primitive `[FromQuery]` params | OK |
| `GET /api/v1/staff-picker` | `StaffPickerController.Get` | `[FromQuery] StaffPickerQuery query` | OK (`StaffPickerQuery` has no `Query` property) |
| `GET /api/v1/today` | `TodayController.Get` | `[FromQuery] int? branchId, int? regionId, string? all` | OK |
| `GET /api/v1/search` | `GlobalSearchController.Search` | `[FromQuery] string q` | OK |
| `GET /api/v1/people/lookup` | `PeopleLookupController.Lookup` | `[FromQuery] string q` | OK |
| `GET /api/v1/payment-methods`, `/options` | `PaymentMethodsController` | `[FromQuery] int? tenantId` | OK |
| `GET /api/v1/payments/reference-use` | `PaymentsController.ReferenceUse` | `[FromQuery] int methodId, string reference, string? bank` | OK |
| `GET /api/v1/owner-change-requests` | `OwnerChangeController.Mine` | None | OK |
| `GET /api/v1/settings-values`, `/current` | `SettingsValuesController` | `[FromQuery] int? tenantId` / `string[] keys` | OK |
| `GET /api/v1/integrations/settings` | `IntegrationSettingsController.Get` | `[FromQuery] int? tenantId, int? branchId` | OK |
| `GET /api/v1/permission-grid` | `PermissionGridController.Get` | `[FromQuery] int? tenantId` | OK |
| `GET /api/v1/menus`, `/actions`, `/states`, `/follow-up-lists` | Static / company-wide GETs | None | OK |

## Tests & Build Run

| Check | Scope | Result |
| --- | --- | --- |
| `dotnet test server/tests/FL.IntegrationTests/FL.IntegrationTests.csproj --filter "FullyQualifiedName~StaffListFilterTests\|FullyQualifiedName~LeadTests\|FullyQualifiedName~ClientTests\|FullyQualifiedName~ActivityTests\|FullyQualifiedName~BranchTests\|FullyQualifiedName~PackageTests\|FullyQualifiedName~NotifyTests\|FullyQualifiedName~StaffPickerTests"` | Throwaway LocalDB (`FitnessLabs_Test_*` via `ApiFixture`) | Passed: 73/73 (0 failed, 0 skipped, 46s) |
| `pnpm.cmd web:build` | Web (`tsc --noEmit && vite build`) | Passed (built in 271ms) |

## What Could Not Be Done
- No new `.NET` tests were added because no additional broken endpoints were found on `origin/integration` outside `FollowUpsController.List` (already fixed and tested in `e51914e` on `helium/fp-actions`).
- `helium/query-binding` has no code commits ahead of `origin/integration` (`6df911e`).
