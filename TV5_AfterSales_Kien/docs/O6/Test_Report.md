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

## Attach actual evidence from the accepted local run

Record only observed results, or mark NOT_RUN. Copy the relevant local `qa/o5/evidence/<run-id>/summary.md`, `summary.json`, logs and screenshots into a reviewed evidence directory. Keep the original evidence paths and do not expose credentials, local hostnames or private information. If no full run is available, run the O5 instructions first.

| Evidence item | Local result | Run ID / path |
|---|---|---|
| Schema / seed / rules | Not attached | — |
| Six graded SQL suites | Not attached | — |
| Ten concurrency cases | Not attached | — |
| HTTP / Vite build | Not attached | — |
| Browser and final fingerprint | Not attached | — |
| Manual acceptance M01–M11 | Not attached | — |

The final report and slide 11 must be updated with actual evidence if the team wants to claim full runtime success.
