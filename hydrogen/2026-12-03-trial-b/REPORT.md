# Trial B Report — Client Follow-Up Permission Rules

- **Agent**: HYDROGEN (`fitness-labs-hydrogen`)
- **Branch / Commit**: `hydrogen/client-followup-rule` @ `e67c1b9` (branched from `origin/integration` @ `597fb31`, pushed to `origin/hydrogen/client-followup-rule`)
- **Date**: 2026-12-03

---

## 0. Rules Cleanup

- Moved standing rules from global `C:\Users\rajpal\.gemini\GEMINI.md` into workspace-only `D:\Rajpal Singh 2\Antigravity-2\fitness-labs-hydrogen\.agents\rules\hydrogen.md` (with `trigger: always_on` frontmatter).
- Added `.agents/rules/hydrogen.md` to git worktree exclude (`D:/Rajpal Singh 2/Antigravity-2/fitness-labs/.git/info/exclude`) so `git status` remains clean.
- Cleared the HYDROGEN section from `C:\Users\rajpal\.gemini\GEMINI.md`.
- Deleted `D:\Rajpal Singh 2\Antigravity-2\fitness-labs-hydrogen\CLAUDE.local.md`.

---

## 1. Changes Made (Files Changed)

1. `server/src/FL.Api/Modules/Clients/ClientsModule.cs`
   - Added `Gone` to `ClientDetail` and `DetailAfterAsync` so closing/logging outcome on a cross-branch client's last open follow-up returns `200 OK` with `gone = true` instead of `404` (matching `LeadsModule.cs`).
   - Added `CanEditAsync` (`!IsCrossBranchAsync && ReachAsync("clients.edit").Covers(...)`) and passed it to `LeadService.LogClientOutcomeAsync` from `ClientService.LogOutcomeAsync`.
2. `server/src/FL.Api/Modules/Leads/LeadFollowUps.cs`
   - Updated `LogOutcomeOnAsync` and `LogClientOutcomeAsync` to refuse `request.Next` on a client (`403 Forbidden`) when the caller lacks `clients.edit` on that client (covering both `Next` and `Reschedule` outcomes).
3. `apps/web/src/pages/clients/ClientProfile.tsx`
   - Removed the `p.can.edit &&` gates around `Close` and `Log outcome` in Next Step and changed `<TimelinePanel canAct={p.can.edit} ...>` to `canAct`, so follow-up action buttons follow `canClose` (`"own"` for assignee, `"manager"` for `closeAnyFollowUp`), matching `LeadProfile.tsx` and `FollowUpsPage.tsx`.
   - Updated `refresh` to handle `updated?.gone` by closing the drawer and notifying (matching `LeadProfile.tsx`).
4. `apps/web/src/pages/leads/FollowUpDialogs.tsx`
   - Added `edit?: boolean` to `FollowUpPerson.can` and gated `nextStep` in `OutcomeDialog` on `!client || !!lead.can?.edit`, hiding `"Set a next follow-up"` when logging an outcome on a client without `clients.edit`.
5. `server/openapi.json` & `apps/web/src/generated/schema.d.ts`
   - Regenerated OpenAPI spec and TypeScript client types for `ClientDetail.gone`.
6. `server/tests/FL.IntegrationTests/Clients/ClientFollowUpRuleTests.cs` (new)
   - Added 2 integration tests covering assignee-only `LogOutcome` / `Cancel`, manager `Close` with reason (including without `clients.edit`), cross-branch `gone = true`, and `clients.edit` enforcement for `request.Next` (`Next` and `Reschedule`) on client `LogOutcome`.
7. `apps/web/e2e/specs/client-followup-rule.spec.ts` (new)
   - Added Playwright E2E spec verifying Next Step and Timeline buttons across client owner, Club Manager, and assignee without `clients.edit`, hiding `"Set a next follow-up"` without `clients.edit` (for both `No answer` reschedule and `Interested`), assignee `Cancel`, and owner `Log outcome` with next follow-up.

---

## 2. Test Counts

- **Web build** (`pnpm.cmd web:build` = `tsc --noEmit && vite build`): **Passed** (0 errors, 146 modules transformed).
- **.NET tests** (`dotnet test server/FL.sln` against throwaway LocalDB DBs):
  - `FL.UnitTests`: 0 tests present.
  - `FL.IntegrationTests`: **481 passed, 0 failed, 0 skipped** (5m 54s) — includes 2 new tests in `ClientFollowUpRuleTests`.
- **Playwright E2E** (`pnpm.cmd test:ui` against throwaway LocalDB DB `FitnessLabs_E2E_Hydrogen`, ports `5183`/`5193`, `FL_TEST_EMAIL=off`):
  - **74 passed, 0 failed** (5.2m) — includes 1 new test in `specs/client-followup-rule.spec.ts`.

---

## 3. Terminal Commands Run (in order)

