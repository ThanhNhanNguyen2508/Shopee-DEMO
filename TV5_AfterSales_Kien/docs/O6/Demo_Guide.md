# Live demonstration guide

## Preparation (before the class)

- Confirm SQL Server is running, npm dependencies are installed, and `npm run build` succeeds.
- Use a disposable, seeded scratch database for write operations. A fresh `ShopeeDB_O3_Test` can be created with `shared/sql/10_graded_tests/00_build_o3_scratch.sql` (SQLCMD Mode); use `TV3_Purchasing_Nhan/sql/11_application/02_map_app_login_scratch.sql` to map the application login. If the scratch database already exists, do not overwrite it without review. An isolated O5 App database is another option; use its exact name and the appropriate login mapping.
- Set `DB_DATABASE` in a local test configuration to the exact scratch name, start the app, and check `/api/health` before making changes. Keep the main database unchanged. Restore your ordinary configuration after the demo.
- Open SSMS and the browser. Prepare the report and PowerPoint. Have actual O5 full-run logs available if they exist.

## Suggested speaking order (12–15 minutes, adjustable)

| Presenter | Slides | Live demonstration |
|---|---|---|
| Nam | 1–3, 5 | Schema, dataset, search/filter/sort |
| Minh | 4 | CUD form and SQL errors |
| Nhân | 6–7 | Transactions, API, order amount function |
| Asif | 8–9 | Shipment trigger, sales report and HAVING |
| Kiên | 10–11 | Return constraint/function and testing |
| All | 12 | Conclusion and questions |

The deck follows the technical flow. In slide order, Nam returns briefly for slide 5. Times and slide ownership are suggested, not an instructor requirement.

## 1. Read-only database proof

In SSMS on the accepted main database, run `shared/sql/verify_o3.sql` and `shared/sql/08_seed_tests/01_verify_o2.sql` if the baseline remains unchanged. Show 22 tables, 34 procedures, 12 triggers, two functions and expected 253 rows. Use `shared/sql/10_graded_tests/07_demo_readonly.sql` to show actual search, aggregate and function results. It selects `ShopeeDB`; do not run it as a scratch write script. Expected values are in the O2 manifest and O3 demo document.

## 2. Listing and CRUD (Task 3.1 / 3.2)

On the app connected to a verified scratch database:

1. Select Demo Cotton Studio. Clear filters. The expected starting list has four variants. Search `Cotton` (two expected matches); apply category, listing status and price filters; sort price ascending and descending. Show actual network parameters and response, not a fake JSON file.
2. Reset filters. Add a variant under an existing Cotton T-Shirt product. Use an unused SKU, for example `O6-DEMO-TEMP-01`, label `Demo Variant`, price 123000, physical stock 12. Expected POST 201 and refreshed list. Do not assume this SKU is unused if rehearsed earlier: check first or choose a fresh suffix.
3. Attempt a second create with the same SKU. Expect a specific duplicate-SKU error (50120 / HTTP 409). Use a blank SKU or invalid price to show validation.
4. Edit only the temporary variant to 135000 and physical stock 15. Expect successful PATCH and updated list. Explain why ProductID and ReservedStock cannot be changed through this form.
5. Attempt deletion of order-linked `DEMO-P01-A`; expect SQL 50307 and retained row. Delete only the new temporary variant. Confirm it disappears. Check order history is unchanged.

## 3. Sales analytics (Task 3.3)

Choose Demo Cotton Studio. From `2026-10-01`, to exclusive `2026-12-01`, minimum amount 0. Expected seed groups: SHOPEEPAY 380000 and CARD 195000, total 575000 VND. Raise the threshold to 200000: expected 380000 only. Raise it above all group totals: expected empty state. Explain WHERE versus HAVING, and why gross paid amount is not net revenue.

## 4. Functions and triggers (Task 2.2 / 2.4)

Use the read-only SQL demo for both functions: order 06 should yield 195000, first checkout order line 1 should yield 0 remaining. For trigger demonstrations, use the existing `shared/sql/10_graded_tests/04_triggers.sql` on its intended `ShopeeDB_O3_Test` scratch database; check its USE statement and setup before running. Do not run direct DML examples on the main database. The test asserts return overflow rejection and shipment status changes after insert/update/delete of ordinary events. Explain affected rows and transactions. The full graded runner also checks the baseline after test suites.

## 4b. Checkout and order lifecycle (TV3)

On the `ShopeeDB_O3_Test` scratch database run `TV3_Purchasing_Nhan/sql/10_tests/01_tv3_purchasing_demo.sql`. It prints 14 rejected operations (R01, R02, R04, R05, R06, R17, invalid payment mode and lifecycle jumps), each with its specific SQL error, and 5 successful operations inside one transaction that is rolled back at the end (cart does not reserve stock, checkout reserves it, `fn_CalculateOrderAmount` equals `v_OrderFinancials`, snapshots survive catalogue/address edits, cancelling releases stock). The script ends by checking that no data was left behind. In the app, `GET /api/orders?shopId=<id>` shows each order's view amount next to the cursor function result (`Matches: true`).

## 5. Evidence capture and cleanup

Capture the actual browser or SSMS output after each successful scenario, including specific errors. Keep images and logs in a reviewed evidence directory with the run date and exact test database. Do not capture passwords or private local settings. Use `TV5_AfterSales_Kien/docs/O5_MANUAL_ACCEPTANCE.md` to record actual outcomes. Do not present the expected values as observed results without execution. Finish by checking no temporary SKU remains, restoring the usual DB configuration and stopping the demo server. Do not automatically drop databases.
