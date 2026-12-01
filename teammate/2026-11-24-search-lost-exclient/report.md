# Teammate report: Search finds Lost leads and Ex-clients; design/demo-polish merged (2026-11-24)

## What merged

- **DESIGN's `design/demo-polish`:** c02fc0e, merge 7deb900. The client Next step pills stay on one line, and the payment amount sits beside its pill. The remote branch is deleted.
- **`teammate/search-all`:** merged into `integration` and pushed (see the progress note).

## What changed

- **Top-bar search** (`GET /api/v1/search`) now also finds:
  - Lost leads, with the badge "Lost";
  - clients of every status: Active, Renewal due, Expired and Ex-client.
- **How:** two internal flags, `LeadListQuery.AllStages` and `ClientListQuery.AllStatuses`.
  - They are not bound from the URL, so the Leads and Clients lists keep their defaults: open leads only, and Active + Renewal due.
  - Lost leads still need `leads.viewLost` scope, the same rule as the list.
- **No API contract change:** the OpenAPI file is unchanged.

## Tests

- **.NET: 438/438.** New `Search_finds_a_lost_lead_that_the_list_hides`: search returns the lead with stage Lost, and the Leads list search doesn't.
- **Playwright: 66/66.**

## Migration

None.
