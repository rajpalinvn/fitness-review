# Day batch · 2026-12-04

Integration: `fa7d75b` → latest on integration (pushed after each part). Tester env not touched; LAN restarted.

## Part 1 · design/mxm-b3 (2e82953)
Commit 7b3ac8c. One conflict (styles.css): kept both, dropped 3 duplicate rules. assessments, review4-mxm, review5-b2, mxm-b3-layout e2e pass.

## Part 2 · hydrogen/pt-sessions (0975bf3)
Commit b34d7c8. Migration **20261204090000_PtSessions** (renamed from 20261203150000; files + `[Migration]`), backup `FitnessLabs_Dev_before_day_ptsessions_20261204.bak`, applied. `has-pending-model-changes`: none.
- Conflicts kept integration behaviour: Collections grid row next to the PT sessions row; renewal lines kept with the new PT used count; free slots now drop trial days AND booked / requested sessions, with integration's scope checks; both trainer-slot unique-index messages.
- Found and fixed: the client PT session endpoints used plain `[Authorize]`, which is the staff policy since client sign-in, so clients got 403. They now use the Client policy. The branch's tests built staff-shaped tokens for clients; they now use `CreateClientAccessToken`.
- Tests: .NET 510/510 after merge; PtSessions + ClientAuth 9/9 after the fix; Playwright 81 + both pt-sessions specs.

## Part 3 · Review 8 fixes
Commit d0a60de. Migration **20261204100000_TrialNotAttendedSystem** (backup `..._before_day_tna_20261204.bak`, applied; both companies now IsSystem = 1, active).
- `ClientAuth:DummyLoginEnabled`, default false (also explicit false in appsettings.Development.json). The dummy code works only when it is true AND the environment is Development / Test; client token refresh is gated the same way (C-L3). UI tests and .NET tests switch it on.
- Staff tokens without `user_type` (issued before client sign-in) now get 401 at token validation, so the web refreshes them.
- "Trial not attended": IsSystem = 1 (rename only, can't be switched off), still offered to the MXM in No sale. New companies get it as system too.
- Tests: ClientAuth (flag off → 403; old token → 401 on /auth/me and /leads), no-sale reason test; .NET 511/511; client-login e2e.
- Note: on LAN (Development) client sign-in is now off unless `ClientAuth__DummyLoginEnabled=true` is set; I left it off.

## Part 4 · Client portal PT sessions
Commit f5bd490. No migration.
- /client gets Home · Book · My sessions tabs (mobile-first).
- Home: the trainer's request cards (Accept / Decline), Next session with the PIN, Cancel (late cancel asks "counts as used"), "Trainer didn't come", requests waiting for the trainer.
- Book: day + the trainer's free slots → "Ask for this session"; disabled with a reason when the policy is trainer-only or nothing is usable.
- My sessions: Upcoming and Past with status badges, dispute state, "I was there" / "Trainer didn't come" when the API allows.
- e2e `client-pt.spec` (phone width): trainer asks → client accepts and sees the PIN → trainer marks done with it → Done in My sessions. pt-sessions setup moved to `e2e/support/pt-client.ts`.

## Part 5 · Design B3 API gaps
Commit 1d2885f. Migration **20261204110000_TrialDayBodyValues** (backup `..._before_day_bodyvalues_20261204.bak`, applied).
- Fitness form: `edits` list (when, who + role, what changed; newest first), shown under the form.
- Saving the form shows the round as Assessed at once; Ready to quote lists it at once; Create quote is the main button.
- Day log: attended needs "what was done"; not attended needs a remark (all reasons).
- Day log saves weight + body fat, waist, chest, hips, arms, thighs.
- Days are listed and numbered in date order (a moved day takes its new place, also in Today and the timeline).
- One time format: the server writes "9:00 pm"; the web helper matches.
- Card lines: "No sale · reason · by <name>" (the system when nightly) and "Billed <date> · by <seller>".
- NEXT STEP says "Free PT trial" for a PT trial.
- Found while testing: Book PT trial could ask for slots before the trainer's free slots loaded; Book now waits for them.
- Tests: ReviewSixB2Tests (rules, body values), MxmB3Tests (date order, edits list).

## Tests at the end
- .NET 511/511.
- Web build OK.
- Playwright full suite 83/84; the failure was the Book-trial race above; after the fix assessments, trials, mxm-b3-layout and cross-branch-trial pass 7/7. Full suite not re-run after that fix.

## Not done
- Book PT trial inside the card (design gap "Book PT trial in the card") — not in today's list.
- Review 8 other items (refund #1 data, M6/M7 migration notes, L1 fob index, open questions) — not in today's list.
