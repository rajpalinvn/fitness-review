# Old gym data -> FitnessLabs: migration prep plan

Status: draft for review. Read-only study of the new side only (integration `ce13e86`). We do not have the old database yet.
Flow: old live DB -> local copy -> convert -> staging -> verify -> live.

How to read the citations:
- `Snap:N` = `server/src/FL.Api/Data/Migrations/AppDbContextModelSnapshot.cs`, line where that entity block starts. The snapshot is the source of truth for columns. Foreign keys sit in the second half of the same file (line given as `FK:N`).
- Other paths are under `server/src/FL.Api/`.
- "likely" = my guess, not checked.

Facts that apply to every table:
- `TenantId` is NOT NULL on every tenant-owned table. EF query filters (`Data/AppDbContext.cs:247` onward) and SQL Server RLS (`Data/Migrations/20261112000016_CreateTenantRls.cs:21`, FILTER + BLOCK predicates) both apply. RLS context is set by `Infrastructure/Tenancy/TenantSession.cs:11` (`sp_set_session_context N'TenantId'` and `N'IsPlatform'`).
- Almost every FK is composite `(TenantId, XxxId)`, so a row cannot point at another tenant's row. All FKs are `Restrict` (no cascade): delete order is the reverse of load order.
- Audit columns on most tables (`AuditableEntity.cs`): `CreatedAt` (NOT NULL), `CreatedBy`, `UpdatedAt`, `UpdatedBy`, `RowVersion` (rowversion, set by SQL Server, never insert it).
- `AuditInterceptor` keeps a `CreatedAt` you set on purpose ("data import"), and only fills it when it is default (`Infrastructure/Logging/AuditInterceptor.cs:284-286`). `CreatedBy` is taken from the HTTP user, so in a console loader it stays NULL unless you set it.
- `AppDbContext.SaveChanges` always recomputes `SaleLine.GstAmount` and `TaxableAmount` from `NetAmount` and `GstRate` (`Data/AppDbContext.cs:227-236`), and blocks cash rows on a closed cash-drawer day (`Data/AppDbContext.cs:102`, `EnforceCashDrawerLockAsync`).
- `datetime2` columns hold UTC. `date` columns (`DateOnly`) hold the company's local date. Company time zone is the tenant setting `timeZone` (`Modules/Settings/Keys/CompanySettingKeys.cs:9`), default `Asia/Kolkata` (`Modules/Leads/LeadSettings.cs:11`, `LeadClock`).

---

## 1. Entities, in load order

Load order (each step only needs the ones above it):

| # | Table | Comes from old data? |
|---|-------|----------------------|
| 1 | Tenants, TenantSettings | 1 row, made by hand / app |
| 2 | Roles, RolePermissions | No. Seeded by app (10 fixed roles per tenant) |
| 3 | Regions | Yes (if old has areas/zones) |
| 4 | Branches | Yes |
| 5 | TrainerTypes | Yes / by hand |
| 6 | Users (staff), UserBranches | Yes |
| 7 | LeadSources, LeadSourceBranches | Yes |
| 8 | LostReasons, NoSaleReasons | Yes (map to ours) |
| 9 | FollowUpTypes, FollowUpOutcomes, FollowUpOutcomeTypes | Mostly seeded; map old to ours |
| 10 | TaxCategories | By hand / yes |
| 11 | PaymentMethods | Yes (map) |
| 12 | Packages, PackagePrices, PackageBranches, PackageFreeItems | Yes |
| 13 | Items, ItemStock, StockMoves | Yes |
| 14 | KeyFobs (stock only, no person yet) | Yes |
| 15 | Users (persons, UserType=1) + Customers | Yes |
| 16 | Sales -> SaleLines -> Payments -> PaymentRows -> PaymentAllocations | Yes |
| 17 | Trials, TrialDays | Yes (if old has trials) |
| 18 | FollowUps | Yes (open ones at least) |
| 19 | PtQuoteRequests, PtQuotes, Assessments, FitnessForms | If old has them |
| 20 | PtSessions, TrainerChanges | Yes (PT usage) |
| 21 | KeyFobAssignments, KeyFobEvents, then KeyFobs.CurrentAssignmentId/PersonUserId | Yes |
| 22 | DepositRefunds | Yes |
| 23 | SaleFreeItems | If old has them |
| 24 | PersonEvents (timeline) | Yes / built |
| 25 | NumberSequences (set to old max) | Built |
| 26 | CashDayCloses | Last (see 3.13) |
| - | OwnerChangeRequests/Approvals, Notifications, NightlyRuns, TrainerWeeklySlots/Leaves, PtSessionPolicies, IntegrationSettings | Not from old data (skip, or by hand) |
| - | log.AuditLogs, log.AuthEvents | Never copy old logs here (see 3.12) |

Notes per entity below. "Req" = NOT NULL with no default that EF fills for you. Bool/int columns are NOT NULL in SQL; they are listed only when the value matters.

### 1.1 Tenant — `Snap:6148`
- Req: `Code` varchar(20), `Name` nvarchar(200), `IsActive`.
- Unique: `Code`.
- Create through the app (SuperAdmin), not the loader: creating a tenant seeds the 10 fixed roles (`Data/FixedRoleSeeder.cs:11`) and default lists.

### 1.2 TenantSetting — `Snap:6206`
- PK `(TenantId, Key)`, `Value` nvarchar(100) req.
- Keys that matter for migration: `timeZone`, `clientNoPrefix`, `clientNoStart`, `pricesIncludeGst` (`Modules/Settings/Keys/SalesSettingKeys.cs:6-7`).

### 1.3 Role / RolePermission — `Snap:5254`, `Snap:5389`
- Not loaded. 10 fixed roles per tenant, `RoleKey` = `CEO, REGIONAL_MANAGER, CLUB_MANAGER, SALES_MANAGER, SALES_EXECUTIVE, MXM, TRAINER, FINANCE, MARKETING, HR` (`Data/SeedData.Permissions.cs:19-31`). Role `Id` differs per tenant: look up by `(TenantId, RoleKey)`.
- Unique: `(TenantId, Name)`, `(TenantId, RoleKey)` filtered, one top role per tenant.

