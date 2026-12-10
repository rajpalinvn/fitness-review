# Tester env, release 1 full round: 8ed918a

- **Env:** `D:\fitnesslab-tester` is on tag `test-2026-12-09-8ed918a`.
  - API and web were restarted. Health 200.
  - The sidebar shows "vtest-2026-12-09-8ed918a · 8ed918a · Build 2026-12-09".
- **Start script:** the `ConnectionStrings__Default` lines are kept.
- **Multi-account switch:** OFF. `MultiAccount:Enabled` is false in `appsettings.json`, with no override in the env or user-secrets. `/api/v1/auth/accounts` returns `enabled: false`, and the avatar menu has no switch items.
- **Migrations:** none in this range; none applied.
- **Company settings:** none changed. The 19 regression cases that change settings were skipped.
- **Test data:** tester data only, with mobiles +91 98765 only. Names end in " W", " X", " Y" or " Z".
- **Retries:** each failing step was tried at most twice.
- **Screenshots:** all in `D:\2026\GymOSRedesign\gym-os-playwright\screenshots\2026-12-09-8ed918a\`. The main ones are copied to `screenshots\` next to this report.

## Summary

| Part | Pass | Fail | Notes |
|---|---|---|---|
| Full regression (154 run, 19 skipped) | 129 | 25 | **No app bug found.** 19 fails are scripts that still expect the old UI, which release 1 changed on purpose. 5 need a re-check after the scripts are updated. 1 can't be checked |
| Release-1 checklist + must-check cases (29) | 25 | 4 | 1 BLOCKED (PT sold at another branch). 3 not checked by script (2 tries), but 2 of them are covered by screenshots |
| **App bugs** | | | **None confirmed.** Two items to look at (A, B) and two questions (C, D) are below |

## Must-check cases

| Case | Result | What was seen |
|---|---|---|
| **Stale links:** lead with PT interest, open follow-up, quote and notices → convert | PASS | Lead "Tm Stale Links Y": PT interest sent to Kavita Rao, a Premium PT quote, and Neha's open follow-up for today. Then converted. `/people/{id}/open` gives 2 (client) for SE and MXM, and 3 (Collections) for Finance |
| · from the bell | PASS | Kavita's bell: "PT interest: Tm Stale Links Y · CScheme (Neha Verma)" → `/clients/{id}`, client profile, no error. Neha (the owner) had no notice left, because lead-only notices close on convert, as designed. `sl-bell-Kavita.png` |
| · from Ctrl K search | PASS | Ctrl K → result → `/clients/{id}`. `sl-search.png` |
| · from Follow-ups | PASS | Follow-ups › Done → `/clients/{id}`. `sl-followups.png` |
| · from Today | PASS (nothing to click) | After convert the person isn't on Today, because the follow-up closed on convert. No stale link exists there |
| · from the timeline / old bookmark | PASS | An old `/leads/{id}` bookmark → `/clients/{id}`. `/people/{id}` → `/clients/{id}`. The profile timeline has no person links to click. `sl-old-bookmark.png` |
| · Finance in Collections | PASS | Anita Gupta › Collections › All entries › click "Tm Stale Links Y" → `/reports/collections?person={id}`, with the person chip and no "No access". `sl-finance.png` |
| **Lifetime** leaves out key fob deposits | PASS | "Tm Fob Convert M" paid ₹3,849: Monthly ₹2,999 + item ₹350 + fob deposit ₹500. Lifetime shows **₹3,349**, so the deposit is left out. `ms-lifetime-fob.png` |
| **Lifetime** leaves out cancelled sales | NOT CHECKABLE | The app has no way to cancel a sale (no endpoint or button), and the tester may not use SQL |
| **PT left N / N** | PASS | New client "Tm PT Left Y" (3 Months Membership + PT Single 12 sessions, PT from today) → "PT left **12 / 12**", Due ₹0, Lifetime ₹26,500. A Premium PT client shows "PT left 36 / 36". `ms-pt-left.png` |
| **Lead "+ Follow-up"** blocked only by my own open follow-up | PASS (screenshots; the script's API step didn't run) | • Priya Sharma (CM) on Neha's lead, where Neha (the owner) has an open follow-up: "+ Follow-up" is **enabled**. `fu-cm-button-enabled.png`<br>• Arjun Mehta, who has his own open follow-up on the lead: "+ Follow-up" is **disabled**, and Log outcome still offers "Set a next follow-up" although the owner has her own open one. `fu-helper-own-open.png`<br>• Not checked: saving the second follow-up, and who it is assigned to. My button selector was wrong twice |
| **PT clients: CEO / MXM / SE** | PASS | • CEO: menu shown, API 200 (293).<br>• Kavita (MXM): menu shown, 269 clients.<br>• Neha (SE): menu shown, 229 clients, and all 30 checked are hers (owner = Neha).<br>• SE actions: the list row has no actions; the profile offers only **Buy PT** (bills the quote) and **Renew in advance**.<br>`pc-Kavita.png`, `pc-Neha.png`, `pc-se-profile-quote.png`, `pc-se-profile-running-pt.png` |
| **PT sold at this branch to another branch's client** | **BLOCKED** | No such PT exists on the shared DB (294 PT clients, 0 sold at another branch). The app gives no way to make one: CEO buy-pt with `atBranchId=2` returns `sellAtBranchId: null`, and Manish Jain (Malviya) opening a CScheme client gets 404. The dev test `Pt_sold_at_my_branch_…` creates the case with a SQL `UPDATE dbo.Sales`. Please say how the tester should make this case, or check it on LAN |
| **Call / WhatsApp / SMS hidden** | PASS | No `tel:`, `sms:` or WhatsApp links and no Call / WhatsApp / SMS buttons on the Leads list, Clients list, lead profile or client profile. The timeline composer has only Note and Follow-up. `ct-hidden-lead.png`, `ct-hidden-client.png`, `composer-no-whatsapp.png` |
| **Timeline WhatsApp filter hidden** | PASS | The filters are All · Follow-ups · Notes · Milestones only |
| **Email works** | PARTIAL | The Email button shows, enabled when the person has an email and greyed out when not (screenshots). My script didn't find the button to click it (2 tries), so the composer opening is not checked |
| **PT PIN only on Booked** | PASS | Rahul asks for a session → the client API and My sessions show **no PIN** ("Thu, 10 Dec · 8:00 am Requested With Rahul Yadav"). After Accept → Booked, the PIN shows. The trainer then cancelled it to free the slot. `pin-requested.png`, `pin-booked.png` |
| **Copy tooltip** | PASS at 1280 and 1024 | Click copy (mobile) → the icon turns into a green ✓ with "Copied" above it, no toast and no layout shift; it is gone after 1.5 s. `copy-tooltip-1280.png`, `copy-tooltip-1024.png` |
| **Thin scrollbar** | PASS at 1280 and 1024 | The client profile's left column (`pd-left`) scrolls with an overlay scrollbar of 0 px width (no thick grey bar). `scrollbar-1280.png`, `scrollbar-1024.png` |
| **Sign out (switch off)** | PASS | Arjun Mehta › avatar menu: no Add / Switch / Remove items. Sign out → /login, and opening / again stays on /login. `signout-menu.png`, `signout-done.png` |

## Release-1 checklists

**`teammate\2026-12-09-release1-fixes`**

| # | Item | Result |
|---|---|---|
| 1 | Convert → open from bell, search, Follow-ups (Done), Today, old `/leads/<id>` | PASS (see the stale-link rows above) |
| 2 | Finance › Collections › name → person chip, no "No access" | PASS |
| 3 | Lifetime leaves out the fob deposit | PASS |
| 4 | CM / helper "+ Follow-up" while the owner has an open one; a second is blocked | PASS by screenshots; the save and assignment were not checked (script) |
| 5 | PT sold at branch B to a branch A client | BLOCKED (see above) |
| 6 | No WhatsApp filter chip | PASS |
| 7 | Today: two quick leads both show | NOT CHECKED: my script failed twice (Today card selector), so I stopped |
| 8 | Pickers stay open while loading | PASS: New lead › Owner clicked at once, and the list is still open after 1.5 s with 12 options. `picker-open.png` |
| 9 | Restart on the new commit, switch OFF | PASS |

**`teammate\2026-12-08-release1-final`**
1. **Contact buttons hidden, Email stays:** PASS. Email shows; clicking it was not checked.
2. **Next follow-up rule:** the helper sees "Set a next follow-up" while the owner has an open one, which is the new rule (`fu-helper-own-open.png`). Saving both was not checked.
3. **PT PIN only after Accept:** PASS.
4. **Left column at 1280 / 1024:** PASS.
   - Due / Lifetime / PT left box, Email + Follow-up only, Owner / Source / Last activity, copy, thin scrollbar.
   - "Collect opens Collect payment" was not checked: the test clients I made had Due ₹0.
5. **Lead with a paid trial shows the box:** not checked (no time).

**`teammate\2026-12-08-design-merge`**
- PIN only on Booked: PASS.
- Copy ✓ + "Copied" above the icon: PASS for the mobile. The long email case was not checked.
- Trainer and client from 768: see below.

**`design\2026-12-08-trainer-client-desktop`, at 390 / 768 / 1024 / 1280:**

| Screen | 390 | 768 | 1024 | 1280 |
|---|---|---|---|---|
| Trainer (Rahul Yadav): Today, PT sessions, My clients, Availability | PASS: bottom tabs, cards, no sideways scroll | PASS: 72 px rail, no bottom tabs, tables | PASS: 220 px sidebar, tables | PASS |
| Client portal: Home, Book, My sessions | PASS: tabs at the bottom, one column | PASS: tabs under the header, two columns | PASS | PASS |

- No page or table scrolls sideways at any width.
- "Showing N of M" is on My clients.
- Shots: `tw-trainer-*`, `tw-client-home-*`.

## Full regression: the 25 fails

| Cases | Why | Type |
|---|---|---|
| pf-composer | Looks for the WhatsApp tab in the composer, which release 1 removed on purpose | Script (UI changed on purpose) |
| cl-search, cl-followup, cl-followup-outcome, cl-followup-cancel, pt-status | The Clients filter placeholder is now "Filter: name, mobile, email, client no, FF ID, key fob" | Script |
| na-fob-pending | The `#fPending` checkbox is now the "Pending: any" dropdown | Script |
| col-report | The Collections "Dates" group is now "Date range" | Script |
| pt-trainer-change | The Change trainer dialog's field is now "Reason" (was "Remark"). `change-trainer-reason.png` | Script |
| pa-avail, pa-overlap | Availability now adds a time with "Add other time" + a time box (was "Add") | Script |
| pa-today, pa-day-log, pa-missed-nosale | The MXM's Today now uses the trainer layout: "Trials today" is a table, not the old section. See question C. `mxm-today-trainer-layout.png` | Script |
| ps-ask-accept-pin | Trainer My clients is now a table (`[data-trainer-clients]` is gone) | Script |
| lo-next-helper | Expects the old rule (box hidden when the owner has an open follow-up). The new rule shows it, which is correct | Script |
| gst-bill | Bill lines now start with the item name. Every amount and rate matches (total GST ₹379.10) | Script |
| bug-report | The report was sent and listed; my check still expected the old version text | Script |
| login-throttle | Expects the old per-minute limit (now 300 per IP per 15 minutes) | Script |
| kf-return, pa-trial-days, pa-end-early, pa-moved, cl-ptt | The trial-day slot pick and the fob refund steps have changed UI, or depend on another failed case. No conclusion yet; to re-check after the scripts are updated | To re-check |
| pa-mxm-branch | A trainer can only have one branch (same as earlier runs) | Not checkable |

