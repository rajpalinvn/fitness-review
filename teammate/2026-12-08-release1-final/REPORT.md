# TEAMMATE · Release-1 final round · 2026-12-08

Branch `integration`, 12f7353 → **b8566f8**. Every part was pushed on its own. Nothing went to `main`.

- **No migration.** The shared DB `FitnessLabs_Dev` was not changed.
- The tester env was not touched.
- **Not merged yet:** DESIGN `design/trainer-client-desktop` and HELIUM `helium/clients-pt-pages`. I merge them when Rajpal says.

**Final tests:**

- **.NET:** **533 / 534** on the full run. The one failure was `FollowUpListsTests.Log_outcome_reschedule_next_and_reasons`, which assumed the old Part 2 behaviour (see Part 2). I updated it (c2ff3e3), and the class then passed 4/4. Nothing else changed after that run.
- **Playwright, full suite:**
  - **Run 1: 90 / 93.** The 3 failures were mistakes in this round's new specs, not app bugs: a regex expecting spaces, a check on an already-closed follow-up, and the composer not on the opening tab. Fixed in 05a7118 and 058f8d9.
  - **Run 2: 93 / 93.**

| Part | Commit | Result |
|---|---|---|
| 1 Contact buttons hidden | 90b8fe3 | Call, WhatsApp and SMS are not rendered anywhere in the staff app. Email stays |
| 2 Next follow-up rule | 69581e2, c2ff3e3 | Log outcome's "Set a next follow-up" counts only my own other open follow-ups |
| 3 PT PIN | 4df3af4 | The client sees the PIN only once the session is Booked |
| 4 Money summary + left column | 71dda95 | Mockup #156 (f4d72fb) and the client profile left column (Option B) |

## 1 · Call, SMS and WhatsApp hidden

- **Hidden places:**
  - the Call and WhatsApp quick actions on the lead and client profile cards;
  - the WhatsApp tab of the timeline composer;
  - the Call and WhatsApp icons in the Leads and Clients list rows.
- The Leads list's Actions column held only those 2 icons, so it is hidden too.
- The app had no SMS button anywhere.
- **The code is not deleted.** It sits behind `SHOW_PHONE_CONTACT = false` in `apps/web/src/contactChannels.ts`.
- **Rajpal's note** is next to every hidden place and in the new `docs/decisions.md`: "Hidden on 2026-12-08 by Rajpal: call / SMS / WhatsApp will come through the phone app integration owned by Vishal; he decides the business flow. Do not re-enable without his work."
- **Still shown, because they contact no one:**
  - past "WhatsApp sent" timeline entries and the timeline's WhatsApp filter;
  - the follow-up types named Call or WhatsApp.

## 2 · Log outcome → "Set a next follow-up"

**Cause, in two places:**

- **Server:** the next follow-up's assignee defaulted to the lead or client **owner**. So when a helper logged an outcome, the check ran on the owner, and the owner's open follow-up refused it: "<owner> already has an open follow-up here".
- **Web:** the dialog hid "Set a next follow-up" whenever the **owner** had an open follow-up.

**Now (the same rule as Add follow-up):**

- The next follow-up is the closer's own, unless an assigner picks someone else.
- Only their own other open staff follow-up blocks it. The one being closed doesn't count.
- These never block it: another staff member's open follow-up (the owner's or a helper's, cross-branch too), and the system's "Payment expected".

**Tests:**

- **.NET `NextFollowUpMineTests`:**
  - a lead owner and a cross-branch helper, both with an open follow-up, each log an outcome and set their own next;
  - a client owner (with "Payment expected" open) and a manager do the same.
  - Without the fix both tests fail with `already has an open follow-up here`.
- **Playwright** (`timeline-actions.spec`): the owner and the helper each log an outcome through the UI and set their own next. Afterwards there is one open follow-up for each.
- **Changed old test:** `FollowUpListsTests` expected that a manager could give a helper a second follow-up right after the helper had set a next one. That one is now the helper's own, so a second one is refused (the one-open-per-staff rule).

## 3 · PT session PIN

- **Cause:** the client API (`/client/pt-sessions` and `/home`) returned the PIN for **Requested** sessions too.
- **Now:**
  - the server returns it only for **Booked** sessions;
  - the client page also shows it only for Booked (Home "Next session" and My sessions).
- **Tests:**
  - `PtSessionsTests` checks that a trainer's request has no PIN for the client until the client accepts. Two old asserts that expected a PIN on a Requested session were changed.
  - `client-pt.spec` checks that the client page has no PIN before Accept and shows it after.