### 1.4 Region — `Snap:5206`
- Req: `Name` nvarchar(100). Unique `(TenantId, Name)`. `IsActive` default 1.

### 1.5 Branch — `Snap:496`, FK:6890
- Req: `Code` varchar(20), `Name` nvarchar(200).
- Optional: `Address`, `City`, `Email`, `Phone` varchar(30), `Gstin` char(15), `Pin` char(6), `StateCode` char(2) (FK to `States.Code`), `RegionId` (FK `(TenantId, RegionId)`).
- Unique: `(TenantId, Code)`.
- Check: `CK_Branches_Pin` 6 digits, first not 0.
- `Code` matters: it is the prefix of every receipt number (`{Code}-000123`) and refund number (`{Code}-RF000123`) (`Modules/Sales/SalesModule.cs:101,113`). Choose codes before loading payments.

### 1.6 TrainerType — `Snap:6325`
- Req: `Name`, `ShortCode` nvarchar(8), upper case only (`CK_TrainerTypes_ShortCode`). Unique `(TenantId, Name)`, `(TenantId, ShortCode)`. `CanTakePt` default 1.

### 1.7 Users (AppUser) — `Snap:25`, FK:6809
One table for staff AND for leads/clients (persons).

| Column | Rule |
|---|---|
| `FullName` nvarchar(200) | Req |
| `UserType` tinyint | Req. 1 = Client (person), 2 = Staff (`Data/Entities/AppUser.cs:5-8`) |
| `RoleId` | Staff: required. Person: must be NULL (`CK_Users_UserType_Role`) |
| `TenantId` | NULL only for SuperAdmin (`CK_Users_Tenant`) |
| `Email` nvarchar(256) | Staff: required (`CK_Users_StaffEmail`). Person: optional |
| `PhoneNumber` varchar(20) | E.164, e.g. `+919000001234`. Email OR phone required (`CK_Users_Contact`) |
| `NormalizedEmail`, `NormalizedUserName`, `UserName` | Identity columns; must be filled consistently (upper-case of email / username). Use `UserManager` or set them by hand |
| `Gender` tinyint? | 1 Female, 2 Male, 3 Other (`AppUser.cs:11-15`) |
| `DateOfBirth` date? | optional |
| `TrainerTypeId` | Only for staff (`CK_Users_TrainerType`) |
| `IsDeleted` / `DeletedAt` | Must agree (`CK_Users_Deleted`) |
| `IsActive`, `MustChangePassword`, `LockoutEnabled`, `EmailConfirmed`, `PhoneNumberConfirmed`, `TwoFactorEnabled`, `AccessFailedCount` | NOT NULL bits/ints |
| `PasswordHash`, `SecurityStamp`, `ConcurrencyStamp` | nullable in SQL |
| `UserGuid` | default `NEWID()`, unique |

Unique (all filtered on `IsDeleted = 0` and value not null): `(TenantId, NormalizedEmail)`, `(TenantId, NormalizedUserName)`, `(TenantId, PhoneNumber)`. So two live persons/staff in one tenant cannot share a mobile or email. This will be the biggest data-cleaning job.

### 1.8 UserBranch — `Snap:6725`, FK:8117
- PK `(UserId, BranchId)`, `TenantId`. CEO (top role) keeps no branch rows (`Modules/Users/UsersModule.cs:161`).

### 1.9 LeadSource / LeadSourceBranch — `Snap:1896`, `Snap:1955`
- Req `Name` nvarchar(100), unique `(TenantId, Name)`. `DetailKind` 0 None, 1 Campaign, 2 ReferredBy, 3 SourceDetails (`Data/Entities/LeadSource.cs:21-29`, CK 0..3).

### 1.10 LostReason — `Snap:1975`; NoSaleReason — `Snap:3339`
- Req `Name`, unique `(TenantId, Name)`; `SystemKey` unique when set. `LostReason.RequiresText`. `NoSaleReason.IsSystem`.

### 1.11 FollowUpType — `Snap:1379`; FollowUpOutcome — `Snap:1274`; FollowUpOutcomeType — `Snap:1358`
- Type: req `Name` (unique), `Icon`; `Channel` 1 Call, 2 Message, 3 Visit, 4 Trial, 5 Payment, 6 Other; `MadeBy` 1 Staff, 2 System; `UsedOn` 1 Leads, 2 Clients, 3 Both (`Data/Entities/FollowUpLists.cs:7-11`). System types need a `SystemKey` (`CK_FollowUpTypes_System`).
- Outcome: req `Name` (unique); `Group` 1 Talked, 2 NotTalked; `Effect` 1 Next, 2 Reschedule, 3 AskLost; `TextKind` 1 Note, 2 Reason (`FollowUpLists.cs:42-49`); `ForLeads` or `ForClients` must be 1.
- Recommendation: do not import old types/outcomes as new rows; map old ones to the seeded ones.

### 1.12 TaxCategory — `Snap:6091`
- Req `Name` unique, `Rate` decimal(5,2) 0..100.

### 1.13 PaymentMethod — `Snap:3970`
- Req `Name` nvarchar(50) unique. `IsDefault`, `NeedsReference` (default 1). Cash detection matters for the cash-drawer lock.

### 1.14 Package — `Snap:3657`; PackagePrice — `Snap:3815`; PackageBranch — `Snap:3764`; PackageFreeItem — `Snap:3784`
- Package req: `Name` nvarchar(100) unique, `Category` 1 Membership, 2 Pt, 3 PremiumPt, 4 AddOn; `Audience` 1 New, 2 Renewal, 3 Both (`Data/Entities/Package.cs:5-18`); `People` 1 or 2; `GstRate` IN (0, 5, 18, 40), default 5.
- Category rules: Membership = `Days` set, `Sessions` NULL, `People`=1; Pt = `Days` and `Sessions` set; PremiumPt = `Days`+`Sessions`, `People`=1, not trial, no membership needed.
- Price is NOT on Package: one `PackagePrice` per `(PackageId, EffectiveFrom)` (unique), `Price` >= 0, `ReferenceMembershipPrice` < `Price`.
- Old packages with retired names: load with `IsActive = 0`. Old 12%/28% rates are not allowed on Package (only 0/5/18/40) — see 3.8.

