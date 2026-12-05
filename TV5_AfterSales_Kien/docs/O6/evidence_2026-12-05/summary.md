# O5 acceptance run 20261205_103237_fd7f1c

Mode: full

Status: **NOT_FULLY_ACCEPTED**

| Stage | Result | Evidence / reason |
|---|---|---|
| Baseline and reference audit | PASS | static_checks.log |
| Node unit tests | PASS | unit.log |
| Frontend client unit tests | PASS | frontend_unit.log |
| Source syntax | PASS | 13 JS/MJS syntax checks and four JSON manifests; JSX build is a separate stage. |
| HTTP contract test | PASS | http_contract.log |
| Vite production build | PASS | vite_build.log |
| SQL rule regression | PASS | rules_build/smoke/permissions/verify logs; R01–R17 operation tests. |
| SQL graded regression | PASS | graded_regression.log; 6 inherited suites, 22 matching table hashes, catalogue/DBCC. |
| O5-SKU-CM | PASS | Independent sqlcmd sessions; overlap confirmed; final state verified. |
| O5-SKU-RB | PASS | Independent sqlcmd sessions; overlap confirmed; final state verified. |
| O5-STOCK-CM | PASS | Independent sqlcmd sessions; overlap confirmed; final state verified. |
| O5-STOCK-RB | PASS | Independent sqlcmd sessions; overlap confirmed; final state verified. |
| O5-VOUCHER-CM | PASS | Independent sqlcmd sessions; overlap confirmed; final state verified. |
| O5-VOUCHER-RB | PASS | Independent sqlcmd sessions; overlap confirmed; final state verified. |
| O5-PAYMENT-CM | PASS | Independent sqlcmd sessions; overlap confirmed; final state verified. |
| O5-PAYMENT-RB | FAIL | exit 16; see O5-PAYMENT-RB_B.log |
| O5-RETURN-CM | PASS | Independent sqlcmd sessions; overlap confirmed; final state verified. |
| O5-RETURN-RB | PASS | Independent sqlcmd sessions; overlap confirmed; final state verified. |
| Two-session business races | FAIL | One or more races failed; see individual stages. |
| Real HTTP to SQL Server | PASS | live_api.log |
| Real Chromium browser E2E | PASS | browser_e2e.log and screenshots/ |
| Application integration and data restoration | PASS | Full before/after table contents identical; exact O2 verification repeated. |

PASS is limited to the executed stage. Full acceptance also needs the manual checklist and review of the logs. Scratch databases are never dropped automatically.
