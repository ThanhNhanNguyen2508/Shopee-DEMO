# O2 static verification

- PASS — 36 original O1 files byte-for-byte identical to the supplied archive.
- PASS — exact 22-table plan and 253 expected rows; every table ≥5; table names match O1 manifest.
- PASS — 219 procedure calls matched against O1 procedure names and named parameter declarations; row-producing call counts checked.
- PASS — offline arithmetic, expected stock, order lifecycle counts, attempt amounts, return line counts and voucher usage.
- PASS — seed has no constraint disabling, identity insertion, truncation or database deletion; empty-table guards and rollback path present.
- SQL baseline acceptance checks before commit: expected count per table, all 12 financials and statuses, 20 variant stock/price values, all 16 payment attempts, shipment history counts, historical snapshots, profile specialization, safe deletion fixture, cumulative and detailed returns, rating fixture, voucher use and O1 current-state invariants.
- PENDING — SQL Server compilation and runtime execution, transaction rollback behavior on engine, permission tests, and concurrency tests. No SQL Server engine, Docker or sqlcmd is available in this authoring environment. Static checks do not replace these tests.

Run `sql/08_seed_tests/00_build_o1_o2_scratch.sql` then `03_verify_o2_scratch.sql` on your SQL Server instance for non-destructive acceptance. Save actual output in the team's test report. For O1 negative and permission tests, use its separate O1 scratch database and original instructions. Do not treat this document as runtime proof.