### 1.15 Item — `Snap:1528`; ItemStock — `Snap:1615`; StockMove — `Snap:6037`
- Item req: `Name` unique, `Kind` 1 Accessory, 2 KeyFob (`Data/Entities/Items.cs:6`). Only ONE KeyFob item per tenant (unique filtered `Kind = 2`). `GstRate` IN (0,5,18,40), default 18. Prices >= 0.
- ItemStock: unique `(TenantId, ItemId, BranchId)`, `Qty` >= 0.
- StockMove: `Kind` 1 StockIn, 2 Sold, 3 FreeIssued (`Items.cs:34`), `Qty` <> 0, `ByUserId` req.
- Consistency: `ItemStock.Qty` should equal the sum of moves (likely; load one opening "StockIn" move per item/branch).

### 1.16 KeyFob — `Snap:1667`; KeyFobAssignment — `Snap:1766`; KeyFobEvent — `Snap:1851`
- KeyFob req `No` nvarchar(40), unique `(TenantId, No)`. `Status` 1 InStock, 2 Assigned, 3 Lost, 4 Returned, 5 Damaged (`Items.cs:53`). `PersonUserId` required unless InStock. One assigned fob per person (unique filtered `Status = 2`).
- Deposit columns on both fob and assignment: `DepositRefunded + DepositForfeited <= DepositAmount`.
- `KeyFob` copies its current assignment's state (`CurrentAssignmentId`, `PersonUserId`, `Deposit*`, `IsComplimentary`, `SaleLineId`): denormalised, must match the assignment row.
- Assignment `Status` 2..5 only. Event `Kind` 1 Added .. 7 DepositForfeited (`Items.cs:100`).
- Circular: fob -> assignment -> fob. Insert fobs first with no assignment, then assignments, then update the fob.

### 1.17 Customer (lead/client) — `Snap:681`, FK:6932
PK is `UserId` = the person's `Users.Id` (1:1). Every person needs a Users row (UserType=1) first.

| Column | Rule |
|---|---|
| `CurrentBranchId` | Req (home branch) |
| `LeadSourceId` | Req -> map every old person to a source (use a "Migrated" / "Unknown" source if none) |
| `Stage` | Req. 1 New, 2 Contacted, 3 Trial, 4 Negotiation, 5 Lost (`Data/Entities/Customer.cs:4-10`) |
| `Temperature` | Req. 1 Hot, 2 Warm, 3 Cold |
| `InquiryType` | NULL or 1 Call, 2 WalkIn, 3 WhatsApp, 4 WebsiteForm, 5 SocialDm, 6 LeadAdForm |
| `ClientNo` varchar(20) + `JoinedAt` | Both NULL (lead) or both set (client) (`CK_Customers_ClientNo`). Unique `(TenantId, ClientNo)` |
| `IsClient` | COMPUTED, persisted, from `ClientNo` — never insert |
| `Stage = 5` (Lost) | needs `LostReasonId`; `StageBeforeLost` NULL or 1..4. Other stages: `LostReasonId`, `LostReasonText`, `StageBeforeLost` all NULL |
| `OwnerUserId` / `OwnerSince` / `UnassignedReason` | Owner set => `OwnerSince` set, reason NULL. No owner => reason 1 New, 2 Released, 3 ReleasedByOwner, `OwnerSince` NULL (`CK_Customers_Unassigned`) |
| `Transferred*` | All NULL, or `TransferredInAt` + `TransferredFromBranchId` set |
| `ReferredByUserId` | FK to another Customer; needs `ReferredBy` text too |
| `ExternalId` varchar(100) | unique per tenant when set — **put the old system's person id here** |
| `FfId` varchar(50) | unique when set (likely an older external id) |
| `Campaign`, `SourceDetails`, `Remarks`, `TaxNumber` | optional, not empty strings |

Note: there is no Membership table. A client's membership is a `SaleLine` with `LineType = 1` (Package) plus `StartDate`/`EndDate`.

### 1.18 Sale — `Snap:5430`, FK:7820
- Req: `BranchId`, `CustomerUserId`, `SoldAt` (UTC), `SoldByUserId` (staff), `Status` 1 Paid, 2 PartlyPaid, 3 Cancelled (`Data/Entities/Sale.cs:3`).
- Money decimal(10,2): `TotalAmount`, `PaidAmount`, `BalanceDue`. Check: `BalanceDue = TotalAmount - PaidAmount`, `PaidAmount <= TotalAmount` (`CK_Sales_Amounts`). If `BalanceDue > 0`, `BalanceDueDate` is required (`CK_Sales_DueDate`).
- Denormalised: `TotalAmount` = sum of line `NetAmount`; `PaidAmount` = sum of payments; `Status` = PartlyPaid when balance > 0 (`Modules/Leads/LeadConvert.cs:307`, `Modules/Clients/ClientsModule.cs:856-859`).

