# Package integrity

All 131 files in the original O1–O5 archive match byte-for-byte. O6 adds only new files. Report rendered to 13 pages; presentation rendered to 12 slides. No source, schema or test changes. Runtime test evidence is unchanged.

O6 also re-ran the existing backend and frontend client unit tests together: 18 passed, 0 failed, 0 skipped. See `O6_unit_recheck.log`. This is an offline regression only; it does not establish SQL Server or browser runtime acceptance.

## Update 2026-12-05
Source, SQL and test files were changed intentionally after the first SQL Server runtime run ([LineNo] quoting, TV3 purchasing/API fixes, seed fix, regenerated build scripts, test title lookups). `qa/o5/migration_map.json` records the reviewed new hashes (status `CONTENT_UPDATED`) and `static_checks.py` passes. The report and slides were updated with the actual runtime evidence and re-exported to PDF.
