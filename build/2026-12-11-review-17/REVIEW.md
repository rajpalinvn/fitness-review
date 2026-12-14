🏗️ BUILD AGENT · fitness-labs · rajpal/stage-6-trials · 849bbba

# Review 17: origin/switch/r2-superadmin-today (2d4eb3b)

- **Branch:** 1 commit on top of integration e6fd2b3. Integration is now at 8bab5cb.
- **Read-only:** I changed no code and no database. I ran no tests.
- **Shared DB:** I ran a few read-only SELECTs. The connection string was not printed.
- **Paths** are under `server/src/FL.Api/` unless they start with `apps/`.

| # | Check | Verdict |
|---|---|---|
| 1 | PermissionService: SuperAdmin works from its own role's rows | **OK**, with 2 notes |
| 2 | CRM calls refused for SuperAdmin on the server | **OK** (the test could cover more) |
| 3 | Migration `20261211095528_SuperAdminPlatformRights` | **OK**, but it **must** be applied (see 3c) |
| 4 | Today client follow-up sections | **QUESTION** (the totals match only for Own roles) |
| 5 | Merge onto 8bab5cb | **OK**. Only `docs/PROGRESS.md` conflicts. |

## 1. PermissionService: OK

**What changed:**
- `GetGrantedAsync` (platform): SuperAdmin now gets the rows of its own role plus every platform-only menu (Tenants, Menus, Bug reports). Before, it got every key.
- `GetScopeAsync` and `GetValueAsync`: the "SuperAdmin = All / highest value" shortcut is gone, so both now read the role's rows.
- `GetRoleCellsAsync`: platform-only menus are now included for the SuperAdmin role only (`|| x.Role.IsSuperAdmin`).

**SuperAdmin pages: each one checked against the keys its endpoint requires.**

| Page | Key the server checks | After the migration |
|---|---|---|
| Tenants (create tenant) | `tenants:*`, platform-only | OK, granted with or without a row |
| Create the CEO (Staff in the picked company) | `users:create/edit/view` | OK (`users`) |
| Branches | `branches:*` | OK |
| Roles | `roles:view` | OK |
| Permissions grid | `settings:rolesPermissions` plus the `permissions` menu | OK |
| Menus, Bug reports | platform-only | OK |
| Activity | `activity:view` | OK |
| Club setup: Regions, lead sources, lost reasons, GST, sales rules, packages, trainer types, follow-up settings, items, no-sale reasons, PT sessions | children of `club-setup`, plus `settings:packages/stock/ptSessionPolicy` | OK. Tick checks such as `follow-up-settings.edit` and `items:edit` are true because the row exists. |
| Settings values and Max accounts | `tenant.IsPlatform` (`SettingsValuesModule.cs:48`, `MultiAccountLimit.cs:67,74`) | OK, these don't use the grid at all |
| Delegation (giving a role) | `DelegationService.cs:16`: `IsPlatform` → true | OK, unchanged |

**Other roles:** not affected.
- The extra condition in `GetRoleCellsAsync` only matches the SuperAdmin role.
- The tenant `GetGrantedAsync` branch is unchanged.
- The grid can't add or change SuperAdmin rows: `PermissionsModule.cs:99` refuses platform-only keys, and `TenantRolesAsync` only loads the company's own roles.

**Notes:**
- **N1:** a new menu added later that is **not** platform-only won't show for SuperAdmin unless a migration adds the row. That is correct under your rule, but worth knowing.
- **N2:** the top search is now hidden for SuperAdmin (`Layout.tsx:286`). This also hides its staff search (`GlobalSearch.cs:61`, `users:view`). Staff are still reachable through the Staff page. Is that OK? (Q2)

## 2. CRM calls refused: OK

Every CRM call reaches a 403 on the server, not only a hidden button:

| Area | How the server refuses it |
|---|---|
| Leads, trials (book/approve), sales convert, PT quote, `ptclients`, follow-ups, clients | `[RequirePermission]`: `HasAsync` → 403. SuperAdmin has none of these keys. |
| Collections | `GetScopeAsync` → None → 403 (`Modules/Reports/CollectionsModule.cs:141`) |
| PT sessions, trial days, cash drawer, complimentary | `GetScopeAsync` → None. These used to get **All** for SuperAdmin; now they get None. |
| Sales values: discount, sell direct, sell membership | `GetValueAsync`: no row, so Tick false and 0 % |

- **Web:** "+ Lead" needs `leads:create`. The search needs `leads:view` or `clients:view`. The Today badges no longer check `isPlatform`; they check the rights. Home shows the welcome page when the user has none of the daily-work rights.
- **Test:** `R2SuperAdminTodayTests` covers only leads, follow-ups and clients returning 403.
  - **Suggest (not blocking):** also check `/api/v1/pt-clients`, `/api/v1/reports/collections`, one trials endpoint and one PT sessions endpoint, because before this change those gave SuperAdmin **All**.

## 3. Migration SuperAdminPlatformRights: OK

**a. What it does:**
- Inserts only (`TenantId NULL`): rows for the SuperAdmin role on the listed menus.
- Scope-type keys get All; the others get a plain row.
- No schema change.
- `IsPlatform` is set to 1 at the start and reset to NULL at the end, in both Up and Down, so the repo rule is met.

**b. Re-run safe:** yes. The `NOT EXISTS` check skips any row that is already there.