### 1.19 SaleLine — `Snap:5599`, FK:7860
| Column | Rule |
|---|---|
| `LineType` | 1 Package, 2 Accessory, 3 KeyFobDeposit, 4 AddOn, 5 Trial, 6 Pt (`Sale.cs:8`) |
| `Description` nvarchar(100) | Req, not empty |
| `PackageId` | Req for types 1, 4, 5, 6 |
| `ItemId`, `KeyFobId` | for 2 / 3 |
| `Qty` | > 0 |
| `UnitPrice`, `DiscountAmount`, `NetAmount`, `PaidAmount` | >= 0, `PaidAmount <= NetAmount` |
| `DiscountType` | NULL, 1 Percent, 2 Amount. Discount only on types 1 and 6 and needs `DiscountReason` |
| `GstRate` decimal(5,2) | 0..100 — snapshot of the rate at sale time (any rate allowed here) |
| `GstAmount`, `TaxableAmount` | Recomputed on every save: `Gst = round(Net * Rate / (100 + Rate), 2, AwayFromZero)`, `Taxable = Net - Gst` (`AppDbContext.cs:233`). So `NetAmount` is always GST-inclusive |
| `StartDate`, `EndDate` | membership / PT period; `EndDate >= StartDate` |
| Pt (6) | needs `Sessions`, `TrainerUserId`, `TrainerTypeId`; other types must have both trainer fields NULL |
| `IsComplimentary` | needs `ComplimentaryReason` |
| `TrialAdjust*` | both NULL or both set (types 1, 6) |
| `SalesRepUserId` | optional staff |

### 1.20 Payment (receipt) — `Snap:3872`; PaymentRow — `Snap:4032`; PaymentAllocation — `Snap:3943`
- Payment req: `ReceiptNo` varchar(30) unique per tenant, `PaidAt` UTC, `ReceivedByUserId`, `SaleId`, `BranchId`, `TotalAmount` > 0.
- PaymentRow (one per method used): `PaymentMethodId`, `Amount` > 0, optional `Reference`, `BankName`. `ReferenceKey` is a normalised duplicate-check key (cheque = `bank|ref`, else ref) (`SalesModule.cs:88`). Duplicate/review columns must be all NULL with `IsFlagged = 0` for clean imports.
- PaymentAllocation: PK `(PaymentId, SaleLineId)`, `Amount` > 0. Spreads a receipt across lines.
- Consistency (likely, the app keeps these equal): `Payment.TotalAmount = SUM(PaymentRows.Amount) = SUM(PaymentAllocations.Amount)`; `SaleLine.PaidAmount = SUM(allocations on that line)`; `Sale.PaidAmount = SUM(Payment.TotalAmount)`.
- No zero or negative payments. Old refunds/reversals cannot be a negative payment row.

### 1.21 Trial — `Snap:6431`; TrialDay — `Snap:6602`
- Trial req: `BookedAt`, `BookedByUserId`, `BranchId`, `PackageId`, `PersonUserId`, `StartDate`, `EndDate` (>= start), `Comment` (not empty), `Type` 1 Membership / 2 Pt, `Kind` 1 Free / 2 Paid, `Approval` 1 Pending, 2 Approved, 3 Rejected, 4 NoApprover, 5 NotNeeded (`Data/Entities/Trial.cs:4-10`).
- Free => `Price = 0`, `SaleId` NULL. Paid => `Price > 0`, `SaleId` set. Pt trial => trainer fields + `Approval = 5`. Approved/Rejected => `DecidedAt` set. Cancel only on free trials with a reason.
- TrialDay: unique `(TrialId, DayNo)`, `TrainerUserId` req; `AbsentReason` CK allows 1..4 but the enum has `ClientMoved = 5` (`Data/Entities/TrainerAvailability.cs:26` vs `Data/Configurations/TrainerAvailabilityConfigurations.cs:54`) — mismatch worth a look, not a migration issue.

### 1.22 FollowUp — `Snap:1106`, FK:7072
- Req: `PersonUserId`, `AssignedToUserId`, `TypeId`, `TypeName` (snapshot of type name), `DueDate` (local date), `Status` 1 Open, 2 Done, 3 Cancelled, 4 ClosedBySystem (`Data/Entities/FollowUp.cs:4-9`).
- Open => `ClosedAt`/`ClosedByUserId` NULL. Closed => `ClosedAt` set.
- Done (2) needs the full outcome snapshot: `OutcomeId`, `OutcomeName`, `OutcomeGroup`, `OutcomeEffect`, `OutcomeText`. Not Done => all those NULL (`CK_FollowUps_Outcome`). So old "done with a free-text result" must map to a real outcome, or load as Cancelled/ClosedBySystem with `CloseReason`.
- Unique: one open staff-made follow-up per (person, assignee); one open per `SaleId`.
- `StaffMade`, `BySystem`, `CreatedByRoleId`, `ClosedByRoleId` (role snapshot; the interceptor fills role only from the HTTP user, `AuditInterceptor.cs:276`).

### 1.23 PtQuoteRequest — `Snap:4804`; PtQuote — `Snap:4679`; Assessment — `Snap:208`; FitnessForm — `Snap:981`
- Likely nothing like this in the old system. If there is, see enums: `PtQuoteStatus` 1 Open, 2 Used, 3 Expired, 4 Cancelled; `AssessmentStatus` 1..7 (`Data/Entities/Assessment.cs:5`). Assessment needs `PtTrialId` or `QuoteId`, a unique open one per person. FitnessForm needs height, weight, goals/health bit flags > 0, `Level` 1..3. Recommendation: skip; keep old assessment notes as a `PersonEvent` NoteAdded.

### 1.24 PtSession — `Snap:4906`; TrainerChange — `Snap:6244`
- PtSession req: `SaleLineId` (the PT line), `PersonUserId`, `TrainerUserId`, `BranchId`, `Date`, `StartTime`, `Status` 1 Requested, 2 Booked, 3 Done, 4 Expired, 5 Declined, 6 Cancelled, 7 LateCancel, 8 NoShow, 9 TrainerMiss; `RequestedBy` 1 Client, 2 Trainer, 3 Mxm (`Data/Entities/PtSession.cs:3-21`); `RequestedByUserId`; `PolicyVersion` >= 1 (needs a `PtSessionPolicies` row for that version); `PinHash` nvarchar(64) and `PinSalt` nvarchar(32) are required (generate a random PIN for history rows).
- Unique: a trainer cannot have two Requested/Booked sessions at the same date+time.
- Sessions used = count of sessions in Done / LateCancel / NoShow (likely, depends on policy `NoShowUsesSession`). Remaining = `SaleLine.Sessions - used`. Old "sessions remaining" must reconcile — see 3.9.
- TrainerChange: `FromTrainerUserId <> ToTrainerUserId`.

