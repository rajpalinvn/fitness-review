# Review 9: hydrogen/pt-sessions (0975bf3) + integration night round (fa7d75b, since e7b3835)

🏗️ BUILD AGENT · fitness-labs · rajpal/stage-6-trials · 849bbba

Read-only: no code changes, no commits.
- Two reviewers read the code, and I re-checked every High myself.
- On the shared DB I ran SELECTs only, under platform context just to see the rows.
- Paths are relative to `server/src/FL.Api/`.

## Shared DB facts (SELECT only)
- **Migrations applied:** 150000 GstSlabs and 160000 Collections. The PT sessions tables are not there, because the branch isn't merged.
- **GST split on sale lines:** every line is consistent (0 rows where the GST or taxable amount is wrong).
- **Rates on lines:** company 1 has 0% (26 lines), 5% (271) and 18% (19). There are no 12% or 28% lines.
- **Rates that changed:** no package changed rate. The only item that changed is the **Key fob** in each company, from 18% to 0%.
  - New fob deposit lines are at 0%. 10 older fob lines keep 18%, as a correct snapshot.
  - The `keyFobDepositGst` setting is gone.
  - So fob deposits now carry no GST. That matches review 5's question, but please confirm it was decided.
- **Refunds:** every deposit refund has a `SaleLineId`.
- **Refund #1 (fob 65) is still not fixed** (open since review 8): its assignment link is still NULL, so the ₹300 could be refunded again.

## A) hydrogen/pt-sessions (not merged)

### High

**A-H1. A trainer can brute-force the client's PIN and mark any session Done, and get paid for it.** Confirmed by reading.
- Where: `Modules/PtSessions/PtSessionsModule.cs:965-971` (`VerifyPin` with no attempt counter) and `:1292` (`POST /pt-sessions/{id}/complete`, plain `[Authorize]`, no rate limit).
- What allows it:
  - a 4-digit PIN has 10,000 values;
  - there is no time window, so this works days early, even on a Requested session the trainer never accepted (`:967`).
- Fix:
  - add `PinFailedCount`, and lock the session after about 5 wrong tries, with a notice to the MXM;
  - add a per-user rate limit on both complete endpoints;
  - allow Done only between the start time minus X and the start time plus the grace minutes.

**A-H2. The migration has the same id as integration's GstSlabs (20261203150000).** Confirmed.
- EF sorts by the full id, so GstSlabs runs first. But the PtSessions Designer and snapshot were built without GstSlabs:
  - the merged `AppDbContextModelSnapshot.cs` will conflict;
  - a hand-merge can lose one model;
  - the next `migrations add` will then show a wrong diff.
- Fix: rebase onto integration and delete the PtSessions migration, its Designer and the snapshot changes. Regenerate with a later id (for example `20261204100000_PtSessions`), and copy the hand-written SQL back in (RLS and RolePermissions, `:183-212`). Dev databases that already applied the old id need their history row renamed, or a rebuild.

### Medium
- **A-M1. The client can mark their own session Done.** Confirmed by reading.
  - Where: `ClientCompleteWithPinAsync` (`:1009-1016`), endpoint `/client/pt-sessions/{id}/complete` (`:1324-1325`). The client DTO also shows the PIN in clear (`:397`).
  - Effect: the client holds both the PIN and the endpoint, so a session can be used up and the trainer paid with no trainer action.
  - Fix: remove the client endpoint, unless the mockup requires it. If it stays, record "Done by client" separately and leave it out of trainer pay.
- **A-M2. One bad row stops the 5-minute sweep for every company.** Confirmed.
  - Where: `SweepAsync` (`:1168-1230`) handles all companies in one `SaveChangesAsync`.
  - Lasting failures: a missing policy version throws KeyNotFound at `:1190`, and a bad time zone throws too. Either repeats every 5 minutes for every company.
  - One-off failures: a RowVersion clash with a user's accept or cancel rolls back the whole batch.
  - Fix:
    - loop per company, with try/catch and a save per company;
    - handle concurrency per row, or use `ExecuteUpdate` with a Status guard.
