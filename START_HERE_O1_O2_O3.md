# Shopee Marketplace — Assignment 2 | O1 + O2 + O3

SQL Server 2019/2022 · CO2014 · Tasks 1.1–2.4

**Current entry point.** O1 and O2 are carried forward unchanged from the accepted archive. O3 adds five graded procedures, two scalar cursor functions, app permissions and dedicated tests. The two graded triggers already exist in O1 and are reused without alteration. No new tables or seed data are required.

## Choose your installation path

### Existing accepted O1 + O2 (recommended for this group)
1. Back up the database or use a development instance. Connect as dbo or an authorized deployment administrator, with no open transaction.
2. Open `shared/sql/install_o3.sql` in SSMS, enable Query → SQLCMD Mode, and execute. This script installs only O3 objects in `ShopeeDB`; it does not reseed, delete or modify existing table rows. It checks the O1 foundation and enabled graded triggers before installing.
3. Run `shared/sql/verify_o3.sql`. Expected: 22 tables, 34 procedures (29 supporting + 5 graded), 2 scalar functions, 12 triggers (including both graded triggers).
4. Run `shared/sql/10_graded_tests/07_demo_readonly.sql` to see actual procedure/function results on the accepted seed. Use `shared/sql/08_seed_tests/01_verify_o2.sql` if the seed is still the exact baseline.

### Fresh installation
Open `shared/sql/build_o1_o2_o3.sql` in SSMS with SQLCMD Mode enabled. It builds O1, seeds O2, and installs O3 in that order. It rejects a nonempty database; it does not drop or overwrite one. Then run `shared/sql/verify_o1.sql`, `shared/sql/verify_o3.sql`, and the O2 baseline verifier. The original O1 metadata report will now show 34 procedures; its schema assertions are unchanged.

### Runtime acceptance (isolated test database)
1. Run `shared/sql/10_graded_tests/00_build_o3_scratch.sql` with SQLCMD Mode. It creates `ShopeeDB_O3_Test`, not the main database. An existing populated test database is rejected.
2. Run `shared/sql/10_graded_tests/run_o3_tests.sql` in SQLCMD Mode. All six suites must finish without unexpected errors. The runner checks CRUD, query results, functions, both trigger groups, application permissions and the exact O2 baseline after tests. Expected rejections are caught and checked by error number.
3. Check the displayed sorted result sets and run the optional two-session cases in `shared/docs/O3_CONCURRENCY.md`. The tests intentionally roll back changes, but SQL Server identity counters may advance. Do not use numeric IDs as stable fixtures.

CLI example, from the extracted package folder (adjust instance and authentication):

```powershell
sqlcmd -S localhost -E -b -I -i shared/sql/install_o3.sql
sqlcmd -S localhost -E -b -I -i shared/sql/verify_o3.sql
sqlcmd -S localhost -E -b -I -i shared/sql/10_graded_tests/00_build_o3_scratch.sql
sqlcmd -S localhost -E -b -I -i shared/sql/10_graded_tests/run_o3_tests.sql
```

The installer is repeatable via CREATE OR ALTER and repeated grants. It is not a single atomic deployment transaction; if a batch fails, correct the reported issue and rerun the installer. SQLCMD Mode/`-b` is required for the intended fail-fast behavior. Do not continue after an unexpected build error.

## New files
- `TV*_*/sql/09_graded/` and `shared/sql/09_graded/`: four SQL implementation modules plus permissions.
- `shared/sql/install_o3.sql`: non-destructive O3 upgrade.
- `shared/sql/build_o1_o2_o3.sql`: fresh full build.
- `shared/sql/verify_o3.sql`: metadata checks.
- `shared/sql/10_graded_tests/` (plus `TV2_Catalogue_Minh/sql/10_graded_tests/01_crud.sql`): scratch build, individual tests, combined runner, read-only demo.
- `shared/docs/O3_SQL_CONTRACTS.md`: inputs, outputs, error mapping and backend handoff.
- `shared/docs/O3_RUBRIC_AND_DEMO.md`: rubric and expected results.
- `shared/docs/O3_CONCURRENCY.md`: manual tests for the shared lock.
- `shared/docs/O3_STATIC_VALIDATION.md`: actual offline checks and runtime limitations.

Original O1/O2 guides remain historical snapshots. Use this guide for O3. The team must still review and personally understand the graded SQL objects; ownership labels follow the plan and do not claim actual student contributions. O4 web application is not included. No actual SQL Server instance was available in the authoring environment; O3 runtime tests must be executed locally before acceptance.