### 1.25 DepositRefund — `Snap:877`
- Req: `RefundNo` nvarchar(30) unique per tenant (`{Code}-RF000001`), `Amount` > 0, `Forfeited` >= 0, `Reason`, `KeyFobId`, `PersonUserId`, `PaymentMethodId`, `RefundedAt`, `RefundedByUserId`, `BranchId`.

### 1.26 SaleFreeItem — `Snap:5512`
- `Status` 1 Pending, 2 Issued, 3 Waived, 4 Skipped (`Items.cs:150`). Once-per-client unique per (person, item). Likely skip.

### 1.27 PersonEvent (timeline) — `Snap:4596`
- Req: `PersonUserId`, `BranchId`, `Type` > 0, `At` (UTC, default now). `Data` must be valid JSON or NULL.
- Types 1 Created .. 27 PtSold (`Data/Entities/PersonEvent.cs:5-40`), e.g. 1 Created, 2 StageChanged, 3 OwnerChanged, 9 Converted, 10 MarkedLost, 20 PaymentReceived, 21 NoteAdded, 24 Renewed.
- Not an audited table — fine to bulk insert.

### 1.28 NumberSequence — `Snap:3465`
- `Kind` 1 Receipt (per branch), 2 ClientNo (per tenant, `BranchId` NULL), 3 Refund (per branch) (`Sale.cs:13`, `CK_NumberSequences_Kind`). Unique `(TenantId, Kind, BranchId)`. `LastNumber` >= 0.

### 1.29 CashDayClose (cash drawer) — `Snap:592`
- Unique `(TenantId, BranchId, Date)`. `Difference <> 0` needs `Reason`. Once a day is closed, cash PaymentRows/refunds on that day cannot be added or changed, even by the loader (`AppDbContext.cs:102-224`).

---

## 2. Mapping templates (old side blank)

Fill the left three columns once we see the old DB. Only migrated columns are listed; app-set columns (`RowVersion`, `IsClient`, `GstAmount`, `TaxableAmount`, `UserGuid`) are left out on purpose.

### 2.1 Branches
| Old table | Old column | New table | New column | Type | Rule / notes |
|---|---|---|---|---|---|
| | | Branches | Code | varchar(20) | Req, unique per tenant; receipt prefix |
| | | Branches | Name | nvarchar(200) | Req |
| | | Branches | Address / City | nvarchar | optional |
| | | Branches | StateCode | char(2) | FK States |
| | | Branches | Pin | char(6) | 6 digits |
| | | Branches | Gstin | char(15) | optional |
| | | Branches | Phone / Email | | optional |
| | | Branches | RegionId | int | map via Regions |
| | | Branches | IsActive | bit | closed branch = 0 |

### 2.2 Staff (Users UserType=2 + UserBranches)
| Old table | Old column | New table | New column | Type | Rule / notes |
|---|---|---|---|---|---|
| | | Users | FullName | nvarchar(200) | Req |
| | | Users | Email / UserName / Normalized* | nvarchar(256) | Req for staff; unique per tenant |
| | | Users | PhoneNumber | varchar(20) | E.164; unique per tenant |
| | | Users | RoleId | int | map old designation -> RoleKey -> Id |
| | | Users | TrainerTypeId | int | trainers only |
| | | Users | IsActive | bit | left staff = 0 |
| | | Users | Gender / DateOfBirth | | 1 F, 2 M, 3 O |
| | | Users | CreatedAt | datetime2 | old joining date, UTC |
| | | UserBranches | BranchId | int | one row per branch; none for CEO |
| | | (mapping) | OldStaffId | | keep in `migr.IdMap` |

### 2.3 Persons (Users UserType=1 + Customers)
| Old table | Old column | New table | New column | Type | Rule / notes |
|---|---|---|---|---|---|
| | | Users | FullName | nvarchar(200) | Req |
| | | Users | PhoneNumber | varchar(20) | E.164 via `Mobile.ToE164` rules |
| | | Users | Email | nvarchar(256) | optional; phone or email req |
| | | Users | Gender / DateOfBirth | | |
| | | Users | IsActive / IsDeleted / DeletedAt | | see 3.6 |
| | | Customers | ExternalId | varchar(100) | old person id |
| | | Customers | CurrentBranchId | int | Req |
| | | Customers | LeadSourceId | int | Req |
| | | Customers | Stage | tinyint | 1..5 |
| | | Customers | Temperature | tinyint | 1..3, default 2 Warm (likely) |
| | | Customers | InquiryType | tinyint? | 1..6 |
| | | Customers | ClientNo | varchar(20) | old member no; with JoinedAt |
| | | Customers | JoinedAt | datetime2 | first membership start, UTC |
| | | Customers | OwnerUserId / OwnerSince | | or UnassignedReason |
| | | Customers | LostReasonId / LostReasonText / StageBeforeLost | | only for Stage 5 |
| | | Customers | ReferredBy / ReferredByUserId | | |
| | | Customers | Campaign / SourceDetails / Remarks / TaxNumber | | |
| | | Customers | CreatedAt | datetime2 | old enquiry date, UTC |

### 2.4 Masters (LeadSources, LostReasons, NoSaleReasons, FollowUpTypes, FollowUpOutcomes, PaymentMethods, TaxCategories, TrainerTypes, Regions)
| Old table | Old column | New table | New column | Type | Rule / notes |
|---|---|---|---|---|---|
| | | (each) | Name | nvarchar | Req, unique per tenant, not empty |
| | | (each) | IsActive | bit | |
| | | (each) | SortOrder | int | |
| | | LeadSources | DetailKind | tinyint | 0..3 |
| | | LostReasons | RequiresText | bit | |
| | | PaymentMethods | NeedsReference / IsDefault | bit | |
| | | TaxCategories | Rate | decimal(5,2) | |

