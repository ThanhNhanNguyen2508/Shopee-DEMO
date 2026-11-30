# Manual two-session acceptance tests (pending runtime)

Run after the scratch smoke script on `ShopeeDB_O1_Test`, never on the main database. Use two SSMS windows with the same database, default READ COMMITTED isolation, and trusted dbo/demo writer access. Prepare additional test records through the supporting procedures; the smoke fixture already contains an active buyer, shop and variant. Use separate sessions and verify actual IDs from SELECTs rather than assuming identity values. The shared lock is database scoped; its name is `ShopeeDB.Write` even in the scratch DB.

## Basic lock demonstration

Session A:
```sql
USE ShopeeDB_O1_Test;
BEGIN TRANSACTION;
EXEC dbo.usp_AcquireWriteLock;
WAITFOR DELAY '00:00:05';
COMMIT TRANSACTION;
```

While A waits, Session B:
```sql
USE ShopeeDB_O1_Test;
BEGIN TRANSACTION;
EXEC dbo.usp_AcquireWriteLock;
SELECT APPLOCK_MODE('public','ShopeeDB.Write','Transaction') AS LockMode;
COMMIT TRANSACTION;
```

Expected: B waits until A commits and then obtains Exclusive. A delay exceeding the 10-second lock timeout may instead cause B to reject with error 50200. If a raw transaction fails, explicitly roll it back. Controlled write procedures already roll back on error.

## Business race tests

In each case, session A begins an outer transaction, calls the specified procedure, and holds the transaction open for a short delay (<10 seconds). Session B calls the competing procedure while A holds the lock. A commits; B re-evaluates the business rule under the lock. Repeat with A rolling back and verify B can succeed if otherwise valid. Use the exact procedure parameters documented in SQL_CONTRACTS.md and the smoke script as working examples.

| Rule | Session A | Session B | Required final assertion |
|---|---|---|---|
| R04 | Place order for 60 units of a fresh SKU with stock 100 | Place order for another 60 of same SKU | One commit, other 50104; ReservedStock=60, PhysicalStock=100 |
| R11 | Place eligible order using fresh voucher UsageLimit=1 | Place another eligible order using same voucher | One commit, other 50111; counted orders=1 |
| R14 | Confirm SUCCESS on one pending full-amount attempt | Confirm SUCCESS on another pending attempt for same order | One commit, other unique-index error 2601/2627; at most one SUCCESS |
| R10 | Approve 2 units for a line purchased with quantity 3 | Approve 2 on another request for same line | One commit, other 50110; cumulative approved quantity=2 |

For each run, also check no orphan lines, no unexpected changes to stock/discount/payment history, and no open transaction (`SELECT @@TRANCOUNT`). Run `04_verify_scratch.sql` after the experiments. The lock protects supported writes only. A DBA writing directly without the lock is outside the acceptance contract.
