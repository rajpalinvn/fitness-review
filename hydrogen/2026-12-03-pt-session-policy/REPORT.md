# PT Session Policy (`hydrogen/pt-session-policy` · `e3bcbfd`)

## Summary
- **Versioned PT session policy entity & migration (`PtSessionPolicies`)**:
  - Append-only versions (`Version >= 1`, unique `(TenantId, Version)`), `EffectiveFrom` (UTC), `ChangedByUserId`, `ChangeNote`, booking flags (`TrainerCanBook`, `ClientCanBook`, `MxmBackupCanBook`, at least one required), `FreeCancelHours` (default `4`, `0–72`), `GraceMinutes` (default `15`, `0–120`), `NoShowUsesSession` (`true`), `NoShowPaysTrainer` (`true`), `TrainerMissPays` (`false`), `DisputeHours` (default `24`, `1–168`), `ReminderHours` (default `2`, `0–48`), `PinLength` (default `4`, `4–6`), and channels (`PopupEnabled = true`; `WhatsAppEnabled`, `SmsEnabled`, `EmailEnabled = false`).
  - Migration `20261203105050_PtSessionPolicy` adds RLS filter & block predicates on `PtSessionPolicies`, seeds version `1` with defaults for existing tenants, and backfills matching `RolePermissions`. New tenants created via `TenantsModule` receive version `1` with the defaults.
- **API (`PtSessionPolicyModule`)**:
  - `GET /api/v1/pt-session-policy` (current version, full version history descending, and `CanEdit` flag; guarded by `pt-sessions:view`).
  - `GET /api/v1/pt-session-policy/current` (reads the active latest version; guarded by `pt-sessions:view`).
  - `GET /api/v1/pt-session-policy/versions/{version}` (reads a specific historical version by number; guarded by `pt-sessions:view`).
  - `POST /api/v1/pt-session-policy` (validates inputs & required `ChangeNote`, inserts `latest.Version + 1`, never mutates prior versions; guarded by `settings:ptSessionPolicy`).
- **Permissions grid**:
  - Added menu `pt-sessions` (`/settings/pt-sessions`) under `Club setup` with `view` granted to all fixed roles by default.
  - Added grid row `"PT sessions policy"` (`settings:ptSessionPolicy`) in the `Settings` group: `CEO` edits (`Yes`), all other roles start view-only (`—`).
- **Web page (`PtSessionPolicyPage`) & Settings card**:
  - Added `PT sessions` card in Settings › Club setup and route `/settings/pt-sessions`.
  - Shows current version rules form (disabled with `View only · CEO changes this` badge for non-editors), sticky save bar opening a change-note confirmation modal (`Save as version N+1`), and immutable `Version history` table.

## Files Changed (20)
- `server/src/FL.Api/Data/Entities/PtSessionPolicy.cs` (new)
- `server/src/FL.Api/Data/Configurations/PtSessionPolicyConfiguration.cs` (new)
- `server/src/FL.Api/Data/AppDbContext.cs`
- `server/src/FL.Api/Data/SeedData.cs`
- `server/src/FL.Api/Data/SeedData.Permissions.cs`
- `server/src/FL.Api/Modules/Tenants/TenantsModule.cs`
- `server/src/FL.Api/Modules/PtSessions/PtSessionPolicyModule.cs` (new)
- `server/src/FL.Api/Program.cs`
- `server/src/FL.Api/Data/Migrations/20261203105050_PtSessionPolicy.cs` (new)
- `server/src/FL.Api/Data/Migrations/20261203105050_PtSessionPolicy.Designer.cs` (new)
- `server/src/FL.Api/Data/Migrations/AppDbContextModelSnapshot.cs`
- `server/openapi.json`
- `apps/web/src/generated/schema.d.ts`
- `apps/web/src/pages/PtSessionPolicyPage.tsx` (new)
- `apps/web/src/pages/SettingsPage.tsx`
- `apps/web/src/App.tsx`
- `server/tests/FL.IntegrationTests/Settings/PtSessionPolicyTests.cs` (new)
- `server/tests/FL.IntegrationTests/Permissions/PermissionTests.cs`
- `server/tests/FL.IntegrationTests/Roles/RoleDelegationTests.cs`
- `apps/web/e2e/specs/pt-session-policy.spec.ts` (new)