- **A-M3. Notices are sent inside the booking transaction while the per-trainer lock is held** (`BookCoreAsync` `:502-520`). A slow notifier blocks that trainer's bookings for up to 10 seconds. Likely. Fix: commit first, then notify.
- **A-M4. Two pay rules need a product decision:**
  - a Late cancel pays the trainer under the No-show flag (`:717`, `PtSessionRules.PaysTrainer :31-34`);
  - "Trainer didn't come" sets TrainerMiss at once, while the dispute is still open (`:1060`). So if `TrainerMissPays` is on, the miss is paid before anyone decides.
  - Check both against the mockup.

### Low
- **A-L1. Deciding a dispute doesn't re-check the state** (`:1097`). Approving "I was there" sets Done without checking the session is still a No-show. There is no deadline for deciding, either: `DisputeHours` limits only raising one.
- **A-L2. Someone can decide a dispute about their own session.** A trainer who is also a Club Manager can do it (`StaffDecideDisputeAsync` `:1078-1084`). Fix: block it when the trainer or the person on the session is the decider.
- **A-L3. The salted SHA-256 PIN hash adds little.** With 10,000 values, anyone with database access reverses it at once. It is accepted, because a protected copy exists anyway.
- **A-L4. Key ring loss goes unnoticed.** A bare `catch` in `UnprotectPin` (`:189`) hides it, and the client simply sees no PIN. Log a warning instead.
- **A-L5. PT sessions share the `trial-slot:` applock key with trials** (`:460`). That gives one lock per trainer, which is probably intended. Add a comment saying so.
- **A-L6. No request carries a RowVersion.** Only the Status checks protect against an action taken on a stale screen.

### Checked and OK
- **The PIN doesn't leak:**
  - audit rows leave out `PinHash`, `PinSalt` and `PinProtected` (`Infrastructure/Logging/AuditInterceptor.cs:28-29`);
  - `LogMasking` covers `/api/v1/pt-sessions` and `/api/v1/client/pt-sessions`, request and response, plus the key `pin`;
  - the staff DTO has no PIN, and nor do events or notices;
  - the protected copy is cleared on every end state;
  - the compare is constant-time.
- **Double booking:** the filtered unique index `UX_PtSessions_TrainerSlot` (Status 1 and 2), the per-trainer applock, and a re-check inside the lock.
- **State machine:** Done only from Requested or Booked. Double Done, or Done after cancel or expiry, gives 409. Accept after the start gives 409. A cancel racing the sweep gives one winner and a 409.
- **Policy version:** stored on each booking (`:489`) and read per row for cancel, no-show and pay.
- **Time zone:** the sweep uses each company's zone, and requests set `LeadClock` per company.
- **Client endpoints:** the user comes from the token, every action checks `PersonUserId == client`, and lists filter on it.
- **Disputes:** only Branch or All scope can decide; a trainer with Own scope is refused.
- **Migration:** IsPlatform is set and reset around the RLS and RolePermissions SQL.

### Must fix before merge
A-H1, A-H2, A-M2, and A-M1 (remove the endpoint, or get it confirmed by the mockup). A decision on A-M4.

## B) Integration night round (fa7d75b)

### High
None found.

### Medium
- **B-M1. The Collections CSV can carry Excel formulas.** Confirmed by reading.
  - Where: `apps/web/src/pages/CollectionsPage.tsx:182-185`. `cell()` only quotes cells that contain `"`, `,` or a newline.
  - Scenario: a client name, reference, refund reason or staff name that starts with `=`, `+`, `-` or `@` runs as a formula when the file is opened in Excel.
  - Fix: in text cells only, put `'` in front of such values. Leave the amount and GST cells alone, because negative refunds are real.
- **B-M2. GstSlabs silently changes custom rates** (`Data/Migrations/20261203150000_GstSlabs.cs:80-87`).
  - The mapping: 0 stays 0, up to 12 becomes 5, up to 28 becomes 18, and above that becomes 40.
  - Nothing records which rows were changed.
  - On the shared DB, only the key fob changed (18% → 0%, see above). Other databases, and a real client's data, may be different.
  - Fix: before applying it anywhere else, run the "rates that changed" SELECT and get sign-off.
