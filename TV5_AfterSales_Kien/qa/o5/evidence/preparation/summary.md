# O5 acceptance run 20261130_154216_e91a50

Mode: offline

Status: **NOT_FULLY_ACCEPTED**

| Stage | Result | Evidence / reason |
|---|---|---|
| Baseline and reference audit | PASS | static_checks.log |
| Node unit tests | PASS | unit.log |
| Frontend client unit tests | PASS | frontend_unit.log |
| Source syntax | PASS | 13 JS/MJS syntax checks and four JSON manifests; JSX build is a separate stage. |
| SQL rule regression | NOT_RUN | Offline mode. Use --full on a configured local machine. |
| SQL graded regression | NOT_RUN | Offline mode. Use --full on a configured local machine. |
| Two-session business races | NOT_RUN | Offline mode. Use --full on a configured local machine. |
| HTTP contract test | NOT_RUN | Offline mode. Use --full on a configured local machine. |
| Vite production build | NOT_RUN | Offline mode. Use --full on a configured local machine. |
| Real HTTP / Chromium / final fingerprint | NOT_RUN | Offline mode. Use --full on a configured local machine. |

PASS is limited to the executed stage. Full acceptance also needs the manual checklist and review of the logs. Scratch databases are never dropped automatically.
