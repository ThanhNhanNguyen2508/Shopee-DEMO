# O5 test matrix and rubric traceability

Basis: Assignment 1 §4 (R01–R17), §6 (22 relations); Assignment 2 Introduction pp.1–3 and rubric pp.4–6; approved Implementation & Work Allocation plan; O1–O4 source contracts. All statuses below are design/coverage, not observed runtime PASS. The automated runner uses the original smoke and graded suites on fresh per-run scratch databases. See `qa/o5/evidence/preparation/summary.md` for observed offline results.

| ID | Rule / feature | Valid and invalid test evidence | Owner (planned) |
|---|---|---|---|
| R01 | Buying permission | Active buyer places order; suspended buyer rejected 50101 | TV1/TV3 |
| R02 | Saved address ownership | Snapshot persists after edit/delete; other owner's address rejected 50102 | TV1/TV3 |
| R03 | Acyclic Category | Valid tree; root under child rejected 50103 | TV2 |
| R04 | Stock reservation | Cart does not reserve; fulfil/release; insufficient stock 50104; two-session stock commit/rollback | TV3 |
| R05 | Order shop | Valid same-shop items; cross-shop variant rejected 50105 | TV3/TV2 |
| R06 | Historical snapshots | Catalogue changes preserve snapshot; direct order item/shipping changes rejected 50106 | TV3 |
| R07 | Payment timing/mode | Prepaid success precedes collection; early pickup/COD success and missing cash confirmation rejected | TV4 |
| R08 | Delivery chronology | Latest event I/U/D updates status; decreasing time/milestone deletion rejected 50108 | TV4 |
| R09 | Review eligibility | Delivered buyer reviews purchased product; wrong buyer, product or date rejected 50109 | TV5 |
| R10 | Cumulative returns | Valid partial returns; multi-row overflow and further approval rejected 50110; concurrent approval commit/rollback | TV5 |
| R11 | Voucher eligibility/usage | Correct discount; expired/exhausted reject 50111; release on cancellation/expiry; concurrent limit commit/rollback | TV5/TV3 |
| R12 | Return ownership | Same-order lines; other buyer or cross-order item rejected 50112 | TV5 |
| R13 | Carrier support | Enabled active carrier; last-carrier disable and unsupported COD rejected 50113 | TV4 |
| R14 | One full payment | Full-amount retry; partial/new paid attempt rejected; concurrent SUCCESS unique index commit/rollback | TV4 |
| R15 | Leaf category | Valid leaf assignment; non-leaf product / child under used category rejected 50115 | TV2 |
| R16 | Address limits | Ten addresses allowed; eleventh/second default rejected | TV1 |
| R17 | Financial consistency | Historical totals; no lines/negative fee rejected; compare functions and exact O2 amounts | TV3/TV4 |

Primary evidence for all rows: `sql/06_tests/01_smoke_scratch.sql`, `04_verify_scratch.sql` and `02_invariants.sql`. R10/R12/R08 also use graded trigger tests; concurrency and exact expected outcomes are in `qa/o5/race_cases.py`. Some rules are operation-time conditions, not current-state constraints; the audit alone cannot prove them.

| Rubric | Automated suite | Acceptance evidence |
|---|---|---|
| 1.1 (2) | Original O1 schema/operation/permission tests + catalogue health | 22 tables, keys and constraints; enabled/trusted FKs/CHECKs; 4 filtered unique indexes; DBCC CHECKDB |
| 1.2 (1) | Exact O2 fixture check before and after regression | 253 rows across 22 tables; minimum 5; reference financial/stock/payment/return model |
| 2.1 (1) | `01_crud.sql` | Valid CUD, duplicate SKU, bad input, reserved stock, references, last SKU |
| 2.2 (1) | `04_triggers.sql` | R10/R12 multi-row I/U; CurrentStatus I/U/D; chronology failures |
| 2.3 (1) | `02_queries.sql`, live API | JOIN, WHERE, ORDER BY; GROUP BY, HAVING; date bounds; sorted results |
| 2.4 (1) | `03_functions.sql` | Both cursor functions: 12 orders, 22 order lines, invalid inputs |
| 3.1 (1) | backend unit + HTTP + live API + Chromium | Create/edit/delete, bad input, duplicate SKU, historic-delete rejection |
| 3.2 (1) | live API + Chromium + manual | List through graded query; literal search, sort, filters, row actions, empty state |
| 3.3 (1) | live API + Chromium | Report through graded procedure; 575,000 VND baseline shop total; 200,000 HAVING leaves 380,000; empty result |
| Cross-cutting | Permissions, two-session races, full row fingerprints, manual recovery | Least-privileged app; no direct table writes; correct final state; baseline data unchanged |

## Test boundaries

- User acceptance of O1–O4 is recorded as user-reported, not independently observed here.
- Concurrency tests target supported write procedures under the shared transaction lock, not unrestricted administrator DML. Each case has one commit and one rollback run; failed overlap is a failed test, not a pass.
- DBCC and fingerprints check physical/logical consistency and exact seeded row contents, not identity counters or production performance. No load/SLA or security certification is claimed. The app remains a local academic demo, with no authentication for selecting a shop.
- Offline unit tests use a test double or a stubbed fetch. Live API and Chromium tests use the real SQL adapter, not mocked results. Browser automation is a smoke/regression suite, not exhaustive accessibility or cross-browser testing.
