# O3 rubric traceability and demonstration

| Rubric | Object / owner per plan | Evidence |
|---|---|---|
| 2.1 (1 point) | Three ProductVariant CUD procedures / TV2 | 01_crud.sql: valid CRUD, cross-shop same SKU, snapshots; exact error tests for duplicate SKU, wrong shop, malformed data, stock, references, last variant |
| 2.2.1 | trg_ReturnItem_Validate / TV5 | Existing O1 `03_triggers/05_after_sales.sql`; 04_triggers.sql validates R10/R12 including multi-row DML |
| 2.2.2 | trg_ShipmentEvent_Reconcile / TV4 | Existing O1 `03_triggers/04_payment_delivery.sql`; 04_triggers.sql tests I/U/D and invalid chronology |
| 2.3.1 | usp_SearchProductVariants / TV1 | 02_queries.sql: 4-table JOIN, WHERE, ORDER BY, input filters and empty results |
| 2.3.2 | usp_GetShopSalesReport / TV4 | 02_queries.sql: 3-table JOIN, SUM, COUNT_BIG, GROUP BY, HAVING, WHERE, ORDER BY, boundary dates |
| 2.4.1 | fn_CalculateOrderAmount / TV3 | 03_functions.sql: 12 orders, historical snapshots, IF/WHILE/cursor, invalid inputs |
| 2.4.2 | fn_ReturnableQuantity / TV5 | 03_functions.sql: 22 original lines, cumulative returns, IF/WHILE/cursor, invalid inputs |

Task 2.2 has 1 point across both triggers; Tasks 2.3 and 2.4 have 1 point each across their respective pairs. These are coverage targets, not awarded grades.

## Trigger explanation

R10: INSERT or UPDATE on ReturnItem can increase the approved total or change the affected original line. The AFTER trigger checks request/order agreement (R12), unions the affected original keys from inserted/deleted, and sums all approved quantities per original line. DELETE only lowers the sum, so it does not require a trigger for this upper-bound rule. Row-local quantities are checked by CHECK, not reimplemented as a trigger. Original quantities are frozen by the O1 purchase history controls. Supported writes use the shared lock, so concurrent approvals cannot both rely on the same old total. Tests intentionally use direct DML only as dbo inside locked scratch transactions to isolate the trigger itself.

Derived attribute: INSERT, UPDATE or DELETE on ShipmentEvent can change the highest EventNo for affected shipments. The AFTER trigger uses both inserted/deleted, derives the latest event and confirmed milestones from the original event rows, and updates Shipment.CurrentStatus, CollectedAt and DeliveredAt. It verifies chronological order and milestone restrictions. Confirmed CREATED/COLLECTED/DELIVERED events cannot be edited/deleted; correctable transit events can. The cache is not an independent user input. No second derived dependency is assumed. O1 procedures synchronize order states during milestone operations. Reuse these triggers as-is; there must not be two competing implementations.

## Expected baseline demo (not runtime evidence)

- Shop with SKU DEMO-P01-A: 4 variants, Cotton filter yields 2, combined exact price 115000 yields only DEMO-P01-A. Search `%` is literal and returns no rows on baseline.
- Shop 1, 2026-10-01 to 2026-12-01: SHOPEEPAY 1 order / 380000 VND; CARD 1 order / 195000 VND. Gross total 575000. Minimum 200000 leaves SHOPEEPAY only. All shops have six eligible paid orders totaling 2,012,000 VND.
- DEMO-ORDER-06: 2 × 100000 + 15000 − 20000 = 195000 VND despite the current catalog price 115000.
- DEMO-CHECKOUT-01-S1 line 1: 3 purchased, 1+2 approved, 0 remaining. DEMO-ORDER-04 line 1: 4 purchased, 1 approved, 3 remaining. DEMO-ORDER-06 line 1: 2 purchased, none approved, 2 remaining.
- DEMO-ORDER-07 latest event DELIVERY_FAILED; append AT_HUB → correct to OUT_FOR_DELIVERY → delete that correction → DELIVERY_FAILED. An earlier timestamp for a new event fails with 50108.

## Presentation

First run `07_demo_readonly.sql` on ShopeeDB. For write demonstrations use the scratch DB and `01_crud.sql`, `04_triggers.sql`; they automatically assert expected failures and roll back. `02_queries.sql` prints sorted results for visual inspection. `03_functions.sql` shows both function results for all fixture lines/orders. `05_permissions.sql` verifies app calls and boundaries. `06_verify_baseline.sql` checks the complete O2 fixture and current-state invariants after the tests. Capture actual outputs from local SQL Server for the final report; do not present predicted numbers as observed runtime results.
