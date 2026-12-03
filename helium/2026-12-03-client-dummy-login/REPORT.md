# HELIUM AGENT Report — `client-dummy-login` (Test-Only Client Sign-In & My Membership)

- **Branch**: `helium/client-dummy-login` (from `origin/integration`)
- **Date**: 2026-12-03

## What Changed

### 1. Test-only client dummy sign-in API
- Added `ClientAuthOptions` reading `ClientAuth:DummyCode` from configuration (no hard-coded fallback in C# source; configured only in `appsettings.Development.json`, omitted from `appsettings.json`).
- Added `POST /api/v1/auth/client/login` (cookie + bearer token) and `POST /api/v1/auth/client/mobile/login` (mobile refresh token), plus `AuthService.LoginClientAsync` and `TokenService.CreateClientAccessToken`.
- **Environment guard**: Refuses with `403 Forbidden` whenever the host environment is not `Development`, `Test`, or `Testing` (even if `ClientAuth:DummyCode` is set in configuration), and refuses if `ClientAuth:DummyCode` is empty/missing.
- **Eligibility & lock rules**:
  - Normalizes mobile via `Mobile.ToE164`.
  - Allows only existing, active, non-deleted converted clients (`UserType == Client` and `Customer.IsClient == true`) in active tenants; leads, staff, and unknown numbers receive the generic `"Invalid mobile number or code."` with no "number not found" hint.
  - Shares per-IP rate limiting (`LoginRateLimitFilter` via `IRateLimitedLogin`) and per-account lockout (`5` failed attempts in `15` minutes locks the account for `15` minutes; supports multi-tenant choice `409 Conflict` when a mobile belongs to clients in multiple tenants).
  - Constant-time code comparison (`CryptographicOperations.FixedTimeEquals`).
- **Files**:
  - `server/src/FL.Api/Modules/Auth/AuthService.cs`
  - `server/src/FL.Api/Modules/Auth/AuthController.cs`
  - `server/src/FL.Api/Modules/Auth/TokenService.cs`
  - `server/src/FL.Api/Infrastructure/RateLimiting/AuthRateLimits.cs`
  - `server/src/FL.Api/appsettings.Development.json`

### 2. Strict client/staff authorization isolation & self-only client data endpoint
- Added `AppClaims.UserType` (`Staff` / `Client`) and `AppPolicies` (`Staff`, `Client`, `AnyUser`) in `TenantContext.cs` and `Program.cs`.
- Updated `DefaultPolicy` and `FallbackPolicy` to require `UserType == Staff`, automatically blocking client tokens (`403 Forbidden`) from all staff endpoints (including `/api/v1/clients/*`, `/api/v1/leads/*`, `/api/v1/search`, `/api/v1/people/lookup`, `/api/v1/users`).
- Marked `GET /api/v1/auth/me` with `AppPolicies.AnyUser` and added `UserType` to `MeResponse`.
- Added `GET /api/v1/client/me` (`ClientPortalController` / `ClientPortalService`) gated by `AppPolicies.Client` (staff tokens receive `403 Forbidden`). Derives identity strictly from JWT claims (`ITenantContext`) and returns only the signed-in client's own profile, membership status/dates/balance, PT package session summary, and plans.
- **Files**:
  - `server/src/FL.Api/Infrastructure/Tenancy/TenantContext.cs`
  - `server/src/FL.Api/Program.cs`
  - `server/src/FL.Api/Modules/Clients/ClientPortalModule.cs`
  - `server/openapi.json` (regenerated)

### 3. Minimal mobile-friendly client web screens (none existed yet)
- No client screen existed in `apps/web` previously, so built minimal mobile-first screens matching the `design/fitness/features/client-app` shell and kept the `/client` shell modular so HYDROGEN's upcoming PT session booking/list tabs can plug in cleanly:
  - `/client/login` (`ClientLoginPage`): `+91` mobile + verification code form, multi-gym picker on `409`, link to `/login`.
  - `/client` (`ClientHomePage`, guarded by `ClientProtected`): mobile-first `.mapp` layout showing My profile, My membership (status, validity, days left, balance due), PT sessions summary bar (unlocked/usable/on-hold or empty state), and Plans list, plus bottom navigation shell ready for HYDROGEN's PT session tabs.
  - Updated `Protected` staff route guard and `LoginPage` so signed-in clients are kept on `/client` and cannot open staff pages.
- **Files**:
  - `apps/web/src/pages/clients/ClientPortalPages.tsx`
  - `apps/web/src/App.tsx`
  - `apps/web/src/auth.tsx`
  - `apps/web/src/pages/AuthPages.tsx`
  - `apps/web/src/styles.css`
  - `apps/web/src/generated/schema.d.ts` (regenerated)

### 4. Tests added
- `.NET` integration tests (`server/tests/FL.IntegrationTests/Tenancy/ClientAuthTests.cs`):
  - `Client_dummy_login_works_in_development_and_test_and_returns_self_only_data`
  - `Client_dummy_login_is_refused_in_production_and_when_unconfigured`
  - `Wrong_code_and_non_client_mobiles_follow_lock_rules_without_number_not_found_hint`
  - `Client_token_blocks_other_clients_and_staff_endpoints_and_staff_cannot_open_client_portal`
- Playwright E2E spec (`apps/web/e2e/specs/client-login.spec.ts`):
  - Verifies `/client/login` and `/client` at phone viewport (`390x844`) with zero horizontal overflow, generic errors for unconverted leads and wrong codes, sign-in with config dummy code, My membership view, session persistence across reload, staff-route redirect back to `/client`, and logout.

## Tests & Build Run

| Check | Scope | Result |
| --- | --- | --- |
| `dotnet test server/tests/FL.IntegrationTests/FL.IntegrationTests.csproj --filter "FullyQualifiedName~ClientAuthTests\|FullyQualifiedName~AuthAndTenancyTests\|FullyQualifiedName~MobileAuthTests\|FullyQualifiedName~RateLimitTests\|FullyQualifiedName~ClientTests"` | Throwaway LocalDB (`FitnessLabs_Test_*` via `ApiFixture`) | Passed: 34/34 (0 failed, 0 skipped, 36s) |
| `pnpm.cmd --filter web test:e2e client-login.spec.ts auth-screens.spec.ts` | Throwaway LocalDB `FitnessLabs_E2E_Helium`, ports 5283 (API) / 5293 (Web) | Passed: 6/6 (44.2s) |
| `pnpm.cmd web:build` | Web (`tsc --noEmit && vite build`) | Passed (built in 309ms) |

## What Could Not Be Done
- Individual PT session booking/listing screens were not built (HYDROGEN is building PT sessions in parallel); the `My membership` page renders the PT package summary and provides the `.mapp` tab shell for those screens to plug into.
- Did not run the full 76+ test Playwright suite or full `FL.IntegrationTests` suite outside the auth, tenancy, rate-limit, and client test suites.
