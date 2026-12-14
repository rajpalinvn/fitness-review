🏗️ BUILD AGENT · fitness-labs · rajpal/stage-6-trials · 849bbba

# Permission grid rows today (for release 2)

- **Code:** integration `a2f10a0`.
- **Source:** `server/src/FL.Api/Data/SeedData.Permissions.cs` (`Grid`) holds all 50 rows and their defaults.
- **Migrations** copy the same values into existing companies, and `FixedRolesTests` checks they match. I did not compare each migration's values one by one.

**How to read the tables**
- **Columns** are CEO / RM / CM / SM / SE / MXM / TR / FIN.
- **Values:** A = All, B = Branch, O = Own, Y = yes, – = none.
- **CEO** gets everything at the highest value.
- **Marketing and HR** have no grid rights. The only exception: Marketing has `lead-sources.view` and `lead-sources.edit` at Branch.
- **Used by:** paths under `server/src/FL.Api/Modules/` unless marked "web".

## Leads
| Key | Label | CEO RM CM SM SE MXM TR FIN | Used by |
|---|---|---|---|
| leads.view | View leads | A B B B O – – – | `Leads/LeadsModule.cs:1109-1143`, LeadFollowUps, LeadOwnership, `Search/GlobalSearch.cs:43`; web `App.tsx:55`, `Layout.tsx:112,125` |
| leads.viewUnassigned | View pool | A B B – – – – – | web `LeadsPage:239`, `QuickLead:228` |
| leads.take | Take unassigned | A B B – – – – – | `LeadsModule:1152` |
| leads.viewLost | View lost | A B B B O – – – | LeadsModule |
| leads.own | Can own leads | Y Y Y Y Y – – – | web `QuickLead:55` only |
| leads.crossBranchFollowUp | Follow-up on another branch's lead | Y Y Y Y Y – – – | `LeadOwnerChange:340`, `LeadOwnership:450,498` |
| leads.create | Create lead | Y Y Y Y Y – – – | `LeadsModule:1133`; web `Layout:273` |
| leads.assign | Assign / change owner | A B B B – – – – | `LeadOwnership:469,478`, `LeadsModule:1149`, `ClientsModule:1005` |
| leads.assignFollowUp | Assign follow-up to other staff | A B B B O – – – | `LeadFollowUps:471` |
| leads.markLost | Mark lost | A B B B O – – – | `LeadsModule:1155` |
| leads.reopen | Re-open lost | A B B B O – – – | `LeadsModule:1158` |
| leads.move | Move to another branch | A B B B O – – – | `LeadOwnership:472,475` |
| leads.movePickPerson | Pick follow-up person while moving | A B B – – – – – | LeadOwnership, LeadsModule; web LeadDialogs |
| leads.export | Export leads | Y – – – – – – – | **Not used** (no export feature) |
| leads.editLocked | Edit locked fields | Y Y Y – – – – – | `Customers/DetailEdits.cs`, LeadConvert, LeadsModule |
| lead-sources.view | View lead sources | A B B B B – – – | `LeadSourcesModule:279,288` |
| lead-sources.edit | Create / edit lead sources | A B – – – – – – | `LeadSourcesModule:292-298` |

## Trials
| Key | Label | CEO RM CM SM SE MXM TR FIN | Used by |
|---|---|---|---|
| trials.book | Book trial | A B B B O – – – | `LeadTrials:573` |
| trials.editLimits | Edit free-trial limits | Y Y Y – – – – – | `Settings/Keys/TrialsSettingKeys.cs` |
| trials.approve | Trial approver | A B B B – – – – | `LeadTrials:570` |
| trials.adjustAfterEnd | Paid-trial adjust after end | A – B – – – – – | LeadAssessments, LeadConvert |
| trials.crossBranchTrial | Trial for another branch's lead | Y Y Y Y Y Y – – | LeadTrials, LeadOwnership |
| trials.logDay | Log PT trial day | A B B – – B O – | LeadTrialDays, LeadFitnessForms, PtSessionsModule |

## Clients
| Key | Label | CEO RM CM SM SE MXM TR FIN | Used by |
|---|---|---|---|
| clients.view | View clients | A B B B B B – – | ClientsModule, ClientPt, ClientItems, ClientBuyPt, `PeopleLookup:40`, `GlobalSearch:48`; route guard web `App.tsx:136` |
| clients.edit | Edit details and follow-ups | A B B B O – – – | `ClientsModule:984,995,1002` |
| clients.collectPayment | Collect payment | A B B B B – – – | `ClientsModule:1011,1014`, `SalesModule:217` |
| clients.issueItems | Issue FF ID / fob / item | A B B B B – – – | `ClientsModule:1008` |
| clients.waive | Waive pending item | A B B B – – – – | ClientItems, ClientsModule |
| ptclients.view | View PT clients | A B B – – B – – | `PtClientsModule:428-436`; web `Layout:61` |

## Sales and billing
| Key | Label | CEO RM CM SM SE MXM TR FIN | Used by |
|---|---|---|---|
| sales.sellMembership | Sell membership | Y Y Y Y Y – – – | LeadConvert, ClientRenew, ClientsModule, LeadQuotes |
| sales.sellPTDirect | Sell PT without quote | Y – – – – – – – | ClientBuyPt, LeadConvert, LeadQuotes |
| sales.sellFromQuote | Bill a PT quote | Y – Y Y Y – – – | ClientBuyPt, LeadConvert, LeadQuotes |
| sales.rep | Can be sales rep | Y Y Y Y Y – – – | web only (ConvertMode, ClientsPage) |
| sales.sellCrossBranch | "Sell here" | Y Y Y Y Y – – – | `LeadOwnership:457,481` |
| sales.convert | Convert / Sell | A B B B O – – – | `LeadConvert:471,475` |
| sales.discountMax | Max discount % / ₹ cap | 100/0 50/0 30/0 20/5000 10/0 0 0 0 | LeadConvert, ClientRenew, ClientBuyPt, ClientPt, LeadQuotes, SalesModule |
| sales.backDate | Back-date sale start | Y – – – – – – – | LeadConvert |
| sales.ackComplimentary | Acknowledge complimentary | A B B – – – – – | `Sales/Complimentary.cs` |
| payments.refund | Refund / cancel payment | Y – – – – – – – | **Not used**: the refund code doesn't check it |
| settings.packages | Packages (edit) | Y – – – – – – – | `PackagesModule:120,507,511` |
| packages.view | View packages | A B B B – – – – | `PackagesModule:495,499` |

