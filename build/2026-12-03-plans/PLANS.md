🏗️ BUILD AGENT · fitness-labs · rajpal/stage-6-trials · 849bbba

# Plans: Payout, Refund, Upgrade (draft for review, 2026-12-03)

Read from: integration e7b3835 (worktree rv9), mockup `fitness-labs-mock` docs (read only).
No code, no DB, no repo edits. Guesses are marked (guess).

## 0. What exists today (facts)

- `Sale` (SoldByUserId, Total/Paid/BalanceDue, Status Paid/PartlyPaid/Cancelled).
- `SaleLine`: LineType (Package, Accessory, KeyFobDeposit, AddOn, Trial, Pt), UnitPrice, Discount*, NetAmount,
  GstRate, GstAmount, PaidAmount, SalesRepUserId, TrainerUserId, TrainerTypeId (snapshot), StartDate, EndDate, Sessions.
- `Payment` (ReceiptNo, PaidAt, BranchId) -> `PaymentRow` (method) and `PaymentAllocation` (PaymentId, SaleLineId, Amount).
- `NumberSequence` (Kind, BranchId, LastNumber). `NumberKind.Refund = 3` already exists.
- Money-out today: key fob deposit refund (`KeyFob/KeyFobAssignment.DepositRefunded/Forfeited`, `KeyFobEvent`).
- Versioned policy pattern: `PtSessionPolicy` (TenantId, Version, EffectiveFrom, ChangedByUserId, ChangeNote).
  It already has `NoShowPaysTrainer` and `TrainerMissPays`.
