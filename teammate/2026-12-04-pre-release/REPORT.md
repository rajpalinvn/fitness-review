# TEAMMATE · Pre-release round · 2026-12-07

Branch: `integration`, 1cf0bf5 → **4a3c24d**. Every part is pushed. Nothing went to `main`.

- **Migrations:** none this round, so `FitnessLabs_Dev` needed no backup.
- **Final tests, after the last change:**
  - .NET **530 / 530**;
  - Playwright, full suite, **89 / 89**.

| # | Item | Commit | Result |
|---|---|---|---|
| 1 | Merge design/sticky-scroll (df2e7cc) | f031ef2 | No conflicts. The timeline specs pass, including the new `timeline-sticky`. |
| 2 | Collections CSV | 297aa33 | A real number is written as a number, including `-300` for a refund. The formula guard (a leading `'`) applies only to text cells that start with `=`, `+`, `-` or `@`. The `collections` spec checks both: `'=Rohit+Verma` and a plain `24000`. |
| 3 | PT sessions (trainer) | 9e930f0 | The PIN box and Mark done show only for a **Booked** session. A Requested session shows "Waiting for client". The server agrees: `canEnterPin` is only true for Booked, and a PIN on a Requested session gets 409 "Waiting for the client to accept this session." This is covered by `PtSessionsTests` and `client-pt.spec`, which now checks "Waiting for client" before the client accepts. |
| 4 | Packages "GST ₹NaN" | bc9e8f6 | Not wrong on HEAD any more: HELIUM's 1ccd5ff already fixed the package list's GST. I added an e2e guard: the row reads "GST 5% · ₹95.24 included", and the table never shows NaN. |
| 5 | PT trial for anyone (Rajpal) | 769751a | **Cause:** PT trial packages went through the membership audience filter, so a "New clients only" PT trial was hidden from clients and ex-clients. **Fix:** PT trial options now ignore the audience on the server. The package form no longer shows Audience for a PT trial; it reads "Anyone: leads, clients and ex-clients" and saves Both, and the list has no "New clients only" tag on a PT trial. Existing PT trial packages keep working whatever audience they were saved with. Membership trials are unchanged. |
| 6 | No PT trial package at the branch | 491c9b2 | Book PT trial shows "No PT trial package for this branch — ask the CEO to add one", and Next is disabled when only a PT trial can be booked. The server refuses a PT trial package that the branch doesn't sell, with the same message. |
| 7 | "Book PT trial" in the PT assessment card | c99016c | The button is in the client's PT assessment card, when there is no round yet or the last round is closed (Converted or No sale). It opens Book PT trial with PT packages only. The bottom "Book PT trial" button is gone for clients. An ex-client keeps the bottom "Book trial" button, for membership and PT. |
| 8 | LAN client portal | — | The LAN API now runs with `ASPNETCORE_ENVIRONMENT=Test`, `ClientAuth__DummyLoginEnabled=true` and the dummy code. A client sign-in through the LAN web returned 200 (tested with a +91 98765 test client). |

**New tests:**
- `PtTrialForAnyoneTests` (2);
- `pt-trial-no-package.spec`;
- updated: `assessments.spec`, `client-pt.spec`, `collections.spec`, `gst.spec` and `PtSessionsTests`.

## To know

- **LAN dev mailbox is off.** In the `Test` environment, the dev mailbox (reset-password links) and the dev WhatsApp page are switched off, because they only exist in Development. Reset links on LAN now depend on the company's email settings.
- **LAN API secrets.** User secrets don't load outside Development, so the LAN API gets its connection string and keys from environment variables in the start script. They are never printed.
- **New LAN certificate.** The LAN web's self-signed certificate was cleared from the scratchpad over the weekend. I made a new one, valid for 30 days, so testers will see the browser's certificate warning once again.

## Not done

- Nothing from this list.
