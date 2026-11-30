# Static validation report

Status: PASS for the static checks below; SQL Server runtime NOT EXECUTED.

- Matched all 22 table names and 150 columns against Assignment 1 section 6 plus the single planned `Shipment.CurrentStatus` column.
- Each table has a primary key; all 30 declared foreign keys reference tables created earlier (or self for Category).
- 54 named CHECK constraints; 4 filtered unique indexes; 5 derived views; 4 table types; 12 DML triggers; 29 supporting procedures (including the shared lock and voucher helper).
- Verified that local `dbo.*` object references resolve to a declared object and that SQL module declarations begin their own batches.
- Checked balanced parentheses outside quoted strings/comments in modular build batches; matched consolidated build to modular source.
- Prepared scratch smoke, permission and invariant SQL tests. None was executed against SQL Server here. Static checks do not prove SQL compilation, trigger behavior, permissions or transaction/concurrency behavior.

Runtime blocker: no `sqlservr`, `sqlcmd` or Docker runtime was available in the execution environment. Run the acceptance sequence in README on SQL Server before marking O1 accepted.
