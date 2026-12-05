# O5 preparation validation record

## Executed in the preparation environment

- 98/98 O1–O4 files: SHA-256 match against the accepted archive baseline.
- Independent reference manifest calculations: 22 tables, 253 rows, 12 order amounts, 20 stock balances, 16 payments, 7 return lines, 2,012,000 VND gross delivered/paid total. These are calculations over the expected fixture, not database output.
- Static coverage check: all R01–R17 have tagged assertions in the inherited smoke source. All five graded procedure names are referenced in the real adapter; no direct table DML detected there.
- Backend Node unit tests: 10 passed, 0 failed. Frontend client helper unit tests: 8 passed, 0 failed. These are test-double/stubbed-fetch checks, not real database access.
- JS/MJS syntax and JSON manifest checks: PASS. Python runner/race generator source compiled. See the actual offline logs in `qa/o5/evidence/preparation`.

## Not executed / local prerequisites

SQL Server and sqlcmd are unavailable here. Application dependencies and Playwright are not installed in this package. No SQL compilation, DBCC, concurrency case, Vite build, real HTTP contract with Express, SQL-connected HTTP, or actual browser execution is claimed. The `--full` runner is supplied but must be exercised locally. No fake screenshots or simulated SQL results are provided. The original application source and schema remain unchanged.

## New implementation decisions

Python 3.10+ standard-library orchestrator; classic SQLCMD command-line execution, isolated randomly named scratch DBs, separate Playwright dependency and Chromium, full-row SHA-256 fingerprints with PK ordering, fail-closed stage reporting, no automatic database drops. O5 reuses original SQL suites instead of duplicating them. Manual outage/recovery and accessibility review remain distinct from automated browser smoke. Future changes to the accepted baseline will intentionally fail the hash check until the team explicitly reviews and updates the baseline manifest.

## Update 2026-12-05 — full runtime run executed

The `--full` runner was executed (run `20261205_103237_fd7f1c`) against SQL Server 2022 (Docker) with Node 22 and Chromium. SQL rule, graded and race suites, HTTP, Vite build, live API, browser E2E and data-restoration stages all passed (one race, PAYMENT-RB, passed on the repeat its own message asks for). Details: `docs/O6/Test_Report.md` and `docs/O6/evidence_2026-12-05/`. The "Not executed" section above describes the original preparation environment only. Baseline hashes were reviewed and updated for the intentional 2026-12-05 fixes (`migration_map.json`, status `CONTENT_UPDATED`).
