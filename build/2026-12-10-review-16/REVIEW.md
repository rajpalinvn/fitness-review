🏗️ BUILD AGENT · fitness-labs · rajpal/stage-6-trials · 849bbba

# Review 16: re-check of switch/release1-prep (9738ac9 → ce0bb0e)

- **Commits:** 014a23c and ce0bb0e.
- **Read-only:** I changed no code and no database. I didn't run any tests; this review comes from reading the diff and the code.
- **Paths** are under `server/src/FL.Api/` unless they start with `apps/`.

| # | Check | Verdict |
|---|---|---|
| 1 | Screen rule | **OK** |
| 2 | MXM "My sessions" removed; Trainer sessions page | **OK.** One small **FIX** (branch filter on the session rows) |
| 3 | Sign-out fix | **OK** |
| 4 | Refresh limits and back-off | **OK** |
| 5 | Multi-account on, and the account limit per environment | **OK** |
| 6 | Trainer availability: only the trainer edits | **OK** |
| 7 | Demo login code | **FIX:** `Modules/Auth/AuthService.cs:349` |

## 1. Screen rule: OK
- **Width picks the layout, and it changes live on resize:**
  - `apps/web/src/useMedia.ts` holds `WIDE = "(min-width: 768px)"`, and `matchMedia` re-renders on `change`.
  - `Layout.tsx` shows the bottom tabs only when `trainerLike && !wide`.
  - The `trainer-app` class and its separate tablet CSS are gone, so from 768 px the Trainer has the same sidebar layout as everyone.
- **Client:** `ClientPortalPages.tsx:264-310` uses the sidebar layout from 768 px with a member menu, and the phone screens below it.
- **The role only picks menu items.**
  - `me.isTrainer` is a server flag (`Role.IsTrainerRole`).
  - The `roleShort === "MXM"` check is removed.
  - The only remaining role strings are the timeline filter chips (`ProfileParts.tsx:23-24`). Those are labels, not checks.
- **One place for the breakpoint:** `WIDE` in `useMedia.ts`.
  - The CSS media queries must repeat 768 px, because CSS can't import a JS value.
  - `Layout.tsx:46 TABLET` (861–1024) is the staff rail range. It's separate from the layout rule and fine.
- **Tests:** `role-screens.spec` checks MXM, Trainer and CM at 390 and 1280.

## 2. Trainer sessions: OK, one small FIX
- **Removed:** "My sessions". **Added:** "Trainer sessions" (`/pt/trainers`), shown to anyone with `pt.sessions` who isn't a trainer or a platform user (`Layout.tsx`).
- **Trainers in the list:** these come from `GET /trainers/availability`, which already follows the caller's scope.
- **Server:** `GET /api/v1/pt-sessions/trainer-sessions`, in `Modules/PtSessions/PtSessionsModule.cs` (`TrainerSessionsAsync`, `TrainerInReachAsync`):

| Caller's scope | Result |
|---|---|
| None | 403 |
| Own | Only themself; asking for another trainer gives 403 |
| Branch | The trainer must share one of the caller's branches. **An MXM asking for a trainer from another branch gets 403.** Tested in `PtSessionsTests` (+34). |
| All | Any trainer |

- **Other checks:** the company is checked, a deleted user gives 404, and it returns 100 rows per page.
- **Booking** reuses the existing `POST pt-sessions/people/{id}/request` (`BookPtSessionDialog`), so its own checks apply. There's no new write path.
- **FIX (small):**
  - **What:** for a Branch caller, the query returns **all** of that trainer's sessions, including sessions at branches the caller doesn't cover (`s.TenantId == tenantId && s.TrainerUserId == targetTrainerId`).
  - **Example:** the trainer works at A and B; the MXM of A also sees B's clients and sessions.
  - **Fix:** in `TrainerSessionsAsync`, when `scope == Branch`, add `.Where(s => branches.Contains(s.BranchId))`.
  - **Test:** add one: a trainer in A and B, and the MXM of A sees only A's rows.

## 3. Sign-out: OK
- **Order:** `apps/web/src/auth.tsx` `logout`:
  1. `markSignedOut()` writes the localStorage marker;
  2. `sendLogout()` sends `fetch(..., keepalive: true)`, which survives a page change or a closed tab, and clears the marker only after a 2xx;
  3. `endSession()` clears the local session.
- **On the next page load:** if the marker is still there, the app sends the logout again and **does not** run the start-up refresh. You land signed out, even after an F5 straight after Sign out, or if the server was briefly unreachable.
- **A new sign-in** clears the marker (`clearSignedOut` on login and on client login), so an old marker can't sign the new session out.
- **Can a user stay signed in?** No path found.
  - If the server never receives the logout (offline for good), the cookie stays valid on the server, but this browser never uses it: every load first tries the logout again.
  - Another tab that is already open keeps its access token until it expires, then refreshes. The marker is per browser, so once the logout reaches the server that refresh gets 401.
  - **Low:** a tab left open while the logout is still undelivered could refresh with the old cookie. This needs the server to be unreachable, and the next load fixes it.
- **Test:** `auth-screens.spec` (+70) covers reload straight after Sign out.

## 4. Refresh limits and back-off: OK
- **Per session:** `Infrastructure/RateLimiting/AuthRateLimits.cs`, `RefreshSessionLimiter` and `RefreshSessionLimitFilter`.
  - 10 per minute per **hash** of the refresh token (web cookie, phone body, or the parked-account slot). The token itself is never stored.
  - It applies to web refresh, mobile refresh and the account switch (`[ServiceFilter<RefreshSessionLimitFilter>]` ×3).
  - It sends Retry-After.
