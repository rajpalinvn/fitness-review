# Teammate report: review 3 lows, review 4, timeline data, MXM B1 (2026-12-03)

Merged to integration and pushed as 597fb31; the branch `teammate/review4-mxm-b1` is deleted.

- **.NET:** 479/479. The full run had 477 passed; the 2 failures were tests that still expected the old settings count and the old Today sections. Both tests were updated and pass.
- **Playwright:** 73/73, first run.
- **Migrations:** `20261202140000_TimelineRoles` and `20261202150000_PtInterestNoSale`, applied to the shared DB after a backup.
- **LAN:** restarted. API returns 401 (signed out), web returns 200.

## Per item

| # | Item | Result |
|---|---|---|
| 0 | Merge design/clients-list-v2 (9c551b2) and design/timeline (05a8667) | Done. Both had a styles.css conflict:<br>• clients-list-v2: its clients-list styles replace the v1 block, and the follow-up settings styles are kept;<br>• timeline: kept both sides. |
| 1a | Review 3 lows | See below. |
| 1b | One rule for Lost | Done. See below. |
| 1c | "Used by app" types and review 4 lows | Done. See below. |
| 1d | PT quote creator keeps access | Fixed. The cause was in the web: after Create, the profile closed itself under the old rule. Now it stays open and Cancel works. It closes only after the creator cancels the quote, because that ends the access. The server already allowed this. |
| 1e | Switched-off rows sort last | Done, for both types and outcomes. |
| 1f | Sign-in over 20 s on the local address | Cause found, not fixed: it isn't ours to change. See below. |
| 2 | Timeline data for DESIGN | Done (migration `TimelineRoles`). See below. |
| 3 | MXM B1 | Done (migration `PtInterestNoSale`). See below. |
| 4 | MXM B2 | Not started: there was no time left. |
| 5 | Tests, merge, LAN | Done. |

## 1a. Review 3 lows

| Low | Result |
|---|---|
| L2 | Fixed. A client's Log outcome and Cancel now need only `clients.view`; the follow-up's own rules decide who can act. |
| L5 | Fixed. If the nightly run misses the day a membership starts, it moves the home branch on a later night, up to 7 days late. It doesn't when the branch already moved after that sale. |
| L7 | Fixed. Only a unique-key error counts as "already asked"; any other error stays an error. |
| L9 | Already done. The list says "All branches". |
| L1 | Not fixed. Two clicks at the same moment can still make two open follow-ups. A unique index can't leave out system types, so this needs an app lock. Is the gap acceptable? |
| L3 | No change needed. The model and the migration make the same SQL, and EF shows no pending change. |
| L4 | No change needed. Restarting the API after a migration is enough. |
| L6 | Not fixed. A longer cutoff broke the hourly retry, so I reverted it. A proper fix needs a heartbeat on the run. |
| L8 | Question for you. People lookup shows lead and client cards to `leads.view` / `clients.view` holders across branches when cross-branch search is on. Is that by design? |

## 1b. One rule for Lost

- **Who may mark Lost:** the owner, or a manager whose `leads.markLost` covers the lead. The web uses the same rule (`lead.can.markLost`).
- **A helper** (someone else working on the lead) can't mark it Lost. Their outcome is saved and the owner is told.
- **Next follow-up:** a helper may add one, and it is assigned to the helper. The box is unticked by default.
- **SE grid:** "Mark lost" is set to Own in the shared DB for the SE role in both companies.

## 1c. "Used by app" types and review 4 lows

- **"Used by app" types:** Call and Visit, plus Trial ended and Payment expected. They can only be renamed: icon, channel, where used, and on/off are locked. The list shows a "Used by app" badge.
- **Review 4 lows:**
  - L1 is fixed: a type that is an outcome's default next type can't be switched off.
  - L2 needed no change: a duplicate name already returns 409 everywhere.
  - L3 is left as is: a stale reorder only changes the order.
  - L4 is left as is: the cache limit across instances is the same as the existing cache pattern.

## 1f. Slow sign-in on the local address

- **Cause:** another project's Vite (`D:\2026\CallRecorderAppFitnessLabs`, since 27 Nov) listens on the IPv6 address of port 5174. "localhost:5174" can reach that app first.
- **Not the server:** our sign-in API took under 0.7 s in every log entry.
- **Fix:** stop that app or move it to another port, or open our web by the LAN address or 127.0.0.1.

## 2. Timeline data for DESIGN

- **Roles stored:**
  - each timeline event stores the actor's role (`ByRoleId`);
  - each follow-up stores the role of who made it (`CreatedByRoleId`) and who closed it (`ClosedByRoleId`).
  - Old rows got each person's current role.
