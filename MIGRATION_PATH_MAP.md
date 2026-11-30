# MIGRATION_PATH_MAP

This repository was reorganised from technical layers (`sql/`, `backend/`, `frontend/`, `qa/`, `docs/`) into member-oriented directories. The migration was a **file relocation**: SQL, application source, tests and historical deliverables keep their content. Only path references listed in the migration record were updated (`package.json`, `backend/src/server.js`, `qa/o5/*`, `README.md`, `START_HERE_*.md`). Source commit before migration: `5e76649`.

## Ownership is planned responsibility, not authorship
Directories follow the Assignment 2 Implementation & Work Allocation plan. They do not certify who wrote or tested any file (see `TV5_AfterSales_Kien/docs/O6/Contribution_Log.md`). `shared/` holds files that combine several members' responsibilities or are shared infrastructure; they were not split or assigned artificially.

## Directory overview
| Directory | Content |
|---|---|
| `TV1_Accounts_Nam/sql/` | Accounts schema/trigger/procedure/seed fragments; `usp_SearchProductVariants` |
| `TV2_Catalogue_Minh/sql/` | Catalogue fragments; ProductVariant insert/update/delete procedures; CUD graded tests |
| `TV3_Purchasing_Nhan/` | Purchasing SQL fragments, `backend/` (Express API, DB connection, tests), application-login SQL, O4 documents |
| `TV4_Payment_Delivery_Asif/sql/` | Payment/Delivery fragments incl. `trg_ShipmentEvent_Reconcile`; `usp_GetShopSalesReport` |
| `TV5_AfterSales_Kien/` | After Sales/voucher fragments incl. `trg_ReturnItem_Validate`; `qa/o5/` (O5 tests and evidence); O5 and O6 documents |
| `shared/frontend/` | React/Vite application (`src/main.jsx` mixes TV1/TV2/TV4 UI) |
| `shared/sql/` | Executable build/seed/verify/install scripts, mixed-ownership fragments, cross-module SQL tests |
| `shared/docs/` | Cross-module contracts and validation documents |

## Canonical executable SQL
Use the self-contained scripts in `shared/sql/`: `build_all.sql` (O1), `build_o1_o2.sql`, `build_o1_o2_o3.sql`, `install_o3.sql`, `seed_all.sql`, `verify_o1.sql`, `verify_o3.sql`. The module fragments (`TV*_*/sql/...` and the mixed fragments in `shared/sql/00_*`, `01_schema`, `02_views_functions`, `03_triggers`, `04_procedures`, `07_seed`, `09_graded`) are maintained as **module-level source references**: the build scripts are concatenations of them and do not `:r`-include them, so moving them does not change any build. Do not execute fragments independently.

## Running (from the repository root)
```
npm install
npm test            # backend unit tests
npm run test:api    # HTTP contract tests
npm run build       # builds shared/frontend
npm run start       # backend (serves shared/frontend/dist)
npm run dev:api  /  npm run dev:web
```
Backend configuration: copy `TV3_Purchasing_Nhan/backend/.env.example` to `TV3_Purchasing_Nhan/backend/.env` (never commit it).

## Integrity
The historical manifest `TV5_AfterSales_Kien/qa/o5/baseline_sha256.json` is unchanged. `TV5_AfterSales_Kien/qa/o5/migration_map.json` lets `static_checks.py` verify the same 98 entries at their new paths. Files modified during migration only for path references (expected hashes frozen before the change): `README.md`, `START_HERE_O1_O2.md`, `START_HERE_O1_O2_O3.md`, `START_HERE_O1_O2_O3_O4.md`, `START_HERE_O1_O2_O3_O4_O5.md`, `START_HERE_O1_O2_O3_O4_O5_O6.md`, `backend/src/server.js`, `package.json`, `qa/o5/frontend_client.test.mjs`, `qa/o5/run_acceptance.py`, and `qa/o5/static_checks.py` (path updates plus the migration-aware hash check; original locations shown). Historical documents (`docs/O*`, Final Report, Presentation) still show pre-migration paths; use the table below.