- **B-M3. GstSlabs Down loses data and can fail** (`GstSlabs.cs:130-158`).
  - `TaxCategoryId` goes back to NOT NULL with default 0, so rows created after Up break the foreign key.
  - The deleted `keyFobDepositGst` settings are not restored.
  - Fix: mark it irreversible and rely on the backup, or backfill in Down.

### Low
- **B-L1. Refunds with no `SaleLineId` fall back to the current fob rate** in Collections (`Modules/Reports/CollectionsModule.cs:117, 127`, `COALESCE(l.GstRate, fob.GstRate, 0)`). The shared DB has none today. Fix: use 0 instead of the fob rate.
- **B-L2. Collected GST per payment row can be off by ₹0.01.** GST is split across payment rows by share and rounded per row (`CollectionsModule.cs:91, 208`). It's a report difference only. Fix: give the remainder to the last row.
- **B-L3. GST is worked out in two places.** `SplitGst` (`Data/AppDbContext.cs:94-104`) recomputes GST on every changed SaleLine, and Convert, Renew, Buy PT and trials also set it themselves. The results are the same today, but it is a second way to do one thing.
- **B-L4. The client dummy code is still gated only by the environment name.** It is allowed in Development, Test and Testing, and only when `ClientAuth:DummyCode` is set (`Modules/Auth/AuthService.cs:179-185`). There is still no explicit Enabled flag (review 8 C-M1).
- **B-L5. Staff tokens issued before the deploy now get 403** until they expire (review 8 C-L1). This fails closed, which is right, but users may need to sign in again once.

### Checked and OK
- **GST math:**
  - ₹24,000 including 5% gives GST 1,142.86 and taxable 22,857.14;
  - exclusive pricing: ₹24,000 + 5% gives a bill of ₹25,200 (GST 1,200);
  - a discount comes off the inclusive price first: ₹22,000 gives GST 1,047.62;
  - a bill with 5% and 18% lines (₹24,000 + ₹1,180) gives GST 1,142.86 + 180.00;
  - lines are rounded one by one, and the bill is their sum, so the line sum always equals the total. Rounding is AwayFromZero everywhere.
- **Rate snapshot:**
  - every write sets `GstRate` from the package or item: Convert, Renew, Buy PT, trial, items and fob;
  - reads use `l.GstRate`, never the tax category.
- **GstSlabs migration:** IsPlatform is set and reset; it covers every company; the split is backfilled; the checks are added after the UPDATE.
- **Collections:**
  - scope is applied on the server before any filter, so `?branchId=` can't widen it;
  - Own means received or refunded by me;
  - the Dapper SQL is parameterised and every join is tenant-qualified;
  - refunds are negative, and kept deposits are left out;
  - dates are company days, the range is capped at 366 days, and it can't run past today.
- **Client login:** it uses the same lock as staff (per mobile and IP, growing delay), the same rate limiter, a constant-time compare and generic errors.
- **Renewal line:** price minus discount, the package's rate, the rep is the current user, and the dates are right.

## Missing tests
- **PT sessions:**
  - PIN tries are limited, and Done outside the time window is refused;
  - the client can't complete a session (or can, if the mockup says so);
  - the PIN never appears in staff responses, file logs or `log.AuditLogs`;
  - another client's session id returns 404 on every client action;
  - the sweep keeps going when one company fails;
  - double Done, and Done after an expiry or no-show;
  - nobody decides a dispute about their own session;
  - two parallel bookings of the same slot give one 409.
- **Night round:**
  - CSV escaping;
  - exclusive pricing;
  - a mixed 5% and 18% bill;
  - the GstSlabs mapping of 12, 28 and 40+;
  - Collections with another branch's `branchId` and with Own scope;
  - a refund with no `SaleLineId`;
  - the client lock after N wrong codes;
  - a staff token without `user_type` gives 403.

## Open questions
1. **Fob deposits now carry 0% GST** (the key fob item went from 18% to 0%). Was that decided?
2. **May a client mark their own PT session Done (A-M1)?**
3. **Pay rules (A-M4):** does a Late cancel pay the trainer under the No-show flag, and is a Trainer miss paid before the dispute is decided?
4. **Refund #1 (fob 65):** still not fixed. Fix the data, or delete it as test data?
