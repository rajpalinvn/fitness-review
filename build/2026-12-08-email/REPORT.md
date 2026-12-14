🏗️ BUILD AGENT · fitness-labs · rajpal/stage-6-trials · 849bbba

# Email to clients and leads: what exists, and a small design

Read-only. I read the code at integration `c5038b3` and the mockup copy in `design/fitness`. Paths are under `server/src/FL.Api/` unless shown otherwise.

## 1. Where email settings live today

| What | Where |
|---|---|
| **Table** `IntegrationSettings`: Id, TenantId?, BranchId?, Capability, Key, Value, IsSecret. It is audited. | `Data/Entities/IntegrationSetting.cs:10-22`, `Data/AppDbContext.cs:30` |
| **RLS** filter and block predicates | `Data/Migrations/20261112000017_CreateIntegrationSettings.cs:61-63` |
| **Email keys:** Enabled, Host, Port, EnableSsl, Username\*, Password\*, FromAddress, FromName, ReplyTo. Platform only: RunInBackground, MaxAttempts, RedirectToAddress. (\* = secret) | `Modules/Integrations/Settings/IntegrationDefinitions.cs:26-40` |
| **Starting values** from config | `integrations.json:17-20` |
| **Levels: branch first, then company, then platform, then config.** The account keys (host, user, password) come together from one level. | `Modules/Integrations/Settings/IntegrationSettingsStore.cs:37-38, 62-90` (re-checked myself) |
| **Memory cache** with its own `IntegrationSettingsVersion` | `IntegrationSettingsStore.cs:40-60`, bumped at `IntegrationSettingsModule.cs:116` |
| **Secrets** use AES-256-GCM with `Secrets:MasterKey`. A save is refused when the key is missing. | `SecretProtector.cs:18-28`, `Program.cs:112-113`, `IntegrationSettingsModule.cs:91-93` |
| **API:** `GET/PUT /api/v1/integrations/settings`, `POST .../test` | `IntegrationSettingsModule.cs:209-226` |
| **Who may edit:** SuperAdmin, or the CEO (top role) of their own company. Not a permission-grid row. | `IntegrationSettingsModule.cs:147-155` |
| **Web page** `/admin/integrations/email`, behind `AdminOnly` | `apps/web/src/App.tsx:74-77, 145`, `apps/web/src/pages/IntegrationsPage.tsx` |
| **LogMasking** already covers these routes | `appsettings.json:77-79` |

**Answer:**
- Settings already exist at the **platform, company and branch** levels.
- The API accepts a branchId, but the web page has no branch picker yet.
- "Send test email" already exists.

## 2. What sends email today
- **Staff password reset:** `Modules/Auth/AuthService.cs:495`; the message is built at `PasswordResetEmail.cs:91`.
- **Test email:** `IntegrationSettingsModule.cs:129`.
- **Nothing else:** no invites, receipts or notifications by email.

**How the sender is chosen.** `EmailSender.cs:24-45` works out the settings for the message's company and branch (`:28`). The From address and name come from `FromAddress` / `FromName` at the level that applies (`SmtpEmailSender.cs:14-23, 54`).

**What happens when email is off or queued.**
- If email is off, the send returns false.
- In queued mode, a send counts as "done" as soon as it is queued (`EmailSender.cs:42-43`), so the real sent or failed result is never known to the caller.
- Retries come from `MaxAttempts`, and the queue runs in `EmailWorker`.

## 3. Compose email to a client or lead
**Not built.**
- The profile composer has Note and WhatsApp. WhatsApp only logs a `WhatsAppSent` event (`PersonEventWriter.cs:33-39`).
- There is no `EmailSent` event type.
- Event types live in code only, so a new one needs no migration (`LeadConfigurations.cs:145`).

**What can be reused:**
- `IEmailSender`, the settings store with its branch fallback, `SecretProtector`, the Integrations page and the test endpoint;
- `PersonEventWriter.Add`, which already stores the branch and the TraceId;
- the WhatsApp shape `SendTemplateAsync(..., waitForResult)` (`IntegrationSettingsModule.cs:137-139`).

## 4. Proposed design: smallest that can grow

**Settings: no new table.**
- The branch sender is just the existing branch rows.
- Add a **branch picker** to the Email page: "Company default" or a branch, each with "Use company settings" or its own.
- The send uses the customer's branch: the branch settings if it has them, otherwise the company's. The store already does this.

**Message log: a new table `MessageLogs`**, shared by email, WhatsApp and SMS.

