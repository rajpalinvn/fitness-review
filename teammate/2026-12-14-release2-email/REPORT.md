# Release 2 email + R2: stopped at step 5

**Status: all steps done; integration pushed at 21af589. TUNNEL: test 21af589.** No tags were moved.

## Final (after the user's go-ahead)

- **Test change, 7a50314:** renamed the failing test to `SuperAdmin_gets_403_on_a_companys_Email_history_and_the_CEO_opens_it`. SuperAdmin gets 403 on the list and on one email; the CEO still gets 200 with the email body.
- **Full suites:** .NET **613/613** (unit 4, integration 609). Playwright **116/116**.
- **Step 6:**
  - Backup `FitnessLabs_Dev_before_20261214_superadminrights.bak` (COPY_ONLY, CHECKSUM, INIT).
  - Applied `20261211095528_SuperAdminPlatformRights` with an explicit --connection. SuperAdmin now has 60 permission rows.
  - Mistake: I named that migration as the target. Its timestamp is older than `20261211120614_EmailTemplateCategory`, so EF first reverted EmailTemplateCategory, which dropped `EmailTemplates.Category`.
  - I re-applied EmailTemplateCategory at once. The shared DB has 0 EmailTemplates rows, so no data was lost. The backup above was taken before this.
  - The shared DB is now at the latest migration, EmailTemplateCategory, with SuperAdminPlatformRights applied.
- **Pushed:** integration 21af589 (adds only the progress note).

---
History of this round:

## Done (local)

| Step | Result |
|---|---|
| 1. vishal/email | Merged c5247df as 52667a7, then 4c564ca as 21f49bd. No conflicts. |
| 1. Test fixes (test-only) | 0a677f0: the old-DB migration test adds EmailMarketingOptOut; profile.spec and trainer-screens.spec expect the tabs Note, Follow-up, Email. .NET 610/610, Playwright 115/115. |
| 2. Shared DB | Backup `FitnessLabs_Dev_before_20261214_email.bak` (COPY_ONLY, CHECKSUM, INIT). Applied 20261210102442_CustomerEmailOptOut and 20261211120614_EmailTemplateCategory with an explicit --connection. EmailPermissions and EmailTemplates were already applied and were skipped. |
| 3. switch/r2-superadmin-today | 20c7384 merged as 30945cb. Only docs/PROGRESS.md conflicted; both sides kept. No pending model changes. |
| 4. SuperAdmin email pages | 9cf85c2: hides the Email templates and Email history cards, routes those pages to "Not for SuperAdmin", stops the upcoming-emails request, hides the failed-email banner. Email settings stay (platform mail account, test-mode address). New UI test in email-settings.spec passes. api:export and api:generate produced no change. |

SQL applied in step 2:
```sql
ALTER TABLE [Customers] ADD [EmailMarketingOptOut] bit NOT NULL DEFAULT CAST(0 AS bit);
ALTER TABLE [EmailTemplates] ADD [Category] tinyint NOT NULL DEFAULT CAST(1 AS tinyint);
```
Each was applied with its __EFMigrationsHistory row.

## Step 5 results on 9cf85c2

- **.NET: 612/613** (unit 4/4, integration 608/609).
  - Both tests SWITCH saw fail passed: R2SuperAdminTodayTests.SuperAdmin_gets_a_platform_only_menu_and_no_crm_rights and BranchScopeTests.The_ceo_works_across_every_branch_and_can_create_club_managers.
  - New failure: `EmailFollowUpTests.SuperAdmin_opens_an_email_of_the_company_picked_in_Email_history`, with 403 on `GET /api/v1/email/history?tenantId=…` (line 145). It also fails when run alone.
- **Playwright: 116/116.**

## Why the test fails

- The email branch test expects SuperAdmin to open a company's Email history.
- R2 (PermissionService) now gives SuperAdmin only the rights of its own role (SuperAdminPlatformRights). Those rights have no `email:configure`.
- The Email history, templates and upcoming endpoints need `email:configure`, so they now return 403 for SuperAdmin.
- Email settings (IntegrationSettingsModule) still let SuperAdmin in through `caller.IsPlatform`, so the platform mail account stays.
- This matches the decision "SuperAdmin = system only" and the step-4 hide. The test is out of date; this is not a product bug.

## Proposed fix (not applied)

- Change that test to expect 403 for SuperAdmin on `/email/history` and `/email/history/{id}`, and keep the CEO 200 check.
- Then run the full suites again, do step 6 (backup, then SuperAdminPlatformRights on the shared DB), and push.