## Verification & Test Counts
- **Web production build (`pnpm.cmd web:build`)**: Passed (`tsc --noEmit && vite build`).
- **Full `.NET` suite (`dotnet test server/FL.sln`)**: `489` passed, `0` failed, `0` skipped in `FL.IntegrationTests.dll` (including all 4 new `PtSessionPolicyTests` tests; `FL.UnitTests.dll` contains 0 tests). Ran against throwaway LocalDB test databases.
- **Related Playwright specs (`pt-session-policy.spec.ts`, `permissions.spec.ts`, `settings-values.spec.ts`, `access.spec.ts`, `sidebar.spec.ts`)**: `13` passed, `0` failed (against throwaway LocalDB `FitnessLabs_E2E_Hydrogen` on ports `5183`/`5193`).
- Shared SQL database schema was NOT modified; migration `20261203105050_PtSessionPolicy` ran only against throwaway LocalDB databases.

## Terminal Commands Run (in Order)
1. `git fetch origin integration; git log -n 3 --oneline origin/integration; git checkout -b hydrogen/pt-session-policy origin/integration; git rev-parse --short HEAD`
2. `git grep -n -i "session policy\|pin length\|grace\|no-show\|Part 11" design/ docs/`
3. `git grep -n "GridGroup\|Trainer availability\|No sale reasons" server/src/FL.Api/ apps/web/src/`
4. `git grep -n "save-bar\|set-row\|set-list\|input-unit" apps/web/src/`
5. `git grep -n "ptPolicyVersions\|PT\.policy\|PT\.FIELDS" design/`
6. `git grep -n "NoSaleReasons\|FollowUpSettings\|EditInactivity\|RolesPermissions" server/`
7. `git grep -n "Admin screens\|Grid\." server/tests/`
8. `git grep -n "HasForeignKey\|HasPrincipalKey" server/src/FL.Api/Data/Configurations/`
9. `git grep -n "DefaultGrants\|TopRoleGrants" server/src/FL.Api/`
10. `dotnet ef migrations add PtSessionPolicy --project server/src/FL.Api --startup-project server/src/FL.Api --output-dir Data/Migrations`
11. `Get-ChildItem server/src/FL.Api/Data/Migrations/*PtSessionPolicy* | Select-Object -ExpandProperty FullName`
12. `git grep -n "SECURITY POLICY\|IsPlatform\|INSERT INTO.*RolePermissions\|DELETE rp FROM" server/src/FL.Api/Data/Migrations/20261203120300_TrainerAvailabilityTrialDays.cs`
13. `git grep -n -A 5 "INSERT INTO dbo.RolePermissions\|INSERT dbo.RolePermissions" server/src/FL.Api/Data/Migrations/20261203120300_TrainerAvailabilityTrialDays.cs`
14. `git grep -n "BoolValue\|RolePermissions" server/src/FL.Api/Data/Migrations/20261202150000_PtInterestNoSale.cs`
15. `git grep -n "NoSaleReasonService\|TrainerAvailabilityService" server/src/FL.Api/`
16. `git grep -n "RequirePermission\|PermissionService" server/src/FL.Api/Modules/Settings/ server/src/FL.Api/Modules/Tenants/`
17. `git grep -n "class PermissionService\|RequirePermissionAttribute" server/src/FL.Api/`
18. `Get-ChildItem server/tests/FL.IntegrationTests/Settings/ | Select-Object -ExpandProperty Name`
19. `git grep -n -A 6 "RoleIdAsync" server/tests/FL.IntegrationTests/Support/ApiFixture.cs`
20. `dotnet test server/FL.sln --filter "FullyQualifiedName~PtSessionPolicyTests|FullyQualifiedName~FixedRolesTests|FullyQualifiedName~PermissionKeysTests|FullyQualifiedName~PermissionGridRulesTests|FullyQualifiedName~NoRoleNameChecksTests"`
21. `git grep -n "ResolveTenantId" server/src/FL.Api/`
22. `dotnet test server/FL.sln --no-build --filter "FullyQualifiedName=FL.IntegrationTests.Settings.PtSessionPolicyTests.New_tenant_and_migrated_tenant_start_at_version_1_with_defaults" --logger "console;verbosity=detailed"`
23. `git grep -n -A 10 "SetCellAsync" server/tests/FL.IntegrationTests/Support/ApiFixture.cs`
24. `dotnet test server/FL.sln --filter "FullyQualifiedName~PtSessionPolicyTests"`
25. `git grep -n "record GridRole\|record PermissionGrid" server/src/FL.Api/Modules/Permissions/`
26. `sqllocaldb start MSSQLLocalDB; $env:ConnectionStrings__Default="<throwaway-localdb-conn>"; pnpm.cmd api:export; if ($LASTEXITCODE -eq 0) { pnpm.cmd api:generate }`
27. `Get-NetTCPConnection -LocalPort 5099 -ErrorAction SilentlyContinue`
28. `$conn = "<throwaway-localdb-conn>"; dotnet ef database update --project server/src/FL.Api --startup-project server/src/FL.Api --connection $conn; if ($LASTEXITCODE -eq 0) { $env:ConnectionStrings__Default = $conn; $env:Jwt__Key = "<local-only-key>"; $env:SuperAdmin__Email = "superadmin@openapi.local"; $env:FileLogs__RootPath = "$env:TEMP\fl-openapi-logs"; pnpm.cmd api:export }; if ($LASTEXITCODE -eq 0) { pnpm.cmd api:generate }`
29. `git grep -n "set-card\|set-row\|save-bar\|pref-row\|input-unit\|apps/web/src/styles/"` (failed glob path, followed by step 30)
30. `git grep -n "set-card\|set-row\|save-bar\|pref-row\|input-unit\|\.seg" apps/web/src/`
31. `git grep -n "export function fmt\|formatDateTime" apps/web/src/`
32. `git grep -n "toLocaleString\|toLocaleDateString" apps/web/src/pages/`
33. `git grep -n "NoSaleReasonsPage" apps/web/src/App.tsx`
34. `Get-ChildItem apps/web/e2e/specs/ | Select-Object -ExpandProperty Name`
35. `pnpm.cmd web:build`
36. `pnpm.cmd web:build`
37. `sqllocaldb start MSSQLLocalDB; $env:FL_E2E_DATABASE="FitnessLabs_E2E_Hydrogen"; $env:FL_E2E_WEB_PORT="5183"; $env:FL_E2E_API_PORT="5193"; $env:FL_TEST_EMAIL="off"; pnpm.cmd test:ui specs/pt-session-policy.spec.ts`
38. `sqllocaldb start MSSQLLocalDB; $env:FL_E2E_DATABASE="FitnessLabs_E2E_Hydrogen"; $env:FL_E2E_WEB_PORT="5183"; $env:FL_E2E_API_PORT="5193"; $env:FL_TEST_EMAIL="off"; pnpm.cmd test:ui specs/pt-session-policy.spec.ts`
39. `dotnet test server/FL.sln` (identified 2 permission test updates needed)
40. `git grep -n "GrantAsync(" server/tests/FL.IntegrationTests/`
41. `dotnet test server/FL.sln --filter "FullyQualifiedName~The_actions_come_from_code_and_can_only_be_listed|FullyQualifiedName~A_higher_rupee_cap_or_no_cap_counts_as_more"`
42. `dotnet test server/FL.sln`
43. `sqllocaldb start MSSQLLocalDB; $env:FL_E2E_DATABASE="FitnessLabs_E2E_Hydrogen"; $env:FL_E2E_WEB_PORT="5183"; $env:FL_E2E_API_PORT="5193"; $env:FL_TEST_EMAIL="off"; pnpm.cmd test:ui specs/pt-session-policy.spec.ts specs/permissions.spec.ts specs/settings-values.spec.ts specs/access.spec.ts specs/sidebar.spec.ts`
44. `git status --short`
45. `git add -A; git commit -m "Add versioned CEO Settings > PT sessions policy"; git push -u origin hydrogen/pt-session-policy; git rev-parse --short HEAD`