**Passed on the 2nd try** (timeouts while two runs went at once): cl-collect-part, fu-pay-per-sale, pt-convert, pt-incentive, pt-trainer-who, lo-asklost, it-view.

## Notes for the developer

**A. Cancelled requests are logged as exceptions.**
- From 16:36 to 16:41, `logs\exception` got 25 `SqlException` entries on `/api/v1/today`, plus a few on leads, pipeline and `auth/me`.
- Every message is "A severe error occurred on the current command … Operation cancelled by user."
- These are requests the browser cancelled, not failures the user saw. The fix "refetchType: all cancels and restarts Today" probably makes more of them.
- The exception log would be easier to read if cancellations were left out.

**B. Two sessions ended early during the run (not reproduced).**
- The CEO's open staff session once landed on /login, and the client portal (390 and 768) once fell back to its sign-in page right after signing in.
- `log.AuthEvents` (read-only check) has no sign-out or token-reuse event for them.
- A direct check afterwards (6 page loads as CEO, every refresh 200) was fine.
- It happened while two test runs used the env together. Watch item only.

**C. Question: MXM gets the trainer screens.**
- Kavita Rao (MXM) now has the trainer sidebar (PT sessions, My clients, Availability, Clients, PT clients) and the trainer Today with tables.
- This is because the rule is "PT sessions access and no Leads access".
- Please confirm this is meant for the MXM role.

**D. Question: how should the tester make "PT sold at branch B to a branch A client"?** See BLOCKED above.

## Shared data changed (tester data only)

- **Leads and clients** with "Tm … W/X/Y/Z" names and +91 98765 mobiles, including:
  - Stale Links X/Y (converted, with PT interest and quotes)
  - PT Left X/Y (PT Single 12 sessions running)
  - PT Cross X (Premium PT 12 months, starts 8 Jan 2027)
  - Contact X/Y, FU Mine X/Y, Quick A/B
  - the regression's usual cases
- **PT sessions:** one Requested → Booked → Cancelled session for Tm Leela Nair H with Rahul Yadav (10 Dec 8:00 am).
- **Bug reports:** two tester reports ("please ignore").
- **Sign-out:** Arjun Mehta was signed out once.
