# Tester env pre-release check: 1cf0bf5

- **Env:** `D:\fitnesslab-tester` is on tag `test-2026-12-04-1cf0bf5`. It was restarted on 7 Dec after it stopped over the weekend. `ClientAuth__DummyLoginEnabled=true` and the Test environment are on.
- **Migrations:** none were applied by me.
- **Gate password:** not rotated.
- **Network:** API and web on 127.0.0.1.
- **Test data:** mobiles +91 98765 only. Names end in " U" (Friday) or " V" (Monday).
- **Company settings:** none changed. The 19 regression cases that change settings are still skipped.
- **Local env changes (not app code):**
  - The start script sets `Storage__PrivateRoot` to `D:\fitnesslab-tester\private-uploads`, so bug-report screenshots don't go to `C:\FitnessLabs`.
  - The web build sets `FL_APP_VERSION` and `FL_APP_COMMIT`, so the footer shows the tester version.
- **Screenshots:** all in `D:\2026\GymOSRedesign\gym-os-playwright\screenshots\2026-12-04-1cf0bf5\`. The main ones are copied to `screenshots\` next to this report.
- **Rule:** each step stopped after 2 failed tries.

## Blocker: the shared DB no longer matches integration

From **Fri 4 Dec 18:17** the shared DB changed under the tester env:

- `20261204150000_SecurityFixesReview9` was rolled back, so the table `GstRateChanges` no longer exists.
- `20261204123904_PerformanceIndexes` was applied. That migration exists only on branch `helium/performance`, not on integration.

Since then, every API call that reads GST rates returns 500 with `SqlException: Invalid object name 'GstRateChanges'.`

- **Affected:** Packages, Items, and the Convert to client context, so every sale, key fob, bill and PT trial.
- **Still true on Mon 7 Dec:** the current integration head (bc9e8f6) also has `SecurityFixesReview9`, so updating the tester env would not help.
- **Fix needed (developer):** bring the shared DB back to integration's migrations, i.e. re-apply `SecurityFixesReview9`, and decide what to do with `PerformanceIndexes`. I did not touch the DB.

Because of this, the regression results after 18:17 don't count. I'll re-run them once the DB is fixed.

## Summary

| | Result |
|---|---|
| New cases for 1cf0bf5 | 8 of 9 PASS (they ran before 18:17). ps-pin-lock is not checked yet: script issue, stopped after 2 tries |
| Regression before the DB change (18:00–18:17) | 91 of 91 PASS. lo-yesno and lo-reschedule needed a 2nd try because of sign-in waits (script) |
| Regression after the DB change | 54 run, 12 pass. **Not valid:** almost every fail is the 500 above. To be re-run |
| App bugs found | **None in the 1cf0bf5 code.** The blocker is the shared DB's state |

## 1. New cases for 1cf0bf5

| Case | Result | What was seen |
|---|---|---|
| cp-signin | PASS | At 390 px, a wrong code → "Invalid mobile number or code." The right code (from config, not shown here) opens /client with tabs Home · Book · My sessions and "Tm Leela Nair H … CL-1152 · CScheme". Reload stays on /client. No sideways scroll. `cp-signin.png`, `cp-signin-wrong.png` |
| cp-home-book | PASS | Home shows "Next session". Book on 6 Dec lists 2 free slots of Rahul Yadav, and "Ask for this session" stays off until a slot is picked. 4:00 pm → "Asked your trainer · you'll see it when accepted". Home shows "Waiting for the trainer Sun, 6 Dec · 4:00 pm · Rahul Yadav", and My sessions shows it under Upcoming as Requested. The trainer then declined it to free the slot. `cp-book.png`, `cp-my-sessions.png` |
| ps-ask-accept-pin | PASS | Trainer (Rahul Yadav, PT sessions › My PT clients › Ask) → "Session requested for Tm Leela Nair H on 6 Dec 2026 at 4:00 pm". The client's Home shows "Rahul Yadav asks: PT session Sun, 6 Dec · 4:00 pm"; Accept → "Session booked", and My sessions shows a 4-digit PIN. The trainer enters the PIN and clicks Mark done → row "Done". The client then sees Done and the PIN is gone. `ps-client-pin.png`, `ps-trainer-done.png` |
| ps-pin-lock | NOT CHECKED (script) | 1st try: Mohit Saini has no weekly slots, so no session could be asked. 2nd try (with Rahul Yadav): the script picked a client whose PT starts 24 Dec → "Pick a day within the PT validity (24 Dec 2026 – 23 Mar 2027)." That is a correct app message and a script mistake. Stopped after 2 tries. To be re-run with a client whose PT has started. `fail-ps-pin-lock.png` |
| cd-drawer | PASS | Collections › Cash drawer: Opening cash, Cash in, Cash out (refunds), Expected closing. 7 day rows, each with opening + in − out = expected. Trainer 403, SE 403 |
| cd-close-day | PASS | Vaishali Nagar, today (4 Dec):<br>• Counted ≠ expected with no reason → "Enter a reason when counted cash differs from expected closing."<br>• Counted = expected → "Match", the day closes, row "Day closed".<br>• Close again → 409 "Cash drawer for Vaishali Nagar on 4 Dec 2026 is already closed."<br>• Yesterday → 409 "A later day is already closed for this branch."<br>• Tomorrow → 400 "You can't close a future day."<br>• SE → 403 "You don't have permission to close this branch's cash drawer."<br>`cd-close-day.png` |
| gst-rate-date | PASS | Done on a new tester item, "TM GST Date U" (switched off afterwards); no real item was changed.<br>• 18% → 5% from yesterday → 400 "A GST rate change can't start in the past."<br>• From 7 Dec → the row shows "18%" plus "5% from 7 Dec 2026", and today's rate stays 18%.<br>• History: "18% → 5% · 7 Dec 2026 · ATFAdmin · 4 Dec 2026".<br>`gst-rate-date.png` |
| bug-report | PASS (2nd try; my script clicked the wrong Close) | Neha Verma › Report a bug:<br>• Empty → "Write what went wrong."<br>• Text + PNG → "Thanks, your report was sent."<br>• The SuperAdmin list has it, with Neha Verma · Sales Executive · app "test-2026-12-04-1cf0bf5 · 1cf0bf5" · page "/". The screenshot opens (200) and is saved in the tester's private-uploads.<br>• CEO list → 403 (platform-only menu).<br>`bug-report.png` |
| footer-version | PASS | Sidebar footer "vtest-2026-12-04-1cf0bf5 · 1cf0bf5 · Build 2026-12-04"; `/api/health` 200. `footer-version.png` |

## 2. Full regression

- **Before the DB change, 18:00–18:17 (91 cases):** regA 35/35, regB, regC and new46 all pass; new48 passes after the 2nd try of lo-yesno and lo-reschedule.
- **After the DB change, 18:17 onwards (54 cases):** 12 pass: na-fob-pending, pl-tabs, pl-pt-only, pl-pt-past-next, tl-look, tl-chips, tl-role, tl-pinned, mx-interest, pf-nav, mx-link, cl-sticky. Failures:

| Failures | Cause | Type |
|---|---|---|
| it-view, it-stock-in, it-fob-range, kf-assign, kf-return, kf-lost, kf-replace, bi-fob-convert, fob-refund, fob-comp-ack, fob-sellhere, fob-one, fob-reuse, comp-own, mx-interest-client, pf-owner-role, lo-next-helper, ui-dropdown-groups, pa-trial-days, pa-today, pa-day-log, pa-missed-nosale, pa-end-early, ff-fill, ff-finance, pa-moved, col-report | Packages / Items / Convert return 500 (`GstRateChanges` missing). Example screenshots: `fail-it-view.png`, `fail-bi-fob-convert.png`, `fail-kf-assign.png`, `fail-pa-trial-days.png` | Shared DB |
| td-quote-viewall, mx-decline, mx-quote-round, mx-nosale, mx-round-status, mx-today | Quote requests need a converted client with a package, so they fail for the same reason | Shared DB (follows from the above) |
| pa-avail, pa-overlap | The trainer availability card was not found. To re-check after the DB fix; no conclusion now | To re-check |
| cl-login, gst-bill, col-access | `api login …: 429`. 1cf0bf5 changed the sign-in limit to 50 per IP per **15 minutes** (it was per minute). My scripts wait about 1 minute and retry, which is not enough. I'll change the scripts | Script |
| login-throttle | Expects the old per-minute limit (a right password right after 3 wrong ones). Needs updating to the new rule | Script |
| pa-mxm-branch | A trainer can only have one branch; can't be reached (same as last run) | Not checkable |
| ff-pending, cl-renew-lines | Date-dependent (same as last run). cl-renew-lines can be re-run now (7 Dec) | Date |

## 3. Notes for the developer

1. **The shared DB** (see Blocker). It blocks most of the app on the tester env, and on any env that uses this DB with integration code.
2. **Sign-in limit behind the tunnel:** testers reach the tester env through the dev tunnel, so every tester signs in from the same connection IP. With 50 sign-ins per IP per 15 minutes, a busy test session could lock all testers out together. Not a production problem if IIS sees real client IPs; please confirm.
3. **PIN on a client's own request:** on 1cf0bf5 the client's My sessions showed the PIN on a session the client had asked for (still Requested, not yet accepted by the trainer). Integration commit 9e930f0 ("PIN and Mark done only for Booked; Requested shows Waiting for client") looks like it changes this; I'll check it on the next update.
4. **Close day is permanent:** there is no way to reopen a day. Vaishali Nagar's 4 Dec is now closed on the shared DB (test data), and no earlier day can be closed for that branch.

## Shared data changed

- **Clients and sessions:** Tm Leela Nair H (CL-1152) has one Done PT session with Rahul Yadav on 6 Dec 4:00 pm. A client-asked session on the same slot was declined by the trainer.
- **Cash drawer:** Vaishali Nagar closed for 4 Dec (counted = expected).
- **Items:** "TM GST Date U" added, given a future GST change (5% from 7 Dec), then switched off.
- **Bug reports:** one bug report, "Tm: tester check of Report a bug U, please ignore".
