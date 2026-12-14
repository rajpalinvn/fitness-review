🏗️ BUILD AGENT · fitness-labs · rajpal/stage-6-trials · 849bbba

# Release 2 build plan

## About this plan
- **Read-only:** I changed no code and no database.
- **Code base:** origin/integration `4c23165`.
- **Specs:** from `github.com/rajpalinvn/fitness` main, cloned to a scratch folder and deleted afterwards:
  - `release-2-spec.md` (rev 26);
  - `upgrade-spec.md` (rev 39);
  - `cash-close-spec.md` (rev 7);
  - `decisions.md` #160–#167;
  - my PERMISSIONS.md (review 13).
- **Paths** are under `server/src/FL.Api/` unless they start with `apps/`.
- **Sizes:**
  - **S** = up to 2 days;
  - **M** = 3–6 days;
  - **L** = 7 days or more.
  - Guesses are marked *(est.)*.

## Read this first: 4 things that change the plan

1. **Name clash: "Assessment".**
   - The existing PT-selling round is already the `Assessment` entity, table `dbo.Assessments` (`Data/Entities/Assessment.cs:31`, `AppDbContext.cs:72`), with `LeadAssessments.cs`.
   - #160 keeps the code names (`App.Assess`, `AssessmentStarted`), but the new module needs the word "Assessment" for a different thing.
   - **Proposal:** call the new module **`ClientAssessment`** in code (tables `ClientAssessments`, ...), and leave the PT-trial code names alone, as #160 says.
   - The other way, renaming the old table to `PtTrials`, means a rename migration across about 48 files. That isn't worth it with "no real data yet".
   - Needs your OK (open question Q1).
2. **Permission merge conflicts with #161.**
   - The task asks for a merge proposal (point a below), and the spec says "rows that are always given together become one row".
   - But **#161 says "no row merged or removed (Q35)"**.
   - So step 5 builds grouping, search and reset plus the 2 new rows only. The merges and drops in (a) are a **proposal for you to decide**, not part of the build until you say so.
   - Per CLAUDE.local.md: the mockup and this task disagree, so I'm asking.
3. **Cash-close key names don't match the code.**
   - #167 names `reports.shiftClose`, `reports.cashClose` and `reports.cashView`.
   - The code has `collections.cashDrawer` and `collections.closeDay` (`SeedData.Permissions.cs:138-139`).
   - **Proposal:** keep the code keys. Add `collections.shiftClose`, let `collections.closeDay` mean "Check day" (RM Branch added), and give `collections.cashDrawer` FIN Branch.
   - The mockup wording maps onto these keys (Q2).
4. **There is no Tasks model, no person documents and no line status.**
   - Step 3 builds Tasks from scratch.
   - Onboarding's "document uploaded" tick needs a person-document upload, which doesn't exist yet. Private file storage does exist (`storage.PrivateRoot`, used by `Modules/BugReports/BugReportsModule.cs:60`).
   - Upgrade (7) needs a new `SaleLines.Status` column (`SaleLine` in `Data/Entities/Sale.cs:38` has none).

## Rules for every step
- **Migrations:**
  - each one is built on its own LocalDB;
  - shared DB migrations go through TEAMMATE, with your approved SQL and a backup;
  - `sp_set_session_context IsPlatform` goes around inserts into RLS tables;
  - any `CREATE TRIGGER/VIEW/PROC` is wrapped in `EXEC(N'...')`, so the idempotent script works (reviews 11 and 12).
- **Grid rows:** no hard-coded menu or action Ids. Take the next free Id at merge time, rebased onto integration just before merging. One migration per step that adds rows.
- **Person links:** every new person link uses `personPath` / `/people/{id}`.
- **Health data:** health-form files stay out of logs and audit text. Add the upload route to `LogMasking`, and leave file names and paths out of the audit.
- **API clients:** after any API change, run `pnpm api:export` then `pnpm api:generate`. The generated files conflict between branches, so whoever merges second regenerates them; don't hand-merge them.

---

## 1. PT trial rename (S)
- **Tables:** none.
  - No migration, except the grid **labels** if any say "Assessment".
  - Labels live in the seed `Grid` and in DB rows, so a label change needs one small `UPDATE` migration for existing companies (*est.*).
