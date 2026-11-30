# O3 manual two-session checks (optional, required before full runtime acceptance)

Use only `ShopeeDB_O3_Test`, never the accepted main database. Finish the automatic tests first. All supported writes acquire the O1 transaction-owned `ShopeeDB.Write` application lock. Test both commit and rollback scenarios. Do not claim the trigger alone serializes arbitrary DBA writes. Existing O1 `CONCURRENCY_TESTS.md` covers stock, voucher and payment races as well.

## Same-shop SKU race

Session A (run first):
```sql
USE ShopeeDB_O3_Test;
DECLARE @Shop INT,@Product INT;
SELECT @Shop=p.ShopID,@Product=p.ProductID FROM dbo.ProductVariant v JOIN dbo.Product p ON p.ProductID=v.ProductID WHERE v.SKU='DEMO-P01-A';
BEGIN TRANSACTION;
EXEC dbo.usp_InsertProductVariant @Shop,@Product,N'O3-RACE-SKU',N'Race test',10000,5;
WAITFOR DELAY '00:00:07';
COMMIT TRANSACTION;
```
Session B (start while A waits):
```sql
USE ShopeeDB_O3_Test;
DECLARE @Shop INT,@Product INT;
SELECT @Shop=p.ShopID,@Product=p.ProductID FROM dbo.ProductVariant v JOIN dbo.Product p ON p.ProductID=v.ProductID WHERE v.SKU='DEMO-P01-A';
BEGIN TRY
    EXEC dbo.usp_InsertProductVariant @Shop,@Product,N'O3-RACE-SKU',N'Competing insert',10000,5;
    SELECT 'Insert accepted' AS Result;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS ErrorMessage;
END CATCH;
```
Expected: B waits and receives 50120 after A commits, with exactly one row for this SKU/shop. If lock times out, 50200 is also safe but does not demonstrate duplicate revalidation; repeat with shorter delay. If A rolls back instead, B should succeed. Cleanup after both sessions finish:
```sql
DECLARE @Shop INT,@Variant INT;
SELECT @Shop=p.ShopID,@Variant=v.VariantID FROM dbo.ProductVariant v JOIN dbo.Product p ON p.ProductID=v.ProductID WHERE v.SKU='O3-RACE-SKU';
IF @Variant IS NOT NULL EXEC dbo.usp_DeleteProductVariant @Shop,@Variant;
```

## R10 cumulative approval race

Use DEMO-ORDER-06 (2 units on line 1, none returned). As dbo, prepare two temporary return requests via `usp_CreateReturnRequest` for the same original buyer/order with `ReturnLineInput(LineNo,RequestedQty)=(1,2)`, reasons `O3-RACE-RETURN-A` and `O3-RACE-RETURN-B`, and RequestedAt `2026-11-02`. Resolve the generated ReturnIDs by these reasons; never assume IDs. In two sessions, use `ReturnApprovalInput(LineNo,ApprovedQty)=(1,2)` and call `usp_ApproveReturn @ShopID, @ReturnID, 'APPROVED', 100000, @Approvals` for different requests. A uses an outer transaction and holds it seven seconds before COMMIT; B starts during the wait. B must reject with 50110 after A commits; only two units may be approved. Repeat on fresh scratch data with A rollback: B succeeds. Use a fresh disposable scratch database for subsequent exact baseline verification, or remove only the two clearly identified temporary request/line records as dbo under the shared lock. Do not delete legitimate O2 data. Run current-state invariants after the race and check @@TRANCOUNT=0 in both sessions. The automatic trigger tests do not simulate two simultaneous sessions.
