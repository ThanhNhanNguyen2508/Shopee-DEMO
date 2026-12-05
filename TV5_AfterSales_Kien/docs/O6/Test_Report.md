# Final test evidence summary

## Baseline acceptance

O1–O5 were accepted by the requester in the conversation. This records user-reported acceptance, not independent runtime verification. The O5 archive supplies the offline run `20261130_154216_e91a50` under `qa/o5/evidence/preparation/`. Its overall status is `NOT_FULLY_ACCEPTED` because it was run without `--full`.

| Executed stage | Recorded result | Evidence |
|---|---|---|
| Baseline integrity (O1–O4) | 98/98 SHA-256 matches | static_checks.log |
| Reference dataset | PASS: 22 tables, 253 expected rows, 12 order amounts, 20 stocks, 16 payments, 7 return lines | static_checks.log |
| Backend units | 10 passed, 0 failed | unit.log |
| Frontend client units | 8 passed, 0 failed | frontend_unit.log |
| Source syntax | PASS | summary.md and syntax logs |
| SQL rules/graded suites | NOT_RUN in supplied preparation logs | Full local run required for evidence |
| Two-session races | NOT_RUN | Full local run required for evidence |
| Real HTTP, Vite, browser and final fingerprints | NOT_RUN | Full local run required for evidence |

All fixture totals in the report and slides are reference values. No screenshot is fabricated. O6 adds documentation and does not change the behavior of the product or tests. See `docs/O5_TEST_MATRIX.md` for complete rule and rubric traceability.

## Full runtime run — 2026-12-05 (run `20261205_103237_fd7f1c`)

Executed with `run_acceptance.py --full` on SQL Server 2022 Developer (Docker, local), Node 22, Chromium (Playwright 1.51.1). Only the runner's own scratch databases (`ShopeeDB_O5_20261205_103237_fd7f1c_Rules/_App/_Race`) were used; the team's `ShopeeDB` was not touched. Reviewed copies of the summary and screenshots: `docs/O6/evidence_2026-12-05/`.

| Evidence item | Observed result | Evidence |
|---|---|---|
| Baseline / reference audit, unit tests (13 backend + 8 frontend), syntax | PASS | summary.md |
| HTTP contract test, Vite production build | PASS | summary.md |
| Schema / seed / rules: O1 scratch build, smoke R01–R17, permissions, verify | PASS | summary.md (rules_* logs) |
| Six graded SQL suites + 22 table fingerprints before/after + catalogue/DBCC | PASS | summary.md (graded_regression) |
| Ten two-session races (SKU, STOCK, VOUCHER, PAYMENT, RETURN × commit/rollback) | 9 PASS first attempt; PAYMENT-RB repeated as its own message requests, then PASS; invariant audit PASS | summary.md, repeat_PAYMENT_RB.md |
| Real HTTP to SQL Server (live API regression) | PASS | summary.md |
| Chromium E2E (CRUD, SQL errors, search, HAVING, empty state, mobile) | PASS, 8 screenshots | screenshots/ |
| Data restoration after app tests (22-table fingerprint + exact O2 check) | PASS | summary.md |
| Manual acceptance M01–M11 | Not recorded — team to perform | O5_MANUAL_ACCEPTANCE.md |

The runner's overall label is `NOT_FULLY_ACCEPTED` only because the PAYMENT-RB race needed one repeat; after the repeat every automated stage passed. Manual checks M01–M11 are still the team's responsibility.

### Fixes required before this run passed (2026-12-05)
- `LineNo` is a reserved T-SQL keyword: every build stopped at `CREATE TABLE dbo.OrderItem`. All SQL now uses `[LineNo]`.
- The TV3 seed put the safe-delete fixture `DEMO-P03-B` in a cart, so the O2 verification rolled back the whole seed. The seed now uses `DEMO-P04-B`.
- Live/E2E tests looked for `Cotton T-Shirt`; the seed renames it to `Cotton T-Shirt - Updated`.
- The one-file build scripts are regenerated from member fragments by `node shared/tools/build_sql.mjs`.
