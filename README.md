# Shopee Marketplace — O1 Database Package

**Assignment 2 / CO2014 — Database Schema & Integrity**  
Target: Microsoft SQL Server 2019 or 2022 (T-SQL), local development / classroom use.

This package implements the 22-table relational schema from Assignment 1 §6, its 17 semantic rules and related business constraints. It follows the English Assignment 2 Implementation & Work Allocation plan v1.0. It adds only the planned `Shipment.CurrentStatus` stored column. The other derived values are calculated on read.

**Status (2026-12-05):** built and tested on SQL Server 2022 (Developer, Docker) using scratch databases: O1 build/verify/smoke/permissions/invariants, O2 seed (253 rows) and exact verification, O3 install and `run_o3_tests.sql`, TV3 purchasing demo, a two-session checkout race, the Node unit/HTTP tests, the live API regression and the Chromium end-to-end test all pass. The team's own `ShopeeDB` was not used for these runs.

Fixes made for that run: `OrderItem.[LineNo]` / `ReturnItem.[LineNo]` are quoted everywhere (`LINENO` is a reserved T-SQL keyword, so the unquoted name stopped every build); the TV3 seed no longer puts the safe-delete fixture `DEMO-P03-B` in a cart; tests look up the renamed product `Cotton T-Shirt - Updated`.

**Command-line note:** always pass `-I` to `sqlcmd` (QUOTED_IDENTIFIER ON, as SSMS does). Without it, writes to tables with filtered indexes fail with Msg 1934.

**Keeping the one-file builds in sync:** the `shared/sql/build_*.sql`, `install_o3.sql`, `seed_all.sql`, scratch builds and `run_o3_tests.sql` are concatenations of the member fragments. After editing any fragment run `node shared/tools/build_sql.mjs` (and `node shared/tools/build_sql.mjs --check` to verify).

## 1. Quick start (SSMS)

1. Install or connect to a SQL Server Database Engine instance using SSMS. Use an account allowed to create a development database and its objects. SSMS alone is not a database engine.
2. Extract the ZIP. Open `shared/sql/build_all.sql` in SSMS. Select **Query → SQLCMD Mode**, then Execute. The script creates `ShopeeDB` if absent, refuses a non-empty database, and creates the objects in dependency order. It does not drop any database. It is self-contained; no file-path configuration is needed.
3. Open `shared/sql/verify_o1.sql` and Execute. Expected: 22 tables, 22 PKs, 150 columns, four required filtered unique indexes, five views, and no disabled or untrusted constraints. The table row counts are zero on a clean O1 database; seed data is O2.
4. Refresh Object Explorer → Databases → ShopeeDB → Tables / Views / Programmability. Run `shared/sql/06_tests/02_invariants.sql` to audit current-state invariants (empty database passes only structural/no-data checks).

If the build reports any error, stop. A partial build may remain; do not rerun over it. Investigate the first error and use a new empty development database (or manually remove the disposable partial database after confirming it contains no important data). The script intentionally never deletes existing data. Do not use a production instance.

### Command-line alternative

Run from the extracted package root. Replace `localhost` with the actual SQL Server instance name. Windows integrated authentication is shown; configure credentials locally, never in Git.

```powershell
sqlcmd -S localhost -E -b -I -i shared/sql/build_all.sql
sqlcmd -S localhost -E -b -I -i shared/sql/verify_o1.sql
sqlcmd -S localhost -E -b -I -i shared/sql/06_tests/02_invariants.sql
```

If your SQL Server uses an encrypted connection with a self-signed certificate, configure trust for your local development instance according to your environment; do not disable certificate validation in production.

## 2. Runtime acceptance (separate scratch database)

Run these scripts in order on a disposable instance/database, preferably via `sqlcmd -b` so errors return nonzero. The first build requires SQLCMD Mode in SSMS. No test data is inserted into `ShopeeDB`.

```powershell
sqlcmd -S localhost -E -b -I -i shared/sql/06_tests/00_build_scratch.sql
sqlcmd -S localhost -E -b -I -i shared/sql/06_tests/01_smoke_scratch.sql
sqlcmd -S localhost -E -b -I -i shared/sql/06_tests/03_permissions_scratch.sql
sqlcmd -S localhost -E -b -I -i shared/sql/06_tests/04_verify_scratch.sql
```

