# Shopee Marketplace — Assignment 2 | O1 + O2

**SQL Server 2019/2022 · CO2014 · Database schema and sample dataset**

O1 is preserved from the supplied ZIP. O2 adds a complete, deterministic dataset of **253 rows in all 22 tables**, following the English Assignment 2 plan, page 14. No graded O3 procedure/function or web application has been added.

## Quick start — choose one path

### A. New, empty SQL Server development database

1. Open `shared/sql/build_o1_o2.sql` in SSMS and enable **Query → SQLCMD Mode**. Execute once. This self-contained file builds O1 and then seeds O2; it needs no relative-path settings.
2. Run `shared/sql/verify_o1.sql` to confirm schema metadata (22 tables, 150 columns, constraints and objects).
3. Run `shared/sql/08_seed_tests/01_verify_o2.sql` to confirm the exact baseline, financial totals, stock ledger, payment history, return quantities and current-state invariants. Expected total: 253.
4. Run `shared/sql/08_seed_tests/02_demo_queries.sql` to explore the marketplace records and analytics.

### B. O1 is already installed and all 22 tables are empty

Open and execute `shared/sql/seed_all.sql` as the database owner, in a fresh SSMS session without an open transaction. No SQLCMD mode is needed for this file. Then run steps 2–4 above. **Do not run the O1 build again.**

### C. Existing database has data

Do not overwrite it. O2 intentionally refuses any non-empty table, including a partially seeded database. For a safe, separate trial, execute `shared/sql/08_seed_tests/00_build_o1_o2_scratch.sql` in SQLCMD mode; it uses `ShopeeDB_O2_Test`, not `ShopeeDB`. Then execute `shared/sql/08_seed_tests/03_verify_o2_scratch.sql`. A repeat build is rejected if the scratch database is populated. No DROP, TRUNCATE, constraint disabling or deletion of existing data is performed by these build/seed files.

### CLI alternative (Windows integrated authentication)

Run from the extracted package directory; replace localhost with your SQL Server instance name.

```powershell
sqlcmd -S localhost -E -b -I -i shared/sql/build_o1_o2.sql
sqlcmd -S localhost -E -b -I -i shared/sql/verify_o1.sql
sqlcmd -S localhost -E -b -I -i shared/sql/08_seed_tests/01_verify_o2.sql
```

For path B, replace the first command with `sqlcmd -S localhost -E -b -I -i shared/sql/seed_all.sql`.

## What to expect

| Module | Exact rows per table | Total |
|---|---|---:|
| TV1 — Accounts | Account: 12, BuyerProfile: 7, SellerProfile: 6, Address: 12 | 37 |
| TV2 — Catalogue | Shop: 6, Category: 8, Product: 12, ProductVariant: 20, ProductImage: 18 | 64 |
| TV3 — Purchasing | Cart: 7, CartItem: 12, SalesOrder: 12, OrderItem: 22 | 53 |
| TV4 — Payment & Delivery | PaymentAttempt: 16, Carrier: 5, ShopCarrier: 10, Shipment: 7, ShipmentEvent: 35 | 73 |
| TV5 — After Sales | ShopVoucher: 6, Review: 8, ReturnRequest: 5, ReturnItem: 7 | 26 |
| **Total** | **22 tables** | **253** |

- Six delivered and paid orders, one shipped order with a failed delivery attempt, one each created, confirmed, processing, cancelled and expired.
- Historical order snapshots, payment retries, cumulative partial returns, active and expired vouchers, draft and inactive listings, zero stock and a safe SKU deletion candidate.
- Stable natural fixture keys (`DEMO-*`), with all database-generated identity values captured from outputs. Do not hardcode IDs in O3 or O4.
- Dates form a fixed historical snapshot as of 2026-11-02 UTC. They are not shifted on each run. For the report use 2026-10-01 inclusive through 2026-12-01 exclusive. Pending statuses are historical fixture states, not live gateway activity.

## Files added for O2

| Path | Purpose |
|---|---|
| `shared/sql/build_o1_o2.sql` | All-in-one O1 + O2 installer |
| `shared/sql/seed_all.sql` | Atomic seed for a clean existing O1 database |
| `TV*_*/sql/07_seed/` and `shared/sql/07_seed/` | Six ordered module fragments (not standalone) |
| `shared/sql/08_seed_tests/` | Baseline verification, demo queries and separate scratch build |
| `shared/docs/O2_DATASET.md` | Dataset design, expected figures and O3/O4 handoff |
| `shared/docs/O2_expected_manifest.json` | Expected baseline data from the offline reference model |
| `shared/docs/O2_STATIC_VALIDATION.md` | Static checks and pending runtime acceptance |

Original `README.md` is the historical O1 guide; its statement that O2 is excluded applies only to O1. This file is the current entry point.

## Safety and validation status

All data is fictional, using non-routable `.invalid` domains, dummy phones, demo names and disabled password markers; do not use for login or contact. Product image URLs are placeholders and do not resolve. The future web app should use local placeholders or separate licensed demo assets. No real orders, payments, credentials or carrier requests are involved.

O2 runs in a single transaction under the O1 shared write lock. It invokes existing controlled procedures and leaves every constraint and trigger enabled. Only eight additional variants and one catalog price change use direct owner DML because the graded O3 SKU procedures do not exist yet; those writes run under the same transaction and triggers. Do not expose direct DML to the application.

**Source and offline reference checks are complete; live SQL Server execution is not verified in the authoring environment.** Run the scripts above on your local instance before runtime acceptance. The exact baseline checks intentionally fail after data-changing O3/O4 demos; use O1 `shared/sql/06_tests/02_invariants.sql` for ongoing consistency checks, or use a new disposable baseline database for repeatable demos.
