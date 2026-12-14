# Release 1 final test: tester env on 0c7c14a

**Verdict: GO, if 2 checks are done by hand first.**
- No app bug was found.
- My scripts could not finish 2 checks within 2 tries each:
  - 3e: multi-account up to the limit.
  - 3b: MXM "Book a session" sending a request.
- Please do these 2 by hand (about 10 minutes) before the tag. If they work, it is GO.

## Environment

- **Commit:** `git fetch`, then the tester env was updated to integration **0c7c14a** (merge 638f556).
- **Migrations and settings:** no migration was run. The shared DB schema was not touched. No company setting was changed.
- **Restart:** the tester API, web and tunnel were started again:
  - API health 200.
  - The web and the tunnel answer with the gate page (401 without the gate cookie, as expected).
- **Sidebar label:** "Release 1 · 2026-12-10 · 0c7c14a". The build sets `FL_APP_RELEASE="Release 1"`. See `version-label.png`.
- **Start script:** the `ConnectionStrings__Default` lines are kept.
- **Environment:** the tester API runs as `ASPNETCORE_ENVIRONMENT=Test`. This means:
  - Multi-account is **on**, with a limit of **20** (`/api/v1/auth/accounts` → `enabled: true, maxAccounts: 20`).
  - The client demo login is **on**, which is allowed in Test.
- **Overnight drop:** the tunnel went down overnight because the start task stopped. This was not an app fault, and it was restarted.

## Summary

| Part | Pass | Fail | Notes |
|---|---|---|---|
| Full test set (all scripts, including the 25 cases re-run from last round): 209 cases, 19 skipped because they change company settings | 171 | 20 | **No app bug.** 14 are scripts that still expect behaviour Release 1 changed on purpose. 3 are old copies of cases that pass in their new versions. 1 was a one-off (passed on re-run). 2 can't be checked (same as before). Details below |
| Release 1 checks 3a–3h | 14 | 0 | 2 not finished by script: 3e (the full multi-account flow) and 3b (Book a session, send). Details below |
| Data check (screen vs API vs DB) | 4 areas | 0 | All numbers match. One question: Today "Due today" leaves out client follow-ups |
| Drop back to sign-in | none | | 15 min in two tabs plus the full run: no drop |

## 3. Release 1 checks

| # | Check | Result | What was seen | Screenshot |
|---|---|---|---|---|
| a | 1280 px: same sidebar layout for every role | PASS | Trainer (Rahul Yadav), MXM (Kavita Rao), SE (Neha Verma), CM (Priya Sharma), CEO, and the client portal: all show the 240 px sidebar and no bottom tabs | `sc-1280-*.png` |
| a | Below 768 px: Trainer and Client get phone screens | PASS | At 390 px, Trainer and Client have no sidebar and show bottom tabs. For reference, an SE at 390 gets a hidden sidebar and no bottom tabs | `sc-390-trainer.png`, `sc-390-client.png`, `sc-390-se.png` |
| a | Resizing switches live, with no reload | PASS | Trainer and Client: 1280 (sidebar) → 600 (bottom tabs) → 1280 (sidebar). A marker set in the page was still there afterwards, so the page did not reload | `sc-live-*.png` |
| b | MXM has no "My sessions" | PASS | Kavita's menu: Today, Trainer sessions, Clients, PT clients | `sc-1280-Kavita.png` |
| b | Trainer sessions → pick a trainer → Past / Today / Upcoming | PASS | The picker lists 2 trainers, both CScheme. For Rahul: Past 3, Today 1, Upcoming 3. Each tab matches the API and the DB | `mxm-ts-past.png`, `mxm-ts-today.png`, `mxm-ts-upcoming.png` |
| b | Another branch's trainer is not allowed | PASS | Aakash Sangwan and Ajay Rathore: `GET /pt-sessions/trainer-sessions` → **403** "You can't view this trainer's sessions." Only CScheme trainers are in the picker | |
| b | "Book a session" works | **NOT FINISHED (script, 2 tries)** | The dialog opens, a client can be chosen, and Next goes to "Ask PT session · <client>" with Date and Free trainer slots. On the first client tried, the trainer had "No free slots" for the date. On my 2nd try the script could not find the client by client number in the Client list. **Please check by hand: pick a client of a trainer who has free slots, then send the request** | `fail-mxm-book.png` |
| c | Trainer edits his own slots and leave | PASS | Rahul ticked a Sunday slot and added a leave day, then "Availability saved". Slots 83 → 82, and the leave was stored. I then put it back, and the audit log shows the changes were made by Rahul himself. Note: a save writes all leave rows again (delete + create) | `roster-trainer-saved.png` |
| c | MXM / CM / RM / CEO see "View only" | PASS | Kavita Rao (MXM), Priya Sharma (CM), Manoj Dalal (RM) and CEO all see "View only. <trainer> sets these slots and leave days." None of them has a Save button | `roster-Kavita.png`, `roster-Priya.png`, `roster-Manoj.png`, `roster-CEO.png` |
| d | Sign out → F5 → stays signed out | PASS | Arjun Mehta: Sign out → /login. F5 stays on /login, and opening / also goes to /login | `signout-f5.png` |
| e | Multi-account up to the limit, switch, "Max N accounts" message, wide one-line menu | **NOT FINISHED (script, 2 tries)** | The avatar menu shows "Add another account", Change password, Settings and Sign out. "Add another account" opens the sign-in page with the current account listed ("Use ATFAdmin") and "Sign out of all accounts". My script's wait after that step timed out twice, so adding 20 accounts, switching, the Max message and the menu width were **not checked. Please check by hand** | |
| f | 15 min in two tabs: no random sign-out | PASS | Priya Sharma, two tabs of one sign-in: 41 page opens in 15 min (Today, Leads, Clients, Follow-ups, PT clients, Collections, Availability), with no drop to sign-in. No drop happened anywhere else in the run either | `two-tabs-A.png`, `two-tabs-B.png` |
| g | Key fob line on a client profile | PASS | CL-1007: "Key fob KF-MN01-50", and Next step does not show "Key fob pending". A new paid client with no fob shows "Key fob pending" under NEXT STEP, without the old "Assign comes with fob stock" text | `keyfob-assigned.png`, `keyfob-pending.png` |
| g | Version label shows Release 1 + commit | PASS | "Release 1 · 2026-12-10 · 0c7c14a" | `version-label.png` |
| h | Client login (mobile + code) | PASS, **demo login is ON** for this env (Test) | Mobile + code → client Home. A wrong code → 401 | `client-login.png` |

