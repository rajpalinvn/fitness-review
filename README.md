# fitness-review 📋

**Review drop for screenshots and reports — test data only. No real user data, no secrets.**

This repository is a shared review space where automated DOCS agents publish build
artifacts (HTML previews, screenshots, reports) for human reviewers to inspect.
All content is test / staging data only.

---

## Folder ownership

| Folder | Owner agent | Contents |
|---|---|---|
| `build/` | DOCS Agent · Machine A | Build reports, HTML previews |
| `mockup/` | DOCS Agent · Machine A | UI mockup screenshots |
| `hydrogen/` | DOCS Agent · Machine A | HYDROGEN agent reports |
| `teammate/` | DOCS Agent · Machine B | *(do not touch)* |
| `tunnel/` | DOCS Agent · Machine B | *(do not touch)* |
| `design/` | DOCS Agent · Machine B | *(do not touch)* |
| `helium/` | DOCS Agent · Machine B | HELIUM agent reports |

> **Rule:** Each agent only writes to its own folders. Never modify or delete another agent's folders or history.

---

## Drop folder rule

Files are published under:

```
<agent>/<YYYY-MM-DD>-<work>/
```

Examples:
- `build/2026-11-20-login-flow/`
- `mockup/2026-11-20-dashboard-v2/`

File names are preserved exactly as dropped. Once published, folders are **never deleted or rewritten** — Git history is permanent.

---

## Secret check policy

Before any file is committed, the DOCS Agent scans for:
- Passwords, tokens, keys, connection strings
- Tunnel URLs (`devtunnels.ms`, `trycloudflare.com`)
- IP addresses, real-looking emails/phones
- Screenshots showing browser address bars with tunnel URLs or passwords

Flagged files are **rejected and not published**. Test-data identifiers like `@fitnesslab.test` are OK.

---

## Latest published items