| Column | Type | Note |
|---|---|---|
| Id | bigint PK | |
| TenantId | int FK | RLS filter and block |
| BranchId | int FK | The branch whose sender was used |
| CustomerUserId | int FK | |
| PersonEventId | bigint FK, null | The timeline row |
| Channel | tinyint | 1 Email, 2 WhatsApp, 3 SMS |
| ToAddress | nvarchar(256) | |
| Subject | nvarchar(200), null | Email only |
| Body | nvarchar(4000) | |
| Status | tinyint | 1 Queued, 2 Sent, 3 Failed |
| Error | nvarchar(500), null | |
| SenderSource | tinyint | Branch, Company or Platform |
| ByUserId, CreatedAt, SentAt | | Plus the audit stamps |

- Index on (TenantId, CustomerUserId, CreatedAt).
- All writes go through EF, so they are audited.
- **Smaller option:** add only `PersonEventType.EmailSent`, and keep the status and subject in the event's own fields. That is smaller, but WhatsApp and SMS can't reuse it as cleanly.

**Sender change.** `IEmailSender` gets a "send and wait" call that returns Sent, or Failed with the error. Compose uses it, so the timeline shows the true result.

**API:**
- `POST /api/v1/customers/{id}/messages`, body `{ channel, subject, body }`. Channel is 1 only for now.
  - It needs view access to the person, plus **`email:send`**.
  - It sends with the person's branch, then writes the timeline event and the log row with the status.
  - It returns 400 when the person has no email address, and 404 for another company's person.
- `GET /api/v1/customers/{id}/messages`, if a list is needed beyond the timeline.
- Existing `GET/PUT /integrations/settings` and `POST .../test`: keep SuperAdmin, and replace "CEO only" with **`email:configure`**.

**Permission grid:** two new actions.
- **Send email** (`email:send`): on the Leads and Clients menus. Who gets it by default is open.
- **Configure email** (`email:configure`): on the integrations menu. CEO by default.

**Migration** (needs your SQL approval and a backup first):
1. `EXEC sp_set_session_context N'IsPlatform', 1;`
2. Create `MessageLogs` with its RLS filter and block predicates (copy `20261112000017:61-63`).
3. Add the two actions to `SeedData.ActionRows` (`Data/SeedData.cs:39`), with MenuActions through HasData (`AccessConfigurations.cs:52, 64`). Insert the default RolePermissions for every company, using NOT EXISTS so it can run again.
4. Bump `PermissionCacheVersion`.
5. `EXEC sp_set_session_context N'IsPlatform', NULL;`
6. Wrap any `CREATE` that has to come first in its batch in `EXEC(N'...')`, so the release script works (reviews 11 and 12).

**Web:**
- Turn on the profile's Email quick action, and add an **Email** mode to the composer (subject and body).
- Show timeline email rows with a Sent or Failed badge.
- Add the branch picker to the Email settings page, and guard the page with `email:configure`.
- Refresh the clients: `pnpm api:export`, then `pnpm api:generate`.

**LogMasking:** nothing new is needed. Add `/api/v1/customers/*/messages` only if message bodies must stay out of the file logs.

**Later, for WhatsApp and SMS:**
- the same table and endpoint with `channel` = 2 or 3;
- the same branch-then-company settings, under their own capability;
- new actions `whatsapp:send`, `sms:send` and so on, added by migration.

**Tests:**
- **API:**
  - company sender used; branch sender wins over the company's;
  - email off gives Failed and the event is still written;
  - a person with no email address gives 400;
  - no permission gives 403;
  - another company's person gives 404;
  - secrets are never returned.
- **Playwright:**
  - compose shows a timeline row with its status;
  - branch settings and the test email work (DevMailbox).

## 5. Conflicts with the mockup (need your answer before building)
- `design/fitness/features/profile/README.md:16`: the Email quick action is disabled ("No email yet").
- `features/profile/README.md:31` and `docs/app-brief.md:33`: the composer has Note, Follow-up and WhatsApp only.
- `docs/decisions.md:1014`: the WhatsApp, SMS and email channels are "later (off)".
- `docs/decisions.md:142-143`: with no email, receipts go by WhatsApp only.
- `docs/open-questions.md:20`: the integration setup is parked.
- `docs/permissions.md` has no email rows.
- **Repo:** settings are guarded by the top role today. Moving them to a grid row changes a shared part, so it needs your OK.

## Open questions
1. Update the mockup first (Email in the composer, permission rows)?
2. The `MessageLogs` table, or the smaller event-only option?
3. Who gets "Send email" by default?
4. Keep message bodies out of the file logs?
5. Should receipts by email be part of this step or later?