## 4 · Client profile: money summary (#156) and the left column

**Your change (2026-12-08):** only the left column changed. The right side and the tabs are as before.

**Left column, top to bottom:**

1. Avatar, name, and "Client" / "PT" tags. PT shows only while PT runs.
2. The lines under the name:
   - mobile with copy;
   - email with copy, only when the client has one;
   - "FF ID <id> · Key fob <chip>";
   - "<client no> · <branch> · Client since <date>";
   - the badges row: Client, status, source.
3. **One bordered box with 3 columns divided by lines:**
   - **Due:** the open balances of membership and PT. In red with a "Collect" link that opens Collect payment for that package (only for someone who may collect). A green ₹0 with no link when nothing is due.
   - **Lifetime:** everything paid (membership and PT incl. past and next, paid trials, key fob deposits, accessories) minus refunds. Deposit refunds are the only refunds the app has.
   - **PT left "left / total":** only while PT runs.
   - No wallet. It replaces the earlier separate chips.
4. Email and "+ Follow-up" only.
5. Next step, the PT assessment card, then Owner / Source / Last activity. Last activity is new; the client no moved up into the line under the name.

**Server:** `MoneyDue` and `LifetimePaid` are added to the client and lead details, in one read (`CustomerQueries.MoneyColumns`). `server/openapi.json` and the web client were regenerated.

**Lead:** the same box (Due and Lifetime, never PT) shows only when the lead has payments, such as a paid trial.

**Copy:**

- The copy icon (mobile and email) turns green with a tick and "Copied" for 1.5 s, then goes back, with a short animation.
- The old "copied" message was the page's own notice. It sat under the drawer.
- No toast is used for copy any more.
- The app's real toasts are already above drawers and modals (z-index 90 against 60 and 70).

**Scrollbar:**

- The thin inner scrollbar from design/sticky-scroll is already in integration and applies to every scrolling area: drawers, panels, modals and lists.
- The Playwright test measures the client profile's left column at 1280 and 1024: it scrolls, and its scrollbar is at most 8 px.
- If the tester still sees a thick grey bar, their env most likely runs an older build.

**Tests:**

- .NET `MoneyStripTests`: Due is the open balance, Lifetime is the money paid, and both change after a payment.
- `TrialTests`: a lead's Lifetime is ₹0 before its paid trial and ₹800 after.
- New spec `client-profile-left.spec`, at 1280 and 1024:
  - Due ₹14,000 in red with Collect opening Collect payment, and Lifetime ₹10,000;
  - the green ₹0 with no Collect on a client who paid in full;
  - no PT column and no wallet;
  - the ID and branch lines, Email + Follow-up only, and Owner / Source / Last activity;
  - the copy feedback and its return after 1.5 s, with no toast;
  - the thin scrollbar.

**To know:**

- **I could not open the artboard** "Client profile · full (Option B)". The link isn't in this account, and fetching the public frame was blocked. The left column follows your written list, top to bottom. The Next step, PT assessment and Owner cards keep today's styling. Send a screenshot or the HTML if their look must match it exactly.
- **PT left "12 / 12"** is covered by its rule (PT started and not ended), but no UI test has a client with a running PT.

## For TUNNEL

**Test commit b8566f8** on `integration`. No migration, so updating the tester env is enough. The `ConnectionStrings__Default` line from the 2026-12-07 db-fix report is still needed in `tunnel-start.local.ps1` if it isn't there yet.

**What to check:**

1. **Contact buttons:** no Call, WhatsApp or SMS buttons anywhere in the staff app. Email still works.
2. **Next follow-up:**
   1. Give a lead an open follow-up for the owner and one for a helper. A manager can assign the helper's.
   2. Each of them uses Log outcome → "Set a next follow-up".
   3. Both saves should work. Repeat with a "Payment expected" open on a client.
3. **PT PIN:** a trainer's PT request shows no PIN in the client app until the client accepts it.
4. **Client profile left column** at 1280 and 1024:
   - the Due / Lifetime / PT left box;
   - Collect opens Collect payment;
   - copy turns into a green tick with "Copied";
   - the thin scrollbar.
5. **Lead with a paid trial:** it shows the box with Due ₹0 and its Lifetime.

## LAN

The API was stopped for the Playwright runs and restarted on b8566f8. Health, staff sign-in, Packages, Items, Today, Leads, Convert and trial context all return 200. Web returns 200.