**c. Shared DB, checked read-only today:**
- 1 SuperAdmin role and 1 SuperAdmin user (no tenant).
- **0** RolePermissions rows for SuperAdmin. That means Down (which deletes all SuperAdmin rows) removes only what Up added.
- `RolePermissions.TenantId` is nullable.
- 81 migrations; the latest is `PerformanceIndexes`. `SuperAdminPlatformRights` is not applied yet.

**d. Test server (release-1.1, 78 migrations):**
- The bundle applies the missing migrations in order, with PerformanceIndexes before this one.
- The SuperAdmin role should have 0 rows there too.
- **Guess:** I can't read that DB. A one-line SELECT before the release would confirm it:
  `SELECT COUNT(*) FROM RolePermissions rp JOIN Roles r ON r.Id = rp.RoleId WHERE r.IsSuperAdmin = 1`

**e. If the migration is NOT applied:**
- SuperAdmin is **not** fully locked out. It keeps Tenants, Menus, Bug reports, Settings values and Max accounts.
- But it loses Today, Branches, Staff, Roles, Permissions, Activity and Club setup.
  - So it can create a tenant but **cannot create the CEO**.
- **Rule:** deploy the code and the migration together. `tools/release.ps1` uses the bundle, so they go together as long as the bundle runs.
- No code change is needed.

## 4. Today client follow-up sections: QUESTION

**What is right:**
- `ClientFollowUpTodaySection` calls `FollowUpListService.ListAsync`, the same service and the same defaults as the Follow-ups page and its badge (`/follow-ups/counts`):
  - mine by default;
  - the top-bar branch/region pick;
  - lead and client reach.
- The new filter `Clients = true` (`Modules/FollowUps/FollowUpsModule.cs:97`) keeps only client rows. Lead rows stay in the lead sections, so nothing is counted twice.
- Branch scope is right: it uses the existing `ClientBranches` reach plus the picked branches.

**Problem:** the lead sections count something different.
- `dueToday` and `overdue` (`Modules/Leads/LeadTodaySections.cs:31-32`) count **leads** in the caller's `leads.view` scope:
  - by the lead's next follow-up date;
  - for any assignee.
- The badge counts **my follow-up rows**. So "lead `dueToday` + `clientDueToday` = Follow-ups › Today badge" is true only for an Own role, such as the SE in the test, with one follow-up per lead.
- **CM, RM, CEO** (Branch or All on leads): the lead section counts the whole branch's leads, but the client section and the badge count only mine. Today's two numbers then mix "everyone's" with "mine".
- **"Overdue or not set"** is a lead-attention count, not follow-ups past due. `clientOverdue` cannot be added to it to get the badge's Overdue.
- **The test:** the last assertion in `R2SuperAdminTodayTests` (`counts.overdue >= 0 == ContainsKey(...)`) is always true, so it proves nothing.

**Q1: which rule do you want?**
- **(a)** Keep it as it is. The client sections are "mine", like the Follow-ups page. Change the claim to "the client sections = Follow-ups › client rows" (true for every role), and drop the always-true assertion.
- **(b)** Make the client sections follow the role's reach for managers (`AllAssignees` for Branch or All). They would then match the lead sections, but no longer the badge.

I recommend (a). It is a test and wording fix only. Add one test with a CM.

## 5. Merge onto integration 8bab5cb: OK

- **`git merge-tree`:** only `docs/PROGRESS.md` conflicts. `TodayPage.tsx` is changed on both sides and merges automatically.
  - hydrogen and helium don't touch `PermissionService`, `FollowUpsModule`, `TodayModule`, `Program.cs` or `Layout.tsx`.
- **Migration order:**
  1. `20261209120000_PerformanceIndexes` (integration)
  2. `20261211095528_SuperAdminPlatformRights` (this branch)
- **Snapshot:** the branch doesn't change `AppDbContextModelSnapshot.cs`, so integration's version (with the indexes) is kept. The branch's Designer file was made before the indexes. That doesn't matter, because the migration changes data only.
- The migration's menu keys are not renamed by hydrogen.

**Safe merge steps for TEAMMATE:**
1. `git fetch`, then `git switch integration` and `git pull` (at 8bab5cb).
2. `git merge --no-ff origin/switch/r2-superadmin-today`.
3. Fix `docs/PROGRESS.md`: keep both sides' lines.
4. Build with 0 warnings. Then:
   - `dotnet ef migrations list`: SuperAdminPlatformRights is last;
   - `dotnet ef migrations has-pending-model-changes`: none.
5. Run the tests: `PermissionTests`, `R2SuperAdminTodayTests`, `TodayTests`, `FollowUp*`, plus the full integration suite, and `pnpm test:ui` (`access`, `theme`, `today`).
6. Back up the shared DB into `backups/`, then apply the migration. It is a data-only insert.
7. Sign in as SuperAdmin and check:
   - welcome page;
   - Tenants → new company → create CEO;
   - Branches, Staff, Permissions, Activity, Club setup › Regions;
   - Settings › Max accounts;
   - no Leads, Clients, Follow-ups, "+ Lead" or search.
8. Push integration. Don't tag until Q1 is answered.

## Verdict
**OK to merge after Q1 is answered.** No security FIX.

- **Must:** the migration ships with the code (3e).
- **Q1:** the Today totals rule for managers (section 4). I recommend (a): reword, drop the always-true assertion, and add a test with a CM.
- **Q2:** is it OK that SuperAdmin loses the top search for staff?
- **Suggest:** add 403 tests for PT clients, collections, trials and PT sessions.
