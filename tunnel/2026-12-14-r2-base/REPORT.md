# Tester env on 8bab5cb: script update + full run

**Result: 195 of 202 pass. No app bug found.**

- 2 fails are my script: the trial "Log" dialog was renamed. The script is fixed now, but it was not run again because both tries were used.
- 5 fails cannot be checked on this data, or my script could not finish them. All 5 were the same last round.

## 1. Tester env

- The tester env runs integration **8bab5cb**, with tag `test-2026-12-14-8bab5cb`.
- The API and web are up on LAN and on the tunnel. `/api/health` returns 200.
- The sidebar shows **"Release 1.1 · 2026-12-14 · 8bab5cb"**.
- I ran no migration. The shared DB's last migration was already `20261209120000_PerformanceIndexes` (read-only check).
- I changed no company settings. All data I added is tester data (`Tm …`, +91 98765 numbers).
- The "What's new" notes have a 8bab5cb entry: Release 1.1 time zones, "PT trial" wording, and faster lists.

## 2. Script updates

Backups are saved as `*.bak-0c7.mjs` in `gym-os-playwright\scripts\`.

### The 14 cases that failed because of intended Release 1 changes

| Case | Release 1 change | Script now checks | Result |
|---|---|---|---|
| lf-switch-header | Multi-account is on | `enabled: true`, max 20 (Test env) | PASS |
| footer-version | New version label | `Release <n> · <date> · <commit>` | PASS |
| pa-avail | Only the trainer edits the roster | Rahul edits his own slots and leave | PASS |
| pa-overlap | Only the trainer edits the roster | Mohit edits his own: "Slots on Monday overlap: each slot is 60 minutes." | PASS |
| pa-today | MXM gets the manager Today | Trial day row on the profile (the trial is now tomorrow) | PASS |
| pa-day-log | MXM gets the manager Today | Books its own 1-day trial today, then logs it from Today | FAIL (script, see below) |
| pa-missed-nosale | MXM gets the manager Today | Same as pa-day-log | FAIL (script, see below) |
| tw-client-768 / 1024 / 1280 | Client gets the sidebar from 768 px | Sidebar shown, no bottom tabs (390 px still gets the phone screen) | PASS ×3 |
| pt-status | Renamed labels | List row "… 36 Sessions Active" | PASS |
| kf-return | Key fob deposit is ₹1,250 | Reads the deposit from the line instead of expecting ₹500 | PASS |
| pa-moved | Move dialog renamed | "Move trial day 2 of 3" and "Move day" button | PASS |
| lf-fob-pending | Renamed labels | "NEXT STEP" heading matched case-insensitively | PASS |

### "Assessment" → "PT trial" wording

- ptt-book now expects "PT trial #1 · Trial running".
- pa-missed-nosale now expects "PT trial #1 · No sale".
- as-mxm now expects the manager Today's "Trials today".
- All three pass, except pa-missed-nosale, which is one of the two script fails.

### Duplicates removed

`fu-mine`, `ct-hidden` and `today-two-leads` are removed from `r1.mjs`. Their `r2.mjs` versions cover the same checks, and they pass.

### PT booking at a fixed time

- `ptt-book` and `pa-trial-days` now book **tomorrow or later at 7:00 am**, so the time of day no longer matters.
- If 7:00 am is taken, they use the first free slot. On 15 Dec it booked 6:00 am this way.
- Logging a trial needs a day that is today. The app shows no "Log" button for a future day.
  - So pa-day-log and pa-missed-nosale book today's last free slot.
  - After about 7 pm, when Rahul has no slot left today, they stop with "NO SLOT TODAY: run before 7 pm".

### Two more cases changed by the 8bab5cb build itself

- **cl-ptt:** "Book PT trial" is hidden while PT is running (hydrogen). The script now checks that the button is hidden on a PT client. It then opens the dialog on a client without PT. PASS.
- **Fob cases (fob-refund, fob-comp-ack, fob-sellhere, fob-one, fob-reuse):** the run suffix "G" had been used in an older round, so fob numbers TFG-001… were already taken. This was a clash in my test data, not an app problem. Rerun with new suffixes ("H" and "I"): all 5 PASS. The deposit now shows ₹1,250 and the part refund forfeits ₹950.

## 3. Full run on 8bab5cb

Scripts: regA, regB, regC, new46, new48–54, r1, r2, r3. **195 of 202 pass.** 19 more cases were skipped because they change company settings.

| Case | Status | Why |
|---|---|---|
| pa-day-log, pa-missed-nosale | Script | The log dialog is now "Trial day 1 of 1 · <name>", with "Attended?" and a **Save day** button (`fail-pa-day-log.png`). The script is fixed, but both tries were used, so it was not run again. The trial was booked today and showed in MXM Today › Trials today. |
| ff-pending | Not checkable today | At 11:30 the app's own job closed 30 old PT trials as "No quote after trial" (audit log, no user). Forms pending is 0 on screen and in the API, which is correct. A new pending form needs a trial that ended yesterday. |
| pa-mxm-branch | Not checkable | Same as before: a trainer can only have one branch ("This role works in one branch"). |
| pc-cross-branch | BLOCKED | Same as before: the app gives no way to sell PT at another branch. |
| mxm-book (r3) | Not finished | Same as last round: the script could not find CL-1152 in the Book a session client list. Needs a hand check. |
| multi-account (r3) | Not finished | Same as last round: the script timed out on the account menu. Needs a hand check. |

## 4. Speed check (helium)

Measured from the tester machine against the tester API (127.0.0.1). Each API time is the median of 5 calls with 25 rows per page. Raw numbers are in `speed-8ba.json`.

| List | User | API median | Total rows |
|---|---|---|---|
| Clients page 1 | CEO | 43 ms | 394 |
| Clients page 10 | CEO | 43 ms | 394 |
| Clients search "Sharma" | CEO | 42 ms | 1 |
| Clients search "98765" | CEO | 51 ms | 389 |
| Leads page 1 | CEO | 28 ms | 971 |
| Leads page 10 | CEO | 32 ms | 971 |
| Leads search "Kumar" | CEO | 33 ms | 15 |
| Clients page 1 | Club Manager | 57 ms | 367 |
| Leads page 1 | Sales Executive | 51 ms | 257 |

In the browser, from opening the page until the rows show (median of 3):
- `/clients` as CEO: 1.17 s
- `/leads` as CEO: 1.14 s
- `/leads` as Sales Executive: 1.16 s

All lists answer in under 60 ms on the API, and page 10 costs the same as page 1. I have no timings from before helium to compare with.

## 5. Notes

- My Rahul roster test added the leave day 18 Dec "Tm: family function" as tester data. His other leave rows were kept.
- Screenshots: `screenshots\` (16 files).