### 2.5 Packages
| Old table | Old column | New table | New column | Type | Rule / notes |
|---|---|---|---|---|---|
| | | Packages | Name | nvarchar(100) | unique |
| | | Packages | Category | tinyint | 1 Membership, 2 Pt, 3 PremiumPt, 4 AddOn |
| | | Packages | Days / Sessions / People | | per category rules |
| | | Packages | Audience | tinyint | 1..3 |
| | | Packages | GstRate | decimal(5,2) | 0/5/18/40 |
| | | Packages | IsTrial / RequiresMembership / IsActive | bit | |
| | | PackagePrices | Price / EffectiveFrom | decimal / date | one row per price change |
| | | PackageBranches | BranchId | int | where sold |

### 2.6 Items, stock, key fobs
| Old table | Old column | New table | New column | Type | Rule / notes |
|---|---|---|---|---|---|
| | | Items | Name / Kind / CostPrice / SellingPrice / GstRate | | Kind 2 only once |
| | | ItemStock | BranchId / Qty | | Qty >= 0 |
| | | StockMoves | Kind / Qty / At / ByUserId | | opening StockIn |
| | | KeyFobs | No / BranchId / Status | | unique No |
| | | KeyFobAssignments | KeyFobId / PersonUserId / AssignedAt / ReturnedAt / Status / Deposit* | | |
| | | DepositRefunds | RefundNo / Amount / Forfeited / Reason / RefundedAt / PaymentMethodId | | |

### 2.7 Sales, lines, receipts
| Old table | Old column | New table | New column | Type | Rule / notes |
|---|---|---|---|---|---|
| | | Sales | CustomerUserId / BranchId / SoldAt / SoldByUserId | | |
| | | Sales | TotalAmount / PaidAmount / BalanceDue / BalanceDueDate / Status | decimal(10,2) | CK totals |
| | | SaleLines | LineType / PackageId / ItemId / KeyFobId / Description | | |
| | | SaleLines | Qty / UnitPrice / DiscountType / DiscountValue / DiscountAmount / DiscountReason | | |
| | | SaleLines | NetAmount | decimal(10,2) | GST-inclusive bill amount |
| | | SaleLines | GstRate | decimal(5,2) | old rate as snapshot |
| | | SaleLines | StartDate / EndDate | date | membership / PT period |
| | | SaleLines | Sessions / TrainerUserId / TrainerTypeId | | PT only |
| | | SaleLines | PaidAmount / SalesRepUserId | | |
| | | Payments | ReceiptNo / PaidAt / ReceivedByUserId / BranchId / TotalAmount | | |
| | | PaymentRows | PaymentMethodId / Amount / Reference / BankName | | |
| | | PaymentAllocations | SaleLineId / Amount | | |

### 2.8 Activity
| Old table | Old column | New table | New column | Type | Rule / notes |
|---|---|---|---|---|---|
| | | Trials | Type / Kind / PackageId / StartDate / EndDate / Approval / Comment | | |
| | | FollowUps | TypeId / TypeName / DueDate / DueTime / Status / Note / Outcome* | | |
| | | PtSessions | SaleLineId / TrainerUserId / Date / StartTime / Status | | PIN generated |
| | | PersonEvents | Type / At / ByUserId / Remark / FromValue / ToValue | | |

---

## 3. Hard parts and choices

