# Tester Bugs 1 Report

- **Agent**: HYDROGEN (`fitness-labs-hydrogen`)
- **Branch / Commit**: `hydrogen/tester-bugs-1` @ `7d4aef1` (branched from `origin/integration` @ `877edc7`, pushed to `origin/hydrogen/tester-bugs-1`)
- **Date**: 2026-12-03

---

## 1. Root Causes & Fixes

1. **Follow-ups page name filter updated tab counts but not table rows**:
   - `FollowUpsController.List` in `server/src/FL.Api/Modules/FollowUps/FollowUpsModule.cs` bound `[FromQuery] FollowUpListQuery query, [FromQuery] PageQuery page`. Because the query string includes `Page=1`, ASP.NET Core model binding saw `ContainsPrefix("page") == true` and tried to bind `page.Search` / `page.PageSize` under prefix `page.` instead of top-level `Search` / `PageSize`.
   - Renamed the controller parameters to `FollowUpListQuery filter, PageQuery paging` (matching other list endpoints) and simplified `ArgsAsync` to return an anonymous object for `QueryPageAsync`.
2. **MXM No sale / Decline / Cancel quote left open profile stale ("Quote sent" and quote Open until reload)**:
   - In `apps/web/src/pages/leads/Assessments.tsx`, `CloseDialog` (`No sale`) only invalidated `["trials", personId]` — leaving `["lead-quotes", personId]`, `["lead", personId]` / `["client", personId]`, timelines, and `["today"]` stale, and leaving quote-only MXM drawers open where `GET /api/v1/trials/people/{id}` returned `404` after the open quote was cancelled (retaining stale `"Quote sent"` cached data).
   - In `apps/web/src/pages/leads/QuoteBox.tsx`, `Decline` did not trigger `onAccessEnds` for quote-only profiles, and `done` did not refresh `["lead", personId]`, `["client", personId]`, `["client-timeline", personId]`, `["today"]`, `["clients-assess"]`, or `onChanged`.
   - Extracted `syncQuoteAccess` in `QuoteBox.tsx` and wired it from `QuoteBox.tsx`, `Assessments.tsx`, `LeadProfile.tsx`, and `ClientProfile.tsx`. When quote-only access ends (`No sale`, `Decline`, or cancelling the last open quote), stale person queries are removed and `onAccessEnds` closes the drawer and refreshes Today; otherwise `quoteKey(personId)`, `trials`, profiles, timelines, `today`, and `clients-assess` are refreshed immediately.

---

## 2. Files Changed

1. `server/src/FL.Api/Modules/FollowUps/FollowUpsModule.cs` — renamed `List` controller parameters (`filter`, `paging`) to avoid `Page=` prefix collision; simplified `ArgsAsync` return object.
2. `apps/web/src/pages/leads/QuoteBox.tsx` — added `syncQuoteAccess` helper, passed updated `QuoteBox` from dialogs, triggered `onAccessEnds` on `Decline` and `Cancel quote` when no open request/quote remains, and invalidated profile/timeline/assessment/Today queries.
3. `apps/web/src/pages/leads/Assessments.tsx` — used `syncQuoteAccess` on `No sale` (refreshing quotes, assessments, profile, timelines, Today, and handling `onAccessEnds` for quote-only leads) and refreshed client timeline/Today on `LogDayDialog`.
4. `apps/web/src/pages/leads/LeadProfile.tsx` — passed `onChanged` to `QuoteBox` and `onChanged` + `onAccessEnds` to `AssessmentLines`.
5. `apps/web/src/pages/clients/ClientProfile.tsx` — passed `onChanged` to `AssessmentLines` and `QuoteBox`.
6. `server/tests/FL.IntegrationTests/FollowUps/FollowUpsPageTests.cs` — added `Search_filters_both_list_rows_and_tab_counts` testing name and mobile search across both `/api/v1/follow-ups/counts` and `/api/v1/follow-ups`.
7. `apps/web/e2e/specs/tester-bugs-1.spec.ts` (new) — added Playwright tests for Follow-ups name/mobile filtering and MXM `Decline` / `Cancel quote` / `No sale` refreshes on Lead and Client profiles without reload.

---

## 3. Test Counts

- **Web build** (`pnpm.cmd web:build` = `tsc --noEmit && vite build`): **Passed** (0 errors, 149 modules transformed).
- **.NET tests** (`dotnet test server/FL.sln` against throwaway LocalDB DBs):
  - `FL.UnitTests`: 0 tests present.
  - `FL.IntegrationTests`: **482 passed, 0 failed, 0 skipped** (6m 35s) — includes 1 new test in `FollowUpsPageTests`.
