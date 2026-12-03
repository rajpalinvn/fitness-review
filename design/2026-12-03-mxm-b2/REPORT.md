# Design · MXM B2 · 2026-12-03

Branch `design/mxm-b2` at `ab64a29`, made from integration `877edc7`. UI only. Not merged.

The reference is mockup Part 11 (`6ae141d`), already in the repo:
- `features/trainer-app/trainer.js`: the availability screen;
- `shared/pt-ui.js`: Book PT trial and the trial day log;
- `features/today/today.js`: the Trials today section.

**Checks**
- The web build passes.
- Full Playwright suite: 74/74 passed on the first run.
- No spec needed changes.

## About the shots

- 10 shots at 1280 and 1024, in `before/` and `after/` with the same names.
- All data is real (e2e):
  - two PT trainers: Deepak with weekly slots and a leave day, Imran with no slots;
  - a client on +91 98765 xxxxx;
  - a 3-day PT trial booked through the UI.

## Changed (UI only)

| Screen | Change | Shots |
|---|---|---|
| Trainer availability | It was a table with a time input per day. Now it is **one card per day** (mockup `mweek` / `mcard`): the day, "N slots" or "Off", and the times as **on / off chips**. The chips are the mockup's 6 am–12 pm and 4–8 pm, plus any other time the trainer already has. "Add other time" stays in each card, so any time can still be added. The intro reads "Tap a time to switch it on or off…". With no slots there is an amber note: "No slots set. Nobody can book a PT trial with … yet." **Leave** is its own card, with the button "Add leave day". The page now has a title ("Trainer availability") and a Settings breadcrumb; before, the top bar said "Fitness Labs". | `avail`, `avail-noslots` |
| Book PT trial · days and slots | Picked chips now show; they used the unstyled `active` class. The days are a bordered table with the date ("Thu, 3 Dec") and the free slots beside it. A picked day is tinted. Times read "7:00 am" / "6:00 pm", as in the mockup. The count is bold ("**2 of 3** picked"). The no-slots hint says why: no availability set, or on leave. | `book-trainer`, `book-picked`, `book-noslots` |
| Trial day log | The title is "**Trial day 1 of 3 · Kabir Malhotra**". The labels are "Attended?", "Reason" (was "Why"), and "What was done" (marked required). **Body values (optional)** is a three-column group: Weight kg, Body fat %, Waist cm. The remark is "Day remark (optional)". The button is "**Save day**". Each field shows its own error ("Choose Yes or No.", "Choose a reason.", "Pick what was done or add a remark."); there was one error at the bottom. Picked chips show. | `log-empty-errors`, `log-yes`, `log-no` |
| Trial days in NEXT STEP | "Day 1 · Thu, 3 Dec · 6:00 pm", with badges **Not logged yet** (blue), **Attended** (green) or **Not attended · reason** (red). It was grey "Not logged" text and "Didn't come". | `card-days` |
| MXM Today · Trials today | The row reads "**Kabir Malhotra · 6:00 pm**" and "Day 1 of 3 · trainer Deepak · Sector 31", with the same three badges. | `today-trials` |

## Not changed: behaviour or data gaps (for TEAMMATE)

| What | Mockup | App |
|---|---|---|
| Book PT trial layout | One form: package chips, trainer chips ("· no slots set"), start date, **one slot for every day**, then a Days table where each day's date and slot can be changed | A stepper (Package → Dates → Trainer & goals). Every day is picked by hand from the free slots. Auto-filling "same slot each day" is behaviour, so I left it. |
| Preferred time | Slots in the PT interest's preferred time come first, tagged "preferred" | The free-slots API has no link to the PT interest. |
| On leave | "Deepak is on leave on 9 Dec." | `free-slots` leaves leave days out, so the screen can't tell leave from "no slots". |
| Leave clashes | "2 booked · tell the MXM" badge on a leave day | Not in `AvailabilityView`. |
| Not attended reasons | Client didn't come · **Client moved it** (then pick a new day and a free slot) · Trainer away · Other | No show · Unwell · Busy · Other (API enum). There is no "moved it" or re-booking of a day. |
| Remark when not attended | Required | Optional (API rule). |
| Body values | Weight, body fat, waist, chest, hips, arms, thighs | Weight, body fat and waist only (API fields). |
| Trial day header | "date · package" | The log dialog doesn't get the package name. |
| Trials today | Trainer as "Deepak TR"; package on the line | No trainer role and no package in `TrialTodayItem`. |
| Trainer app | Availability inside the mobile trainer app | The web page is used by both trainer and MXM; no trainer app yet. |

## Notes

- The capture spec `e2e/visual/mxm2.spec.ts` is local and not committed, as with earlier batches.
- `design/mxm-b1` (the PT assessment card and the chip fix in the No sale / PT interest dialogs) isn't merged yet. So these shots still show the old "PT quote" box and the "Close · No sale" link.
