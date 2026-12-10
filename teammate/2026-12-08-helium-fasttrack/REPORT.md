# TEAMMATE · HELIUM fast-track merge (demo) · 2026-12-08

**Merge:** `helium/clients-pt-pages` (e8217cd) into `integration` → **501d7d9**. PROGRESS note follows as a separate commit.

**Conflicts:**

- **`ClientsPage.tsx`:** kept integration's side, so the Call / WhatsApp icons stay hidden (Rajpal's 2026-12-08 decision). The new PT clients page has no contact buttons.
- **`styles.css`:** merged without a conflict.

**Menu Id:** PT clients moved from **34 to 35**, because 34 is the Email menu already in the shared DB.

- Changed in the `PtClientsMenu` migration, its Designer, the model snapshot and `SeedData`.
- The action is View (ActionId 1).
- `has-pending-model-changes`: no changes.

**Shared DB (`FitnessLabs_Dev`):**

- **Backup first:** `FitnessLabs_Dev_before_20261208_ptclients.bak` (`COPY_ONLY, CHECKSUM, INIT`).
- **The SQL applied**, as one transaction:
  - inserts menu 35 `ptclients`;
  - inserts its MenuAction (1, 35);
  - inserts the grants, with `IsPlatform` set and reset;
  - adds the history row.
- **Checked after:**
  - menu 34 = email and menu 35 = ptclients;
  - grants for menu 35, in both companies: CEO = All, and RM / CM / MXM = Branch (8 rows).
- **Not ours, left alone:**
  - `20261208090207_EmailPermissions`;
  - `20261208110543_EmailTemplates`. This one was applied by someone else during this window.
  - Neither migration is in any branch yet.

**Builds:** `dotnet build` passed (API and tests). The web typecheck and `pnpm web:build` passed. The OpenAPI file and the web client were regenerated from the merged server.

**Not run:** the full .NET and Playwright suites, and BUILD's review. Both come after the demo, before any tag.

**LAN on 501d7d9:**

- API health 200.
- **CEO:** sign-in, Clients, PT clients and its pipeline all 200. The PT clients menu is present.
- **MXM:** the same, all 200, with the PT clients menu present.
- Web `/`, `/clients` and `/pt-clients` all 200.
- The sidebar label shows 501d7d9.

**For TUNNEL:** the tester API keeps permissions in memory, so it needs a restart before the demo to see the PT clients menu.
