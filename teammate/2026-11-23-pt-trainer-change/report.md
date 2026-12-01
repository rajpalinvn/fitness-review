# Teammate report: PT trainer change (2026-11-23)

## What merged

- Merged `teammate/pt-trainer-change` into `integration` as merge commit **72af5c6 (progress note cdda156)**. `integration` is pushed and the branch is deleted.

## What changed

**New endpoint:** `POST /api/v1/clients/{id}/pt-lines/{lineId}/trainer` with `{ trainerUserId, remark? }`.

- **Who:** `pt.quote` covering the branch that sold the PT, which means the MXM of that branch. In the default grid this also includes the CEO (all branches) and the CM / RM of that branch, since they hold `pt.quote`. A role without `pt.quote` gets 403. Another branch's MXM is refused.
- **What it accepts:**
  - a running PT only; an ended one gets 400;
  - a PT trainer of the same branch only; another branch's trainer, or the current trainer, gets 400.
- **What it stores:**
  - a `TrainerChanges` row (from, to, `ChangedOn` = today, who), for the session split later;
  - the line's trainer and trainer type change;
  - timeline event 30: "PT trainer changed from X to Y by Z · <package> · <remark>".
- **Notice:** `lead.ptTrainerChanged` goes to the branch's CM / RM (`leads.assign`, branch scope).
- **Client detail:** new `ptLineId`, `ptBranchId` and `canChangePtTrainer`.
- **Web:** the Personal training section has "Change trainer", which opens a dialog: a trainer picker for the PT's branch, plus a remark.

## Tests

- **.NET: 435/435**, first run.
- **New `Clients/PtTrainerChangeTests`:**
  - a trainer of branch B is refused, and so is the same trainer;
  - an SE gets 403, and the MXM of branch B is refused;
  - MXM A changes A1 to A2: the line is updated, there is one TrainerChanges row (A1 to A2, today), CM A is notified, and event 30 is in the timeline.
- **Playwright: 63/63.**

## Migration

None. `TrainerChanges` already exists; its request link was dropped in `HomeBranchRule`.