1. `git status; git branch -a; git rev-parse --short HEAD; Get-ChildItem -Force`
2. `Get-ChildItem "D:\Rajpal Singh 2\Antigravity-2\fitness-review-drop\inbox\hydrogen" -Recurse -File | Select-Object FullName`
3. `git rev-parse --git-path info/exclude; git rev-parse --git-common-dir`
4. `Get-ChildItem "D:\Rajpal Singh 2\Antigravity-2\fitness-labs" -Force; Get-ChildItem "C:\Users\rajpal\.gemini" -Force`
5. `Get-ChildItem "C:\Users\rajpal\.gemini\config" -Recurse -Force; (Invoke-WebRequest -Uri "https://antigravity.google/docs/rules.md" -UseBasicParsing).Content | Select-Object -First 80`
6. `Remove-Item "D:\Rajpal Singh 2\Antigravity-2\fitness-labs-hydrogen\CLAUDE.local.md"; git status`
7. `git fetch origin integration; git checkout -b hydrogen/client-followup-rule origin/integration; git rev-parse --short HEAD`
8. `rg -n "canClose|canAct|OutcomeDialog|CancelFollowUpDialog|followUps" apps/web/src server/src/FL.Api/Modules server/tests` *(failed: `rg` not installed)*
9. `git grep -n "OutcomeDialog\|CancelFollowUpDialog\|canClose\|canAct\|CloseAnyFollowUp\|LogClientOutcomeAsync\|CancelClientFollowUpAsync\|AddClientFollowUpAsync" apps/web/src server/src/FL.Api/Modules server/tests`
10. `git grep -n "AddFollowUp\|can\.edit\|can\.addFollowUp" apps/web/src/pages/clients/ apps/web/src/pages/leads/ apps/web/src/pages/FollowUpsPage.tsx`
11. `git grep -n "Gone\|CrossBranch\|LogClientOutcome\|CancelClientFollowUp\|clients.edit\|clients\.edit\|CloseAnyFollowUp" server/ apps/web/src/`
12. `Get-ChildItem server/tests/FL.IntegrationTests -Recurse -File | Select-Object FullName`
13. `Get-ChildItem server/tests/FL.IntegrationTests/Leads, server/tests/FL.IntegrationTests/FollowUps, apps/web/e2e -File | Select-Object FullName`
14. `Get-ChildItem apps/web/e2e -Recurse -File | Select-Object FullName`
15. `git grep -n "View only\|Edit client details\|Close follow-up\|Set a next follow-up" apps/web/ server/tests/`
16. `git grep -n "FollowUps\.Add\|NewFollowUpRow\|AssignedTo" server/src/FL.Api/Modules/`
17. `git grep -n "ClientProfile\|Next follow-up is already set" apps/web/ server/`
18. `git grep -n "owner-options\|OwnerOptions" server/src/FL.Api/`
19. `git grep -n "Migrate" server/src/FL.Api/`
20. `git grep -n -C 3 '"gone"' apps/web/src/generated/schema.d.ts server/openapi.json`
21. `dotnet test server/FL.sln --filter "FullyQualifiedName~ClientFollowUpRuleTests"` *(2 passed)*
22. `$db = "<throwaway-localdb-FitnessLabs_E2E_Hydrogen>"; dotnet ef database update --project server/src/FL.Api --startup-project server/src/FL.Api --connection $db; if ($LASTEXITCODE -eq 0) { $env:ConnectionStrings__Default = $db; $env:Jwt__Key = "<e2e-test-key>"; $env:Secrets__MasterKey = "<e2e-test-master-key>"; $env:Integrations__Email__Enabled = "false"; $env:Integrations__WhatsApp__Enabled = "false"; $env:SuperAdmin__Email = ""; $env:SuperAdmin__Password = ""; pnpm.cmd api:export }; if ($LASTEXITCODE -eq 0) { pnpm.cmd api:generate }; if ($LASTEXITCODE -eq 0) { pnpm.cmd web:build }`
23. `git diff -- server/openapi.json apps/web/src/generated/schema.d.ts`
24. `$env:FL_E2E_DATABASE = "FitnessLabs_E2E_Hydrogen"; $env:FL_E2E_WEB_PORT = "5183"; $env:FL_E2E_API_PORT = "5193"; $env:FL_TEST_EMAIL = "off"; pnpm.cmd test:ui specs/client-followup-rule.spec.ts` *(failed: setup called `/api/v1/packages` as CM instead of SuperAdmin)*
25. `$env:FL_E2E_DATABASE = "FitnessLabs_E2E_Hydrogen"; $env:FL_E2E_WEB_PORT = "5183"; $env:FL_E2E_API_PORT = "5193"; $env:FL_TEST_EMAIL = "off"; pnpm.cmd test:ui specs/client-followup-rule.spec.ts` *(failed: test clicked `"Call later"` under `"No"` instead of `"No answer"`)*
26. `$env:FL_E2E_DATABASE = "FitnessLabs_E2E_Hydrogen"; $env:FL_E2E_WEB_PORT = "5183"; $env:FL_E2E_API_PORT = "5193"; $env:FL_TEST_EMAIL = "off"; pnpm.cmd test:ui specs/client-followup-rule.spec.ts` *(1 passed)*
27. `dotnet test server/FL.sln` *(481 passed in `FL.IntegrationTests`, 0 failed, 0 skipped; 0 tests in `FL.UnitTests`)*
28. `$env:FL_E2E_DATABASE = "FitnessLabs_E2E_Hydrogen"; $env:FL_E2E_WEB_PORT = "5183"; $env:FL_E2E_API_PORT = "5193"; $env:FL_TEST_EMAIL = "off"; pnpm.cmd test:ui` *(failed: `sqlcmd` hit LocalDB startup login timeout)*
29. `sqllocaldb start MSSQLLocalDB; $env:FL_E2E_DATABASE = "FitnessLabs_E2E_Hydrogen"; $env:FL_E2E_WEB_PORT = "5183"; $env:FL_E2E_API_PORT = "5193"; $env:FL_TEST_EMAIL = "off"; pnpm.cmd test:ui` *(74 passed)*
30. `git status; git diff --stat`
31. `git add -A; git commit -m "Align client follow-up permission rules across web and server"; git push -u origin hydrogen/client-followup-rule; git rev-parse --short HEAD`
