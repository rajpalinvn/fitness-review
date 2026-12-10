# TEAMMATE · DESIGN merge + copy fix · 2026-12-08

Branch `integration`, b8566f8 → **4a99bd6** (pushed).

- Nothing went to `main`.
- **No migration**, so the shared DB is unchanged.
- The tester env was not touched.
- **`helium/clients-pt-pages` is not merged.** It waits for BUILD's review.

| Commit | What |
|---|---|
| **28b5539** | **Merge** of `design/trainer-client-desktop` (d6cce99) |
| 32a56ce | Copy fix: green ✓ on the icon + "Copied" tooltip above it |
| 4a99bd6 | `docs/PROGRESS.md` |

## Merge 28b5539: conflicts and how they were resolved

- **Only conflict: `apps/web/src/styles.css`.** It was add-only on both sides, so both were kept:
  - integration's client profile left-column, copy and summary-box rules;
  - DESIGN's trainer-from-768 rules (rail, tables, PIN row, workload bar).
- **The PT PIN (your rule 2) needed no conflict resolution:**
  - **Client portal:** `ClientPtSessions.tsx` merged without a conflict. DESIGN only changed the layout there (`mbook`, the `mgrid` session grids). The Part 3 rule is unchanged: the PIN shows only when `status === Booked`, on Home "Next session" and in My sessions.
  - **Server:** the PIN is sent only for Booked sessions (`UnprotectPin`). DESIGN didn't touch the server.
  - **Trainer side:** DESIGN's `canPin` is `Booked && canEnterPin && !pinLocked`, so the PIN box and Mark done appear only on Booked.
- The rest merged without conflicts: `TrainerSessionsPage`, `ClientPortalPages`, `Layout`, `TodayPage`, `useMedia`, and `trainer-screens.spec`. DESIGN's widths 390/768/1024/1280 are kept, together with my Clients-list test.
- Typecheck is clean.

## Copy fix 32a56ce

- On the client and lead profile left column, clicking copy (mobile or email) turns the **icon itself into a green ✓ for 1.5 s**.
- **"Copied" is a small tooltip above the icon.** It is absolute, so there is no layout shift and it is never inline next to the text. It sits above the drawer's content and fades in.
- There is no toast.
- After 1.5 s the icon is back.
- **Playwright** (`client-profile-left.spec`, at 1280 and 1024):
  - the seeded client now has a long email;
  - for both mobile and email it checks that the tooltip says "Copied" and sits above the icon and above the text;
  - the row and the email text keep exactly the same box, so nothing shifts;
  - the icon is green, and there is no toast;
  - after 1.5 s the copy icon is back and the tooltip is gone.

## Tests

- **.NET full suite:**
  - **1st full run: 533 / 534.** The failure was `TesterBugTests.The_new_owner_is_told_when_the_CEO_assigns_an_unassigned_lead`. This round changed no server code. The class passed 3/3 twice on its own. Probably a flaky test; the cause is not found.
  - **2nd full run: 534 / 534.**
  - This also covers the earlier `FollowUpListsTests` change, which hadn't had a full re-run.
- **Playwright full suite: 93 / 93**, first run. This includes DESIGN's `trainer-screens.spec.ts` at 390 / 768 / 1024 / 1280.

## LAN

- The API and web were restarted on **4a99bd6**.
  - API health 200, staff sign-in 200, and Packages, Items, Today, Leads, Convert and trial context 200.
  - Web 200.
- **Sidebar build label: `4a99bd6 · Build 2026-12-08`**, checked in what the web server serves.
- **Why it showed c99016c:** the old LAN web process from 7 Dec was still running, and the label is fixed when the web server starts. I stopped it and started a fresh one.
- Another project's web server on the same port number (localhost only) was left running.

## For TUNNEL

**Test commit 4a99bd6.** No migration.

- **Trainer screens from 768:** tables with the rail or sidebar. The PIN box and Mark done show only on Booked.
- **Client portal from 768:** two columns. The PIN shows only once a session is Booked.
- **Profile copy:** the icon turns into a green ✓ with "Copied" above it, also for a long email.
