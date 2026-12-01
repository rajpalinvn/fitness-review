# Teammate report: BUILD review 2 (H1–H4 and decisions), incentives, and client Book PT trial (2026-11-24)

## What merged

| What | Commit | Merge |
|---|---|---|
| `teammate/review-2` (A, B and C below) | 3b6c6b7 | **16c9f8a** (progress note e434e76) |

- `integration` is pushed and the branch is deleted.
- All three parts went in one branch, so this one report covers A, B and C.

## A. Review 2

**Not done yet: the Medium and Low items.** I couldn't find the review file:
- the `fitness-review` repo is not on the Gitea server (`GymOs/fitness-review` does not exist);
- there is no Rajpal inbox copy on this machine.

H1–H4 and the decisions below come from the user's message.

| Item | What changed |
|---|---|
| **H1** | A person in my branch owned by someone outside my Own scope now shows only the read-only card. They have no "follow-up for myself", no Sell here and no trial at my branch. The lookup returns `canAddFollowUp` / `canSellHere` / `canBookTrial` = false, and the API refuses those cross-branch actions with 403. |
| **H2** | A nightly run is marked finished only when every task succeeds. If a task fails or the process crashes, the next hourly check runs it again, at most 3 tries a day. A run counts as failed or crashed once it has been unfinished for 50 minutes. One SQL UPDATE claims the retry, so two API instances can't both run it. New column `NightlyRuns.Attempts`. |
| **H3** | The code is kept as it is; the mockup will be updated instead. |
| **H4** | The home branch moves only on the day a new membership starts at another branch (nightly), or at once when a sale starts today. It is no longer worked out again from the running membership every night, so a manual move is not undone. |
| **Decision: PT-quote read access** | Two people can read the lead: the person asked in an open request, and the creator of an open quote. Access ends when the quote is used, cancelled or expired. |
| **Decision: PT trial** | Only the asked person may book a PT trial; the quote's creator may not. |
| **Decision: own owner-change request** | The requester may approve their own request when they hold `leads.assign` on that branch. This was already allowed; I only added a code note. |

## B. Incentives

- **PT line sales rep:** it is the trainer the MXM chose.
  - **From a quote:** the trainer comes from the quote and is locked, as before.
  - **From an open assessment** (trial running or quote sent): when anyone bills PT directly (Premium PT in Convert, or Buy PT), the assessment's trainer is used. The trainer field is greyed out, with the hint "The trainer the MXM chose in the assessment (gets the PT incentive)".
- **Premium PT membership line:** it gets no incentive by default. The `premiumPtMembershipCredit` setting is kept (default None).

## C. Client "Book trial"

- **Clients:** the button reads "Book PT trial", with a small "Assessment" line under it. The screen title is "Book PT trial", and the membership-trial section is gone.
- **Leads and Ex-clients:** unchanged.

## Tests

- **.NET:** the full run had 439 of 441 passing. The 2 failures were `PtQuoteTests` asserting the old access rule; after I updated them to the new decision, that class passed 4/4.
- **New or extended .NET tests:**
  - H1: the same-branch card has no actions, and the cross-branch follow-up is refused with 403.
  - H2: an unfinished run is retried after 50 minutes and stops after 3 tries.
  - H4: a manual move back is not undone over the next 30 days.
- **Not covered by a new test:** the quote creator's access is covered only by the updated PtQuoteTests; nothing tests that the asked person, and not the creator, can book a PT trial; and nothing tests the assessment-trainer lock (B).
- **Playwright: 66/66.** `assessments.spec.ts` now checks the "Book PT trial · Assessment" button, the "Book PT trial" title, and that the membership section is gone.

## Migration: `20261124150000_NightlyRetries` (applied to FitnessLabs_Dev)

- **Backup first:** `BACKUP DATABASE FitnessLabs_Dev TO DISK = N'FitnessLabs_Dev_before_nightly_retries.bak' WITH COPY_ONLY, CHECKSUM, INIT;`. It succeeded: 2242 pages.

```sql
BEGIN TRANSACTION;
ALTER TABLE [NightlyRuns] ADD [Attempts] tinyint NOT NULL DEFAULT CAST(1 AS tinyint);

INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
VALUES (N'20261124150000_NightlyRetries', N'10.0.14');

COMMIT;
GO
```

## LAN

Restarted on e434e76: API 401 (signed out, as expected), web 200.
