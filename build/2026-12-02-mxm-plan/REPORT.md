# MXM / PT build plan (integration ff59810)

🏗️ BUILD AGENT · fitness-labs · rajpal/stage-6-trials · 849bbba

Plan only. No code changed, no commits. Server paths are under `server/src/FL.Api/`.

## Which mockup version this plan uses
- **Two different versions exist:**
  - the repo's mockup copy is at `a337ac2`;
  - the live mockup is at `1c6a77b` (#140, Part 11), plus work that is not committed yet: `today.js` (MXM sections), `client-app/`, `trainer-app/` and `settings/pt-sessions`.
- **I used the live mockup**, including the uncommitted work.
- **#140 has no written text for parts A–L.** Their rules exist only in the mockup's JavaScript (`shared/app.js`, `shared/pt-ui.js`). See question Q1.

## What exists today
- **Assessments:**
  - `Assessment` has 4 statuses: TrialRunning, QuoteSent, Converted and NoSale.
  - `PtTrialId` is required, so a round can't start from a quote alone.
  - The reason for a No sale is free text.
  - Logic: `Modules/Leads/LeadAssessments.cs`.
- **PT quote requests:** `PtQuoteRequest` has Open and Closed, and goes to one asked user (`LeadQuotes.cs`).
- **Trials:** a `Trial` covers one date range (with `TrainerUserId` for PT). It has no day rows, no time slots and no early end.
- **Packages:** `Package` already has `Sessions`, `Days` and `IsTrial`.
- **PT sessions:** `ClientsModule.cs:378 PtSessionsOf` counts unlocked and usable sessions only. Nothing records a session as used.
- **Who can sign in:** staff only. Every sign-in path filters on `UserType == Staff` (`AuthService.cs:79, 221, 256`). There is no client or trainer portal and no one-time code.
- **Settings:** one key/value row per company (`TenantSetting`), cached. Nothing is versioned.
- **Nightly job:** runs once per local day. It can't handle anything that depends on the time of day.
- **Notices:** `INotifier` reaches staff only.

## Where the mockup and the code disagree (part of Q1)
1. A round can start from a quote alone in the mockup; the code needs a trial.
2. A cancelled quote keeps the round open until valid-till in the mockup (#137 G4). The code closes the round.
3. After a trial with no quote, the mockup waits `noQuoteAfterTrialDays` (2) through Form pending and Assessed. The code closes the round as No sale the next night.
4. The No sale reason is a fixed list plus a remark in the mockup; free text in the code.
5. `reassessAfterDays` has a minimum of 7 in the mockup and 1 in the code. The "PT was not renewed" rule is missing from the code.
6. A PT quote request goes to one asked user in the code. The mockup's PT interest goes to the branch's MXMs, or to its Club Managers if it has none.

---

## The parts

### Part 1: Assessment statuses · effort L
- **Changes to `Assessments`:**
  - statuses become: 1 TrialBooked, 2 TrialRunning, 3 FormPending, 4 Assessed, 5 QuoteSent, 6 QuoteCancelled, 7 Converted, 8 NoSale.
  - `PtTrialId` becomes nullable.
  - new columns `NoSaleReasonId`, `NoSaleRemark` and `PtInterestId`.
- **New table `NoSaleReasons`** (TenantId, Name, IsSystem, SortOrder, IsActive; RLS). The seed covers the mockup's 8 reasons plus the system reasons. It is a company list, like FollowUpOutcomes.
- **Where the status comes from:**
  - stored values change on an event (trial booked, trial started, form saved, quote made or cancelled, sale, no sale);
  - "Day X of N" and "TrialBooked → TrialRunning" are worked out when read, from the trial days, so the nightly job doesn't depend on the time of day.
- **Nightly `CloseStaleAssessmentsAsync` closes a round only when:**
  - the trial ended more than `noQuoteAfterTrialDays` days ago with no quote;
  - or the quote expired;
  - or a cancelled quote is past its valid-till.
- **Re-assess due:**
  - the client's PT ended and they have no current or next PT;
  - or the last No sale was at least `reassessAfterDays` days ago.
  - It is worked out in the Today query.
- **Settings:** add `noQuoteAfterTrialDays` (2, range 1–14). Raise the minimum of `reassessAfterDays` to 7, with a migration that moves stored values below 7 up to 7.
- **Endpoints:**
  - PUT `/assessments/{id}/no-sale` takes a reason id and a remark;
  - GET `/no-sale-reasons` lists the reasons;
  - Settings needs CRUD for the reasons (new grid row `pt-settings`, or reuse an existing settings row — Q6).
- **Migrations: 1.** It maps the old status values 1–4 to the new ones and updates the RLS table with `IsPlatform` set.
- **Risks:**
  - closed rounds get reopened by mistake;
  - Convert and Buy PT have to set Converted on the new status values.

### Part 2: PT interest · effort M
- **Changes to `PtQuoteRequests`:** extend the table; don't add a new one.
  - Rename it in code to `PtInterest`, keeping the table name or renaming it with the same migration (Q5).
  - New columns: `How` (1 Client asked, 2 I spotted interest, 3 Renewal talk), `PreferredTime` (1–3), `Remark` (required), `DeclineReason`, `DeclinedAt`, `DeclinedByUserId`, `DoneText`, `BranchId`.
  - Status becomes Open, Done or Declined.
  - `AskedUserId` becomes nullable: the interest is sent to the branch's MXMs, or to its Club Managers if it has none.
- **Rules:**
  - one open interest per person, and none while a round is open;
  - an open interest opens the person to the branch's MXMs, which replaces today's access for the "asked person" (review-2 M1–M3);
  - the interest is marked Done when a trial is booked or a quote is made, with text such as "Trial booked".
- **Endpoints:** POST `/people/{id}/pt-interest`, PUT `/pt-interest/{id}/decline`. The old quote-request endpoint is removed, and `openapi.json` is regenerated.
- **Permissions:** grid row `pt.interest` (Create) for the SE, SM and CM. Decline is part of `pt.quote`.
- **Notices:**
  - new event `ptInterest.new` to the MXMs;
  - new event `ptInterest.declined` to the sender, with the reason.
- **Migrations: 1.** It also adds the action and the grid row, with `IsPlatform` set.
- **Risks:** the old open requests need a backfill: How = Client asked, Remark = Note.

### Part 3: Trainer availability · effort M
- **New tables:**
  - `TrainerWeeklySlots` (TenantId, TrainerUserId, BranchId, DayOfWeek, StartTime; unique on all of them; RLS);
  - `TrainerLeaves` (TenantId, TrainerUserId, Date, Note; RLS).
- **Setting:** `ptSlotMinutes` (60, range 30–120, CEO only).
- **Service:** one `TrainerSlots.FreeAsync(trainer, from, to)`. Free slots are the weekly slots minus leave days, minus trial days and Requested or Booked sessions, minus times that have passed. Trials (part 4), sessions (part 8) and both apps (part 7) all use it.
- **Endpoints:** GET and PUT `/trainers/{id}/availability`, GET `/trainers/{id}/free-slots?from&to`.
- **Permissions:**
  - new grid row `trainers.availability` (Edit). The trainer edits their own (Own), and the MXM and CM edit their branch's (Branch).
  - Q7: may a trainer edit their own availability?
- **Migrations: 1.**
- **Risks:**
  - the slot time is local to the company (LeadClock);
  - changing `ptSlotMinutes` doesn't move existing bookings.

### Part 4: Multi-day PT trial and trial day log · effort L
- **New table `TrialDays`:** TenantId, TrialId, DayNo, Date, StartTime, MovedFromDayId, Attended (null, Yes or No), AbsentReason (1–4), DoneTags (a bit flag: Cardio, Strength, Mobility, Fitness test, Diet talk), Weight and other body values, Remark, LoggedByUserId, LoggedAt. Unique (TrialId, DayNo); RLS.
- **Changes to `Trials`:** add `EndedEarlyAt`.
- **Booking (Book PT trial):**
  - the number of days is the package's `Sessions`, spread over its `Days`;
  - each day is checked against `FreeAsync`, and the error says "Only N of M days have this slot free…";
  - the existing paid-trial and payment path (Stage 6) is reused.
- **Day log:**
  - "Client moved it" adds a new day and pushes the trial's `EndDate` out;
  - if every day is "didn't come", the trial ends early and the round becomes No sale with the reason "Trial not attended";
  - each log writes a PersonEvent (a timeline milestone).
- **Endpoints:**
  - POST `/people/{id}/pt-trials` replaces today's single-range PT trial;
  - PUT `/trial-days/{id}/log`;
  - PUT `/trial-days/{id}/move`.
- **Permissions:** grid row `trials.logDay`. The trainer logs the days of their own trials (Own), and the MXM their branch's (Branch).
- **Migrations: 1.** Existing PT trials get backfilled into one day row per date in their range.
- **Risks:**
  - moving a day pushes the trial's end out, so the trial-ended follow-up date must move too;
  - when the trial counts as running is now decided by its days.

### Part 5: Fitness form · effort M
- **New table `FitnessForms`:** TenantId, AssessmentId (unique), Goals (bit flags), GoalOther, HeightCm, WeightKg, BodyFat, Waist, Chest, Hips, Arms, Thighs, Health (bit flags), HealthOther, Level (1–3), Routine, Remark, SuggestPackageId, FilledByUserId, RowVersion. RLS.
- **Edits:** they go to the audit log, which the timeline reads. No separate edits table is needed.
- **Previous vs now:** the API returns the form from the latest earlier round with the current one.
- **Health is hidden** from anyone without the new action `pt.health` (MXM, TRAINER, CM and above; not the SE or SM). The fields are left out on the server, not only hidden in the web.
- **Status:** saving the form moves the round from Form pending to Assessed.
- **Endpoints:** GET and PUT `/assessments/{id}/form`.
- **Permissions:** grid rows `pt.form` (Edit; trainer Own, MXM Branch) and `pt.health` (View).
- **Migrations: 1.**
- **Risks:** health data is sensitive. It should not go to file logs in clear text; check whether it needs `LogMasking` (Q8).

### Part 6: MXM Today sections · effort M
Seven new `ITodaySection` classes, shown to users with `pt.quote`:
1. PT interest (Today / Yesterday / Pending, with "Waiting X");
2. Assessments to do (re-assess due);
3. Trials today;
4. Forms pending;
5. Ready to quote;
6. Quotes expiring within 2 days;
7. PT session issues.

They replace `QuoteRequestsSection` and `AssessmentsToDoSection`.
- No new tables.
- Dapper reads only.
- Built last in each batch, once its data exists.

### Part 7: Trainer and client logins with their own screens · effort L (the biggest risk)
- **Sign-in:**
  - mobile number plus a one-time SMS code, for clients (`UserType.Client`) and for trainers (staff with the TRAINER role);
  - new endpoints under `/api/v1/auth/otp/request` and `/verify`, using the existing web cookie and mobile token paths.
- **New table `OtpCodes`:** TenantId?, UserId, CodeHash, ExpiresAt, Attempts, UsedAt. It needs a rate limit, a lockout and code hashing.
- **SMS:** a new integration capability, `Sms`, through `AddIntegrationClient` and `integrations.json`. Which provider is your decision (Q3).
- **Web:**
  - two new layouts, `/t/*` for trainers and `/c/*` for clients, mobile-first;
  - the client can't see the staff menu, and the server refuses every staff endpoint for `UserType.Client`;
  - a new policy, `ClientOnly`, plus the existing permission checks.
- **Shared parts:** this changes auth and Users. CLAUDE.local.md says to ask before changing them (Q2), and the auth owner must agree.
- **Notices:** clients need their own notices list, `ClientNotifications`, or `INotifier` extended to clients.
- **Migrations: 1–2.**

### Part 8: PT sessions · effort L
- **New table `PtSessions`:**
  - TenantId, BranchId, SaleLineId (the PT line), ClientUserId, TrainerUserId, Date, StartTime, Status, RequestedBy (1 client, 2 trainer, 3 MXM), PinHash, PolicyVersion, DoneAt, CancelledAt, CancelledBy, Declined, Dispute (None, Open, Accepted, Rejected), DisputeKind, DisputeDecidedBy and DisputeDecidedAt, RowVersion; RLS;
  - status values: 1 Requested, 2 Booked, 3 Done, 4 Expired, 5 Cancelled, 6 LateCancel, 7 NoShow, 8 TrainerMiss.
- **Rules:**
  - the PIN is made when the session is requested. Only the client sees it; it is stored as a hash, with the shown copy kept separately for the client (Q9).
  - the client cancels: Late cancel inside `freeCancelHours`, otherwise Cancelled.
  - the trainer cancels late: Trainer miss, and the MXM gets a notice.
  - "I was there" or "Trainer didn't come" opens a dispute within `disputeHours`, and the MXM decides it.
  - each rule uses the policy version stored on the session (part 9).
- **Time-based changes:**
  - a Requested session not accepted by its start becomes Expired;
  - a Booked session with no PIN after `graceMinutes` becomes a No-show;
  - this needs a new **frequent job** (every 5 minutes, `PtSessionSweep`) next to the daily job, or the status is worked out on every read. I recommend the 5-minute job, because the trainer's pay and notices need a stored state.
- **Counts:**
  - used = Done, plus No-show and Late cancel when the policy says they use a session;
  - `PtSessionsOf` subtracts the used sessions, and Book is refused when none remain.
- **Trainer payout:** a count only (`TrainerPayable` per session), not an amount (Q10).
- **Endpoints:**
  - request, accept or decline, cancel, done (with the PIN), dispute and decide;
  - lists per client, per trainer and per branch.
- **Permissions:**
  - grid rows `ptSessions.book` (MXM: backup booking), `ptSessions.decideDispute` (MXM, CM);
  - the trainer and the client act on their own sessions.
- **Reminders:** sent `reminderHours` before a session, through the channels set in the policy, by the same frequent job.
- **Migrations: 1.**
- **Risks:**
  - two requests for the same slot at once: use a unique index on (TrainerUserId, Date, StartTime) filtered on Requested and Booked;
  - time zones;
  - the reminder job for each company.

### Part 9: Versioned PT sessions policy · effort M
- **New table `PtSessionPolicies`:**
  - TenantId, Version (unique per company), WhoCanBook, FreeCancelHours, GraceMinutes, NoShowUses, NoShowPays, TrainerMissPays, DisputeHours, ReminderHours, PinLength, Channels (bit flags), ChangesText, CreatedBy, CreatedAt; RLS;
  - rows are never updated: each save inserts version + 1.
- **Caching:** the current version is cached by the company's settings version (or `PermissionCacheVersion`, following `PermissionService`).
- **Endpoints:** GET `/pt-session-policy` (current plus history), POST (new version, CEO only, `IsTopRole`).
- **Permissions:** grid row `pt-session-policy` (View for everyone, Edit for CEO).
- **New companies:** a new company and the migration seed version 1 with the mockup's defaults (6 h, 15 min, Y, Y, N, 24 h, 2 h, 4).
- **Migrations: 1.**
- **Why a new table:** this is the first versioned setting. I suggest a table, not `TenantSetting`, so the pattern stays simple (Q4).

---

## Build order for the teammate

| Batch | Parts | Why in this order | Migrations | Effort |
|---|---|---|---|---|
| **B1** | 1 statuses + No sale reasons; 2 PT interest; part 6 sections: PT interest, Ready to quote, Quotes expiring | Staff screens only, and it fixes review-2 M1–M3 | 2 | L |
| **B2** | 3 availability; 4 multi-day PT trial and day log; part 6: Trials today | Needs B1's round statuses (TrialBooked/Running) | 2 | L |
| **B3** | 5 fitness form; part 6: Forms pending, Assessments to do | Needs B2's trial days (Form pending) | 1 | M |
| **B4** | 9 policy; 8 PT sessions (staff and MXM side, the 5-minute job); part 6: PT session issues | The policy must exist before sessions | 2 | L |
| **B5** | 7 trainer and client logins, OTP, SMS, the `/t` and `/c` screens | A shared auth part, so it waits for Q2 and Q3. Trainers can use the staff web until then | 1–2 | L |

Each batch is its own branch with its own plan, SQL approved first, and Playwright tests. B4 can be built and tested without B5: the MXM books for the client, and the trainer enters the PIN the client tells them.

## Open questions
1. **Source of truth:** the rules for #140 A–L are only in the mockup's JavaScript, with no text in decisions.md, and part of that work isn't committed. Can the design agent write #140 down and commit it before B1?
2. **Client and trainer sign-in** changes shared auth. Who owns it, and do you approve one-time code sign-in?
3. **SMS provider** for one-time codes and reminders, and whether WhatsApp is needed now.
4. **Versioned policy:** a new table (my suggestion), or a general versioned-settings engine?
5. **PT interest:** rename the `PtQuoteRequests` table, or keep its name?
6. **Who edits No sale reasons:** CEO only?
7. **Trainers:** may they edit their own availability and leave, or only the MXM?
8. **Health fields:** are they also hidden from file logs and from audit rows (sensitive)?
9. **PIN:** stored as a hash with a copy shown to the client, or in plain text (the mockup shows it on the client's Home)?
10. **Trainer pay:** count only, or an amount per session (which would be a new rate setting)?
11. **Gaps in the mockup:** PT sessions have no reschedule, and it doesn't say what happens to an open interest when a quote is made without a trial.