- **Per IP:** 600 per minute, a flood guard only. One office stays far below it, since each user needs about 1 refresh per access-token lifetime.
- **Settings:** `RateLimiting__RefreshPerSessionPerMinute` and `__RefreshPerIpPerMinute`, both documented in `deploy/README.md`.
- **Client back-off** (`apps/web/src/api.ts`):
  - one quick retry after 1 s;
  - then pauses of 5 s, 15 s, 30 s and 60 s (60 s at most), or the server's Retry-After if that is longer;
  - inside a pause, every request gets "failed" at once, with no request sent;
  - after a 401, nothing is retried until the next sign-in;
  - a sign-in resets the back-off.
- **No endless loop:** at most 1 refresh attempt per minute per tab after a long outage. **No office lock-out:** the limit is per session, not per IP.
- **Tests:** `RateLimitTests` (+37): 11 refreshes on one token → 429, and many sessions from one IP → all OK.

## 5. Multi-account on, and the account limit: OK
- **On by default:** `appsettings.json`, `MultiAccount.Enabled: true`. `false` is only a kill switch.
- **Starting limit per environment:** `MaxAccountsByEnvironment` holds Development 20, Test 20, Staging 20, Production 5.
  - `Modules/Auth/MultiAccountLimit.cs` reads it as `Default = Clamp(StartingMaxAccounts(environment.EnvironmentName), 1, 20)`.
- **How the release package picks the value:**
  - `tools/release.ps1` leaves out the per-environment `appsettings.*.json`, which is why the map is in `appsettings.json`.
  - The environment comes from `ASPNETCORE_ENVIRONMENT` in `web.config` (`deploy/web.config.template:15`, `__Production_or_Test__`).
  - Live = `Production` gives **5**. An unknown name falls back to `MaxAccounts` (5).
- **Note:** this is only the starting value. Once the SuperAdmin saves a value in Settings (1–20), the saved value wins in every environment.
- **Live only starts at 5 if `ASPNETCORE_ENVIRONMENT` is exactly `Production`.** It is case-insensitive, but a typo such as "Prod" also gives 5 (fallback). Staging must say `Staging` to get 20.
- **Test header:** it is now `IsDevelopment()` only (`AccountSwitchService.cs:35`). The review 14 FIX is done.

## 6. Trainer availability: OK
- **Server:** `Modules/Trainers/TrainerAvailabilityModule.cs`.
  - `canEdit = trainerId == Me && scope != None`, for slots and leave alike, whatever the scope.
  - Anyone else gets 403 "Only the trainer can change their own availability and leave."
  - `pt.availability` now means **view**: Own = myself, Branch = the trainers of my branches (only the shared branches are shown), All = every trainer.
- **Web:** `TrainerAvailabilityPage.tsx` hides the edit controls when `canEdit` is false.
- **Tests:** `TrainerAvailabilityRuleTests` (+86) and `trainer-availability.spec` (+44).
  - MXM, CM, RM and CEO get 403 on edit.
  - The trainer can edit slots and leave on every branch.
  - The old tests that had the MXM editing were updated (`ReviewSixB2Tests`, `PtQuoteTests`).

## 7. Demo login code: FIX
**How it is switched today:**
- **Setting:** `ClientAuth:DummyLoginEnabled` plus `ClientAuth:DummyCode`.
  - Env vars: `ClientAuth__DummyLoginEnabled`, `ClientAuth__DummyCode` (`deploy/web.config.template:21-22`, `deploy/README.md:98-99`).
- **Check:** `AuthService.cs:346-349` allows it when `DummyLoginEnabled == true && !environment.IsProduction()`.
- **Local:** `appsettings.Development.json` has `DummyCode 1234`, `DummyLoginEnabled false`. Set it to true in user-secrets, or in the json, to use it locally.

**Problem:** **Staging is not blocked.** If `ASPNETCORE_ENVIRONMENT=Staging` and someone sets `DummyLoginEnabled=true`, any client account on Staging can be opened with the demo code. The rule says impossible on Staging and Live.

**FIX `AuthService.cs:349`:** change it to

```csharp
&& (environment.IsDevelopment() || environment.IsEnvironment("Test"));
```

- Then fix the comment at `:348` and `deploy/README.md:98`: "only Development and Test; ignored on Staging and Production".
- Add a test for each case:
  - Staging with the flag on → 401;
  - Production with the flag on → 401;
  - Test with the flag on → OK.

**What DEPLOY must set per environment:**

| Environment | `ASPNETCORE_ENVIRONMENT` | `ClientAuth__DummyLoginEnabled` | `ClientAuth__DummyCode` |
|---|---|---|---|
| Local | Development | `true` if wanted (user-secrets) | 1234, or your own |
| Test | **Test** | **true** (all accounts are demo) | a 4-digit code, kept in the server env only, not in git |
| Staging | **Staging** | false. After the fix it is ignored even if true. | leave the placeholder empty |
| Live | **Production** | false. Ignored even if true. | empty |

## Verdict
**Two small FIXes first, then ready for TEAMMATE merge + Release 1 tag:**
1. `AuthService.cs:349`: demo login only in Development and Test.
2. `PtSessionsModule.cs`, `TrainerSessionsAsync`: Branch scope sees only sessions in the caller's branches.

Each is about one line plus one test. Everything else is OK.