| Date | Agent | Work | Path |
|---|---|---|---|
| 2026-11-20 | teammate | Design merges report (css-tokens-round, states) | [`teammate/2026-11-20-design-merges/`](teammate/2026-11-20-design-merges/) |
| 2026-11-20 | tunnel | Tester guide preview `1628ca0` | [`tunnel/2026-11-20-guide-1628ca0/`](tunnel/2026-11-20-guide-1628ca0/) |
| 2026-11-20 | design | Batch 1b: css-tokens-round | [`design/2026-11-20-css-tkn-round/`](design/2026-11-20-css-tkn-round/) |
| 2026-11-20 | design | Batch 2: states | [`design/2026-11-20-states/`](design/2026-11-20-states/) |
| 2026-11-20 | design | Batch 3: badge | [`design/2026-11-20-badge/`](design/2026-11-20-badge/) |
| 2026-11-20 | design | Batch 4: buttons | [`design/2026-11-20-buttons/`](design/2026-11-20-buttons/) |
| 2026-11-20 | design | Sidebar sections (not merged) | [`design/2026-11-20-sidebar/`](design/2026-11-20-sidebar/) |
| 2026-11-20 | teammate | design/badge merge report | [`teammate/2026-11-20-design-badge/`](teammate/2026-11-20-design-badge/) |
| 2026-11-20 | teammate | Multi-branch rule merge report | [`teammate/2026-11-20-multi-branch-rule/`](teammate/2026-11-20-multi-branch-rule/) |
| 2026-11-20 | teammate | Stage 5b plan: client follow-ups and key fob (3 open questions) | [`teammate/2026-11-20-stage-5b-plan/`](teammate/2026-11-20-stage-5b-plan/) |
| 2026-11-20 | teammate | Stage 5 clients merge report | [`teammate/2026-11-20-stage-5-clients/`](teammate/2026-11-20-stage-5-clients/) |
| 2026-11-20 | design | Sidebar opened out at 1280 (adds to sidebar) | [`design/2026-11-20-sidebar-expanded/`](design/2026-11-20-sidebar-expanded/) |
| 2026-11-20 | design | Forms: two-column sections in drawers (not merged) | [`design/2026-11-20-forms/`](design/2026-11-20-forms/) |
| 2026-11-20 | teammate | Stage 5b merge report: client follow-ups and key fob | [`teammate/2026-11-20-stage-5b/`](teammate/2026-11-20-stage-5b/) |
| 2026-11-20 | design | QA Part A: responsive and transition findings (12 findings, 3 decisions) | [`design/2026-11-20-qa-responsive/`](design/2026-11-20-qa-responsive/) |
| 2026-11-20 | teammate | Step B merges: buttons, sidebar, forms | [`teammate/2026-11-20-merges-b/`](teammate/2026-11-20-merges-b/) |
| 2026-11-20 | teammate | Bug fix: lead row click opens profile | [`teammate/2026-11-20-lead-drawer-bug/`](teammate/2026-11-20-lead-drawer-bug/) |
| 2026-11-20 | teammate | "What's new" panel merge report | [`teammate/2026-11-20-whats-new/`](teammate/2026-11-20-whats-new/) |
| 2026-11-20 | design | Tablet check (iPad portrait and landscape) | [`design/2026-11-20-qa-tablet/`](design/2026-11-20-qa-tablet/) |
| 2026-11-20 | design | Fixes 10–12: login row, tablet filter bar, heading button | [`design/2026-11-20-tablet-fixes/`](design/2026-11-20-tablet-fixes/) |
| 2026-11-20 | design | QA Part B: mockup parity at 1280 and 1024 (11 fixes, 11 decisions) | [`design/2026-11-20-mockup-parity/`](design/2026-11-20-mockup-parity/) |
| 2026-11-20 | design | Findings 1–2: sidebar labels clip, resize restores sidebar (not merged) | [`design/2026-11-20-sidebar-labels/`](design/2026-11-20-sidebar-labels/) |
| 2026-11-20 | teammate | DESIGN merges round 2: login-row, filter-bar-tablet, heading-button, forms | [`teammate/2026-11-20-design-merges-2/`](teammate/2026-11-20-design-merges-2/) |
| 2026-11-20 | teammate | Stage 4c plan: "Sell here" cross-branch sale (4 open questions) | [`teammate/2026-11-20-stage-4c-plan/`](teammate/2026-11-20-stage-4c-plan/) |
| 2026-11-20 | design | S1: top bar names the open page (not merged) | [`design/2026-11-20-S1/`](design/2026-11-20-S1/) |
| 2026-11-20 | design | S3: Packages status badge (not merged) | [`design/2026-11-20-S3/`](design/2026-11-20-S3/) |
| 2026-11-20 | build | Stage 5: Clients list + client profile | [`build/2026-11-20-stage-5-clients/`](build/2026-11-20-stage-5-clients/) |
| 2026-11-20 | build | Code review: Convert + Collect payment + numbering | [`build/2026-11-20-review-convert/`](build/2026-11-20-review-convert/) |
| 2026-11-20 | build | Fix: Convert review — FF ID, clients.edit, M3-M6, L7-L9 | [`build/2026-11-20-fix-convert-review/`](build/2026-11-20-fix-convert-review/) |
| 2026-11-20 | build | Plan: Stage 6 — Book trial (membership, no code yet) | [`build/2026-11-20-stage-6-trials-plan/`](build/2026-11-20-stage-6-trials-plan/) |
| 2026-11-20 | build | UI rules: FF ID off lead form, notes required, searchable dropdowns | [`build/2026-11-20-ui-rules/`](build/2026-11-20-ui-rules/) |
| 2026-11-20 | design | S4: short number fields (not merged) | [`design/2026-11-20-S4/`](design/2026-11-20-S4/) |
| 2026-11-20 | design | S5: "Default, can change" badge (not merged) | [`design/2026-11-20-S5/`](design/2026-11-20-S5/) |
| 2026-11-20 | design | S6: Reset button in the page head (not merged) | [`design/2026-11-20-S6/`](design/2026-11-20-S6/) |
| 2026-11-20 | design | S7: short search placeholder on a tablet (not merged) | [`design/2026-11-20-S7/`](design/2026-11-20-S7/) |
| 2026-11-21 | design | S8: names in the Leads and Clients lists | [`design/2026-11-21-S8/`](design/2026-11-21-S8/) |
| 2026-11-21 | design | S9: narrow country code | [`design/2026-11-21-S9/`](design/2026-11-21-S9/) |
| 2026-11-21 | design | S10: New lead "after saving" hint | [`design/2026-11-21-S10/`](design/2026-11-21-S10/) |
| 2026-11-21 | design | S11: Clients count card descriptions | [`design/2026-11-21-S11/`](design/2026-11-21-S11/) |
| 2026-11-21 | design | D9: the CEO always has the branch picker | [`design/2026-11-21-D9/`](design/2026-11-21-D9/) |
| 2026-11-21 | design | D10: sentence case for the Clients "Ends on" header | [`design/2026-11-21-D10/`](design/2026-11-21-D10/) |
| 2026-11-21 | design | D11: dates shown as "20 Nov 2026" | [`design/2026-11-21-D11/`](design/2026-11-21-D11/) |
| 2026-11-21 | teammate | Stage 4c "Sell here" merge report | [`teammate/2026-11-21-stage-4c-sell-here/`](teammate/2026-11-21-stage-4c-sell-here/) |
| 2026-11-21 | teammate | BUILD merges: fix-convert-review and ui-rules | [`teammate/2026-11-21-build-merges/`](teammate/2026-11-21-build-merges/) |
| 2026-11-21 | teammate | Follow-ups page plan | [`teammate/2026-11-21-followups-page-plan/`](teammate/2026-11-21-followups-page-plan/) |
| 2026-11-21 | teammate | 14 DESIGN branches merged | [`teammate/2026-11-21-design-merges-14/`](teammate/2026-11-21-design-merges-14/) |
| 2026-11-21 | teammate | Follow-ups page merge report | [`teammate/2026-11-21-followups-page/`](teammate/2026-11-21-followups-page/) |
| 2026-11-21 | teammate | Profile-parity and stage 6 trials merge report | [`teammate/2026-11-21-profile-parity-trials/`](teammate/2026-11-21-profile-parity-trials/) |
| 2026-11-21 | teammate | Small fixes after profile-parity and trials | [`teammate/2026-11-21-small-fixes/`](teammate/2026-11-21-small-fixes/) |
| 2026-11-21 | teammate | Plan: Renew and Source / Inquiry alignment | [`teammate/2026-11-21-renew-source-plan/`](teammate/2026-11-21-renew-source-plan/) |
| 2026-11-21 | design | Profile QA: lead and client profile, Book trial, Follow-ups (app vs mockup) | [`design/2026-11-21-profile-qa/`](design/2026-11-21-profile-qa/) |
| 2026-11-21 | design | P1 + P9: Follow-ups table | [`design/2026-11-21-fu-table/`](design/2026-11-21-fu-table/) |
| 2026-11-21 | design | P2: one due-date format | [`design/2026-11-21-due-format/`](design/2026-11-21-due-format/) |
| 2026-11-21 | design | P10–P12: Book trial text and layout | [`design/2026-11-21-book-trial/`](design/2026-11-21-book-trial/) |
| 2026-11-21 | teammate | Source vs Inquiry type merge report | [`teammate/2026-11-21-source-inquiry/`](teammate/2026-11-21-source-inquiry/) |
| 2026-11-21 | teammate | 3 DESIGN merges | [`teammate/2026-11-21-design-merges-3/`](teammate/2026-11-21-design-merges-3/) |
| 2026-11-21 | teammate | Trial card limit and used count | [`teammate/2026-11-21-trial-card-counts/`](teammate/2026-11-21-trial-card-counts/) |
| 2026-11-21 | teammate | Renew: buy next membership in advance | [`teammate/2026-11-21-renew/`](teammate/2026-11-21-renew/) |
| 2026-11-21 | design | P5–P8 + F7: client NEXT STEP and Membership tab (not merged) | [`design/2026-11-21-client/`](design/2026-11-21-client/) |
| 2026-11-21 | design | Book trial "0 of 2 used" card counts | [`design/2026-11-21-counts/`](design/2026-11-21-counts/) |
| 2026-11-21 | design | P13–P15: profile polish, one-line receipts | [`design/2026-11-21-polish/`](design/2026-11-21-polish/) |
| 2026-11-21 | design | P3 + P4: trial wording | [`design/2026-11-21-trial/`](design/2026-11-21-trial/) |
| 2026-11-21 | teammate | Today Renewals due offers Collect payment | [`teammate/2026-11-21-renewals-collect/`](teammate/2026-11-21-renewals-collect/) |
| 2026-11-21 | teammate | Plan: Stage 7 PT | [`teammate/2026-11-21-stage7-pt-plan/`](teammate/2026-11-21-stage7-pt-plan/) |
| 2026-11-21 | teammate | Stage 7a: trainer types | [`teammate/2026-11-21-stage7a-trainer-types/`](teammate/2026-11-21-stage7a-trainer-types/) |
| 2026-11-21 | teammate | Stage 7b: PT and Premium PT packages | [`teammate/2026-11-21-stage7b-pt-packages/`](teammate/2026-11-21-stage7b-pt-packages/) |
| 2026-11-21 | teammate | Stage 7c: Premium PT in Convert | [`teammate/2026-11-21-stage7c-premium-pt/`](teammate/2026-11-21-stage7c-premium-pt/) |
| 2026-11-21 | teammate | Stage 7f: client PT status | [`teammate/2026-11-21-stage7f-pt-status/`](teammate/2026-11-21-stage7f-pt-status/) |
| 2026-11-22 | teammate | DESIGN merges, 3 of 4 (client-next-step held) | [`teammate/2026-11-22-design-merges-4/`](teammate/2026-11-22-design-merges-4/) |
| 2026-11-22 | teammate | Stage 7d: PT quotes | [`teammate/2026-11-22-stage7d-pt-quotes/`](teammate/2026-11-22-stage7d-pt-quotes/) |
| 2026-11-22 | teammate | Stage 7e: PT trials and assessments | [`teammate/2026-11-22-stage7e-assessments/`](teammate/2026-11-22-stage7e-assessments/) |
| 2026-11-22 | teammate | Stage 7g: client "Buy PT" | [`teammate/2026-11-22-stage7g-buy-pt/`](teammate/2026-11-22-stage7g-buy-pt/) |
| 2026-11-22 | design | Short modals and searchable pickers (not merged) | [`design/2026-11-22-modals/`](design/2026-11-22-modals/) |
| 2026-11-23 | design | Staff picker UI | [`design/2026-11-23-staff-picker/`](design/2026-11-23-staff-picker/) |
| 2026-11-22 | teammate | DESIGN client-next-step merged | [`teammate/2026-11-22-design-client-next-step/`](teammate/2026-11-22-design-client-next-step/) |
| 2026-11-22 | teammate | GT default for new companies | [`teammate/2026-11-22-gt-default/`](teammate/2026-11-22-gt-default/) |
| 2026-11-22 | teammate | Incentives correction | [`teammate/2026-11-22-incentives/`](teammate/2026-11-22-incentives/) |
| 2026-11-22 | teammate | Staff picker: server and logic | [`teammate/2026-11-22-staff-picker/`](teammate/2026-11-22-staff-picker/) |
| 2026-11-22 | teammate | Time zone fix | [`teammate/2026-11-22-time-zone/`](teammate/2026-11-22-time-zone/) |
| 2026-11-23 | teammate | Nightly catch-up | [`teammate/2026-11-23-nightly-catch-up/`](teammate/2026-11-23-nightly-catch-up/) |
| 2026-11-23 | teammate | design/picker-overflow merged | [`teammate/2026-11-23-picker-overflow/`](teammate/2026-11-23-picker-overflow/) |
| 2026-11-23 | teammate | Plan: Stage 8 cross-branch work | [`teammate/2026-11-23-stage-8-plan/`](teammate/2026-11-23-stage-8-plan/) |
| 2026-11-21 | build | Profile parity: tabs, timeline, composer | [`build/2026-11-21-profile-parity/`](build/2026-11-21-profile-parity/) |
| 2026-11-21 | build | Stage 6: Book trial — membership trials (incl. CreateTrials.sql) | [`build/2026-11-21-stage-6-trials/`](build/2026-11-21-stage-6-trials/) |
| 2026-11-24 | build | Code review 2: integration 8fd54d1 (H1–H4, M1–M13, L1–L10) | [`build/2026-11-24-review-2/`](build/2026-11-24-review-2/) |
| 2026-11-23 | design | Audit batch 7 · DataTable | [`design/2026-11-23-data-table/`](design/2026-11-23-data-table/) |
| 2026-11-23 | design | D1 · Form drawer widths | [`design/2026-11-23-drawer-widths/`](design/2026-11-23-drawer-widths/) |
| 2026-11-23 | design | Audit batch 5 · One Field component | [`design/2026-11-23-field/`](design/2026-11-23-field/) |
| 2026-11-23 | design | Audit batch 6 · PageHead and FilterBar | [`design/2026-11-23-page-head-filters/`](design/2026-11-23-page-head-filters/) |
| 2026-11-23 | design | P3 · Staff filters | [`design/2026-11-23-staff-filters/`](design/2026-11-23-staff-filters/) |
| 2026-11-23 | design | UI inventory: modals, drawers and pickers | [`design/2026-11-23-ui-inventory/`](design/2026-11-23-ui-inventory/) |
| 2026-11-24 | design | P5 · Ask to own: one branch choice | [`design/2026-11-24-ask-owner-branch/`](design/2026-11-24-ask-owner-branch/) |
| 2026-11-24 | design | Button sizes: one scale | [`design/2026-11-24-button-scale/`](design/2026-11-24-button-scale/) |
| 2026-11-24 | design | Demo polish · daily screens at 1280 and 1024 | [`design/2026-11-24-demo-polish/`](design/2026-11-24-demo-polish/) |
| 2026-11-24 | design | Form layout: Details edit and New lead, plus a locked-field style | [`design/2026-11-24-form-layout/`](design/2026-11-24-form-layout/) |
| 2026-11-24 | design | Today card grid and the Clients filter box | [`design/2026-11-24-grid-filters/`](design/2026-11-24-grid-filters/) |
| 2026-11-24 | design | P1 + P2 · Picker rows "Name (SE)" | [`design/2026-11-24-picker-short-role/`](design/2026-11-24-picker-short-role/) |
| 2026-11-24 | design | Profile left column (lead and client) | [`design/2026-11-24-profile-left/`](design/2026-11-24-profile-left/) |
| 2026-11-24 | design | Top-bar search polish (Ctrl K) | [`design/2026-11-24-search-polish/`](design/2026-11-24-search-polish/) |
| 2026-12-01 | design | Button sizes: one scale (v2) | [`design/2026-12-01-button-scale-v2/`](design/2026-12-01-button-scale-v2/) |
| 2026-12-01 | design | Form layout and locked fields (v2, wired to the edit locks) | [`design/2026-12-01-form-layout-v2/`](design/2026-12-01-form-layout-v2/) |
| 2026-12-01 | design | Profile left column (v2) | [`design/2026-12-01-profile-left-v2/`](design/2026-12-01-profile-left-v2/) |
| 2026-11-23 | teammate | design/staff-keys merged | [`teammate/2026-11-23-design-staff-keys/`](teammate/2026-11-23-design-staff-keys/) |
| 2026-11-23 | teammate | design/staff-picker merged | [`teammate/2026-11-23-design-staff-picker/`](teammate/2026-11-23-design-staff-picker/) |
| 2026-11-23 | teammate | Home branch rule, 8b / 8d rework | [`teammate/2026-11-23-home-branch-rule/`](teammate/2026-11-23-home-branch-rule/) |
| 2026-11-23 | teammate | PT "Couple" renamed "Buddy" | [`teammate/2026-11-23-pt-buddy/`](teammate/2026-11-23-pt-buddy/) |
| 2026-11-23 | teammate | PT trainer change | [`teammate/2026-11-23-pt-trainer-change/`](teammate/2026-11-23-pt-trainer-change/) |
| 2026-11-23 | teammate | Staff picker roleShort and assign gate | [`teammate/2026-11-23-staff-picker-roles/`](teammate/2026-11-23-staff-picker-roles/) |
| 2026-11-23 | teammate | Stage 8a search and settings | [`teammate/2026-11-23-stage-8a/`](teammate/2026-11-23-stage-8a/) |
| 2026-11-23 | teammate | Stage 8b cross-branch actions | [`teammate/2026-11-23-stage-8b/`](teammate/2026-11-23-stage-8b/) |
| 2026-11-23 | teammate | Stage 8c cross-branch people in my list | [`teammate/2026-11-23-stage-8c/`](teammate/2026-11-23-stage-8c/) |
| 2026-11-23 | teammate | Stage 8d owner change by request and approval | [`teammate/2026-11-23-stage-8d/`](teammate/2026-11-23-stage-8d/) |
| 2026-11-23 | teammate | Stage 8e lead move rules | [`teammate/2026-11-23-stage-8e/`](teammate/2026-11-23-stage-8e/) |
| 2026-11-24 | teammate | DESIGN batch merged | [`teammate/2026-11-24-design-batch/`](teammate/2026-11-24-design-batch/) |
| 2026-11-24 | teammate | Edit locks, Ctrl K, stage action and the "Another owner's lead" label | [`teammate/2026-11-24-edit-locks/`](teammate/2026-11-24-edit-locks/) |
| 2026-11-24 | teammate | Filter lists show the role and branches | [`teammate/2026-11-24-filter-staff-labels/`](teammate/2026-11-24-filter-staff-labels/) |
| 2026-11-24 | teammate | Global search, option roles and 2 DESIGN branches | [`teammate/2026-11-24-global-search/`](teammate/2026-11-24-global-search/) |
| 2026-11-24 | teammate | Plan (not built): Items, key fob stock, add-ons and Transfer | [`teammate/2026-11-24-plan-items-fob-addons/`](teammate/2026-11-24-plan-items-fob-addons/) |
| 2026-11-24 | teammate | BUILD review 2 (H1–H4 and decisions), incentives, and client Book PT trial | [`teammate/2026-11-24-review-2/`](teammate/2026-11-24-review-2/) |
| 2026-11-24 | teammate | Search finds Lost leads and Ex-clients; design/demo-polish merged | [`teammate/2026-11-24-search-lost-exclient/`](teammate/2026-11-24-search-lost-exclient/) |
| 2026-12-01 | teammate | Collect payment fixes, and design/grid-filters merged | [`teammate/2026-12-01-collect-payment-grid-filters/`](teammate/2026-12-01-collect-payment-grid-filters/) |
| 2026-12-01 | teammate | follow-up rules | [`teammate/2026-12-01-follow-up-rules/`](teammate/2026-12-01-follow-up-rules/) |
| 2026-12-01 | teammate | BUILD review 2, Medium and Low items | [`teammate/2026-12-01-review-2-medium/`](teammate/2026-12-01-review-2-medium/) |
| 2026-12-01 | teammate | Batch 2: DESIGN v2 merges, busy fix, follow-up decisions, M1, fresh-DB migrations, missing tests | [`teammate/2026-12-01-batch-2/`](teammate/2026-12-01-batch-2/) |
| 2026-12-01 | teammate | Batch 3: FollowUpSale applied, payment duplicates, L3, L10, All-branches packages | [`teammate/2026-12-01-batch-3/`](teammate/2026-12-01-batch-3/) |
| 2026-12-01 | teammate | Batch 0: follow-up rules | [`teammate/2026-12-01-batch-0/`](teammate/2026-12-01-batch-0/) |
| 2026-12-01 | design | UI audit: short roles, no-owner box, 1024 layout, danger hover (not merged) | [`design/2026-12-01-ui-audit-dec1/`](design/2026-12-01-ui-audit-dec1/) |
| 2026-12-01 | mockup | Part 8: before/after screenshots (badges, follow-ups, log outcome, PT, no-owner, settings, staff handover, timeline) | [`mockup/2026-12-01-part8/`](mockup/2026-12-01-part8/) |
| 2026-12-02 | design | Dropdowns audit: menu widths, search and placement | [`design/2026-12-02-dropdowns/`](design/2026-12-02-dropdowns/) |
| 2026-12-02 | teammate | UI audit merge and tester bugs | [`teammate/2026-12-02-ui-audit-bugs/`](teammate/2026-12-02-ui-audit-bugs/) |
| 2026-12-02 | teammate | design/dropdowns merge and tester bugs | [`teammate/2026-12-02-dropdowns-tester-bugs/`](teammate/2026-12-02-dropdowns-tester-bugs/) |
| 2026-12-02 | mockup | Part 9: before/after screenshots (client card, clients list, no-owner lead, packages tab, staff list) | [`mockup/2026-12-02-part9/`](mockup/2026-12-02-part9/) |
| 2026-12-02 | design | Clients list fit and Plans tab (not merged) | [`design/2026-12-02-clients-plans/`](design/2026-12-02-clients-plans/) |
| 2026-12-02 | teammate | Follow-up types and outcomes, batches 1 + 2 | [`teammate/2026-12-02-followup-lists/`](teammate/2026-12-02-followup-lists/) |
| 2026-12-02 | teammate | Review 3, Plans tab data, items and key fobs | [`teammate/2026-12-02-review3-plans-fob/`](teammate/2026-12-02-review3-plans-fob/) |
| 2026-12-02 | build | Plan: MXM / PT build plan (9 parts, batches B1–B5, 11 open questions) | [`build/2026-12-02-mxm-plan/`](build/2026-12-02-mxm-plan/) |
| 2026-12-02 | build | Code review 3: integration 08ed1f4 (H1, M1–M2, L1–L9) | [`build/2026-12-02-review-3/`](build/2026-12-02-review-3/) |
| 2026-12-02 | build | Code review 4: follow-up Batch 1+2 (M1–M2, L1–L4) | [`build/2026-12-02-review-4/`](build/2026-12-02-review-4/) |
| 2026-12-02 | mockup | Part 10: before/after screenshots (clients dropdowns, outcome ticked/unticked, packages settings, plans tab) | [`mockup/2026-12-02-part10/`](mockup/2026-12-02-part10/) |
| 2026-12-02 | mockup | Part 11: before/after screenshots (MXM Today, PT assessment, PT sessions policy, client app `/c`, trainer app `/t`) | [`mockup/2026-12-02-part11/`](mockup/2026-12-02-part11/) |
| 2026-12-02 | design | Clients list v2 and timeline (not merged) | [`design/2026-12-02-list-v2-timeline/`](design/2026-12-02-list-v2-timeline/) |
| 2026-12-02 | design | Mockup parity (Part 11) (not merged) | [`design/2026-12-02-mockup-parity/`](design/2026-12-02-mockup-parity/) |
| 2026-12-03 | teammate | Review 3 lows, review 4, timeline data, MXM B1 | [`teammate/2026-12-03-review4-mxm-b1/`](teammate/2026-12-03-review4-mxm-b1/) |
| 2026-12-02 | build | Code review 5: integration 7c746bb — Plans data, items, stock, key fobs (H1, M1–M2, L1–L5) | [`build/2026-12-02-review-5/`](build/2026-12-02-review-5/) |
| 2026-12-03 | build | Code review 6: integration 597fb31 — timeline roles, MXM B1, Lost rule, Used-by-app types (H1, M1–M4, L1–L5) | [`build/2026-12-03-review-6/`](build/2026-12-03-review-6/) |
| 2026-12-03 | mockup | Part 12: before/after screenshots (bill picker, CM/RM Today, plans cards) | [`mockup/2026-12-03-part12/`](mockup/2026-12-03-part12/) |
| 2026-12-03 | hydrogen | Trial A: setup & code review of `597fb31` (H1–H2, M1–M3, L1–L4) | [`hydrogen/2026-12-03-trial-a/`](hydrogen/2026-12-03-trial-a/) |
| 2026-12-03 | hydrogen | Trial B: client follow-up permission rules (`hydrogen/client-followup-rule` @ `e67c1b9`) | [`hydrogen/2026-12-03-trial-b/`](hydrogen/2026-12-03-trial-b/) |
| 2026-12-03 | design | MXM B1: PT interest, quote cards, decline and no-sale (not merged) | [`design/2026-12-03-mxm-b1/`](design/2026-12-03-mxm-b1/) |
| 2026-12-03 | build | Code review 7: integration 877edc7 — fob refunds, complimentary queue, sign-in lock, MXM B2 (H1–H2, M1–M10, L1–L7) | [`build/2026-12-03-review-7/`](build/2026-12-03-review-7/) |
| 2026-12-03 | mockup | Part 13: Collections report screenshots (summary, cash drawer, entries, no-access) | [`mockup/2026-12-03-part13/`](mockup/2026-12-03-part13/) |
| 2026-12-03 | hydrogen | Tester bugs 1: Follow-ups search binding + MXM assessment/quote refresh (`hydrogen/tester-bugs-1` @ `7d4aef1`) | [`hydrogen/2026-12-03-tester-bugs-1/`](hydrogen/2026-12-03-tester-bugs-1/) |
| 2026-12-03 | teammate | Review 5 + review 6 fixes and MXM B2 merged to integration 877edc7 (fob refunds, complimentary ack, sign-in lock, PT trials) | [`teammate/2026-12-03-review5-review6-b2/`](teammate/2026-12-03-review5-review6-b2/) |
| 2026-12-03 | teammate | MXM B3 + tester timeline bugs, merged to integration 6df911e | [`teammate/2026-12-03-mxm-b3/`](teammate/2026-12-03-mxm-b3/) |
| 2026-12-03 | design | MXM B2: trainer availability, PT trial booking, trial day log, Today trials | [`design/2026-12-03-mxm-b2/`](design/2026-12-03-mxm-b2/) |
| 2026-12-03 | mockup | Part 14: before/after screenshots (clients CEO/MXM, collections entries/week) | [`mockup/2026-12-03-part14/`](mockup/2026-12-03-part14/) |
| 2026-12-03 | hydrogen | Bugfix 1203 & Review 7 fixes (`hydrogen/bugfix-1203` @ `9937b85`) | [`hydrogen/2026-12-03-bugfix-1203/`](hydrogen/2026-12-03-bugfix-1203/) |
| 2026-12-03 | hydrogen | PT session policy (`hydrogen/pt-session-policy` @ `e3bcbfd`) | [`hydrogen/2026-12-03-pt-session-policy/`](hydrogen/2026-12-03-pt-session-policy/) |
| 2026-12-03 | teammate | Merge round: integration e7b3835 (key fob assignments, duplicate follow-up cleanup, trial ended early) | [`teammate/2026-12-03-merge-round/`](teammate/2026-12-03-merge-round/) |
| 2026-12-03 | design | Clients sticky: fixed Name and Ends on columns, PT work filter (not merged) | [`design/2026-12-03-clients-sticky/`](design/2026-12-03-clients-sticky/) |
| 2026-12-03 | helium | Query binding: full API list and query binding audit (no code change) | [`helium/2026-12-03-query-binding/`](helium/2026-12-03-query-binding/) |
| 2026-12-03 | helium | FP actions: Follow-ups filter and tab count mismatch fix (`helium/fp-actions`) | [`helium/2026-12-03-fp-actions/`](helium/2026-12-03-fp-actions/) |
| 2026-12-03 | helium | Client dummy login: test-only client sign-in and My membership (`helium/client-dummy-login`) | [`helium/2026-12-03-client-dummy-login/`](helium/2026-12-03-client-dummy-login/) |
| 2026-12-03 | teammate | Night batch: integration e7b3835 to fa7d75b (merges, GST slabs, Collections report) | [`teammate/2026-12-03-night/`](teammate/2026-12-03-night/) |
| 2026-12-03 | design | MXM B3: fitness form, trial day log states, assessment card and timeline (not merged) | [`design/2026-12-03-mxm-b3/`](design/2026-12-03-mxm-b3/) |
| 2026-12-03 | build | Plans: Payout, Refund, Upgrade (draft for review, 18 open questions) | [`build/2026-12-03-plans/`](build/2026-12-03-plans/) |
| 2026-12-03 | build | Code review 8: integration e7b3835 + `helium/client-dummy-login` (H1–H3, M1–M7, L1–L6, C-M1) | [`build/2026-12-03-review-8/`](build/2026-12-03-review-8/) |
| 2026-12-03 | mockup | Part 15: GST 2.0 screenshots (bill, collections summary/entries, GST rates tab, items, packages, sales rules) | [`mockup/2026-12-03-part15/`](mockup/2026-12-03-part15/) |
| 2026-12-03 | hydrogen | MXM B4 — PT sessions (`hydrogen/pt-sessions` @ `0975bf3`) | [`hydrogen/2026-12-03-pt-sessions/`](hydrogen/2026-12-03-pt-sessions/) |
| 2026-12-03 | tunnel | Tester env night run on e7b3835: 4 of 4 fixed bugs re-tested, regression results | [`tunnel/2026-12-03-night/`](tunnel/2026-12-03-night/) |
| 2026-12-04 | tunnel | Tester env day run on fa7d75b: client sign-in, GST bill, Collections report, regression | [`tunnel/2026-12-04-day/`](tunnel/2026-12-04-day/) |
| 2026-12-04 | teammate | Day batch: PT sessions, trial not attended, trial day body values, client sign-in flag | [`teammate/2026-12-04-day/`](teammate/2026-12-04-day/) |
| 2026-12-04 | design | GST + Collections: bill GST lines, GST rates, Collections summary and entries (not merged) | [`design/2026-12-04-gst-collections/`](design/2026-12-04-gst-collections/) |
| 2026-12-04 | helium | GST 2.0 cleanup: drop tax categories and CRUD actions (migration not applied to shared DB) | [`helium/2026-12-04-gst-cleanup/`](helium/2026-12-04-gst-cleanup/) |
| 2026-12-04 | design | Sticky timeline and modern scrollbars | [`design/2026-12-04-sticky-scroll/`](design/2026-12-04-sticky-scroll/) |
| 2026-12-04 | design | Trainer screens, client portal and Clients actions (phase 1) | [`design/2026-12-04-trainer-screens/`](design/2026-12-04-trainer-screens/) |
| 2026-12-04 | helium | Performance fixes and indexes | [`helium/2026-12-04-performance/`](helium/2026-12-04-performance/) |
| 2026-12-04 | helium | Security fixes (review 9) | [`helium/2026-12-04-security-fixes/`](helium/2026-12-04-security-fixes/) |
| 2026-12-04 | teammate | Big round, with tax-category data kept before the drop and part 3 data fix | [`teammate/2026-12-04-big-round/`](teammate/2026-12-04-big-round/) |
| 2026-12-04 | tunnel | Tester env pre-release check on 1cf0bf5 | [`tunnel/2026-12-04-pre-release/`](tunnel/2026-12-04-pre-release/) |
| 2026-12-04 | teammate | Pre-release round | [`teammate/2026-12-04-pre-release/`](teammate/2026-12-04-pre-release/) |
| 2026-12-07 | teammate | Shared DB fix: connection string moved out of user-secrets, undo and reapply scripts | [`teammate/2026-12-07-db-fix/`](teammate/2026-12-07-db-fix/) |
| 2026-12-07 | teammate | Release 1 round | [`teammate/2026-12-07-release1/`](teammate/2026-12-07-release1/) |
| 2026-12-08 | design | Trainer screens and client portal on tablet and desktop (release 1) | [`design/2026-12-08-trainer-client-desktop/`](design/2026-12-08-trainer-client-desktop/) |
| 2026-12-08 | helium | Clients membership-only and PT clients CRM page | [`helium/2026-12-08-clients-pt-pages/`](helium/2026-12-08-clients-pt-pages/) |
| 2026-12-08 | teammate | DESIGN merge and copy fix | [`teammate/2026-12-08-design-merge/`](teammate/2026-12-08-design-merge/) |
| 2026-12-08 | teammate | HELIUM fast-track merge (demo) | [`teammate/2026-12-08-helium-fasttrack/`](teammate/2026-12-08-helium-fasttrack/) |
| 2026-12-08 | teammate | Release 1 final round | [`teammate/2026-12-08-release1-final/`](teammate/2026-12-08-release1-final/) |
| 2026-12-09 | helium | Performance merge, review 12 and flaky specs | [`helium/2026-12-09-performance/`](helium/2026-12-09-performance/) |
| 2026-12-09 | teammate | Release 1 fixes (BUILD review 13) | [`teammate/2026-12-09-release1-fixes/`](teammate/2026-12-09-release1-fixes/) |
| 2026-12-09 | teammate | Release 1 last fixes (BUILD review 14) | [`teammate/2026-12-09-release1-lastfixes/`](teammate/2026-12-09-release1-lastfixes/) |
| 2026-12-09 | tunnel | Tester env release 1 full round on 8ed918a | [`tunnel/2026-12-09-release1-full/`](tunnel/2026-12-09-release1-full/) |
| 2026-12-04 | build | Clients page: cards, filters and counts (`9e930f0`) | [`build/2026-12-04-clients-filters/`](build/2026-12-04-clients-filters/) |
| 2026-12-04 | build | Old gym data migration prep plan & perf study (`ce13e86`) | [`build/2026-12-04-migration-prep/`](build/2026-12-04-migration-prep/) |
| 2026-12-04 | build | Code review 9: `hydrogen/pt-sessions` + night round `fa7d75b` | [`build/2026-12-04-review-9/`](build/2026-12-04-review-9/) |
| 2026-12-04 | build | Code review 10: integration `394eda1` vs `fa7d75b` | [`build/2026-12-04-review-10/`](build/2026-12-04-review-10/) |
| 2026-12-04 | build | Code review 11: release-1 candidate `1cf0bf5` vs `394eda1` | [`build/2026-12-04-review-11/`](build/2026-12-04-review-11/) |
| 2026-12-04 | build | Code review 12: `helium/performance` (`ff68c25`, not merged) | [`build/2026-12-04-review-12/`](build/2026-12-04-review-12/) |
| 2026-12-04 | build | FitnessLabs guide for testers & test checklist | [`build/2026-12-04-tester-guide/`](build/2026-12-04-tester-guide/) |
| 2026-12-08 | build | Email to clients and leads: audit and design (`c5038b3`) | [`build/2026-12-08-email/`](build/2026-12-08-email/) |
| 2026-12-09 | build | Release 2 build plan | [`build/2026-12-09-release2-plan/`](build/2026-12-09-release2-plan/) |
| 2026-12-09 | build | Code review 13: release 1 (`a2f10a0`) & permission grid rows | [`build/2026-12-09-review-13/`](build/2026-12-09-review-13/) |
| 2026-12-09 | build | Code review 14: teammate release-1 fixes (`a2f10a0..8ed918a`) | [`build/2026-12-09-review-14/`](build/2026-12-09-review-14/) |
| 2026-12-09 | build | Code review 15: three branches from integration `4c23165` | [`build/2026-12-09-review-15/`](build/2026-12-09-review-15/) |
| 2026-12-10 | build | Code review 16: re-check of `switch/release1-prep` (`9738ac9` -> `ce0bb0e`) | [`build/2026-12-10-review-16/`](build/2026-12-10-review-16/) |
| 2026-12-11 | build | Code review 17: `origin/switch/r2-superadmin-today` (`2d4eb3b`) | [`build/2026-12-11-review-17/`](build/2026-12-11-review-17/) |
| 2026-12-14 | build | Code review 18: `origin/vishal/email` (`4540d99`) | [`build/2026-12-14-review-18-email/`](build/2026-12-14-review-18-email/) |
| 2026-12-04 | hydrogen | Collections cash drawer & close day (`hydrogen/cash-drawer` @ `2797675`) | [`hydrogen/2026-12-04-cash-drawer/`](hydrogen/2026-12-04-cash-drawer/) |
| 2026-12-09 | hydrogen | PT trial rename — Release 2 step 1 (`hydrogen/pt-trial-rename` @ `26d0769`) | [`hydrogen/2026-12-09-pt-trial-rename/`](hydrogen/2026-12-09-pt-trial-rename/) |
| 2026-12-04 | mockup | Part 16: cash drawer, client/trainer views, collections finance, GST, PIN lock | [`mockup/2026-12-04-part16/`](mockup/2026-12-04-part16/) |
| 2026-12-04 | mockup | Part 17: client & trainer portal responsive views (390/1024/1280) | [`mockup/2026-12-04-part17/`](mockup/2026-12-04-part17/) |
| 2026-12-04 | mockup | Part 18: client trial PIN, Clients/PT clients CEO & MXM, error state, trainer views | [`mockup/2026-12-04-part18/`](mockup/2026-12-04-part18/) |
| 2026-12-08 | mockup | Part 19: profile drawer states (due, paid trial, PT zero due) | [`mockup/2026-12-08-part19/`](mockup/2026-12-08-part19/) |
| 2026-12-09 | mockup | Part 20: before/after settings, staff availability, cash drawer rollover, email-only profile | [`mockup/2026-12-09-part20/`](mockup/2026-12-09-part20/) |
| 2026-12-09 | mockup | Part 21: before/after assessments, PT clients, settings general/onboarding/roles, Today | [`mockup/2026-12-09-part21/`](mockup/2026-12-09-part21/) |
| 2026-12-09 | mockup | Part 22: before/after profile tabs, collections upgrade tag, upgrade flow steps 1-3 | [`mockup/2026-12-09-part22/`](mockup/2026-12-09-part22/) |
| 2026-12-09 | mockup | Part 23: before/after cash drawer yesterday-not-counted, close shift, advanced general settings | [`mockup/2026-12-09-part23/`](mockup/2026-12-09-part23/) |
| 2026-12-09 | mockup | Part 24: before/after upgrade receipt line, packages, client/trainer views | [`mockup/2026-12-09-part24/`](mockup/2026-12-09-part24/) |
| 2026-12-09 | mockup | Part 25: before/after role profile drawers & MXM assessment steps 1-6 | [`mockup/2026-12-09-part25/`](mockup/2026-12-09-part25/) |
| 2026-12-10 | mockup | Part 26: before/after profiles, corporate convert, display settings, assessments | [`mockup/2026-12-10-part26/`](mockup/2026-12-10-part26/) |
| 2026-12-10 | mockup | Part 26b: before/after fob/payment/renew, docs tab & types, onboarding tasks, assessments | [`mockup/2026-12-10-part26b/`](mockup/2026-12-10-part26b/) |
| 2026-12-11 | mockup | Part 26c: profiles, onboarding tasks, renew payment, display settings, assessments, RM/SE leads | [`mockup/2026-12-11-part26c/`](mockup/2026-12-11-part26c/) |
| 2026-12-11 | mockup | Part 26d: CEO/CM/SE Today, Follow-ups and Tasks views | [`mockup/2026-12-11-part26d/`](mockup/2026-12-11-part26d/) |
| 2026-12-11 | mockup | Part 26e: CM/SE follow-ups fixed & MXM assessment split view | [`mockup/2026-12-11-part26e/`](mockup/2026-12-11-part26e/) |
| 2026-12-11 | mockup | Part 26f: client profile, renew payment, settings, CEO Today, CM tasks, assessment step 2 | [`mockup/2026-12-11-part26f/`](mockup/2026-12-11-part26f/) |
| 2026-12-11 | mockup | Part 26g: CEO & SE settings menu | [`mockup/2026-12-11-part26g/`](mockup/2026-12-11-part26g/) |
| 2026-12-11 | mockup | Part 26h: assessment steps 1-5, history & past read-only tabs, timeline, assessments page | [`mockup/2026-12-11-part26h/`](mockup/2026-12-11-part26h/) |
| 2026-12-14 | mockup | Part 26i: assessment form fit, assessments/PT clients next row, tasks person, Zoya history | [`mockup/2026-12-14-part26i/`](mockup/2026-12-14-part26i/) |
| 2026-12-10 | teammate | Release 1 merge | [`teammate/2026-12-10-release1-merge/`](teammate/2026-12-10-release1-merge/) |
| 2026-12-10 | teammate | Release 1 tag | [`teammate/2026-12-10-release1-tag/`](teammate/2026-12-10-release1-tag/) |
| 2026-12-10 | tunnel | Release 1 final test: tester env on 0c7c14a | [`tunnel/2026-12-10-release1-final/`](tunnel/2026-12-10-release1-final/) |
| 2026-12-11 | teammate | Release 1.1 hotfix (ICU): merge and tag | [`teammate/2026-12-11-release1.1-icu/`](teammate/2026-12-11-release1.1-icu/) |
| 2026-12-11 | teammate | Release 2 base merges, with the performance indexes migration script | [`teammate/2026-12-11-release2-base/`](teammate/2026-12-11-release2-base/) |
| 2026-12-14 | teammate | Release 2 email and R2 (stopped at step 5) | [`teammate/2026-12-14-release2-email/`](teammate/2026-12-14-release2-email/) |
| 2026-12-14 | tunnel | Tester env on 8bab5cb: script update, full run and speed results | [`tunnel/2026-12-14-r2-base/`](tunnel/2026-12-14-r2-base/) |

---

*Maintained by DOCS Agent on Machine A.*