| # | Topic | What the new app does | Recommendation |
|---|---|---|---|
| 3.1 | IDs | All PKs are identity ints. Persons and staff share `Users.Id` | **Let SQL give new ids; keep a mapping table** `migr.IdMap(OldTable, OldId, NewTable, NewId)` in a separate schema of the staging DB (dropped before live). Also store the old person id in `Customers.ExternalId` (unique, made for this). Do not use IDENTITY_INSERT: old staff and old member ids would clash in one `Users` table |
| 3.2 | Receipt / refund / client numbers | Receipt = `{Branch.Code}-{6 digits}` per branch, refund `{Code}-RF{6 digits}`, client = `{clientNoPrefix}{n}` per tenant; counters in `NumberSequences`, next = `max(LastNumber + 1, start)` (`SalesModule.cs:96-150`) | Keep old numbers as text in `ReceiptNo` / `ClientNo` / `RefundNo` (they are just unique strings, varchar 30/20). After load, set each `NumberSequences.LastNumber` to the highest old number of that branch/tenant so new numbers continue. If old receipt numbers do not fit `{Code}-nnnnnn`, either set `Branch.Code` to the old prefix, or accept that new receipts start a new pattern (decide with the business). Old numbers must be unique per tenant across all branches |
| 3.3 | Mobile format | E.164, `+91` + 10 digits. Digits only; a 12-digit number starting 91 or 11-digit starting 0 is trimmed; anything not 10 digits is refused (`Modules/Leads/LeadsModule.cs:247-259`, `Mobile.ToE164`) | Run the same rules in the converter. Bad numbers -> a report list for the gym to fix, not silently dropped. Duplicate live numbers in one tenant break the unique index: merge duplicates or keep the newest live and mark the others deleted (decide with the gym) |
| 3.4 | Staff without login | `PasswordHash` is nullable, so a staff user with no password can exist. Staff still needs Email (`CK_Users_StaffEmail`) and a role. The normal create path sets `MustChangePassword = true`, `LockoutEnabled = true` (`Modules/Users/UsersModule.cs:168-181`) | Import all staff with no password, `MustChangePassword = 1`, `LockoutEnabled = 1`, a fresh `SecurityStamp` (GUID) and `ConcurrencyStamp`. Left staff: `IsActive = 0`. Staff without email (common for trainers, likely): give a placeholder like `staff-<oldId>@<gym-domain>.invalid` — needs your OK |
| 3.5 | Password reset for imported staff | Admin reset exists (`UsersModule.cs:235` sets `MustChangePassword`) | After go-live, active staff are given a temporary password by an admin (or reset link). Never copy old password hashes (different algorithm, likely) |
| 3.6 | Deleted / inactive records | Users: `IsDeleted` + `DeletedAt` (soft delete; deleted rows are outside the unique indexes). Masters: `IsActive = 0` | Old deleted members that have sales: load as `IsDeleted = 1` so money history stays. Deleted with no sales/activity: do not load (list them). Expired members are NOT inactive: they are clients whose last membership line ended |
| 3.7 | History / timeline | `PersonEvents` drives the profile timeline | Write one `Created` event (at old created date) per person, `Converted` at `JoinedAt`, `PaymentReceived` per receipt, `Renewed` per renewal line, `NoteAdded` for old remarks/notes. `Data` must be valid JSON. Mark them with `Remark` like "Imported from old system" (likely enough; or `TraceId = 'migration-<date>'`) |
| 3.8 | GST on old sales | Line stores `GstRate` snapshot; GST is always taken out of `NetAmount` (inclusive), AwayFromZero, 2 dp, recomputed on every save (`AppDbContext.cs:227-236`). Line rate may be any 0..100; Package/Item rates only 0/5/18/40 | Put the old rate on each line (12%, 28% are fine on lines). Set `NetAmount` = the old bill amount including GST. If old bills were GST-exclusive, add GST first. Expect paise differences where the old system rounded differently: compare totals per month and list any line off by > 0.01 |
| 3.9 | Balances | `Sale.BalanceDue = TotalAmount - PaidAmount` enforced by CK; app recomputes on each payment | Compute in the converter from old bill and old receipts; never copy an old "due" field blindly. Old due without a due date -> set `BalanceDueDate` = go-live date (needed by CK). PT sessions left: compute from old used count; if old has only "remaining" number, load done sessions as `Done` history rows (likely needed) or adjust `Sessions` on the line (decide) |
| 3.10 | RLS / TenantId | BLOCK predicates refuse writes for another tenant | Loader opens the connection and runs `EXEC sp_set_session_context N'TenantId', @t; EXEC sp_set_session_context N'IsPlatform', 1;`, resets both to NULL at the end (repo rule). Every row gets the one target `TenantId` |
| 3.11 | Time zones | `datetime2` = UTC; `date` = company local; JSON writer marks DateTimes as UTC (`Infrastructure/Json/UtcDateTimeConverter.cs`) | Old system likely stores IST local times. Convert with the tenant zone (`Asia/Kolkata`, -5:30) for every `datetime2` (SoldAt, PaidAt, CreatedAt, JoinedAt, ...). Keep `date` columns (StartDate, EndDate, DueDate, CashDayClose.Date) as local dates. Check a receipt at 00:30 IST lands on the right day |
| 3.12 | Audit log | All writes go through EF so `log.AuditLogs` captures them (CLAUDE.md). EF insert of ~100k+ rows writes one audit row each, with all values | **Recommended: bulk load (SqlBulkCopy / INSERT...SELECT) from staging, plus one marker row in `log.AuditLogs`** per table (`Operation = 'Import'`, `Reason = 'Data migration from old system, run <id>, <row count>'`, `TraceId` of the run). Reason: speed, and an audit row per imported row is noise. This bypasses the EF rules too: GST split, cash-drawer lock, CreatedAt default — the converter must do them, and checks in section 4 catch misses. **This breaks the "all writes via EF" rule — needs your explicit yes.** Alternative: EF loader in a console host (keeps the rule, slow, huge audit table) |
| 3.13 | Cash drawer | Closed days block cash rows | Do not import old drawer closes, or import them last after all payments (bulk path skips the check anyway) |
| 3.14 | RowVersion | rowversion, set by SQL | Never insert. Bulk copy must leave the column out |
| 3.15 | SecurityStamp | Identity uses it to end sessions | Set a new GUID string for every imported user (staff and persons). NULL stamp breaks sign-in (likely) |
| 3.16 | Client portal login | Persons are `Users` rows; no password set at import | Import with no password and no portal access. If client login is wanted later, it goes through the normal invite/reset flow |
| 3.17 | Owner / follow-ups | Open follow-up unique per (person, assignee); outcome needed to close as Done | Import only OPEN follow-ups as follow-ups; old closed ones become `PersonEvents` NoteAdded (simpler, no fake outcomes). Owner = old assigned salesperson, else unassigned reason 1 New |
| 3.18 | Repeat runs | Staging must be reloadable | Load into an empty tenant; delete in reverse order (all FKs are Restrict) or restore the backup (repo rule: backup into `backups/` first, SQL approved first) |

---

## 4. Verification checklist

Run old vs new, per branch and in total. All new-side queries filter one tenant: `DECLARE @t int = <tenant id>;` and run with `IsPlatform = 1` session context (or as the tenant).

| Check | Must match |
|---|---|
| Branches, active staff, staff per role | count |
| Persons: leads, clients, lost, deleted | count |
| Clients with an active membership today | count |
| Sales per month per branch | count and SUM(TotalAmount) |
| Receipts per month per branch, per payment method | count and SUM(Amount) |
| Open dues | count and SUM(BalanceDue) |
| GST per month per rate | SUM(GstAmount), SUM(TaxableAmount) |
| PT lines: sessions sold, done, left | sums |
| Key fobs assigned, deposits held | count, SUM |
| Refunds | count, SUM(Amount) |
| Duplicate mobiles / bad mobiles | 0 in new; list from old |
| Highest old receipt no = NumberSequences.LastNumber | per branch |

Example SQL (new side):