- **Outcome note:** a follow-up's outcome note is now a separate field, `OutcomeNote`; `Note` is the plan note. Older rows keep "plan · outcome" in `Note`. The Follow-ups page still shows both.
- **Timeline API now sends:**
  - `byRoleShort` on each event;
  - on each follow-up: `createdByRoleShort`, `closedByRoleShort`, `closedByUserId`, `createdByUserId`, `outcomeNote`, `outcomeGroup` and `outcomeEffect`.
- **One event per system close:** event 33 is written once each time the system closes follow-ups: "System closed N follow-ups · because …".
- **Wording:** event 34 is "PT interest declined", and event 15 now reads "sent PT interest".

## 3. MXM B1

- **Round statuses:** Trial booked, Trial running, Form pending, Assessed, Quote sent, Converted, No sale.
  - The trial phase is saved once and shown from the trial's dates. The API sends `shownStatus`.
  - Assessed comes with the fitness form in B3.
- **Starting a round:**
  - a round can start from a quote without a trial;
  - a trial booked later joins that round.
- **Nightly No sale:** the system closes a round as No sale, with its own reason, when:
  - the trial ended more than `noQuoteAfterTrialDays` days ago (new setting, default 2, range 1–14) with no quote;
  - the trial was cancelled;
  - the quote expired;
  - the quote was cancelled and its valid-till has passed.
- **No sale reasons:**
  - a company list, as in the mockup: the 8 reasons staff pick, plus 4 the app uses ("Used by app", can't be switched off);
  - Settings › No sale reasons (menu 29): RM, CM and MXM view it; the CEO edits it;
  - "Other" needs a remark;
  - closing a round as No sale cancels its open quotes.
- **PT interest** (same table as before, `PtQuoteRequests`; the UI says PT interest):
  - the sender picks how it came up, who it goes to, a preferred time, and writes a remark;
  - one open per person, and none while a round is open;
  - booking a trial marks it Done ("Trial booked"), and so does making a quote ("Quote made");
  - the MXM can Decline it with a reason; the sender is told.
- **MXM Today:**
  - PT interest: sent to me or open in my branches, marked Today, Yesterday or Waiting N days;
  - Ready to quote: the trial is over and there is no quote yet;
  - Quotes expiring: valid for 2 days or less;
  - Assessments to do now uses the new re-assess rule.
- **Re-assess due:**
  - `reassessAfterDays` (default 30) after a No sale;
  - or right away when the PT ended and wasn't renewed.
  - The lowest allowed value is now 7; stored values below 7 were raised to 7.
- **Not in B1:**
  - PT interest on clients: the client profile still makes quotes directly;
  - the fitness form, which would set Assessed (B3).

## Shared DB

- **Backup:** `FitnessLabs_Dev_before_timeline_mxm_b1_20261203.bak` (COPY_ONLY, CHECKSUM, INIT; 3370 pages).
- **Applied:** `20261202140000_TimelineRoles` and `20261202150000_PtInterestNoSale`, with `dotnet ef database update`.
- **Check after applying:**
  - events and follow-ups with no role: 0;
  - 24 No sale reasons (12 per company);
  - 12 grants on menu 29;
  - 0 assessments with a bad status;
  - SE has `leads.markLost` in both companies.
- **SQL:** `migrations.sql` in this folder, the full applied script. It:
  - adds the role columns, then fills them with `TR_PersonEvents_AppendOnly` switched off only during the fill;
  - adds the `NoSaleReasons` table with row-level security;
  - maps old assessment statuses: 2 → 5, 3 → 6, 4 → 7;
  - makes `PtTrialId` nullable;
  - adds the PT interest columns;
  - adds menu 29 and its grants;
  - raises `reassessAfterDays` values below 7 to 7.
  - All writes run with the session context set to `IsPlatform`.

## Tests

- **New .NET tests:** `ReviewFourMxmTests` (4):
  - the Lost rule and a helper's own next follow-up, plus the timeline roles, outcome note and system-close event;
  - "Used by app" types, the default-next guard and switched-off rows last;
  - PT interest decline, a quote-only round and Quotes expiring;
  - the No sale reasons list, Ready to quote, and the nightly "No quote after trial".
- **Updated .NET tests:** `AssessmentTests`, `PtQuoteTests`, `BuyPtTests`, `TodayTests`, `SettingsStoreTests`.
- **Playwright:**
  - new `review4-mxm.spec.ts`;
  - `pt-quotes` updated for the PT interest dialog and the profile staying open after Create.
