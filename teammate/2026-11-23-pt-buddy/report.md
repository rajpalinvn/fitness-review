# Teammate report: PT "Couple" renamed "Buddy" (2026-11-23)

## What merged

- Merged `teammate/pt-buddy` into `integration` as merge commit **92f2394 (progress note 78e155b)**. `integration` is pushed and the branch is deleted.

## What changed

- **Packages page:**
  - the list badge now reads "Buddy";
  - the PT choice is now "Single / Buddy";
  - the hint now reads "Buddy PT: both must be clients with an active membership. Selling buddy PT comes later."
- **API message:** "Choose single or buddy."
- **Comments:** the C# comments and `docs/master-data.md` now say Buddy. The doc line is `PackagePeople`: 1 Single, 2 Buddy (was "Couple").
- **Test data:** `PtPackageTests` and `packages.spec.ts` now use the Buddy names.
- **Kept on purpose:** the stored value `Packages.People = 2` is unchanged, so there is no migration and no risk to existing data. Older PROGRESS lines keep the old word as history.

## Tests

- **.NET:** 436/436.
- **Playwright:** 63/63.

## Migration

None.
