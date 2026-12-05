# O4 validation record

## Checks executed during package preparation

| Check | Result |
|---|---|
| Accepted O1–O3 archive preservation | PASS: 74/74 original file contents byte-for-byte unchanged. |
| Node.js version | v22.16.0 available. |
| Dependency-free Node unit tests | PASS: 10 tests, 10 passed, 0 failed. |
| JavaScript and test syntax | PASS: node --check for JS/MJS modules. |
| JSX syntax | PASS: TypeScript transpileModule with React automatic JSX syntax, followed by node --check on generated JS. This is not the Vite production build. |
| JSON manifests | PASS: root/backend/frontend package.json parse. |
| SQL mapping | PASS: all five exact graded procedure names found in the mssql adapter and granted to shopee_app in the preserved O3 permissions script. |
| Direct database writes | PASS: static check found no direct table INSERT/UPDATE/DELETE statements in the adapter; CUD routes use named procedures. |
| Secret configuration | PASS: no real .env or credentials included; only .env.example. |

Unit tests cover CRUD parameter mapping, partial PATCH merge, invalid CRUD, literal search, invalid filters, UTC report parameters, invalid dates, SQL error mapping, precision limits and optional text / integer bounds. They inject a database double only in the test process. There is no mock mode or static dataset fallback in production code.

## TV3 runtime verification — 2026-12-05 (SQL Server 2022 RTM-CU27 in a disposable Docker container)

| Check | Result |
|---|---|
| Original `shared/sql/10_graded_tests/00_build_o3_scratch.sql` | FAIL: `Msg 156 Incorrect syntax near the keyword 'LineNo'` — `LINENO` is a reserved T-SQL keyword; build stops at `OrderItem` (13/22 tables). |
| Same build with `[LineNo]` quoted (test copy only) | FAIL: O2 verify `51002 O2 safe deletion fixture missing` → the whole seed rolls back. Cause: TV3 seed put `@v15` (DEMO-P03-B) in a cart. |
| Build with both fixes + new TV3 code | PASS: 22 tables, 253 rows, O2 exact baseline. |
| `run_o3_tests.sql` (CRUD, queries, both functions, both trigger groups, permissions, baseline) | PASS before and after the TV3 upgrade, and again after the TV3 demo (net-zero). |
| O1 scratch: smoke (36 assertions), permissions, verify, invariants after TV3 upgrade | PASS (sqlcmd `-I`, i.e. SSMS default QUOTED_IDENTIFIER ON). |
| `sql/10_tests/01_tv3_purchasing_demo.sql` | PASS 14 negative + 5 positive cases, data restored. |
| Two concurrent `usp_PlaceOrder` sessions for more than the available stock | PASS: one order, the other `50104 R04 … available 29, requested 30`; no oversell. |
| Node unit (13) + HTTP contract (1) + O5 frontend client (8) | PASS 22/22. |
| Live API (`tests/live.test.mjs`) via least-privileged `shopee_app_login` | PASS after fixing the stale product title lookup; `/api/orders` `Matches=true` for every order. App login cannot read recipient columns, cannot UPDATE, cannot run supporting procedures. |

Logs: `Agent workspace/test_logs/tv3_2026-12-05/` (outside the product). Update (same day): the `[LineNo]` quoting was applied to all modules and the shared build files were regenerated with `node shared/tools/build_sql.mjs`, so a normal build now contains the current TV3 code and the `/api/orders` grants (`shared/sql/09_graded/05_permissions.sql`). `sql/12_upgrade/01_apply_tv3_upgrade.sql` is only needed for a database built before this update.

## Not executed in the preparation environment (original O4 record)

- `npm install`, `npm run build` and `npm run test:api`: pending. The environment cannot resolve registry.npmjs.org and does not have React 18, Express, Vite or mssql installed. No generated package-lock or dist is included.
- Actual browser rendering and manual UI acceptance: pending until the real build is available.
- SQL Server login provisioning, live API tests, browser-to-database integration and complete runtime acceptance: pending. No SQL Server engine is available here. The supplied source calls SQL Server through mssql, but an end-to-end connection has not been demonstrated in this environment.

Do not treat the source implementation or static checks as evidence of a successful real database connection. On a local machine, run the exact commands in START_HERE_O1_O2_O3_O4.md and record the results for O5/O6. The user previously accepted O1–O3; this package does not repeat or independently verify that runtime acceptance.

## Decisions and limitations

- Existing O1–O3 stays unchanged. Two optional SQL files provision the existing application role for the main or scratch database; they add no business objects.
- Local SQL authentication, no production auth; shop selector is a demo control. Keep application bound to localhost. No data fallback.
- Whole-VND inputs are limited to safe JavaScript integers; unsafe numeric SQL results are rejected rather than silently rounded. PATCH uses the full form in the UI, and partial API PATCH is last-writer-wins after merging. No production optimistic concurrency control.
- Report date filters use UTC midnight and the exclusive upper bound; totals reflect only returned groups. Gross amount is not net revenue.
- UI design uses original CSS, local icons, English text and no third-party image dependency. Frontend is split into a shared main module with logical React components, API client and stylesheet. No full Shopee clone, checkout or payment processing.
- This is a source-code ZIP with dependency manifests; npm installation is required. A lockfile should be created and committed after installation. Final report, slides and full O5/O6 evidence remain separate tasks.