```sql
-- Persons by kind
SELECT c.CurrentBranchId,
       SUM(CASE WHEN c.IsClient = 1 THEN 1 ELSE 0 END) AS Clients,
       SUM(CASE WHEN c.IsClient = 0 AND c.Stage <> 5 THEN 1 ELSE 0 END) AS OpenLeads,
       SUM(CASE WHEN c.Stage = 5 THEN 1 ELSE 0 END) AS Lost
FROM dbo.Customers c JOIN dbo.Users u ON u.Id = c.UserId
WHERE c.TenantId = @t AND u.IsDeleted = 0
GROUP BY c.CurrentBranchId;

-- Active members today (company local date)
DECLARE @today date = CAST(SYSDATETIMEOFFSET() AT TIME ZONE 'India Standard Time' AS date);
SELECT COUNT(DISTINCT s.CustomerUserId)
FROM dbo.SaleLines l JOIN dbo.Sales s ON s.Id = l.SaleId
WHERE l.TenantId = @t AND l.LineType = 1 AND s.Status <> 3
  AND l.StartDate <= @today AND l.EndDate >= @today;

-- Sales and receipts per branch per month (local month)
SELECT s.BranchId, FORMAT(DATEADD(MINUTE, 330, s.SoldAt), 'yyyy-MM') AS Mon,
       COUNT(*) AS Sales, SUM(s.TotalAmount) AS Billed, SUM(s.PaidAmount) AS Paid, SUM(s.BalanceDue) AS Due
FROM dbo.Sales s WHERE s.TenantId = @t AND s.Status <> 3
GROUP BY s.BranchId, FORMAT(DATEADD(MINUTE, 330, s.SoldAt), 'yyyy-MM');

SELECT p.BranchId, m.Name AS Method, COUNT(*) AS Rows, SUM(r.Amount) AS Amount
FROM dbo.Payments p JOIN dbo.PaymentRows r ON r.PaymentId = p.Id
JOIN dbo.PaymentMethods m ON m.Id = r.PaymentMethodId
WHERE p.TenantId = @t GROUP BY p.BranchId, m.Name;

-- Internal consistency (each must return 0 rows)
SELECT p.Id FROM dbo.Payments p
WHERE p.TenantId = @t AND p.TotalAmount <> (SELECT SUM(Amount) FROM dbo.PaymentRows WHERE PaymentId = p.Id);
SELECT p.Id FROM dbo.Payments p
WHERE p.TenantId = @t AND p.TotalAmount <> (SELECT ISNULL(SUM(Amount),0) FROM dbo.PaymentAllocations WHERE PaymentId = p.Id);
SELECT l.Id FROM dbo.SaleLines l
WHERE l.TenantId = @t AND l.PaidAmount <> (SELECT ISNULL(SUM(Amount),0) FROM dbo.PaymentAllocations WHERE SaleLineId = l.Id);
SELECT s.Id FROM dbo.Sales s
WHERE s.TenantId = @t AND (s.TotalAmount <> (SELECT SUM(NetAmount) FROM dbo.SaleLines WHERE SaleId = s.Id)
   OR s.PaidAmount <> (SELECT ISNULL(SUM(TotalAmount),0) FROM dbo.Payments WHERE SaleId = s.Id));
-- GST split as the app would compute it (bulk path skipped SplitGst)
SELECT l.Id FROM dbo.SaleLines l
WHERE l.TenantId = @t
  AND (l.GstAmount <> ROUND(l.NetAmount * l.GstRate / (100 + l.GstRate), 2)   -- ROUND in T-SQL is half away from zero
    OR l.TaxableAmount <> l.NetAmount - l.GstAmount);
-- Key fob copy matches its current assignment
SELECT f.Id FROM dbo.KeyFobs f JOIN dbo.KeyFobAssignments a ON a.Id = f.CurrentAssignmentId
WHERE f.TenantId = @t AND (f.PersonUserId <> a.PersonUserId OR f.DepositAmount <> a.DepositAmount OR f.Status <> a.Status);
-- Number counters ahead of every imported receipt
SELECT b.Code, n.LastNumber, MAX(p.ReceiptNo) AS MaxReceipt
FROM dbo.Branches b
LEFT JOIN dbo.NumberSequences n ON n.BranchId = b.Id AND n.Kind = 1
LEFT JOIN dbo.Payments p ON p.BranchId = b.Id
WHERE b.TenantId = @t GROUP BY b.Code, n.LastNumber;

-- GST per month per rate
SELECT FORMAT(DATEADD(MINUTE, 330, s.SoldAt), 'yyyy-MM') AS Mon, l.GstRate,
       SUM(l.NetAmount) AS Gross, SUM(l.TaxableAmount) AS Taxable, SUM(l.GstAmount) AS Gst
FROM dbo.SaleLines l JOIN dbo.Sales s ON s.Id = l.SaleId
WHERE l.TenantId = @t AND s.Status <> 3
GROUP BY FORMAT(DATEADD(MINUTE, 330, s.SoldAt), 'yyyy-MM'), l.GstRate;
```

Also: sign in as one imported staff user per role after a reset, open 10 random client profiles and compare with the old screen (membership dates, dues, PT left, timeline).

---

## 5. Questions about the old system

1. Database engine and version? Can we get a full backup (not an export)?
2. Is it one company with many branches, or several companies in one DB?
3. Are times stored in IST local or UTC? Any columns with date only?
4. How are members identified: member number per branch or per company? Is it unique? Prefix?
5. Receipt / bill number format and scope (per branch? per year? does it reset each April?). Are cancelled receipts kept?
6. Are bill amounts GST-inclusive or exclusive? Which GST rates were used and when did they change? Is GST stored per line or only per bill?
7. How are dues stored: a field, or bill minus receipts? Are there credit notes, refunds, write-offs, or negative receipts?
8. Is a renewal a new bill or an edit of the old membership? Can one bill hold several items?
9. How is "freeze / pause / extend / transfer membership" stored? (No direct place for freeze in the new app — likely needs a decision.)
10. PT: does the old system store each session, or only "sessions left"? Trainer change history?
11. Staff: which designations exist (to map to our 10 roles)? Do all staff have email? Multiple branches per staff?
12. Leads: is there an enquiry table separate from members? Stages, sources, lost reasons, follow-up history?
13. Are deleted records hard-deleted or flagged? Duplicate members with the same mobile — how common?
14. Key fobs / access cards: numbers, deposits, refunds — stored where?
15. Any data we must NOT bring over (test branches, old staff, very old leads)? How many years of history are needed?
16. Rough row counts per main table (members, bills, receipts, follow-ups)?
17. Cut-over: can the old system be frozen for a weekend? Will staff keep entering data in the old system during staging?
18. Do members log in to an old app/portal today?
