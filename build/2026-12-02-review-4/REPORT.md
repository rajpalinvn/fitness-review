# Review 4: follow-up Batch 1+2 (integration ff59810, since 08ed1f4)

🏗️ BUILD AGENT · fitness-labs · rajpal/stage-6-trials · 849bbba

Read-only: no app code changed, no commits.
- **Scope:** 318b2d3 (follow-up types and outcomes as company lists, the two-step Log outcome, the next follow-up checkbox, Settings › Follow-ups), merged in 2371e20. Nothing else was merged after it.
- **How it was checked:** one reviewer read the diff; I re-read M1 on both sides myself. Everything comes from reading the code, not running it.

## High
None found.

## Medium

**M1. The server and the web disagree on who may set the next step after a "Not interested" (AskLost) outcome.** Confirmed by reading.
- Server, `server/src/FL.Api/Modules/Leads/LeadFollowUps.cs:280-282`: anyone who is not the owner gets "Only save the outcome", whether or not they have `leads.markLost`.
- Server, `:304-306`: the owner must give a no-next reason when there is no next follow-up.
- Web, `apps/web/src/pages/leads/FollowUpDialogs.tsx:192-194`: the "only save" path depends on `lead.can.markLost`, not on who the owner is.
- Scenario 1: a manager with markLost who isn't the owner ticks "keep the lead". The dialog offers the next step, and the server rejects the save.
- Scenario 2: an owner without markLost reach gets the web's "only save" path. The server then asks "Choose why there is no next follow-up", which that screen doesn't show.
- Fix: one rule in both places, either "is the owner" or "has markLost reach". Add tests for both cases.

**M2. Code still creates "Call" and "Visit" follow-ups, but an admin can switch those types off or change where they are used.** Confirmed by reading.
- Where:
  - `server/src/FL.Api/Modules/FollowUps/FollowUpListsModule.cs` SaveTypeAsync locks only `MadeBy == System` rows. Call, WhatsApp, Visit and Trial visit have a `SystemKey` but are `MadeBy=Staff`.
  - `TypeByKeyAsync` (`:96`) ignores `IsActive` and `UsedOn`.
  - `LeadOwnership.cs:73, 192, 263, 314, 337, 384` keep creating Call or Visit rows on owner change and cross-branch work.
- Scenario: the admin switches off "Visit", or sets "Call" to Leads only. Owner change and cross-branch work still create rows of that type, including on clients. Those rows then show a switched-off type, or a type not meant for clients.
- Fix: for rows with a `SystemKey`, lock IsActive, UsedOn and Channel. Or let the code fall back to another type. If switching off Call should be allowed, that is your decision.

## Low
- **L1. A type that an outcome uses as its default next can still be switched off** (FollowUpListsModule.cs; `RequireCoverageAsync` ignores DefaultNext). The Log outcome dialog then opens on a switched-off type, and the save is rejected. Fix: refuse to switch off the type, or clear those defaults in the same save.
- **L2. A duplicate name saved at the same moment gives 500, not 409.** The name check is `AnyAsync` and then save; the unique index `UX_FollowUpTypes_TenantId_Name` (and its outcomes twin) then throws. Fix: catch the unique-index error (2601/2627) and return 409. Likely.
- **L3. Reorder has no RowVersion check** (`ReorderTypesAsync` / `ReorderOutcomesAsync`). Only the sort order can be overwritten, so the effect is cosmetic.
- **L4. With more than one API instance, other instances use stale lists for up to 30 minutes.** The list cache uses the in-process counter `FollowUpSetupCacheVersion`. That affects the type and outcome checks in Add and Log outcome. It is the same limit as the existing cache pattern.

## Checked and OK
- **Type backfill:**
  - covers every tenant, including tenants with no seed (a CROSS JOIN over the tenants);
  - throws if a key is missing or if a FollowUp ends up with no TypeId or TypeName.
- **Outcome backfill:** the old values 1–5 map to the default outcome ids, and a gap throws. The new check on FollowUps fits the old closed rows.
- **Snapshots:**
  - TypeName and the outcome's name, group, effect and text are copied onto each row.
  - History reads these copies, so a rename doesn't rewrite it. Only the icon is live.
  - Old names are kept ("Visit planned", "Free trial planned").
- **Platform access in migrations:** `IsPlatform` is set and reset around every write to an RLS table, in both Up and Down.
- **Row-level security:** filter and block predicates on all three new tables, dropped in Down.
- **Keys and uniqueness:**
  - foreign keys on (TenantId, Id) for FollowUps→Types, FollowUps→Outcomes, DefaultNext→Types, and both sides of the OutcomeTypes table;
  - unique (TenantId, Name) on both lists;
  - a filtered unique index on (TenantId, SystemKey).
- **System types:** Payment expected and Trial ended can only be renamed. Code finds them by key, never by name, and there is no delete endpoint.
- **Payment index:** `UX_FollowUps_SaleId_OpenPayment` is still correct without the type filter, because only payment rows have a SaleId.
- **Ids from another tenant:**
  - edits by id go through the tenant filter;
  - TypeIds and DefaultNext are checked against the company's own types;
  - Add and Log outcome use `ListsOfAsync(lead.TenantId)`.
- **Permissions:** the admin endpoints use `RequirePermission("follow-up-settings", …)`. The migration gives View to every role and View/Create/Edit to the top role.
- **New tenant:** types are seeded before the first save and outcomes after it, in one transaction (`TenantsModule.cs:61, 67`).
- **Lost:** AskLost → Lost still checks the `leads.markLost` reach, and a client can't be marked Lost.

## Missing tests
- **AskLost (M1):** a non-owner manager with markLost keeps the lead and sets a next follow-up; an owner without markLost logs AskLost.
- **Keyed types (M2):** switch off Call or Visit, or change its UsedOn, then do an owner change or a cross-branch action.
- **Default next (L1):** switch off a type that is an outcome's default next.
- **Other tenant's ids:** sent in PUT types / outcomes, TypeIds and DefaultNextTypeId → 404 or 400.
- **Reorder:** a missing or foreign id → 409.
- **Migration backfill:** run it on a database with old enum rows in 2 tenants. The current tests only seed new data.
- **Permissions:** a non-top role is refused on POST and PUT.

## Open questions
1. AskLost: who decides the next step, the owner or anyone with markLost (M1)?
2. May an admin switch off Call, WhatsApp, Visit or Trial visit (M2)?
