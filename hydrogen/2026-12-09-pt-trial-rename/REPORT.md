# Hydrogen Report — 2026-12-09 — PT trial rename (Release 2 step 1)

- **Branch**: `hydrogen/pt-trial-rename` (from `origin/integration` `4c23165`)
- **Commit**: `26d0769`
- **Database safety**: No EF migration added or modified; `FitnessLabs_Dev` was never touched; all tests ran against LocalDB only (`FL.IntegrationTests` throwaway DBs and `FitnessLabs_E2E_Hydrogen`).

---

## 1. String & File Changes (`old → new`)

| Area | File | Old | New |
| --- | --- | --- | --- |
| Round label helper | `server/src/FL.Api/Data/Entities/Assessment.cs` | `number == 1 ? "Assessment" : "Re-assessment"` (produced `Assessment #1`, `Re-assessment #2`, ...) | `"PT trial"` (produces `PT trial #1`, `PT trial #2`, ... in `assessments`, fitness form dialogs, Today, and timeline events 25/26) |
| PT settings copy & label | `server/src/FL.Api/Modules/Settings/Keys/PtSettingKeys.cs` | `"PT trials are CM / MXM assessments: no approval, no limit by default; repeats show as info only."` | `"PT trials need no approval and have no limit by default; repeats show as info only."` |
| PT settings label (`reassessAfterDays`) | `server/src/FL.Api/Modules/Settings/Keys/PtSettingKeys.cs` | `"Re-assess after"` | `"Offer a PT trial again after"` (setting key `reassessAfterDays` kept unchanged) |
| PT settings description (`reassessAfterDays`) | `server/src/FL.Api/Modules/Settings/Keys/PtSettingKeys.cs` | `"A client shows \"Re-assess due\" ..."` | `"A client shows \"PT trial again due\" ..."` |
| Close assessment API errors | `server/src/FL.Api/Modules/Leads/LeadAssessments.cs` | `"Assessment not found."` / `"You can't close this assessment."` / `"This assessment is already closed."` | `"PT trial not found."` / `"You can't close this PT trial."` / `"This PT trial is already closed."` |
| PT trial cards block reason | `server/src/FL.Api/Modules/Leads/LeadAssessments.cs` | *(not checked against running PT)* | `"Already has a running PT"` |
| Fitness form load error | `server/src/FL.Api/Modules/Leads/LeadFitnessForms.cs` | `"Assessment not found."` | `"PT trial not found."` |
| Trial booking & context rules | `server/src/FL.Api/Modules/Leads/LeadTrials.cs` | Allowed `Pt` / `showBook` when PT line was active; generic `LoadBookableAsync` rejection | Hides `showBook` / `Pt` via `HasRunningPtAsync` and rejects with `"This person already has a running PT."` (`/context` & `LoadBookableAsync`) or `"Already has a running PT."` (`BookTrialAsync`) |
| Today › `PT trials` & `Ready to quote` | `apps/web/src/pages/TodayPage.tsx` | Title `"Assessments to do"`, subtitle `"clients to assess for PT"`, empty `"No assessments to do"`, badges `"Never assessed"` / `"Re-assess due"`, ready-to-quote badge `"Assessed"` | Title `"PT trials"`, subtitle `"clients to offer PT to"`, empty `"No PT trials to do"`, badges `"No PT trial yet"` / `"PT trial again due"`, ready-to-quote badge `"Form done"` |
| PT clients page cards, filter tag, column, empty cell | `apps/web/src/pages/clients/PtClientsPage.tsx` | `"Never assessed"` / `"no PT trial yet"`, `"Trial running"` / `"assessment on"`, `"Re-assess due"` / `"last assessment long ago"`, tag `"Assessments to do"`, column `<th>Assessment</th>`, cell `"Not assessed"` | `"No PT trial yet"` / `"never tried PT"`, `"Trial running"` / `"PT trial open"`, `"PT trial again due"` / `"last trial long ago"`, tag `"PT trials"`, column `<th>PT trial</th>`, cell `"No PT trial yet"` |
| Profile `PT trial` card | `apps/web/src/pages/leads/QuoteBox.tsx` | Heading `<strong>PT assessment</strong>`; empty states `"No assessment yet. Quote PT or Premium PT for this client directly."` and `"No assessment yet. It starts with a PT trial or a quote."` | Heading `<strong>PT trial</strong>`; `"No PT trial yet. Quote PT or Premium PT for this client directly."` and `"No PT trial yet. It starts with a PT trial or a quote."` |
| Assessment status map & No sale modal | `apps/web/src/pages/leads/Assessments.tsx` | `4: "Assessed"`; `"Closes the round. Open quotes are cancelled. Re-assess comes due later."` | `4: "Form done"`; `"Closes the round. Open quotes are cancelled. Offering another PT trial comes due later."` |
| Fitness form repeat hint | `apps/web/src/pages/leads/FitnessForm.tsx` | `Re-assessment: "was" shows {p.label}.` | `Earlier PT trial: "was" shows {p.label}.` |
| Timeline events 25/26 & button sub-label | `apps/web/src/pages/leads/ProfileParts.tsx` | ``started ${e.reason ?? "an assessment"}`` / ``closed ${e.reason ?? "the assessment"}``; `Book PT trial` with `<span className="btn-sub">Assessment</span>` | ``started ${e.reason ?? "a PT trial"}`` / ``closed ${e.reason ?? "the PT trial"}``; `"Book PT trial"` (removed `"Assessment"` sub-label) |
| Trial booking wizard | `apps/web/src/pages/leads/TrialMode.tsx` | `"Clients get PT trials only: the PT assessment with a trainer."`, `"PT trials · assessment"`, `"A PT trial is an assessment: you set the goals..."`, `Assessment · trainer ...` | `"Clients get PT trials only, booked with a trainer."`, `"PT trials"`, `"You set the goals and allot the trainer who gives the PT trial. No approval."`, `PT trial · trainer ...` |
| Buy PT & Convert trainer hints | `apps/web/src/pages/clients/BuyPtMode.tsx`, `apps/web/src/pages/leads/ConvertMode.tsx` | `"The trainer the MXM chose in the assessment (gets the PT incentive)."` | `"The trainer the MXM chose in the PT trial (gets the PT incentive)."` |
| Client profile running-PT guard | `apps/web/src/pages/clients/ClientProfile.tsx` | Passed `onBookPtTrial` whenever `trials.data?.showBook` was true | Also hides `onBookPtTrial` when `p.ptEndsOn && p.ptEndsOn >= todayIso()` (covers Ex-clients with an on-hold running PT line) |
| Integration & E2E tests + docs | `server/tests/FL.IntegrationTests/Leads/AssessmentTests.cs`, `PtTrialForAnyoneTests.cs`, `apps/web/e2e/specs/assessments.spec.ts`, `buy-pt.spec.ts`, `settings-values.spec.ts`, `apps/web/e2e/TESTS.md` | Checked `"Assessment"` / `"Re-assessment"` / `"Never assessed"`; expected `/context` to offer PT trials after Premium PT conversion | Updated wording assertions to `"PT trial"` / `"PT trial #2"` / `"No PT trial yet"`; added running-PT hide + refusal coverage in `.NET` and Playwright (`buy-pt.spec.ts`, `PtTrialForAnyoneTests`) |

