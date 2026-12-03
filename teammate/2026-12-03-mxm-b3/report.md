# Teammate report · 2026-12-03 · MXM B3 + tester timeline bugs

Merge: `6df911e` on integration (pushed). Also merged `design/mxm-b1` (f176b66) and `hydrogen/client-followup-rule`.

| # | Item | Result |
|---|---|---|
| 0 | Full Playwright re-run | 74/74 before this batch |
| 1 | Merge design/mxm-b1 + hydrogen/client-followup-rule | Done. mxm-b1 conflicts: Assessments.tsx (No sale moved to the PT card; trial days stay in the NEXT STEP line), QuoteBox.tsx (client PT interest kept + mockup chips / per-field errors), TodayPage imports. hydrogen merged clean. |
| 2 | Timeline: trainer change "none → null" | Fixed: the timeline query now joins names for trainer changes; shows "Name (ROLE) → Name (ROLE)". |
| 2 | Owner change: follow-up close shown twice | Fixed: the batch line "System closed N follow-ups" is the one System line; the closed rows it covers are not repeated. |
| 3 | MXM B3 fitness form | Done: goals, height / weight, BMI auto, optional body fat / waist / chest / hips / arms / thighs, health, level, routine, remark, optional package suggestion. Trial trainer or MXM / CM (pt.quote) fill / edit; every save = timeline line naming changed fields (no health values). Saving moves the round to Assessed (shown once the trial is over); Form pending before. Re-assessment shows "was …" from the previous round's form. |
| 3 | Health hidden | Not sent to roles without `trials.logDay` (SE, SM, Finance), left out of audit rows, masked in file logs (`LogMasking` path `/api/v1/assessments/*/fitness-form`, fields `health`, `healthOther`). A role-name check isn't allowed by the architecture test, so it follows the permission. |
| 3 | Today | New "Forms pending" (MXM / CM: trial over, no form, Fill form). "Ready to quote" = Assessed only, with the package suggestion. Trainer is told "Ready to quote" goes to the branch MXMs (CMs if none) on first fill. |
| 3 | Trial day "Client moved it" | Done: pick a new day + one of the trainer's free slots, remark required; works before the day comes ("Move"). Day stays to log; timeline line "moved … → …". |
| 4 | Tests | .NET 485/485. Playwright 72/75 on the run after B3; the 3 failures were fixed after it (owner line text, System close line, Today strip at phone width) but not re-run (2-run limit). |

## Migration
`20261203130000_FitnessForms`: table FitnessForms (RLS filter + block), unique (TenantId, AssessmentId), AK on Assessments (TenantId, Id). No data changes.
Shared DB backed up first (`FitnessLabs_Dev_before_b3_fitnessforms_20261203.bak`, COPY_ONLY, CHECKSUM) and applied; 2 RLS predicates checked. SQL: `migrations.sql`.

## Open
- Playwright re-run of the 3 fixed specs needs approval. The Today phone-width fix is a guess (strip cards may shrink); not verified.
- Finance doesn't see health (follows `trials.logDay`). Say if Finance must see it.