The scratch database is `ShopeeDB_O1_Test`. The smoke script creates a small synthetic fixture, tests valid and invalid operations, and intentionally retains test rows. It refuses an already populated scratch database. This fixture is **not** the O2 sample dataset. See `TV5_AfterSales_Kien/docs/CONCURRENCY_TESTS.md` for manual two-session tests. Save actual results to the team's test report; the included static report is not proof of execution. Run each script in a fresh session using the usual READ COMMITTED isolation level and standard SQL Server ANSI settings.

## 3. Package layout

| File / directory | Purpose |
|---|---|
| `shared/sql/build_all.sql` | One-file build for main database |
| `shared/sql/00_database.sql` | Database creation and required session settings |
| `TV*_*/sql/01_schema/` and `shared/sql/01_schema/` | Modular DDL: 22 tables, keys, checks, indexes, four table-valued parameter types |
| `shared/sql/02_views_functions/01_views.sql` | Five views for the six non-stored derived values |
| `TV*_*/sql/03_triggers/` | Set-based integrity triggers, including the two planned graded trigger groups |
| `TV*_*/sql/04_procedures/` and `shared/sql/04_procedures/` | Supporting write procedures, checkout/lifecycle, shared application lock, parent-child bundles |
| `shared/sql/05_permissions.sql` | Restricted `shopee_writer` and `shopee_app` roles |
| `shared/sql/verify_o1.sql` | Metadata verification |
| `shared/sql/06_tests/` | Separate scratch build, smoke, permission and invariant tests |
| `TV3_Purchasing_Nhan/docs/`, `TV5_AfterSales_Kien/docs/`, `shared/docs/` | Rule coverage, implementation decisions, contracts, static validation and concurrency test instructions |

The voucher DDL is placed before SalesOrder because SalesOrder references it. This does not change ownership: ShopVoucher remains TV5's table. Build from `build_all.sql` rather than running individual module files in an arbitrary order. Do not run both the consolidated and modular builds on the same database.

## 4. Integrity and safe writes

Use the supporting procedures, not raw table writes, to create complete business records. Parent-child bundles (buyer/cart, product/variant/images, order/lines, shipment/first event, return request/lines) are created in a transaction. All write procedures use the same transaction-owned exclusive application lock `ShopeeDB.Write` acquired before business reads or writes. This simple classroom strategy serializes business writes and avoids read-check-write races. It is not optimized for a large marketplace. A failed nested call rolls back the **whole** transaction, including any outer transaction owned by the caller. Do not catch an error and continue writing in the same transaction. Do not use SNAPSHOT transactions for controlled writes.

`shopee_writer` is a trusted seed/demo role with read access and explicit EXECUTE grants on supporting procedures. `shopee_app` is a limited application role with read-only product/category/shop lookup access; it has no graded CRUD procedure access until O3 grants it. Both deny direct INSERT/UPDATE/DELETE on dbo tables. Do not grant db_owner, db_datawriter, ALTER or CONTROL to either application principal. An administrator can intentionally bypass the controlled procedures; this package does not claim to prevent DBA bypass. Caller-supplied actor IDs, timestamps and cash confirmations are trusted demo inputs, not production authentication or payment gateway evidence.

O3 must use the same lock and transaction protocol for all three graded ProductVariant CUD procedures; `ReservedStock` must be read-only to those procedures. O3 will grant only the necessary graded routines to `shopee_app`. See `shared/docs/SQL_CONTRACTS.md` for current supporting procedure signatures. No passwords, SQL logins or production credentials are included.

## 5. Scope boundary and handoff

- **O1 included:** complete schema source, data constraints, R01–R17 implementation through constraints/triggers/controlled procedures, views, transaction protocol, role definitions, metadata and scratch test scripts.
- **O2 excluded:** the planned meaningful dataset of 253 rows (at least 5 per table). Seed through controlled procedures; when a product requires additional variants, use O3's insert routine once available. Never disable constraints to seed.
- **O3 excluded:** three graded ProductVariant CRUD procedures, two graded query procedures, two cursor functions. The two graded triggers are already in O1 because they protect integrity and implement the planned cache; TV4/TV5 should review, test and take responsibility for these objects rather than recreate them under the same names.
- **O4 excluded:** React/Express web app and DB connection. O5/O6 final test evidence and report remain team work; this package includes O1 test templates and documentation, not a completed final test report.

Sources: `Shopee_Assignment1_Group_Report_Final.pdf`, printed pp. 7–14 and 21–25; `Introduction of Ass2.docx`, pp. 1–3; `Shopee_Assignment2_Implementation_Work_Allocation_EN.docx`, schema mapping, rules, SQL object contracts and D01–D09. See `shared/docs/DECISIONS.md` for assumptions requiring confirmation.