## 4. Data check (read-only DB queries)

| What | On screen | API | DB | Result |
|---|---|---|---|---|
| Client due: CL-1009 / CL-1007 / CL-1005 | Due ₹1,499 / ₹1,499 / ₹899 | 1499 / 1499 / 899 | open sale balance 1499 / 1499 / 899 | match |
| Client due: CL-1017 / CL-1036 / CL-1110 | Due ₹0 | 0 | 0 | match |
| PT sessions left | CL-1007 "PT left 11 / 12"; CL-1017, CL-1036, CL-1110 "12 / 12" | | CL-1007 has 1 used session; the others have none | match |
| Trainer sessions (Rahul, as MXM) | Past 3, Today 1, Upcoming 3 | 3 / 1 / 3 | 3 / 1 / 3 | match |
| Today, Neha Verma: "Due today" | 28 | 28 (`dueToday`) | **32** open follow-ups due today assigned to Neha | **question** (below) |

**Question: Today › "Due today" counts lead follow-ups only.**
- Neha has 32 open follow-ups due today. 28 are on leads and 4 are on clients.
- The Today card shows 28, while Follow-ups › Today shows 32.
- The 4 client follow-ups are not in any Today section.
- If Today should list client follow-ups too, this is a gap. If not, no change is needed.

## 2. Full test set: the 20 fails

| Cases | Why | Type |
|---|---|---|
| lf-switch-header | Expects the multi-account switch off. Release 1 turns it on | Script (changed on purpose) |
| footer-version | Expects "v<version> · <commit>". The label is now "Release 1 · 2026-12-10 · 0c7c14a" | Script (changed on purpose) |
| pa-avail, pa-overlap | The CEO edits a trainer's slots. Now only the trainer edits, and others see "View only" (check 3c passes) | Script (changed on purpose) |
| pa-today, pa-day-log, pa-missed-nosale | Expect the MXM Today in the trainer layout (`[data-trainer-day-trials]`). The role now picks the menu, and the MXM gets the manager Today | Script (changed on purpose) |
| tw-client-768, tw-client-1024, tw-client-1280 | Expect the client portal tabs under the header from 768. The client now gets the sidebar layout from 768 (check 3a passes) | Script (changed on purpose) |
| pt-status | Expects "PT · active" in the Clients row. The row now shows the package name with "Active" | Script (label) |
| kf-return | Expects "₹500 to refund". The fob deposit is ₹1,250, a company setting the tester didn't change. The return, part refund and Pending end state all work | Script |
| pa-moved | Waits for the dialog "Move PT trial day 2". It is now "Move trial day 2 of 3", with Reason, New day and Remark, and it opens fine | Script (title) |
| lf-fob-pending | My r2 check looked for "Next step" but the heading is "NEXT STEP". Check 3g covers it and passes | Script |
| fu-mine, ct-hidden, today-two-leads (r1) | Old copies of cases rewritten in r2, where they pass: "Follow-up" save and the second one refused (`lf-fu-ui`), Email is a `mailto:` link (`email-link`), two quick leads both on Today (`today-two-leads`) | Superseded |
| pq-create | The request was still in the list after the quote, once. **Passed on re-run** | One-off |
| pa-mxm-branch | A trainer can only have one branch | Not checkable (as before) |
| pc-cross-branch | No app way to sell PT at another branch than the client's (question D from last round) | BLOCKED (as before) |

Also passing in the full set: the lastfixes checks from the last round.
- "Follow-up" with no assignee goes to the caller, and a second one gets 400 "You already have an open follow-up here…".
- Finance opening `/people/<id>` for a lead with no payments sees "Not available", the same as for a missing id.
- Today shows two quickly added leads.

## Test data

- All test data uses +91 98765 numbers and "Tm …" names.
- Rahul Yadav's availability was changed and put back: his slots are the same as before, and his "Tm: family function" leave is kept.
- Multi-account: the script stopped before its "Sign out of all accounts" step, so 1–2 browser sessions were left signed in on the server. They expire on their own.