## Old → new path table
| Original path | New path | Owner (planned) | Note |
|---|---|---|---|
| `.gitignore` | `.gitignore` | shared |  |
| `README.md` | `README.md` | shared | path references updated |
| `START_HERE_O1_O2.md` | `START_HERE_O1_O2.md` | shared | path references updated |
| `START_HERE_O1_O2_O3.md` | `START_HERE_O1_O2_O3.md` | shared | path references updated |
| `START_HERE_O1_O2_O3_O4.md` | `START_HERE_O1_O2_O3_O4.md` | shared | path references updated |
| `START_HERE_O1_O2_O3_O4_O5.md` | `START_HERE_O1_O2_O3_O4_O5.md` | shared | path references updated |
| `START_HERE_O1_O2_O3_O4_O5_O6.md` | `START_HERE_O1_O2_O3_O4_O5_O6.md` | shared | path references updated |
| `backend/.env.example` | `TV3_Purchasing_Nhan/backend/.env.example` | TV3 Nguyễn Thành Nhân |  |
| `backend/package.json` | `TV3_Purchasing_Nhan/backend/package.json` | TV3 Nguyễn Thành Nhân |  |
| `backend/src/app.js` | `TV3_Purchasing_Nhan/backend/src/app.js` | TV3 Nguyễn Thành Nhân |  |
| `backend/src/db.js` | `TV3_Purchasing_Nhan/backend/src/db.js` | TV3 Nguyễn Thành Nhân |  |
| `backend/src/server.js` | `TV3_Purchasing_Nhan/backend/src/server.js` | TV3 Nguyễn Thành Nhân | path references updated |
| `backend/src/service.js` | `TV3_Purchasing_Nhan/backend/src/service.js` | TV3 Nguyễn Thành Nhân |  |
| `backend/src/validation.js` | `TV3_Purchasing_Nhan/backend/src/validation.js` | TV3 Nguyễn Thành Nhân |  |
| `backend/tests/http.test.mjs` | `TV3_Purchasing_Nhan/backend/tests/http.test.mjs` | TV3 Nguyễn Thành Nhân |  |
| `backend/tests/live.test.mjs` | `TV3_Purchasing_Nhan/backend/tests/live.test.mjs` | TV3 Nguyễn Thành Nhân |  |
| `backend/tests/unit.test.mjs` | `TV3_Purchasing_Nhan/backend/tests/unit.test.mjs` | TV3 Nguyễn Thành Nhân |  |
| `docs/CONCURRENCY_TESTS.md` | `TV5_AfterSales_Kien/docs/CONCURRENCY_TESTS.md` | TV5 Nguyễn Thúc Trung Kiên |  |
| `docs/DECISIONS.md` | `shared/docs/DECISIONS.md` | shared |  |
| `docs/O2_DATASET.md` | `shared/docs/O2_DATASET.md` | shared |  |
| `docs/O2_STATIC_VALIDATION.md` | `shared/docs/O2_STATIC_VALIDATION.md` | shared |  |
| `docs/O2_expected_manifest.json` | `shared/docs/O2_expected_manifest.json` | shared |  |
| `docs/O3_CONCURRENCY.md` | `shared/docs/O3_CONCURRENCY.md` | shared |  |
| `docs/O3_RUBRIC_AND_DEMO.md` | `shared/docs/O3_RUBRIC_AND_DEMO.md` | shared |  |
| `docs/O3_SQL_CONTRACTS.md` | `shared/docs/O3_SQL_CONTRACTS.md` | shared |  |
| `docs/O3_STATIC_VALIDATION.md` | `shared/docs/O3_STATIC_VALIDATION.md` | shared |  |
| `docs/O4_API_CONTRACT.md` | `TV3_Purchasing_Nhan/docs/O4_API_CONTRACT.md` | TV3 Nguyễn Thành Nhân |  |
| `docs/O4_DEMO_AND_ACCEPTANCE.md` | `TV3_Purchasing_Nhan/docs/O4_DEMO_AND_ACCEPTANCE.md` | TV3 Nguyễn Thành Nhân |  |
| `docs/O4_VALIDATION.md` | `TV3_Purchasing_Nhan/docs/O4_VALIDATION.md` | TV3 Nguyễn Thành Nhân |  |
| `docs/O5_MANUAL_ACCEPTANCE.md` | `TV5_AfterSales_Kien/docs/O5_MANUAL_ACCEPTANCE.md` | TV5 Nguyễn Thúc Trung Kiên |  |
| `docs/O5_TEST_MATRIX.md` | `TV5_AfterSales_Kien/docs/O5_TEST_MATRIX.md` | TV5 Nguyễn Thúc Trung Kiên |  |
| `docs/O5_VALIDATION.md` | `TV5_AfterSales_Kien/docs/O5_VALIDATION.md` | TV5 Nguyễn Thúc Trung Kiên |  |
| `docs/O6/Assignment2_Final_Report.docx` | `TV5_AfterSales_Kien/docs/O6/Assignment2_Final_Report.docx` | TV5 Nguyễn Thúc Trung Kiên |  |
| `docs/O6/Assignment2_Final_Report.pdf` | `TV5_AfterSales_Kien/docs/O6/Assignment2_Final_Report.pdf` | TV5 Nguyễn Thúc Trung Kiên |  |
| `docs/O6/Assignment2_Presentation.pdf` | `TV5_AfterSales_Kien/docs/O6/Assignment2_Presentation.pdf` | TV5 Nguyễn Thúc Trung Kiên |  |
| `docs/O6/Assignment2_Presentation.pptx` | `TV5_AfterSales_Kien/docs/O6/Assignment2_Presentation.pptx` | TV5 Nguyễn Thúc Trung Kiên |  |
| `docs/O6/Contribution_Log.md` | `TV5_AfterSales_Kien/docs/O6/Contribution_Log.md` | TV5 Nguyễn Thúc Trung Kiên |  |
| `docs/O6/Demo_Guide.md` | `TV5_AfterSales_Kien/docs/O6/Demo_Guide.md` | TV5 Nguyễn Thúc Trung Kiên |  |
| `docs/O6/O6_unit_recheck.log` | `TV5_AfterSales_Kien/docs/O6/O6_unit_recheck.log` | TV5 Nguyễn Thúc Trung Kiên |  |
| `docs/O6/Package_Integrity.md` | `TV5_AfterSales_Kien/docs/O6/Package_Integrity.md` | TV5 Nguyễn Thúc Trung Kiên |  |
| `docs/O6/README.md` | `TV5_AfterSales_Kien/docs/O6/README.md` | TV5 Nguyễn Thúc Trung Kiên |  |
| `docs/O6/Submission_Checklist.md` | `TV5_AfterSales_Kien/docs/O6/Submission_Checklist.md` | TV5 Nguyễn Thúc Trung Kiên |  |
| `docs/O6/Test_Report.md` | `TV5_AfterSales_Kien/docs/O6/Test_Report.md` | TV5 Nguyễn Thúc Trung Kiên |  |
| `docs/O6/references/Introduction of Ass2.docx` | `TV5_AfterSales_Kien/docs/O6/references/Introduction of Ass2.docx` | TV5 Nguyễn Thúc Trung Kiên |  |
| `docs/O6/references/Shopee_Assignment1_Group_Report_Final.pdf` | `TV5_AfterSales_Kien/docs/O6/references/Shopee_Assignment1_Group_Report_Final.pdf` | TV5 Nguyễn Thúc Trung Kiên |  |
| `docs/O6/references/Shopee_Assignment2_Implementation_Work_Allocation_EN.docx` | `TV5_AfterSales_Kien/docs/O6/references/Shopee_Assignment2_Implementation_Work_Allocation_EN.docx` | TV5 Nguyễn Thúc Trung Kiên |  |
| `docs/RULE_COVERAGE.md` | `shared/docs/RULE_COVERAGE.md` | shared |  |
| `docs/SQL_CONTRACTS.md` | `shared/docs/SQL_CONTRACTS.md` | shared |  |
| `docs/STATIC_VALIDATION.md` | `shared/docs/STATIC_VALIDATION.md` | shared |  |
| `docs/schema_columns.json` | `shared/docs/schema_columns.json` | shared |  |
| `frontend/index.html` | `shared/frontend/index.html` | shared |  |
| `frontend/package.json` | `shared/frontend/package.json` | shared |  |
| `frontend/src/api.js` | `shared/frontend/src/api.js` | shared |  |
| `frontend/src/main.jsx` | `shared/frontend/src/main.jsx` | shared |  |
| `frontend/src/styles.css` | `shared/frontend/src/styles.css` | shared |  |
| `frontend/vite.config.js` | `shared/frontend/vite.config.js` | shared |  |
| `package.json` | `package.json` | shared | path references updated |
| `qa/o5/.gitignore` | `TV5_AfterSales_Kien/qa/o5/.gitignore` | TV5 Nguyễn Thúc Trung Kiên |  |
| `qa/o5/baseline_sha256.json` | `TV5_AfterSales_Kien/qa/o5/baseline_sha256.json` | TV5 Nguyễn Thúc Trung Kiên |  |
| `qa/o5/browser/e2e.mjs` | `TV5_AfterSales_Kien/qa/o5/browser/e2e.mjs` | TV5 Nguyễn Thúc Trung Kiên |  |
| `qa/o5/browser/package.json` | `TV5_AfterSales_Kien/qa/o5/browser/package.json` | TV5 Nguyễn Thúc Trung Kiên |  |
| `qa/o5/evidence/preparation/frontend_unit.log` | `TV5_AfterSales_Kien/qa/o5/evidence/preparation/frontend_unit.log` | TV5 Nguyễn Thúc Trung Kiên |  |
| `qa/o5/evidence/preparation/static_checks.log` | `TV5_AfterSales_Kien/qa/o5/evidence/preparation/static_checks.log` | TV5 Nguyễn Thúc Trung Kiên |  |
| `qa/o5/evidence/preparation/summary.json` | `TV5_AfterSales_Kien/qa/o5/evidence/preparation/summary.json` | TV5 Nguyễn Thúc Trung Kiên |  |
| `qa/o5/evidence/preparation/summary.md` | `TV5_AfterSales_Kien/qa/o5/evidence/preparation/summary.md` | TV5 Nguyễn Thúc Trung Kiên |  |
| `qa/o5/evidence/preparation/syntax_00.log` | `TV5_AfterSales_Kien/qa/o5/evidence/preparation/syntax_00.log` | TV5 Nguyễn Thúc Trung Kiên |  |
| `qa/o5/evidence/preparation/syntax_01.log` | `TV5_AfterSales_Kien/qa/o5/evidence/preparation/syntax_01.log` | TV5 Nguyễn Thúc Trung Kiên |  |
| `qa/o5/evidence/preparation/syntax_02.log` | `TV5_AfterSales_Kien/qa/o5/evidence/preparation/syntax_02.log` | TV5 Nguyễn Thúc Trung Kiên |  |
| `qa/o5/evidence/preparation/syntax_03.log` | `TV5_AfterSales_Kien/qa/o5/evidence/preparation/syntax_03.log` | TV5 Nguyễn Thúc Trung Kiên |  |
| `qa/o5/evidence/preparation/syntax_04.log` | `TV5_AfterSales_Kien/qa/o5/evidence/preparation/syntax_04.log` | TV5 Nguyễn Thúc Trung Kiên |  |
| `qa/o5/evidence/preparation/syntax_05.log` | `TV5_AfterSales_Kien/qa/o5/evidence/preparation/syntax_05.log` | TV5 Nguyễn Thúc Trung Kiên |  |
| `qa/o5/evidence/preparation/syntax_06.log` | `TV5_AfterSales_Kien/qa/o5/evidence/preparation/syntax_06.log` | TV5 Nguyễn Thúc Trung Kiên |  |
| `qa/o5/evidence/preparation/syntax_07.log` | `TV5_AfterSales_Kien/qa/o5/evidence/preparation/syntax_07.log` | TV5 Nguyễn Thúc Trung Kiên |  |
| `qa/o5/evidence/preparation/syntax_08.log` | `TV5_AfterSales_Kien/qa/o5/evidence/preparation/syntax_08.log` | TV5 Nguyễn Thúc Trung Kiên |  |
| `qa/o5/evidence/preparation/syntax_09.log` | `TV5_AfterSales_Kien/qa/o5/evidence/preparation/syntax_09.log` | TV5 Nguyễn Thúc Trung Kiên |  |
| `qa/o5/evidence/preparation/syntax_10.log` | `TV5_AfterSales_Kien/qa/o5/evidence/preparation/syntax_10.log` | TV5 Nguyễn Thúc Trung Kiên |  |
| `qa/o5/evidence/preparation/syntax_11.log` | `TV5_AfterSales_Kien/qa/o5/evidence/preparation/syntax_11.log` | TV5 Nguyễn Thúc Trung Kiên |  |
| `qa/o5/evidence/preparation/syntax_12.log` | `TV5_AfterSales_Kien/qa/o5/evidence/preparation/syntax_12.log` | TV5 Nguyễn Thúc Trung Kiên |  |
| `qa/o5/evidence/preparation/unit.log` | `TV5_AfterSales_Kien/qa/o5/evidence/preparation/unit.log` | TV5 Nguyễn Thúc Trung Kiên |  |
| `qa/o5/frontend_client.test.mjs` | `TV5_AfterSales_Kien/qa/o5/frontend_client.test.mjs` | TV5 Nguyễn Thúc Trung Kiên | path references updated |
| `qa/o5/live_regression.mjs` | `TV5_AfterSales_Kien/qa/o5/live_regression.mjs` | TV5 Nguyễn Thúc Trung Kiên |  |
| `qa/o5/race_cases.py` | `TV5_AfterSales_Kien/qa/o5/race_cases.py` | TV5 Nguyễn Thúc Trung Kiên |  |
| `qa/o5/run_acceptance.py` | `TV5_AfterSales_Kien/qa/o5/run_acceptance.py` | TV5 Nguyễn Thúc Trung Kiên | path references updated |
| `qa/o5/sql/catalog_health.sql` | `TV5_AfterSales_Kien/qa/o5/sql/catalog_health.sql` | TV5 Nguyễn Thúc Trung Kiên |  |
| `qa/o5/sql/fingerprint.sql` | `TV5_AfterSales_Kien/qa/o5/sql/fingerprint.sql` | TV5 Nguyễn Thúc Trung Kiên |  |
| `qa/o5/static_checks.py` | `TV5_AfterSales_Kien/qa/o5/static_checks.py` | TV5 Nguyễn Thúc Trung Kiên | path references updated |
| `sql/00_database.sql` | `shared/sql/00_database.sql` | shared |  |
| `sql/01_schema/01_accounts.sql` | `TV1_Accounts_Nam/sql/01_schema/01_accounts.sql` | TV1 Trần Khánh Nam |  |
| `sql/01_schema/02_catalogue.sql` | `TV2_Catalogue_Minh/sql/01_schema/02_catalogue.sql` | TV2 Phạm Tuấn Minh |  |
| `sql/01_schema/03_voucher_dependency.sql` | `TV5_AfterSales_Kien/sql/01_schema/03_voucher_dependency.sql` | TV5 Nguyễn Thúc Trung Kiên |  |
| `sql/01_schema/04_purchasing.sql` | `TV3_Purchasing_Nhan/sql/01_schema/04_purchasing.sql` | TV3 Nguyễn Thành Nhân |  |
| `sql/01_schema/05_payment_delivery.sql` | `TV4_Payment_Delivery_Asif/sql/01_schema/05_payment_delivery.sql` | TV4 S M Asif Aninda |  |
| `sql/01_schema/06_after_sales.sql` | `TV5_AfterSales_Kien/sql/01_schema/06_after_sales.sql` | TV5 Nguyễn Thúc Trung Kiên |  |
| `sql/01_schema/07_types.sql` | `shared/sql/01_schema/07_types.sql` | shared |  |
| `sql/02_views_functions/01_views.sql` | `shared/sql/02_views_functions/01_views.sql` | shared |  |
| `sql/03_triggers/01_accounts.sql` | `TV1_Accounts_Nam/sql/03_triggers/01_accounts.sql` | TV1 Trần Khánh Nam |  |
| `sql/03_triggers/02_catalogue.sql` | `TV2_Catalogue_Minh/sql/03_triggers/02_catalogue.sql` | TV2 Phạm Tuấn Minh |  |
| `sql/03_triggers/03_purchasing.sql` | `TV3_Purchasing_Nhan/sql/03_triggers/03_purchasing.sql` | TV3 Nguyễn Thành Nhân |  |
| `sql/03_triggers/04_payment_delivery.sql` | `TV4_Payment_Delivery_Asif/sql/03_triggers/04_payment_delivery.sql` | TV4 S M Asif Aninda |  |
| `sql/03_triggers/05_after_sales.sql` | `TV5_AfterSales_Kien/sql/03_triggers/05_after_sales.sql` | TV5 Nguyễn Thúc Trung Kiên |  |
| `sql/04_procedures/00_write_lock.sql` | `shared/sql/04_procedures/00_write_lock.sql` | shared |  |
| `sql/04_procedures/01_accounts.sql` | `TV1_Accounts_Nam/sql/04_procedures/01_accounts.sql` | TV1 Trần Khánh Nam |  |
| `sql/04_procedures/02_catalogue.sql` | `TV2_Catalogue_Minh/sql/04_procedures/02_catalogue.sql` | TV2 Phạm Tuấn Minh |  |
| `sql/04_procedures/03_voucher.sql` | `TV5_AfterSales_Kien/sql/04_procedures/03_voucher.sql` | TV5 Nguyễn Thúc Trung Kiên |  |
| `sql/04_procedures/04_purchasing.sql` | `TV3_Purchasing_Nhan/sql/04_procedures/04_purchasing.sql` | TV3 Nguyễn Thành Nhân |  |
| `sql/04_procedures/05_payment_delivery.sql` | `TV4_Payment_Delivery_Asif/sql/04_procedures/05_payment_delivery.sql` | TV4 S M Asif Aninda |  |
| `sql/04_procedures/06_after_sales.sql` | `TV5_AfterSales_Kien/sql/04_procedures/06_after_sales.sql` | TV5 Nguyễn Thúc Trung Kiên |  |
| `sql/05_permissions.sql` | `shared/sql/05_permissions.sql` | shared |  |
| `sql/06_tests/00_build_scratch.sql` | `shared/sql/06_tests/00_build_scratch.sql` | shared |  |
| `sql/06_tests/01_smoke_scratch.sql` | `shared/sql/06_tests/01_smoke_scratch.sql` | shared |  |
| `sql/06_tests/02_invariants.sql` | `shared/sql/06_tests/02_invariants.sql` | shared |  |
| `sql/06_tests/03_permissions_scratch.sql` | `shared/sql/06_tests/03_permissions_scratch.sql` | shared |  |
| `sql/06_tests/04_verify_scratch.sql` | `shared/sql/06_tests/04_verify_scratch.sql` | shared |  |
| `sql/07_seed/01_accounts.sql` | `TV1_Accounts_Nam/sql/07_seed/01_accounts.sql` | TV1 Trần Khánh Nam |  |
| `sql/07_seed/02_catalogue.sql` | `TV2_Catalogue_Minh/sql/07_seed/02_catalogue.sql` | TV2 Phạm Tuấn Minh |  |
| `sql/07_seed/03_carriers_vouchers.sql` | `shared/sql/07_seed/03_carriers_vouchers.sql` | shared |  |
| `sql/07_seed/04_purchasing.sql` | `TV3_Purchasing_Nhan/sql/07_seed/04_purchasing.sql` | TV3 Nguyễn Thành Nhân |  |
| `sql/07_seed/05_payment_delivery.sql` | `TV4_Payment_Delivery_Asif/sql/07_seed/05_payment_delivery.sql` | TV4 S M Asif Aninda |  |
| `sql/07_seed/06_after_sales.sql` | `TV5_AfterSales_Kien/sql/07_seed/06_after_sales.sql` | TV5 Nguyễn Thúc Trung Kiên |  |
| `sql/08_seed_tests/00_build_o1_o2_scratch.sql` | `shared/sql/08_seed_tests/00_build_o1_o2_scratch.sql` | shared |  |
| `sql/08_seed_tests/01_verify_o2.sql` | `shared/sql/08_seed_tests/01_verify_o2.sql` | shared |  |
| `sql/08_seed_tests/02_demo_queries.sql` | `shared/sql/08_seed_tests/02_demo_queries.sql` | shared |  |
| `sql/08_seed_tests/03_verify_o2_scratch.sql` | `shared/sql/08_seed_tests/03_verify_o2_scratch.sql` | shared |  |
| `sql/09_graded/01_variant_crud.sql` | `TV2_Catalogue_Minh/sql/09_graded/01_variant_crud.sql` | TV2 Phạm Tuấn Minh |  |
| `sql/09_graded/02_search.sql` | `TV1_Accounts_Nam/sql/09_graded/02_search.sql` | TV1 Trần Khánh Nam |  |
| `sql/09_graded/03_sales_report.sql` | `TV4_Payment_Delivery_Asif/sql/09_graded/03_sales_report.sql` | TV4 S M Asif Aninda |  |
| `sql/09_graded/04_functions.sql` | `shared/sql/09_graded/04_functions.sql` | shared |  |
| `sql/09_graded/05_permissions.sql` | `shared/sql/09_graded/05_permissions.sql` | shared |  |
| `sql/10_graded_tests/00_build_o3_scratch.sql` | `shared/sql/10_graded_tests/00_build_o3_scratch.sql` | shared |  |
| `sql/10_graded_tests/01_crud.sql` | `TV2_Catalogue_Minh/sql/10_graded_tests/01_crud.sql` | TV2 Phạm Tuấn Minh |  |
| `sql/10_graded_tests/02_queries.sql` | `shared/sql/10_graded_tests/02_queries.sql` | shared |  |
| `sql/10_graded_tests/03_functions.sql` | `shared/sql/10_graded_tests/03_functions.sql` | shared |  |
| `sql/10_graded_tests/04_triggers.sql` | `shared/sql/10_graded_tests/04_triggers.sql` | shared |  |
| `sql/10_graded_tests/05_permissions.sql` | `shared/sql/10_graded_tests/05_permissions.sql` | shared |  |
| `sql/10_graded_tests/06_verify_baseline.sql` | `shared/sql/10_graded_tests/06_verify_baseline.sql` | shared |  |
| `sql/10_graded_tests/07_demo_readonly.sql` | `shared/sql/10_graded_tests/07_demo_readonly.sql` | shared |  |
| `sql/10_graded_tests/run_o3_tests.sql` | `shared/sql/10_graded_tests/run_o3_tests.sql` | shared |  |
| `sql/11_application/01_map_app_login.sql` | `TV3_Purchasing_Nhan/sql/11_application/01_map_app_login.sql` | TV3 Nguyễn Thành Nhân |  |
| `sql/11_application/02_map_app_login_scratch.sql` | `TV3_Purchasing_Nhan/sql/11_application/02_map_app_login_scratch.sql` | TV3 Nguyễn Thành Nhân |  |
| `sql/build_all.sql` | `shared/sql/build_all.sql` | shared |  |
| `sql/build_o1_o2.sql` | `shared/sql/build_o1_o2.sql` | shared |  |
| `sql/build_o1_o2_o3.sql` | `shared/sql/build_o1_o2_o3.sql` | shared |  |
| `sql/install_o3.sql` | `shared/sql/install_o3.sql` | shared |  |
| `sql/seed_all.sql` | `shared/sql/seed_all.sql` | shared |  |
| `sql/verify_o1.sql` | `shared/sql/verify_o1.sql` | shared |  |
| `sql/verify_o3.sql` | `shared/sql/verify_o3.sql` | shared |  |