- **Playwright E2E** (`pnpm.cmd test:ui` against throwaway LocalDB DB `FitnessLabs_E2E_Hydrogen`, ports `5183`/`5193`, `FL_TEST_EMAIL=off`):
  - **76 passed, 0 failed** (5.3m) — includes 2 new tests in `specs/tester-bugs-1.spec.ts`. *(Note: an earlier full run had 1 transient failure in `assessments.spec.ts`, which passed standalone 1/1 and passed in the final 76/76 full run.)*

---

## 4. Terminal Commands Run (in order)

1. `git fetch origin integration; git log -n 3 --oneline origin/integration; git checkout -b hydrogen/tester-bugs-1 origin/integration; git rev-parse --short HEAD`
2. `git grep -n "QueryPageAsync" server/src/FL.Api/`
3. `git grep -n "Search" apps/web/src/pages/ server/src/FL.Api/Modules/FollowUps/`
4. `git grep -n -A 25 '"/api/v1/follow-ups":' apps/web/src/generated/schema.d.ts` *(no match)*
5. `git grep -n -A 35 '"/api/v1/follow-ups"' apps/web/src/generated/schema.d.ts`
6. `git grep -n "queryKey\|invalidateQueries" apps/web/src/pages/`
7. `git grep -n "PageQuery" server/src/FL.Api/`
8. `dotnet test server/FL.sln --filter "FullyQualifiedName~FollowUpsPageTests"` *(1 failed — reproduced Bug 1; 3 passed)*
9. `git grep -n "search=" server/tests/ apps/web/e2e/`
10. `dotnet test server/FL.sln --filter "FullyQualifiedName~FollowUpsPageTests"` *(1 failed, 3 passed)*
11. `dotnet test server/FL.sln --filter "FullyQualifiedName~FollowUpsPageTests"` *(4 passed)*
12. `git grep -n -A 25 "function LeadBadges\|AssessmentBadge" apps/web/src/`
13. `git grep -n "trials/people\|TrialsForAsync\|PeopleAsync\|QuoteAccessAsync" server/src/FL.Api/`
14. `git grep -n "Cancel quote\|Decline\|No sale\|Quote sent" apps/web/e2e/ server/tests/`
15. `pnpm.cmd web:build; if ($LASTEXITCODE -eq 0) { dotnet test server/FL.sln --filter "FullyQualifiedName~FollowUpsPageTests" }` *(web:build passed; FollowUpsPageTests 4 passed)*
16. `sqllocaldb start MSSQLLocalDB; $env:FL_E2E_DATABASE = "FitnessLabs_E2E_Hydrogen"; $env:FL_E2E_WEB_PORT = "5183"; $env:FL_E2E_API_PORT = "5193"; $env:FL_TEST_EMAIL = "off"; pnpm.cmd test:ui specs/tester-bugs-1.spec.ts` *(2 passed)*
17. `dotnet test server/FL.sln` *(482 passed in `FL.IntegrationTests`, 0 failed, 0 skipped; 0 tests in `FL.UnitTests`)*
18. `sqllocaldb start MSSQLLocalDB; $env:FL_E2E_DATABASE = "FitnessLabs_E2E_Hydrogen"; $env:FL_E2E_WEB_PORT = "5183"; $env:FL_E2E_API_PORT = "5193"; $env:FL_TEST_EMAIL = "off"; pnpm.cmd test:ui` *(75 passed, 1 failed in `assessments.spec.ts`)*
19. `git grep -n -C 5 "has no free slot\|free-slots" apps/web/src/ server/src/FL.Api/; git log -n 3 --stat`
20. `sqllocaldb start MSSQLLocalDB; $env:FL_E2E_DATABASE = "FitnessLabs_E2E_Hydrogen"; $env:FL_E2E_WEB_PORT = "5183"; $env:FL_E2E_API_PORT = "5193"; $env:FL_TEST_EMAIL = "off"; pnpm.cmd test:ui specs/assessments.spec.ts` *(1 passed)*
21. `sqllocaldb start MSSQLLocalDB; $env:FL_E2E_DATABASE = "FitnessLabs_E2E_Hydrogen"; $env:FL_E2E_WEB_PORT = "5183"; $env:FL_E2E_API_PORT = "5193"; $env:FL_TEST_EMAIL = "off"; pnpm.cmd test:ui` *(76 passed, 0 failed)*
22. `git status; git diff --stat`
23. `git add -A; git commit -m "Fix Follow-ups search binding and MXM assessment/quote refresh"; git push -u origin hydrogen/tester-bugs-1; git rev-parse --short HEAD`