## PT
| Key | Label | CEO RM CM SM SE MXM TR FIN | Used by |
|---|---|---|---|
| pt.quote | PT quote / book PT trial | A B B – – B – – | `ClientPt:176`, LeadAssessments, LeadConvert, PtClientsModule; web `App.tsx:56` |
| pt.availability | Trainer availability and leave | A B B – – B O – | TrainerAvailabilityModule, LeadTrialDays, PtSessionsModule |
| pt.sessions | PT sessions (trainer app) | A B B – – B O – | PtSessionsModule, PtClientsModule; web Today |
| settings.ptSessionPolicy | PT sessions policy | Y – – – – – – – | `PtSessionPolicyModule:77,194` |

## Follow-ups and tasks
- There is no row of its own. Follow-ups are controlled by `leads.assignFollowUp`, `leads.crossBranchFollowUp` and `clients.edit`, plus the screen ticks `followups.view` and `follow-up-settings.view`.
- `settings.editInactivity` (edit inactivity release days): Y Y Y – – – – –. Used in `Settings/Keys/LeadsSettingKeys.cs`.

## Items and key fob
| Key | Label | CEO RM CM SM SE MXM TR FIN | Used by |
|---|---|---|---|
| settings.stock | Accessory / key fob stock | A B B – – – – – | `ItemsModule:621-638` |
| (clients.issueItems, clients.waive, sales.ackComplimentary) | see above | | |

## Cash and reports
| Key | Label | CEO RM CM SM SE MXM TR FIN | Used by |
|---|---|---|---|
| collections.view | Collections report | A B B O O – – A | `Reports/CollectionsModule`; web `CollectionsPage:52` |
| collections.cashDrawer | View cash drawer | A B B – – – – – | CashDrawerModule |
| collections.closeDay | Close drawer day | A – B – – – – – | CashDrawerModule |

## Settings and admin
| Key | Label | CEO RM CM SM SE MXM TR FIN | Used by |
|---|---|---|---|
| settings.rolesPermissions | Roles and permissions | Y – – – – – – – | `PermissionsModule:244-250` |

**Screen ticks outside the grid** (`AdminScreensFor`):

| Role | Screens |
|---|---|
| RM and CM | dashboard, administration, branches, users, club setup, GST, sales rules, lost reasons, regions, follow-ups, trainer types |
| SM | dashboard, club setup, GST, sales rules, lost reasons, follow-ups, trainer types |
| SE | dashboard, club setup, follow-ups |
| HR | dashboard, administration, users |
| Marketing | dashboard, club setup |
| Everyone else | dashboard only |

On top of that:
- **everyone:** follow-up settings and PT sessions (view);
- **RM, CM and SM:** items (view);
- **RM, CM and MXM:** no sale reasons (view).

## Merge candidates (the same defaults for all 8 roles)
| Defaults | Rows | Natural merge |
|---|---|---|
| A B B B O – – – | leads.view, leads.viewLost, leads.assignFollowUp, leads.markLost, leads.reopen, leads.move, trials.book, sales.convert, clients.edit | **markLost + reopen + viewLost** ("Lost leads"); **convert + trials.book** |
| Y Y Y Y Y – – – | leads.own, leads.crossBranchFollowUp, leads.create, sales.sellMembership, sales.rep, sales.sellCrossBranch | **leads.own + sales.rep + leads.create** ("Sales staff"); **sellCrossBranch + crossBranchFollowUp** ("Cross-branch") |
| A B B – – – – – | leads.viewUnassigned, leads.take, leads.movePickPerson, settings.stock, sales.ackComplimentary, collections.cashDrawer | **viewUnassigned + take** ("Lead pool") |
| Y Y Y – – – – – | trials.editLimits, settings.editInactivity, leads.editLocked | Settings for managers (perhaps) |
| A B B – – B O – | pt.availability, trials.logDay, pt.sessions | **Trainer work**: all three |
| A B B B – – – – | leads.assign, trials.approve, clients.waive, packages.view | Different jobs; keep apart |
| A B B B B – – – | clients.collectPayment, clients.issueItems, lead-sources.view | **collectPayment + issueItems** ("Front desk") |
| A B B – – B – – | pt.quote, ptclients.view | **pt.quote + ptclients.view** ("PT sales") |
| CEO only | leads.export, sales.sellPTDirect, sales.backDate, payments.refund, settings.packages, settings.rolesPermissions, settings.ptSessionPolicy | Keep apart; drop the 2 unused rows |

## Issues found
1. **Rows no code checks:** `leads.export` and `payments.refund`. I confirmed this with a search. Either build the check or remove the row.
2. **Duplicate sort number:** `collections.view` and `pt.sessions` both have sort 47.
3. **Finance gets "No access" from Collections:** it has `collections.view` = All but no `clients.view`, so clicking a person in Collections fails (see REVIEW.md D).
4. **Checked on the web only:** `leads.own` and `sales.rep`. Not confirmed: whether the server filters the owner and rep pick lists by them.