- Setting: "Premium PT · membership line incentive" None (default) / Seller (mockup #131 b).
- Grid row `payments.refund` exists in the mockup (CEO yes, locked; others No).
- Mockup #95: trainer type changes only the payout; session and sale line keep a type snapshot.
- Mockup #44: upgrade only to higher price, validity from ORIGINAL start, full paid amount adjusted;
  PT payout new rate = (new price - value used) / remaining sessions; past payouts frozen.
- Mockup #1052: refunds use the GST rate of the line they refund.

---

## A. PAYOUT

### A1. Decided (restated)
- Two kinds. (1) Session payout: trainers only, per session taken. Done and No-show both pay.
  Rate = % slab valid at that time. Buddy PT = one package, fixed cost per session.
- (2) Sales incentive: on payment RECEIVED only. Slab by current-month target.
  SE: convert + renewal. Trainer who sold PT: PT incentive (also Premium PT).
  RM: all sales of region branches. SM / CM / MXM: their scope.
  Premium PT membership line: follows the existing setting (None / Seller).
- Monthly cycle. CM reviews, CEO approves.

### A2. Session payout base (% of what)
- Per-session value = PT line taxable value (net of discount, ex-GST) / sessions.
- Example: 12 sessions, net ₹12,000 incl. 5% GST. Taxable = 12,000 / 1.05 = ₹11,428.57.
  Per session = ₹952.38. Slab 40% -> ₹380.95 per Done / No-show session.
- Why ex-GST: GST is not company money. Option: incl. GST (₹1,000 x 40% = ₹400). Simpler, but pays on tax.
- Snapshot the per-session value on the line at sale; after upgrade, use mockup #44 rate.
- Buddy PT: fixed ₹ per session from the package (new column), not %.
- Premium PT: base is the PT line only (membership line excluded).

### A3. Ledger: which event writes what
| Event | Entry | When | Amount |
|---|---|---|---|
| Payment allocated to a line | SaleIncentive (one per earner) | at allocation save | basis = allocated amount ex-GST |
| Session marked Done / No-show | SessionPayout | at mark (or dispute window end, guess) | per-session value x % |
| Session reversed (dispute) | SessionPayout negative | at reversal | minus original |
| Refund out | SaleIncentive negative | refund date month | minus share of refunded basis |
| Manual correction | Adjustment (+/-) | after lock, next month | typed, with reason |
| Month close | none new; recompute rates, lock | close action | see A4 |

- Earners per entry: SalesRepUserId (SE/trainer), plus scope roles (RM, SM, CM, MXM) found by branch on that day.
- Store earner role and branch on the entry (snapshot). Roles change; the row must not.

### A4. Slabs that change mid-month
- Option 1: entry-time rate. Rate fixed when the entry is written.
  + Easy to explain per row. - Monthly target slab is unknown until month end. Does not fit target slabs.
- Option 2: recompute at month end. Entries keep the basis only. At close, sum basis per earner,
  find slab by achievement, apply the slab version valid at close (or month-weighted).
  + Correct for target slabs. - Live screen shows "estimated".
- Recommend: hybrid.
  - Sales incentive: basis only; rate at month close, slab version effective on the last day of the month.
    Live screen shows estimate at current achievement.
  - Session payout: rate at entry time (slab per trainer designation, not target-based). Effective-dated version.
- Slab versions: same pattern as `PtSessionPolicy` (Version, EffectiveFrom, ChangeNote). Never edit, add new.

### A5. Designations and overrides
- Session % comes from trainer type (existing `TrainerType` master) via slab version.
- Per-trainer override: optional % with EffectiveFrom. Override wins over type.
- Sales target: per user per month (table), default from designation.

### A6. Approval and lock
- States per branch-month: Open -> Reviewed (CM) -> Approved (CEO) -> Locked (same step, guess).
- After lock: no edits to entries of that month. Corrections = Adjustment entries in the next open month.
- A late Done / refund dated in a locked month goes to the next open month (entry has `PayMonth` separate from event date).

### A7. Payroll export (CSV)
`Month, EmployeeUserId, EmployeeName(snapshot), Role, Branch, SessionCount, SessionPayout, SalesBasis,
TargetAmount, AchievementPct, SlabPct, SalesIncentive, Reversals, Adjustments, NetPayable, ApprovedBy, ApprovedAt`

### A8. Reversals on refund
- Negative SaleIncentive in the refund month, at the SAME rate the original was paid at (if locked) or recomputed (if open).
- Clawback rule options: (a) always claw back; (b) only within N days of sale; (c) never if refund policy already deducted the incentive from the client.
- Recommend (c)+(a): if the refund deducted the incentive from the client, no clawback; else claw back.
- Session payouts already earned are never clawed back.
- Net payable can go negative: carry forward, do not pay negative (guess).

### A9. Tables / migrations
- `PayoutSlabVersion` (TenantId, Kind Session/Sales, Role or TrainerTypeId, Version, EffectiveFrom, ChangedByUserId, ChangeNote).
- `PayoutSlab` (TenantId, SlabVersionId, FromPct, ToPct, RatePct or FixedAmount).
- `TrainerPayoutOverride` (TenantId, TrainerUserId, RatePct, EffectiveFrom, EffectiveTo).
- `SalesTarget` (TenantId, UserId, BranchId, Month, Amount).
- `PayoutEntry` (TenantId, EarnerUserId, EarnerRole, BranchId, Kind, PayMonth, EventAt, SaleLineId?, PaymentAllocationId?,
  PtSessionId?, RefundId?, Basis, RatePct?, Amount, IsEstimate, ReversesEntryId?, Note).
- `PayoutMonth` (TenantId, BranchId, Month, Status, ReviewedBy/At, ApprovedBy/At, RowVersion).
- Change: `Package` + `BuddyPerSessionCost`; `SaleLine` + `PerSessionValue` (snapshot).
- All with TenantId, EF filter, RLS. 2 migrations: (1) slabs/targets/overrides, (2) entries/months + column adds.
- Writes via EF (audit). Reports via Dapper.

### A10. Endpoints + grid rows
- `GET/POST /api/v1/payout/slabs`, `/payout/overrides`, `/payout/targets`
- `GET /api/v1/payout/months/{month}`, `POST .../review`, `POST .../approve`, `GET .../export.csv`
- `POST /api/v1/payout/adjustments`
- Grid rows (new actions by migration): `payout.view` (own / scope), `payout.review` (CM), `payout.approve` (CEO),
  `payout.slabs` (CEO), `payout.export` (CEO, FIN). TRAINER/SE see own only.

### A11. Jobs
- Nightly: mark sessions past dispute window as payable; refresh estimates; cache bump not needed.
- Monthly (1st, 02:00): close previous month to "Ready for review", compute final sales rates.

### A12. Risks
- Scope roles (RM/CM) on a branch can change mid-month: snapshot at entry.
- Part payments over months: incentive per payment month, slab per month: can split a sale across slabs.
- Volume: one entry per earner per allocation (5-6 rows). Fine.

---

## B. REFUND

### B1. Decided (restated)
- Policy templates (e.g. 7 / 30 days, % refundable). Per package or global.
- Policy LOCKED on the sale: store version number (like `PtSessionPolicy`).
- Policy may DEDUCT what the company already paid out (incentive, session cost of used sessions).
- Refund = real money-out with a refund number.

### B2. Options for the record
- Option 1: reuse key fob pattern (fields on the item). - Does not fit sale lines.
- Option 2: new general `Refund` + `RefundLine`, numbered by `NumberKind.Refund` per branch. Key fob deposit refund later moves onto it.
  + One money-out path for Collections ("Refund out"). - One more migration.
- Recommend Option 2. Keep key fob as is now; move later (ask).

### B3. Worked example
Annual ₹24,000 incl. 5% GST, 20 days used, policy "within 30 days, 80% of unused", incentive paid ₹1,200.
| Step | ₹ |
|---|---|
| Paid | 24,000.00 |
| Used value 24,000 x 20/365 | 1,315.07 |
| Unused | 22,684.93 |
| 80% refundable | 18,147.95 |
| Minus incentive paid (policy deducts) | 1,200.00 |
| Refund to client (round) | 16,948.00 |
| Taxable 16,948 / 1.05 | 16,140.95 |
| GST reversed (credit note) | 807.05 |
- Since ₹1,200 was charged to the client, no clawback from the SE (A8).
- If the policy says "deduct session cost" for PT: used sessions x session payout paid (e.g. 5 x ₹380.95 = ₹1,904.75).

### B4. Rules
- Partial refund: amount up to the computed max; reason required. Multiple refunds allowed until line refunded = paid.
- Approval: request by CM (guess), approve by holder of `payments.refund` (CEO default). Pay out after approve.
- Effect: membership EndDate = refund date (full) or unchanged (partial goodwill, ask). PT: remaining sessions cancelled, future bookings cancelled.
- Client status recalculated (home branch, expiry).
- GST: credit note per refund, rate of the refunded line (mockup #1052). Credit note number = refund number (guess) or own sequence (ask).
- Outside the window: 0% unless approver overrides (logged with reason).

### B5. Tables / migrations
- `RefundPolicy` (TenantId, Name, Version, EffectiveFrom, WindowDays, RefundPct, Basis Paid/Unused, DeductIncentive, DeductSessionCost, AdminFee, Active).
- `PackageRefundPolicy` link or `Package.RefundPolicyId` (null = global default).
- `SaleLine` + `RefundPolicyId`, `RefundPolicyVersion` (locked at sale).
- `Refund` (TenantId, BranchId, RefundNo, SaleId, CustomerUserId, Status Requested/Approved/Paid/Rejected, RequestedBy, ApprovedBy, PaidAt, Reason, Total).
- `RefundLine` (TenantId, RefundId, SaleLineId, Amount, Taxable, GstRate, GstAmount, DeductedIncentive, DeductedSessionCost).
- `RefundPaymentRow` (method, reference), same shape as `PaymentRow`.
- RLS + filters. 2 migrations: (1) policy + sale line columns, (2) refund tables. Seed a "No refund" default policy (needs IsPlatform context only if it touches RLS seed rows).

### B6. Endpoints + grid
- `GET/POST /api/v1/refund-policies` (new version on change)
- `GET /api/v1/sales/{id}/refund-quote` (computes max), `POST /api/v1/refunds`, `POST /refunds/{id}/approve|reject|pay`
- Grid: `payments.refund` (exists in mockup: approve), new `refunds.request` (CM, FIN), `settings.refundPolicy` (CEO).

### B7. Jobs: none required. Collections report reads refunds (Money out).
### B8. Risks
- Payout already locked for the month: reversal goes to next month (A6).
- Rounding: always round refund down to rupee (guess).
- Sale with balance due: refund only from paid amount.

---

## C. UPGRADE (membership and PT, no downgrade)

### C1. Decided (restated)
- Only to higher price. Take only the DIFFERENCE.
- MOCKUP CONFLICT CHECK: #44 says "validity from ORIGINAL start, full paid amount adjusted". That equals way (3) below.
  If owner wants way (1) or (2), mockup #44 must change first.

### C2. Three ways: membership
3-month list ₹9,000, paid ₹8,000. 40 of 90 days used. Upgrade to 12-month ₹24,000.
| Way | Charge | New dates |
|---|---|---|
| (1) List-price difference: 24,000 - 9,000 | ₹15,000 | original start, +12 months |
| (2) Remaining-value credit: 8,000 x 50/90 = 4,444.44; 24,000 - 4,444.44 | ₹19,555.56 | starts today, +12 months |
| (3) Pro-rata, keep original start: 24,000 - 8,000 paid | ₹16,000 | original start, +12 months |
- (1) gives the client the old discount again for free (₹1,000 lost). Simple to say.
- (2) fair, but client loses the 40 used days of the new plan; longer total; harder to explain.
- (3) the client paid ₹24,000 total for 12 months. Clean. Matches #44.

### C3. Three ways: PT
12 sessions ₹12,000 (₹1,000/s), 5 used. Upgrade to 24 sessions ₹21,600 (₹900/s).
| Way | Charge | Sessions left |
|---|---|---|
| (1) List diff 21,600 - 12,000 | ₹9,600 | 24 - 5 = 19 |
| (2) Credit 12,000 x 7/12 = 7,000; 21,600 - 7,000 | ₹14,600 | 24 new (29 total) |
| (3) Pro-rata: 21,600 - 12,000 paid | ₹9,600 | 19 |
- (1) and (3) match here only because no discount was given.
- Trainer rate after (3), mockup #44: (21,600 - value used 5,000) / 19 = ₹873.68 per session (incl. GST);
  ex-GST ₹832.08; at 40% = ₹332.83. Past 5 payouts frozen.

### C4. Discount, GST, incentive
- Discount: only on the difference, within the seller's existing discount limit (`sales:discountMax`), % of the difference.
  E.g. ₹16,000, 5% -> ₹800 off, charge ₹15,200.
- GST (prices incl. GST, services 5%): ₹16,000 -> taxable ₹15,238.10, GST ₹761.90.
- Record: a new Sale with an `Upgrade` line linked to the old line (`UpgradedFromSaleLineId`); old line EndDate / Sessions closed at upgrade.
- Incentive: on the difference only, as payment received (A3). Sales rep: seller rules (#131). PT: trainer.
- Refund later: policy of the NEW line, basis = total paid across both lines (ask).

### C5. Recommendation
- Way (3) for both. Fair, simple, matches #44, discount not given twice.

### C6. Tables / migrations
- `SaleLineType` + `Upgrade` (or reuse Package/Pt with link). `SaleLine` + `UpgradedFromSaleLineId`, `UpgradeCredit`.
- 1 migration (columns only). Audit covers it.

### C7. Endpoints + grid
- `GET /api/v1/clients/{id}/upgrade-quote?lineId=&packageId=`, `POST /api/v1/clients/{id}/upgrade`.
- Grid: `sales.upgrade` (SE, MXM, CM, RM, CEO); PT trainer change on upgrade = MXM and above (parked Q2).

### C8. Risks
- Upgrade during a partly paid sale: block until balance paid (guess).
- Premium PT upgrade: PT line only; membership line follows its own reference price.
- Upgrade then refund: chain of lines; quote must walk the chain.

---

## Open questions for tomorrow
1. Session payout base: ex-GST (recommended) or incl. GST?
2. Session payout written at mark time or after the dispute window?
3. Sales slab: version on last day of month (recommended) or weighted?
4. Is the target per user, per branch, or both? Who sets it?
5. RM / SM / CM / MXM: % of the same basis or their own slab table?
6. Month lock: per branch or whole tenant? Is CM review required before CEO?
7. Negative net payable: carry forward or zero?
8. Clawback: only when refund did not deduct incentive (recommended)?
9. Refund: who requests, who approves (CEO only via `payments.refund`)?
10. Refund basis: % of paid, or % of unused (example uses unused)?
11. Credit note number: same as refund number or own sequence?
12. Partial refund: does membership end date move?
13. Move key fob deposit refund onto the new `Refund` table now or later?
14. Upgrade way (3) confirmed? It matches mockup #44; (1)/(2) need a mockup change.
15. Upgrade discount: same limit as a new sale, on the difference only?
16. Upgrade with balance due: block?
17. Buddy PT fixed cost: on the package or the trainer type?
18. Mockup check: is the live mockup newer than the repo copy? (not compared in this pass)
