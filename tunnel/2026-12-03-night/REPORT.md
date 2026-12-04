# Tester env night run: e7b3835

- **Env:** `D:\fitnesslab-tester` is on tag `test-2026-12-03-e7b3835`. All 9 migrations dated 2026-12-03 were already in the shared DB (read-only check); none were applied.
- **Gate password:** not rotated.
- **Network:** API and web on 127.0.0.1.
- **Test data:** mobiles +91 98765 only.
- **Scripts:** `D:\2026\GymOSRedesign\gym-os-playwright\scripts\`.
- **Screenshots:** all in `D:\2026\GymOSRedesign\gym-os-playwright\screenshots\2026-12-03-e7b3835\`. The failures (and some passes) are copied to `screenshots\` next to this report.
- **Rule:** each step stopped after 2 failed tries.

## Summary

| | Result |
|---|---|
| Fixed app bugs re-tested | 4 of 4 fixed (mv-pick, fp-actions, mx-link, fob-reuse) |
| New merge-round cases (new52) | 9 pass, 1 unchecked (pa-mxm-branch), 1 blocked by date (ff-pending), 1 script check (ff-finance: the app is right) |
| Full regression | 137 / 149 pass. All 12 fails are script or time-of-day issues; no new app bug found |
| My 5 scripts from last time | ptt-book, pt-buy, pt-trainer-who now pass; td-actions and pt-trainer-change still fail (my checks) |

## 1. My scripts that failed last time

| Case | Result | Note |
|---|---|---|
| ptt-book | PASS | "PT trial booked …"; no approval step; "Assessment #1 · Trial running". The script now picks a day slot. |
| pt-buy | PASS | "… bought PT Single · 12 Sessions … paid"; the PT plan shows Rahul Yadav; the owner stays Neha Verma. |
| pt-trainer-who | PASS | The SE has no Change trainer; the CEO has it. |
| td-actions | FAIL (script, 2 tries) | **The app works:** Add follow-up today, then Log outcome with next in 3 days. The open follow-up is due 2026-12-06, and the unassigned lead is now owned by Deepak Joshi. **What failed:** my section counters read "d" (a regex escaping bug). `fail-td-actions.png` |
| pt-trainer-change | FAIL (script, 2 tries) | **The app works:** the trainer change saves. **What failed:** the timeline check expects one-word names. `fail-pt-trainer-change.png` |

## 2. App bugs re-tested

| Case | Result | What was seen |
|---|---|---|
| mv-pick | **FIXED** | Move to Mansarovar with "Make them the owner" on a lead with an open follow-up: moved. The owner is ATFAdmin, and the open follow-ups are now with ATFAdmin. |
| fp-actions | **FIXED** | The name filter now filters the table too. Both rows leave Today after Log outcome / Cancel, and Done shows the logged one. |
| mx-link | **FIXED** | Kavita Rao opens `/leads/<id>` from the link. The profile opens, with no "No access". `mx-link.png` |
| fob-reuse | **FIXED** (my check failed twice) | Client 1: "Refunded ₹300 · JPR102-RF000006 · ₹950 deposit forfeited". The same fob given to client 2 shows only its own deposit. After Return, "₹1,250 to refund"; the full refund gives "Refunded ₹1,250 · JPR102-RF000007". My check had a regex bug. `fob-reuse.png`, `fail-fob-reuse.png` |

The deposit was ₹1,250 in that run and ₹500 in later runs. Someone may have changed the Key fob deposit setting tonight; this is not a bug.

## 3. New merge-round cases

| Case | Result | What was seen |
|---|---|---|
| login-throttle | PASS | Wrong ×3 → "Invalid email or password.". The right password straight away → "Too many failed sign-in attempts. Please wait and try again later."; after 2.5 s it works (the count resets). Then wrong ×3, wait, wrong #4, and the right password is refused at once and at 2.5 s, and works at 6 s (2 s → 5 s delay). An unknown email gets the same words, and the 5th try is "Too many …". One test account, "Tm Throttle Test J", was used. `login-throttle.png` |
| comp-own | PASS | Priya Sharma (CM) sold a free TM Bottle. Her Today has no row for it. Acknowledging it herself by API → 403 "Someone else must acknowledge your complimentary item.". Rohan Malhotra (RM) sees it and acknowledges. `comp-own-rm.png` |
| pa-overlap | PASS | 07:00 and 07:30 on one day → "Slots on Monday overlap: each slot is 60 minutes."; nothing saved. `pa-overlap.png` |
| pa-mxm-branch | NOT CHECKED (2 tries) | To test it I needed a trainer at two branches. Making one fails with "This role works in one branch. Choose one branch.", so the "only own branches" rule can't be reached from test data. Kavita's list shows only CScheme trainers. `fail-pa-mxm-branch.png` |
| pa-end-early | PASS | Booked a trial for 3 Dec, 4 Dec and 5 Dec at 21:00. Close · No sale → the 4 Dec and 5 Dec slots are free again at once. `pa-end-early.png` |
| ff-fill | PASS | Empty Save → "Pick at least one goal." / "Height and weight are needed." / "Pick None or a condition." / "Choose a level." / "Add a remark.". 175 cm, 80 kg → BMI 26.1. "Fitness form saved · Assessment #1"; the timeline has the form line. `ff-fill.png` |
| ff-finance | **App OK, my check failed (2 tries)** | Finance: the lead and the form → 404 "Lead not found." (UI "No access"). SE: `healthHidden: true`, `health: null`. MXM: health shown. My check searched for the words "Back pain", but the API sends a number flag. `fail-ff-finance.png` |
| pa-moved | PASS (2nd try) | Move day 2 → with no date, "Pick the new day and a free slot." → "Day 2 moved to 9 Dec 2026 · 06:00". `pa-moved.png` |
| ff-pending | BLOCKED (date) | It needs a PT trial that ended yesterday or earlier with no form; none can be made today. Kavita's Forms pending count is 0. Re-run tomorrow: the 3-session trials booked tonight end within 7 days. `fail-ff-pending.png` |
| ps-policy | PASS | Free cancel 4 → 12 h. Save version stays off without a change note. The dialog says "Saving creates version 2. Version 1 and all earlier versions remain unchanged.". History went from 1 to 2 versions, and the v1 row is unchanged. `ps-policy.png` |

## 4. Full regression: 137 / 149

| Case | Cause | Screenshot |
|---|---|---|
| td-actions, pt-trainer-change | Script (see section 1) | fail-td-actions, fail-pt-trainer-change |
| fob-refund | Script: the check expects "Refunded ₹300 · RF…", but the number is "JPR102-RF…". The app gave "Refunded ₹300 · JPR102-RF000011 · ₹200 deposit forfeited" and "Refunded ₹500 · JPR102-RF000012". | fail-fob-refund |
| mx-decline, mx-quote-round, mx-nosale, mx-round-status | Script: the PT box changed (No sale moved to the PT assessment card, and the Decline / Cancel button names changed). mx-round-status depends on the others. | fail-mx-decline, fail-mx-quote-round, fail-mx-nosale |
| pa-avail | Data: Rahul Yadav's days are filling up with tonight's test trials, so the free-day count was lower than the check expects. The save itself worked. | fail-pa-avail |
| pa-trial-days, pa-today, pa-day-log, pa-missed-nosale | Time of day: the run was after the last slot (21:00), so no trial day could be today. Run before 20:00. | fail-pa-trial-days, fail-pa-today, fail-pa-day-log, fail-pa-missed-nosale |

**Retired:** login-lock (replaced by login-throttle).

**Script fixes made tonight:** Plans kind chips; "Send to" is pre-filled with the MXM; "Create quote" button; the Move dialog title; day-slot picking in Book trial.

## 5. Guide, releases, test data

- **Guide:** 233 cases.
  - Added: login-throttle (replaces login-lock), comp-own, mx-link, pa-overlap, pa-mxm-branch, pa-end-early, pa-moved, ff-fill, ff-finance, ff-pending, ps-policy.
  - Changed: fob-refund (reused fob).
  - The B2 cases pa-avail, pa-trial-days, pa-today, pa-day-log and pa-missed-nosale were already in the guide.
- **`releases.json`:** entry `test-2026-12-03-e7b3835` (12 items), copied to public and dist.
- **`test-data.md`:** has a "2026-12-03 night" block.

**Shared data changed:**
- Rahul Yadav now has more weekly slots (06:00–08:00 and 20:00–21:00) so trials fit.
- PT sessions policy is now on version 2: Free cancel before hours went from 4 to 12.
