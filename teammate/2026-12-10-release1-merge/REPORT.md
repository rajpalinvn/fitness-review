# Release 1 merge

**TUNNEL: test 0c7c14a.** It is the merge (638f556) plus a docs/PROGRESS.md entry only. Restart the tester API to run it. Do not tag yet: TUNNEL tests first, then TEAMMATE tags.

- **Merged:** origin/switch/release1-prep (a481985), BUILD reviews 15 + 16, into integration. Merge commit 638f556, no squash. Pushed head is 0c7c14a.
- **Conflicts:** none.
- **Migration:** none in this branch. The shared DB was not touched.
- **Not merged** (they wait for after the Release 1 tag): hydrogen/*, helium/* and the email branch.

## Tests (LocalDB)

- **.NET full:** 566/566 passed (unit 4, integration 562).
- **Playwright full:** 105/106.
  - Failed: `pt-sessions.spec.ts`, "Book PT session (backup) and complete it by PIN". It timed out waiting for the time slot to appear. This is the known time-of-day slot issue from the last round. Re-run: 2/2 passed.
  - The bug-report test passed on the first run; the timeout SWITCH saw did not happen here.
