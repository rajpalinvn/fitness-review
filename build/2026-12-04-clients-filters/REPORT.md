🏗️ BUILD AGENT · fitness-labs · rajpal/stage-6-trials · 849bbba

# Clients page: cards, filters and counts (read-only review)

- **Code:** integration `9e930f0`.
- **Mockup copy:** `design/fitness` (MOCKUP_VERSION 6ae141d).
- **Data:** shared dev DB, company (TenantId) 1, on 2026-12-04, SELECTs only.
- **Settings:** the company has no saved settings, so the defaults apply (Ex-client after 30 days, Re-assess after 30 days).
- **Counted as:** the CEO sees it (scope All, all branches).
- No repo files changed.

## 1. Headline

| Number | Value |
|---|---|
| Clients | **277** |
| Needs attention | **249** |
| …because the key fob is pending | **249** (all of them) |
| …and also a payment is due | 33 |
| FF ID pending | **0** (the FF ID is required at Convert, decisions.md:152 #93) |
| Active / Renewal due / Expired / Ex-client | **277 / 0 / 0 / 0** |
| Never assessed / Trial running / Quote sent / Re-assess due / PT active | **236 / 1 / 1 / 0 / 37** |
| In no PT card | 2 (PT bought but not started: UserId 58, 139) |

**Why 249 of 277 need attention.**
- The only reason is the key fob: these clients have a paid membership but no key fob with status Assigned. I re-checked this myself: 277 clients, 249 without an assigned fob.
- Only 28 clients have one.
- 19 of the 249 had a fob that is now Lost, Returned or Damaged, so they count as pending again.
- Fob stock exists: 143 at CScheme and 40 at Golf Course Road.
- 259 of the 277 clients joined in December 2026, so this is likely seed data that skipped the fob step.
- **The rule works as designed. The data is the problem.**

**Coming soon.** 233 clients have 16–30 days left (the earliest end is 22 Dec). Renewal due is 0 today. From about 7 Dec it starts to fill, and by about 19 Dec all 233 will have moved from Active to Renewal due.

## 2. Cards: rule, code and DB check

The cards come from two places, and both use only the role scope and the branch pick:
- `/api/v1/clients/pipeline` (`ClientsModule.cs:542-559`)
- `/api/v1/clients/assessment-counts` (`ClientPt.cs:105-122`)

The shared SQL pieces in `ClientsModule.cs`:

| Piece | Lines | What it is |
|---|---|---|
| `m` | 371-375 | The membership line with the latest end (not on a cancelled sale) |
| `p` | 377-381 | The PT line with the latest end |
| `le.LastEnd` | 382 | The later of the `m` and `p` end dates |
| `d` | 383-386 | The first sale with a balance due |
| `StatusSql` | 396-400 | See the status rule below |
| `AttentionSql` | 448 | No FF ID, or a balance due, or the fob pending. The card counts only statuses 1–3 (548) |
| `FobPendingSql` | 441-445 | A paid membership on a sale that isn't cancelled, and no key fob with status Assigned |

**Status rule (`StatusSql`):**
- If `LastEnd` is today or later:
  - Renewal due (2), when the membership or PT has 15 days or fewer left, or has ended;
  - otherwise Active (1).
- If `LastEnd` passed less than the Ex-client days ago: Expired (3).
- Otherwise: Ex-client (4).

**PT state (`AssessSql`, `ClientPt.cs:35-43`)**, checked in this order:
1. An open round (status 1–4): Trial running.
2. A round at status 5: Quote sent.
3. PT running today: PT active.
4. The last No sale closed at least the re-assess days ago, or PT ended with no newer round: Re-assess due.
5. No round, no PT, and a membership running today: Never assessed.
6. Anything else: no card.

| Card | Rule | API rule | My SELECT | Match |
|---|---|---|---|---|
| Needs attention | status 1–3 and anything pending (`:448, 548`) | 249 | 249 | yes |
| Active | status 1 | 277 | 277 | yes |
| Renewal due | status 2 | 0 | 0 | yes |
| Expired | status 3 | 0 | 0 | yes |
| Ex-client | status 4 | 0 | 0 | yes |
| Never assessed | PT state 1 and status ≠ 4 (`ClientPt.cs:41, 115`) | 236 | 236 | yes |
| Trial running | PT state 2 | 1 | 1 | yes |
| Quote sent | PT state 3 | 1 | 1 | yes |
| Re-assess due | PT state 4 | 0 | 0 | yes |
| PT active | PT state 5 | 37 | 37 | yes |

**Every count matches its rule. Nothing is miscounted.** The problems are overlaps, gaps and the page design.

### Overlaps

| Overlap | Size | Comment |
|---|---|---|
| Needs attention and Active | 249 | Allowed by design. But it sits in the same row as the stages, and with 90% of clients in it the card tells you little. |
| Status cards with each other | 0 | Good. |
| PT cards and status cards | 275 | Two rows of cards that split the same clients in two different ways. |
| PT cards with each other | 0 | 2 clients are in no PT card. |

### Rule gaps and confusing rules
1. **"Pending issue" (a free item not yet given) is missing.**
   - It is not in the card, the badge or the filter, but the mockup has it (clients README:29, :53, :76; decisions.md:243).
   - The comment at `ClientsModule.cs:29` still says it "comes with free items", but free items now exist.
   - There are 0 pending free items today, so no count changes yet.
2. **FF ID pending is now always 0,** because the FF ID is required at Convert (#93).
3. **The PT cards also count Expired clients** (`ClientPt.cs:115`, `Status <> 4`). The mockup README:108 says active clients only. It makes no difference today.
4. **Re-assess days:**
   - the code default is 30 (`PtSettingKeys.cs:17-19`), which matches decisions.md:1002;
   - the mockup README:108 still says 90.
   - The README is out of date; the code is right.
5. **The cards follow the page's own Branch filter** (`ClientsPage.tsx:82, 98, 102` pass `f.branch`). The mockup README:15 and the comment at `ClientsModule.cs:541` say "the top-bar branch only".
6. **The PT card count and its list can differ.**
   - The list and `/pipeline` include clients from other branches (`cross: true`, `:459, 544`), but `/assessment-counts` does not (`ClientPt.cs:108`).
   - So for a user limited to their branches, a PT card can show a different number from the list it opens.
7. **The Needs attention filter leaves out Ex-clients** (`:484`), but the "attention first" sort applies to every row (`:509`). Low impact.
8. **Pending item searches Active and Renewal due only by default** (`:482`), but the Needs attention card also counts Expired.

## 3. Filters

The SQL is at `ClientsModule.cs:457-539`; the web page is `apps/web/src/pages/clients/ClientsPage.tsx`.

| Filter | Web | SQL | Notes |
|---|---|---|---|
| Status dropdown | `:190-193`, shares `f.status` with the cards | `:482` (empty = 1+2); "attention" uses `:484` | Does exactly what the cards do. |
| Sales rep | `:194`, choices from `/clients/sales-reps` | `:485` `m.SalesRepUserId`, the latest membership line only | The choices (`:565-570`) come from any membership line, including cancelled and older ones. There are 11 choices but 10 real reps, so one returns nothing. The choices also ignore the branch pick. |
| Branch | `:195-197`, and again in More filters `:206-209` | `:481` via `BranchSelection.cs:21-35` | Copied from the header switcher, and overwritten when the header changes (`:80`). |
| Region | hidden, from the top bar (`:83`) | same | Used only when no branch is picked. |
| Owner | `:210-213` | `:486` | Differs from the sales rep for 36 of 277 clients. |
| Pending item | `:214-217` | `:487` | "Payment due" is the same SQL as Balance due. "Pending issue" is missing. |
| Joined from / to | `:218-221` | `:488-489` | Works. |
| Balance due | `:222-224` | `:490` | Duplicates Pending item "Payment due". |
| Search | `:188` | `:491-493`: name, email, client no., FF ID, and the mobile number from 3 digits | Key fob no. is missing (README:71). It likely doesn't strip +91 or a leading 0. Searches Active and Renewal due only, unless a status is picked. |
| PT work (`assess`) | cards `:170-185` | `:483` | Cards only. |
| Has PT | not built | not built | In the mockup README:78. |

## 4. Overlapping filters: what to keep

| Overlap | Keep | Drop or change |
|---|---|---|
| Header switcher, page Branch filter, Branch in More filters | Header switcher | Both page Branch filters. Keep the Branch column for "All branches". |
| Status dropdown and cards | Cards | Status dropdown. Needs attention is not a status. |
| Needs attention, Pending item, Balance due | One **Pending** filter: Any / Key fob / Payment due / Pending issue / FF ID | Balance due checkbox |
| Owner and Sales rep | Owner as the main filter | Move Sales rep into More filters, and fix its choices |
| Status cards and PT cards on one page | Status cards | Move the PT cards to the PT clients page |

## 5. Proposal

### 5a. Clients page (membership only)
- **Cards:**
  - Needs attention, shown apart from the stages, for example as a highlighted chip on the left;
  - Active, Renewal due, Expired, Ex-client.
- **Filters:**
  - Search, including the key fob no.;
  - Owner;
  - Pending;
  - More filters: Sales rep, Joined from and to.
  - Branch comes from the header only.
- **Columns:**
  - Name and mobile, Ends on, Membership with its badge;
  - Balance due, Pending, Owner;
  - Branch (only for All branches), Actions.
  - Drop the PT column. Show a small "PT" tag by the name that links to the PT page.
- **Open question:** Renewal due today counts the membership **or** the PT (`:398`, mockup #27/#31). Should it count the membership only?

### 5b. New "PT clients" page
- **Cards:** Never assessed, Trial running, Quote sent, PT active, PT renewal due or low sessions, On hold, Re-assess due.
- **Columns:**
  - Name and mobile;
  - PT package, Trainer;
  - sessions used / unlocked / left;
  - PT end, Next session;
  - Assessment status, PT balance, Actions.
- **Filters:** Search, Trainer, PT status, Low sessions (left ≤ N), On hold.

**What can be reused:**

| Need | Code |
|---|---|
| Latest PT line, trainer, on hold | the `p` join and `PtColumns`, `ClientsModule.cs:377-381, 402-409` |
| Sessions unlocked, used and usable | `PtSessionsOf` (`:433-438`), `UsedCountsBySaleLineAsync` (`PtSessionsModule.cs:1365`), `SaleMath.SessionsUnlocked` |
| Next session and held sessions | `MyClientsAsync` (`PtSessionsModule.cs:628-693`), but it serves one trainer and running PT only |
| Assessment state and counts | `AssessSql`, `AssessJoins`, `AssessmentCountsAsync`, `AssessmentsToDoAsync` (`ClientPt.cs:35-149`); round data in `Leads/LeadAssessments.cs` |
| Trainer choices | `TrainerTypeService.TrainersAsync` |

**What is missing:**
1. **The list endpoint:** `GET /api/v1/clients/pt` and its counts, built in `ClientService` on `VisibilityAsync` and `MembershipJoins + AssessJoins`. Which permission it needs is an open question.
2. **Next session:** a lookup on `PtSessions`. `IX_PtSessions_SaleLine (TenantId, SaleLineId)` exists; adding Status and Date to it would help later.
3. **Low sessions:** this can't be filtered in SQL, because the used count depends on the session policy version.
   - Work it out in C# (39 PT clients today).
   - Or store a used counter on the line. That is a database change, so it needs your SQL approval and a backup.
4. **Indexes:** likely no new one is needed at this size.
5. **Web:**
   - add `PtClientsPage.tsx` and a menu entry;
   - remove the PT cards from `ClientsPage.tsx:170-185`;
   - point Today's "Assessments to do › View all" (`ClientPt.cs:158`) to the new page.

## 6. Open questions
1. Should Renewal due on Clients use the membership only, and leave PT renewals to the PT page? That changes mockup #27/#31.
2. The 249 seeded clients without a fob: clean them up, or accept them?
3. Who may see the PT clients page: `pt.quote` users only, or trainers too?
4. Removing the Status dropdown and the Branch filter changes the mockup's field table (README:72-74). Update the mockup first.

## Appendix: SELECTs run (no credentials)
Every batch started with `EXEC sp_set_session_context N'IsPlatform', 1;` and ended by setting it back to NULL.

**Single queries**
- **Settings:** `SELECT * FROM dbo.TenantSettings WHERE TenantId=1 AND [Key] IN ('exClientAfterDays','reassessAfterDays')` returned 0 rows.
- **FF ID:** `SELECT COUNT(*), SUM(CASE WHEN FfId IS NULL THEN 1 ELSE 0 END) FROM dbo.Customers WHERE TenantId=1 AND IsClient=1` returned 277 and 0.
- **Key fobs by status:** `SELECT Status, COUNT(*) FROM dbo.KeyFobs WHERE TenantId=1 GROUP BY Status` returned 1:183, 2:28, 3:4, 4:15, 5:4.
- **Clients with no assigned fob:** `SELECT COUNT(*), SUM(CASE WHEN f.PersonUserId IS NULL THEN 1 ELSE 0 END) FROM Customers c LEFT JOIN (SELECT DISTINCT TenantId, PersonUserId FROM KeyFobs WHERE Status=2) f ON ... WHERE c.TenantId=1 AND c.IsClient=1` returned 277 and 249.

**The copied API rules (`#x`)**
- `#x` is a copy of the API's MembershipJoins, AssessJoins, StatusSql, AttentionSql, FobPendingSql and AssessSql.
- It ran with `@Today='2026-12-04'`, `@ExDays=30` and `@ReassessDays=30`, and saved the rows with `SELECT * INTO #x`.
- Breakdowns on `#x`:
  - **By status:** status 1 had 277 clients; 249 need attention, 0 FF ID, 33 payment, 249 fob.
  - **By FF ID, payment and fob together:** 0-0-1: 216; 0-1-1: 33; 0-0-0: 28.
  - **PT state (status ≠ 4):** 0:2, 1:236, 2:1, 3:1, 5:37.
  - **Membership end dates:** from 2026-12-22 to 2027-11-29.
  - **Clients with a PT line:** 39.
  - **Days left:** 16–30: 233; more than 30: 44.
  - **CScheme branch:** 254 clients, 231 fob pending, 26 payment due.
  - **Category:** Membership 253, Premium PT 24.
  - **Joined:** 18 in November, 259 in December.
  - **Owner is the same as the sales rep:** 241.

**Other checks**
- Pending free items: 0.
- Fob pending but had a fob before: 19.
- Fobs in stock: CScheme 143, Golf Course 40.
- Clients with PT state 0: UserId 58 and 139.
- Reps on any membership line: 11; on the current line: 10.
- Clients with more than one membership line: 18.
- Running trials: 1.
- Assessments by status: 1:21, 2:5, 4:3, 5:16, 6:7, 7:8.
- PtSessions rows: 4.
- Indexes read from `sys.indexes` and `sys.index_columns` for Sales, SaleLines and PtSessions.