---

## 2. Running-PT Rule Summary

- Added `LeadService.HasRunningPtAsync(int personId, CancellationToken ct)` checking non-cancelled `SaleLine` rows of `LineType == SaleLineType.Pt` with `EndDate >= today`.
- `BookRuleAsync` masks `pt` with `!HasRunningPtAsync`, hiding `"Book PT trial"` via `PersonTrials.ShowBook` (and `ClientProfile.tsx` additionally guards `onBookPtTrial` using `p.ptEndsOn >= todayIso()` for Ex-clients who still have a running/on-hold PT line).
- `PtTrialCardsAsync`, `LoadBookableAsync`, and `BookTrialAsync` refuse direct API `/context` and `POST /api/v1/trials/people/{id}` attempts for anyone with a running PT with `"This person already has a running PT."` / `"Already has a running PT."`.

---

## 3. Verification & Test Runs

All builds and tests ran after the final code edit against LocalDB only:

1. **Web build**: `pnpm.cmd web:build` (`tsc --noEmit && vite build`) — **passed**.
2. **Full `.NET` suite**: `dotnet test server/FL.sln --nologo --logger "console;verbosity=normal"` — **553 passed, 0 failed, 0 skipped** (`FL.IntegrationTests.dll`; `FL.UnitTests.dll` contains 0 tests in this repo).
   - Includes updated `AssessmentTests` (`"PT trial"`, `"PT trial #2"`, and running-PT rejection after Premium PT conversion) and new test `PtTrialForAnyoneTests.A_person_with_a_running_PT_hides_Book_PT_trial_and_refuses_booking`.
3. **Full Playwright E2E suite** (`FL_E2E_WEB_PORT=5183`, `FL_E2E_API_PORT=5193`, `FL_E2E_DATABASE=FitnessLabs_E2E_Hydrogen`):
   `pnpm.cmd --filter web test:e2e` — **100 passed, 0 failed**.
   - Includes updated `assessments.spec.ts`, `settings-values.spec.ts`, and `buy-pt.spec.ts` (verifying `"Book PT trial"` is hidden once PT is bought).

---

## 4. Intentionally Kept Unchanged (No Contract / Schema Changes)

Per task constraints (no migration, no API/DB contract change):
- **DB & EF Core**: `Assessments` table/columns/indexes, `PersonEvents` enum values (`AssessmentStarted = 25`, `AssessmentClosed = 26`), historical `PersonEvents.Reason` strings already saved in existing DB rows (`"Assessment #1"`, `"Re-assessment #2"`), and `TenantSettings` key `reassessAfterDays`.
- **API routes & DTO/JSON contract fields**: `/api/v1/assessments/...`, `/api/v1/clients/assessment-counts`, JSON fields (`assessmentId`, `assessStatus`, `assessLabel`, `assessState`, `assessmentsToDo`, `assessments`, `assessmentTrainerId`, `assessmentTrainerLocked`), enum symbol names (`AssessState`, `AssessmentStatus.Assessed`, `PtClientStatus.NeverAssessed`), and query parameter `?assess=6`.
- **Permission keys/labels**: Checked `SeedData.Permissions.cs`; existing permission labels (`"Create PT quote / book PT trial"`, `"Log a PT trial day"`) already used PT trial wording and needed no changes.
- **Internal code comments & CSS class names**: e.g. `.assess-card`, `.assess-head`, `[data-assess-card]`, `[data-assessment-tag]`, and internal developer comments referencing historical stages/decisions (`docs/PROGRESS.md` left untouched).