- **API:** no route changes. Visible text in DTO messages and errors changes: "Assessment" becomes "PT trial", and "Assessed" becomes "Form done".
- **Web:**
  - Today section "PT trials";
  - profile card "PT trial #n";
  - the PT clients column; "No PT trial yet"; "PT trial again due";
  - the setting label "Offer a PT trial again after" (key `reassessAfterDays` kept);
  - timeline texts and filters.
- **Existing code:** about 48 files mention "assess" (server and web). Only user-visible strings change. Code names stay (#160).
- **Timeline texts already stored** in `PersonEvents` keep their old wording, unless they are built at read time. Check how each event text is made. If stored, either leave old rows as they are or run a one-off `UPDATE` (no real data yet, so either is fine).
- **Permissions:** label text only.
- **Tests:** update the asserted strings in the e2e specs and the API tests. Add one e2e check that the profile, Today and PT clients say "PT trial".
- **Parallel:** **no.** It touches many files, so merge it first and fast (spec risk note).
- **Questions:** none. The new rules in #160 (button hidden with running PT; trial links to an open assessment; SE "PT interest" on a client opens an assessment) need the module from step 2, so they are built in **step 2**, not here.

## 2. Assessment module (L)
**Tables** (1 migration):

| Table | Columns |
|---|---|
| `ClientAssessments` | Id, TenantId, BranchId, CustomerUserId, Number (per client), Status (1 Due, 2 InProgress, 3 Closed), DueDate, Source (System, Manual, PtInterest, Convert), TrainerUserId?, ScheduledDate?, WindowEndDate?, RescheduleCount, Step (1-5), Weight?, BodyFatPct?, LeanMass?, VisceralFat?, Waist?, HeightCm?, Goal?, Strengths?, WeakPoints?, DoctorClearance?, DoctorNote?, OutcomeId?, OutcomeReason?, ClosedByUserId?, ClosedAt?, ClosedOnTime (bit), RowVersion, plus audit stamps |
| `ClientAssessmentReschedules` | Id, TenantId, AssessmentId, OldDate, NewDate, Reason, ByUserId, At |
| `ClientAssessmentFiles` | Id, TenantId, AssessmentId, FormId, StoredPath, ContentType, Size, UploadedByUserId, At |
| `AssessmentForms` (CEO list) | Id, TenantId, Name, Required, FirstTimeOnly, IsActive, Sort |
| `AssessmentOutcomes` (CEO list) | Id, TenantId, Name, Behaviour (fixed enum: Quote, PtTrial, FollowUp, Reason, Nothing, ChangeTrainer, Refused), ForPt (WithPt, WithoutPt, Any), IsActive, Sort |
| `Trials` (existing) | add `ClientAssessmentId?`, so a trial booked during an open assessment links to it |

- **Seeds:** the 5 default forms and the 8 default outcomes for every company, in the migration and in the `NewCompany` seed.
- **Settings keys** (`Settings/Keys/`): `ReassessEveryDays` 45, `FinishWindowDays` 7, `MaxNewDuePerDay` (empty).
- **Rules:**
  - a filtered **unique index** `(TenantId, CustomerUserId) WHERE Status <> 3` enforces one open assessment per client;
  - RLS filter and block predicates on all 5 tables;
  - **risky:** one migration with 5 new tables, RLS, seeds for every company, and a new column on `Trials`. It is a normal size; the risk is the per-company seed (use NOT EXISTS so it can run again).

**Nightly Due job.** Add a step to the existing `Infrastructure/Jobs/NightlyJob.cs` (02:00, `NightlyRuns`).
- For each company, find Active or Renewal-due clients with no open assessment whose next due date ≤ today. The next due date is the last close + `ReassessEveryDays`, or the join date if they never had one.
- Create Due rows up to `MaxNewDuePerDay`, oldest due first.
- **Go-live spread:** a one-off in the same job, keyed by a `TenantSetting` flag. It sets `DueDate` = today + (join-date order spread over 45 days). Clients get no row until their date.
- Writes go through EF, so they are audited. The batch size per company keeps the transactions small.
- **Hooks in the same step:**
  - **convert** (`LeadConvert.cs`): a lead with a PT trial → first assessment due today; any other new client → due on the join date (#161);
  - **SE "PT interest" on a client:** opens Due today.

**API** (`Modules/Assessments/`):
- `GET /api/v1/assessments`: the list. Filters: status, overdue, branch, trainer, "No PT". Paged, Dapper.
- `GET /api/v1/clients/{id}/assessments` and `GET /api/v1/assessments/{id}`.
- `POST /api/v1/clients/{id}/assessments`: open by hand. MXM or CM; any client including expired; not ex-clients.
- `PUT /api/v1/assessments/{id}/step/{n}`: save and continue, steps 1-4.
  - Step 1 sets the trainer and date and moves to In progress.
  - Steps 2-4 are allowed for the assigned trainer, MXM or CM.
- `POST /api/v1/assessments/{id}/files` (multipart, private folder) and `GET .../files/{fileId}` (stream, needs `healthForms.view`).
- `POST /api/v1/assessments/{id}/reschedule`: `{ date, reason }`.
- `POST /api/v1/assessments/{id}/close`: `{ outcomeId, reason?, followUpDate? }`.
  - The fixed behaviour returns a "next" hint (open the quote, book a trial, ...). The web opens the existing quote, trial and change-trainer dialogs; there is no second write path.
- **Settings:** the lists `GET/PUT /api/v1/settings/assessment-forms` and `.../assessment-outcomes`. Never delete a used form; switch it off instead.
- `GET /api/v1/reports/assessment-effort?month=&branchId=` returns per branch, per MXM/CM and per trainer: Due, Done on time, Done late, Overdue, Outcomes, Led to PT sale.
  - "Led to PT sale" = a PT sale for the client within N days after the close (N is open, Q4). It is counted once (spec question 4).

**Web:**
- a CRM page **Assessments** with two tabs, List and Effort report;
- a profile card ("Step 3 of 5 · trainer Rahul · 4 days left", red when overdue), plus the progress graph of the numbers (a simple line chart);
- a 5-step wizard drawer, the same pattern as membership sell;
- a Today section "Assessments" by role;
- a trainer app **Assessments** tab (steps 2-4);
- Settings: **Club › Assessment** page (values, Advanced daily cap, outcomes list, forms list);
- PT trial: hide the "Book PT trial" button while PT is running (#160).

**Existing code it changes:**
- `NightlyJob.cs`, `LeadConvert.cs`, the PT-interest action (leads and clients);
- `LeadTrials` (link to the open assessment);
- the Today query, `CustomerStats` if the "next assessment" column goes on the Clients list (trigger change: risky, Q5);
- the Settings nav and the menu seed.

**Permissions** (new rows, next free Ids at merge):
- `assessment.work`: A B B – – B O – (CEO, RM, CM, MXM, TR Own = assigned).
- `healthForms.view`: A – B – – B O – (never SE). Note the spec's two lists differ: the release-2 spec gives RM nothing, and #161 matches that.
- A new menu "Assessments" under CRM, with View.

**Tests:**
- **API:**
  - Due job: active only, the cap, go-live spread, and no second open assessment;
  - manual open on expired; ex-client refused;
  - trainer can do steps 2-4 only when assigned;
  - close only by MXM or CM;
  - each outcome's behaviour;
  - reschedule moves the window, and the hint after 2;
  - files are private (403 without `healthForms.view`, SE always 403);
  - a trial links to the open assessment;
  - the effort report counts;
  - RLS: another company → 404.
- **e2e:** wizard happy path, Today section, trainer tab, settings lists.

**Size:** **L** (*est.* 10-12 days). It could be split into 2a (tables, job, list, wizard, settings) and 2b (effort report, trainer tab, Today).

**Parallel:** after step 1 merges, 2a can run in parallel with **4** and **5**, but not with 3 (both touch Today, the Clients "Needs attention" view and the Settings nav).

**Questions:** Q1, Q3, Q4, Q5.

## 3. Tasks with sub-tasks, and the Onboarding checklist (L)
**Tables** (1 migration):

| Table | Columns |
|---|---|
| `Tasks` | Id, TenantId, BranchId, PersonUserId?, ParentTaskId?, Kind (Manual, System, Onboarding, OnboardingItem), ChecklistItemId?, Title, AssignedRole?, AssignedToUserId?, DueDate, Status (Open, Done, Cancelled), DoneByUserId?, DoneAt?, Comment?, CancelReason?, AutoTicked (bit), plus audit stamps and RowVersion |
| `ChecklistItems` (CEO list) | Id, TenantId, Checklist (Onboarding), Name, Role, DaysToDo, AutoRule (fixed enum: FfIdSaved, KeyFobIssued, DocumentUploaded, ClientFirstLogin, Manual), IsActive, Sort |
| `PersonDocuments` | needed for the "Documents / ID photo" tick. Id, TenantId, PersonUserId, Kind, StoredPath, ContentType, Size, UploadedByUserId, At |

- Seed the 5 default items for every company.
- One open Onboarding master per person: a filtered unique index.

**Auto-tick hooks.** One `ChecklistTicker.TickAsync(personId, AutoRule)`, called from:
- FF ID saved: `Customers/DetailEdits.cs` and `LeadConvert`;
- key fob issued: ClientItems and Convert;
- document uploaded: the new `PersonDocuments` upload;
- first client app sign-in: the client auth path in `Modules/Auth/AuthService.cs` (ClientAuth);
- Intro session: manual, with a comment.

When a membership is created, items that are already true at creation tick themselves at once.

**Creation hook:** the client's first membership → the master task plus its 5 sub-tasks.
- This is in Convert and in any other "first membership" path (Sell here or direct client creation, if any).
- Find every path through one helper. Don't copy the code.

**API:**
- `GET /api/v1/tasks?mine=&personId=&status=`: parents with child counts.
- `GET /api/v1/tasks/{id}`.
- `POST /api/v1/tasks`: manual, optional parent.
- `POST /api/v1/tasks/{id}/done` `{ comment? }`.
- `POST /api/v1/tasks/{id}/cancel` `{ reason }`.
- `PUT /api/v1/tasks/{id}/assign`: Intro session assign by CEO, RM, CM, MXM or SE (#166).
- `POST /api/v1/people/{id}/documents` (multipart) and `GET .../documents`.
- Settings: `GET/PUT /api/v1/settings/checklist-items`.

**Web:**
- a Tasks page (expandable rows "Onboarding · client · 3/5");
- a profile card "Onboarding n/5" and a profile **Tasks** tab (#164);
- the Today "Onboarding late" section by role;
- Clients › Needs attention chip "Onboarding pending";
- trainer app: Intro session items;
- **Settings › Club › Onboarding**;
- an upload box on the profile for documents.

**Timeline:** add the event types `TaskDone` and `OnboardingTicked`. They live in code, so no migration.

**Existing code it changes:**
- Convert, ClientItems, DetailEdits, the client auth sign-in;
- Today, the Clients list filter (the "Onboarding pending" chip needs a cheap query: an EXISTS on `Tasks`, or a column on `CustomerStats` plus a trigger, Q5);
- the Settings nav.

**Permissions** (#161: release 2 adds only 2 rows):
- Tasks have no row of their own. They are reached through "Follow-ups and tasks" via the existing `clients.edit` scope: you can work tasks for people you can edit, plus tasks assigned to you.
- **Who may see the Tasks page:** a menu row (View tick only) for everyone with clients.view. *Needs confirmation* (Q6).

**Tests:**
- **API:** the first membership creates 1+5; a second membership doesn't; each hook ticks once (a hook already done at create is ticked); manual done needs a comment; cancel needs a reason; Intro assign rights (#166); no cross-tenant access; a document upload is private.
- **e2e:** convert → card shows 2/5 (FF ID and fob at convert), upload a document → 3/5, Tasks row expands.

**Size:** **L** (*est.* 8-10 days).

**Parallel:** after 2a merges, because of shared Today and Clients filters and the Settings nav. Otherwise, coordinate those 3 files.

**Questions:** Q5, Q6, Q7.

## 4. PT clients rule (S)
- **Tables:** none.
- **Migration:** grid default `ptclients.view` SE Own is already in the seed (release 1, new companies only). Existing companies: **no change** (as decided in review 14), unless you want an UPDATE (Q8).
- **API:** `Modules/Clients/PtClientsModule.cs:~208`. Replace `(m.EndDate >= @Today OR p.EndDate >= @Today)` with "PT involvement", meaning any of:
  - a trial running or done;
  - an open quote;
  - PT bought, not started;
  - PT active;
  - low sessions or renewal due;
  - PT ended ≤ 60 days ago.
  - Each needs an EXISTS on `Trials`, `PtQuotes` or PT `SaleLines`.
- **Clients list:** add a "No PT" filter under More filters (`ClientsModule.cs`).
- **Web:** for SE Own, PT clients shows only the Bill quote and Renew actions; the MXM actions stay hidden.
  - The server must also refuse those actions. They are already checked by `pt.quote`, which SE doesn't have, so only the UI needs to hide them.
- **Tests:** API tests for each involvement kind appearing and "never had PT" not appearing, the 60-day edge, SE Own scope, and the No PT filter. e2e: SE sees only own PT clients and no MXM buttons.
- **Size:** S (*est.* 2 days).
- **Parallel:** **yes**, with 2 and 5. It touches `PtClientsModule` and `ClientsModule` filters only. Release-1 also changed `PtClientsModule` (cross-branch PT), so rebase first.

## 5. Permission grid groups, plus Settings search, Advanced and reset (M)
- **Tables:** the grid group probably comes from the existing `Menus` hierarchy.
  - If rows don't carry a group, add a `Group` (tinyint) to the seed `Grid` only. It is code, not a table, so there's no migration.
  - **Check** whether the menu table already has a parent group before adding one.
- **New rows:** the 2 rows from step 2 (`assessment.work`, `healthForms.view`) belong to that step's migration. This step only places them in the "PT" group.
- **API:**
  - `GET /api/v1/permissions/grid` gains `group` per row;
  - `POST /api/v1/permissions/roles/{roleId}/reset`: CEO only, sets the role back to the seed defaults, audited, and bumps `PermissionCacheVersion`;
  - settings: each setting gets `default` and `help`;
  - `POST /api/v1/settings/{key}/reset`;
  - a search index of pages, values, lists and tabs (static, built on the web from the menu and setting metadata; no API needed).
- **Web:**
  - the grid: 8 collapsible groups in the given order, a search box, and "Reset role to default" with a confirm;
  - Settings: a "Find a setting" box, an Advanced section (closed), a help line, and "Reset to default" per value.
- **Existing code it changes:**
  - `SeedData.Permissions.cs` (group per row);
  - `PermissionsModule.cs`, `SettingsValuesService` and the setting key classes (default and help);
  - the Settings page and Permissions page components.
- **Permission rows:** none new here. The merges are only if you approve (a).
- **Tests:**
  - **API:** reset gives the seed values exactly, and a non-CEO gets 403; `DelegationService` still blocks giving more than you have; setting reset; every grid row has a group (unit test over `Grid`).
  - **e2e:** search filters rows; reset works; Advanced is closed by default.
- **Size:** M (*est.* 4-5 days).
- **Parallel:** **yes**, with 2 and 4. The setting help and defaults touch every `Settings/Keys/*` file, so merge before or after 2, not at the same moment.

## 6. Profile Transactions and Items tabs (M)
- **Tables:** none. Read only, Dapper.
- **API:** `GET /api/v1/clients/{id}/transactions?type=` is a union of:
  - sale bills (shown, not counted as money in);
  - payments by method;
  - due collected;
  - refunds and deposit refunds;
  - key fob deposit taken, returned or forfeited;
  - upgrade differences (after 7);
  - paid trials and accessories.
  - Each row has: date · what · package/item · amount ± · method · receipt no. · by · branch.
  - **Totals:** Total paid = `LifetimePaid` and Due = `MoneyDue` from `CustomerQueries.MoneyColumns`. Reuse them; no second formula.
  - `GET /api/v1/clients/{id}/items`: FF ID, key fobs (number, status, deposit, with Return / Lost / Replace using the existing endpoints), free items, items and accessories given.
- **Web:**
  - the profile tabs Transactions and Items;
  - Plans keeps packages only; the Corporate sub-tab and the free-items list move to Items;
  - old links to Plans › Corporate open Items;
  - the Tasks tab comes in step 3.
- **Existing code:** `ClientProfile.tsx`, the Plans tab components, and `ClientItems` (move the UI, keep the endpoints).
- **Permissions:** none new. Same as `clients.view`; the actions use the existing rows.
- **Tests:**
  - **API:** each entry type appears with the right sign; Total paid equals Lifetime; the key fob deposit shows but is not in Lifetime (release-1 rule); cross-branch read-only.
  - **e2e:** the tabs render and the filter works.
- **Size:** M (*est.* 3-4 days).
- **Parallel:** **yes, any time.** Only profile files are touched (3 adds the Tasks tab, so agree who adds the tab bar).

## 7. Upgrade (L)
**Tables** (1 migration, **risky**):
- `SaleLines.Status` tinyint NOT NULL DEFAULT 1 (Active), with 2 = Upgraded, plus `UpgradedToLineId?` and `UpgradedAt?`.
- The new line: `UpgradedFromLineId?`.
- `Sales.Kind` or a tag "Upgrade", for Collections.

**Why risky:**
- every place that reads the running membership or PT (`CustomerStats` triggers, the Clients and PT clients queries, renewal due, PT session counts, Collections) must skip Upgraded lines, or count the new line from the old start;
- the `CustomerStats` triggers need changing, and the cache must be rebuilt (review 12 M2).

**API:**
- `GET /api/v1/clients/{id}/lines/{lineId}/upgrade-options`: same type, higher price, at the selling branch, with the "to pay" for each.
- `POST /api/v1/clients/{id}/lines/{lineId}/upgrade` `{ packageId, discount, payments, trainerUserId?, rowVersion }`. In one transaction:
  - mark the old line Upgraded;
  - create the new sale with the line (same start, end = start + new length, sessions = new total);
  - add the old due as its own line;
  - work out GST on the difference at the new rate;
  - write the payments;
  - write the timeline event.
- **Sessions:** PT sessions point to the line. Either move them to the new line, or make "used" = the sessions on both lines (Q9). Booked sessions stay.

**Rules:**
- the old line must be Active or Renewal due, not a trial or corporate;
- same type, higher price only;
- discount on the difference within `sales.discountMax`;
- who may do it = the Sell rows (#165);
- cross-branch as for any sale;
- if payment fails, nothing changes.

**Existing code it changes:**
- `ClientRenew` / `ClientBuyPt` pricing helpers (reuse the payment step);
- the `SalesModule` GST split;
- `PtSessionsModule` (counts);
- `CustomerQueries.MoneyColumns` (no change if the old line keeps its own amounts);
- `CollectionsModule` (tag);
- the `CustomerStats` triggers;
- the Plans card.

**Web:**
- an Upgrade button on the running package card;
- a 3-step drawer (Choose · Price difference · Pay), reusing the payment step;
- the Plans card note "Upgraded from X on date".

**Permissions:** none new (#165).

**Tests:**
- **API:** the three cases from the spec with exact rupees (5000; 10000 with 4 used → 20 left; 105000); partly paid +1499; a ₹0 old package → full price; downgrade, sideways or expired refused; discount above the limit refused; a payment failure rolls back; GST on the difference; Collections tag; Lifetime grows only by money received; PT booked sessions are kept; cross-branch.
- **e2e:** the membership upgrade flow.

**Trainer payout re-valuing:** this is for the payout spec, and **not built here**. No payout module exists yet.

**Size:** L (*est.* 7-9 days).

**Parallel:** **yes**, with 2, 4, 5 and 6, but **not** with anything else touching the `CustomerStats` triggers (step 2 or 3 if they add cache columns).

**Questions:** Q9, Q10.

## 8. Cash close by shift (M-L)
**Tables** (1 migration, **risky**, because it replaces the day-close lock):
- `CashShifts`: Id, TenantId, BranchId, OpenedByUserId, OpenedAt, ClosedByUserId?, ClosedAt?, Status (Open, Closed, NotCounted, CountedLater), OpeningCash, CashIn, CashOut, Expected, Counted?, Difference?, Reason?, plus audit stamps.
- Payments and DepositRefunds (cash) get a `CashShiftId?`.
- `CashDayClose` stays as **Check day**: it gains `CheckedByUserId` and `CheckedAt`.
  - Keep its existing rows.
  - Seeded or old closed days count as checked. Migrating them to shifts (e.g. "two closed shifts each") is only for mockup seed data, not production.

**Rules:**
- One open shift per branch (one drawer per branch; the last SE out closes). A filtered unique index on `(TenantId, BranchId) WHERE Status = Open`.
- A shift starts at the first cash entry or at sign-in. **Proposal:** start at the first cash entry only. Sign-in would open shifts for staff who never touch cash (Q11).
- Cash after a closed shift goes to the next open shift or day (#159). Opening = the last counted cash.
- Auto-close 12 h after the start as Not counted. This is **not** the 02:00 nightly job: it needs an hourly sweep, the same pattern as `Infrastructure/Jobs/PtSessionSweepJob.cs`.
- A difference above **Cash difference alert** (₹500, Advanced) notifies the RM. This is a new notification event key, "Cash shift difference", registered in code.

**API** (`Modules/Reports/CashDrawerModule.cs`):
- `GET /api/v1/cash/shift/current`;
- `POST /api/v1/cash/shift/close` `{ counted, reason? }`;
- `POST /api/v1/cash/shifts/{id}/count` (CM counts a Not-counted shift later, with a reason);
- `GET /api/v1/cash/days?branchId=`;
- `GET /api/v1/cash/days/{branchId}/{date}`;
- `POST /api/v1/cash/days/{branchId}/{date}/check`.

**Web:**
- Today › My shift, and Collections › Close my shift;
- Collections › Cash drawer: days with their shifts;
- a Cash day page with a Check day button.

**Existing code:** `CashDrawerModule.cs` (the close-day flow becomes Check day), and the cash-lock checks in the payment and deposit-refund write paths. Find each one; it must check both the shift lock and the day lock.

**Permissions** (code keys, see Q2):
- new `collections.shiftClose`: – – B B B – – – (CM, SM, SE, at Branch);
- `collections.closeDay` = Check day: RM gets Branch (A B B – – – – –);
- `collections.cashDrawer`: FIN gets Branch;
- 1 migration updating defaults for existing companies.

**Tests:**
- **API:**
  - shift opens on the first cash; close locks it;
  - the next cash goes to a new shift;
  - a difference needs a reason;
  - auto-close at 12 h gives Not counted, and a CM counts it later;
  - Check day needs all shifts closed and then locks the day;
  - an alert above ₹500 goes to the RM;
  - two SEs: one drawer, and the last closes;
  - Finance view only;
  - old closed days stay locked.
- **e2e:** an SE closes a shift; the CM checks the day.

**Size:** M-L (*est.* 6-8 days).

**Parallel:** **yes**, with 2-7. It touches the cash files, the payment write path (lock check) and Today (a My shift tile). The payment write path is also touched by **7**, so coordinate or merge one first.

**Questions:** Q2, Q11, Q12.

---

## Parallel plan (separate branches)

| Wave | Branches together | Why safe |
|---|---|---|
| 0 | **1** alone | It touches many files; merge it fast. |
| 1 | **2a** · **4** · **5** · **6** | Separate files. Shared: `SeedData.Permissions.cs` (2 and 5), and the regenerated `schema.d.ts` and `openapi.json` (regenerate at merge). |
| 2 | **3** · **7** · **8** · **2b** | 3 needs 2a (Today, Needs attention, Settings nav). 7 and 8 both touch the payment write path: one merges, the other rebases. 7 and 3 both may touch the `CustomerStats` triggers: decide Q5 first. |

- **Every branch that adds a menu or action:** rebase on integration and take the next free Id at merge.
- **Every branch with a migration:** rename its timestamp to after the latest one on integration before merging, so the order is clean.

## (a) Permission rows: merge proposal (needs your OK: #161 says no merges)

**Drop** (no code checks them; PERMISSIONS.md issue 1):
1. `leads.export`: there is no export feature. Add it back by migration together with the export, if it ever comes.
2. `payments.refund`: the refund code doesn't check it. **Or** keep it and make refunds check it. Refunds exist today, so this is the better choice if refunds should be limited (Q13).

**Merge** (always the same defaults; each keeps its scope):

| New row | Merges | Group |
|---|---|---|
| Lost leads (mark lost, re-open, view lost) | `leads.markLost`, `leads.reopen`, `leads.viewLost` | Leads |
| Lead pool (view and take unassigned) | `leads.viewUnassigned`, `leads.take` | Leads |
| Sales staff (can own leads, be a rep, create leads) | `leads.own`, `sales.rep`, `leads.create` | Sales and billing |
| Cross-branch work (follow-up and sell here) | `leads.crossBranchFollowUp`, `sales.sellCrossBranch` | Leads |
| Front desk (collect payment, issue items) | `clients.collectPayment`, `clients.issueItems` | Clients |
| Trainer work (availability, sessions, log trial day) | `pt.availability`, `pt.sessions`, `trials.logDay` | PT |
| PT sales (quote, PT clients) | `pt.quote`, `ptclients.view` | PT. **But release 2 gives SE `ptclients.view` Own without `pt.quote`, so they now differ. Don't merge.** |

- **Don't merge:**
  - `convert` + `trials.book`: different jobs, even with the same defaults today;
  - the managers' settings rows (`trials.editLimits`, `settings.editInactivity`, `leads.editLocked`): different meanings.
- **Result:** 50 → about 39 rows, plus 2 new = 41.
- **How it would be built:**
  - one migration per merge, in one release step;
  - keep the **first** row's action Id; move the other rows' `RolePermissions` values into it (the higher of the two, if they ever differ);
  - delete the merged rows;
  - change each code check to the kept key, and bump `PermissionCacheVersion`;
  - **risky:** every merged key is checked in several files (see PERMISSIONS.md "Used by"). Do it as its own branch, after step 5.
- **Also fix:** `collections.view` and `pt.sessions` both use sort 47.

## (b) Risky or unclear: said plainly

1. **"Assessment" means two things in the code.** See point 1 at the top. Decide the code name before step 2 starts, or two agents will collide.
2. **#161 vs this task on merges.** See point 2 at the top.
3. **Cash keys** `reports.*` in #167 vs `collections.*` in the code. See point 3 at the top.
4. **The `healthForms.view` defaults differ by source:**
   - release-2 spec: CEO, CM, MXM, assigned trainer;
   - #161: CEO All, CM / MXM Branch, Trainer Own.
   - These are the same except the CEO scope. RM gets nothing in both. Is that intended for an RM?
5. **"Client app login" tick:** the client app is "later release" in the assessment section, but onboarding needs a first sign-in. Today only the dummy client sign-in exists (`ClientAuth`, test site). Until the real client app exists, this item never ticks by itself, so it stays open for every client and makes "Onboarding pending" noisy. **Proposal:** make it Manual until the client app ships (Q7).
6. **"Documents / ID photo"** needs a document upload that doesn't exist. This is new scope inside step 3 (+2 days *est.*).
7. **"Shift starts at sign-in":** an SE who signs in but takes no cash opens a shift that then auto-closes as Not counted (red), and the CM sees false alarms. Proposal: first cash entry only (Q11).
8. **Upgrade touches money paths:** the `CustomerStats` triggers, Collections, PT counts and renewal. This is the riskiest step for wrong numbers, so it needs the cache tests that review 12 M3 asked for first.
9. **Upgrade "old price = billed price":** with a partly paid old bill, "to pay" = difference + old due. That works only if the old due is closed on the old line, or moved. If it's moved as its own line on the new bill, the old bill's `BalanceDue` must become 0, or it is counted twice in MoneyDue. **Spec unclear:** is the old due moved or left?
10. **Assessment load:** the go-live spread over 45 days by join date, plus the daily cap. With the cap set, the queue can grow forever if the cap < (active clients ÷ 45). Show a warning on the setting.
11. **Today gets 3 new sections** (Assessments, Onboarding late, My shift), on top of PT trials and follow-ups. The Today query is already the slowest page path (review 12). Measure it after steps 2, 3 and 8.
12. **The effort report's "led to a PT sale"** needs a time limit and a rule for who gets the credit (Q4).
13. **Nightly job failure:** if the 02:00 run fails, no Due rows are made that day. The job must catch up the next night (due date ≤ today, not = today).

## Open questions
1. **Q1.** Is the new module's code name `ClientAssessment` (old PT-trial `Assessment` left as it is)?
2. **Q2.** Cash grid keys: keep `collections.*` (add `collections.shiftClose`), or rename to `reports.*` as #167 says?
3. **Q3.** The numbers step: units (kg, %, cm), and is height stored once per client or per assessment?
4. **Q4.** The effort report: "led to a PT sale" = a PT sale within how many days after the close, credited to whom (the MXM/CM who closed, the trainer, or both)?
5. **Q5.** May steps 2, 3 and 7 add columns to `CustomerStats` (triggers, rebuild), or should the lists use EXISTS queries instead?
6. **Q6.** Tasks: who sees the Tasks page, and can staff create manual tasks for other people?
7. **Q7.** "Client app login": Manual until the client app ships?
8. **Q8.** Should existing companies (the test server too) get SE `ptclients.view` Own by migration?
9. **Q9.** Upgrade PT: move the booked and done sessions to the new line, or count used across both lines?
10. **Q10.** Upgrade: is the old due moved to the new bill, with the old balance set to 0, or left on the old bill and only shown?
11. **Q11.** Shift start: first cash entry only?
12. **Q12.** Old closed days on the test server: treat them as "checked" with no shifts?
13. **Q13.** Drop `payments.refund`, or make the refund code check it?
14. **Q14.** Is the merge proposal (a) for release 2, or later (#161 says no merges)?
