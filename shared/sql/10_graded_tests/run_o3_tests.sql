:ON ERROR EXIT
-- ===== 01_crud.sql =====
USE ShopeeDB_O3_Test;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
IF DB_NAME()<>'ShopeeDB_O3_Test' OR @@TRANCOUNT<>0 THROW 51301,'Use the isolated O3 scratch database and a fresh connection.',1;
DECLARE @Shop INT,@Product INT,@OtherShop INT,@OtherProduct INT,@Purchased INT,@Reserved INT,@ReservedShop INT,@Last INT,@LastShop INT,@CartVariant INT,@CartShop INT,@New INT,@NewOther INT;
SELECT @Shop=p.ShopID,@Product=p.ProductID,@Purchased=v.VariantID FROM dbo.ProductVariant v JOIN dbo.Product p ON p.ProductID=v.ProductID WHERE v.SKU='DEMO-P01-A';
SELECT @OtherShop=p.ShopID,@OtherProduct=p.ProductID FROM dbo.ProductVariant v JOIN dbo.Product p ON p.ProductID=v.ProductID WHERE v.SKU='DEMO-P03-A';
SELECT TOP(1) @Reserved=v.VariantID,@ReservedShop=p.ShopID FROM dbo.ProductVariant v JOIN dbo.Product p ON p.ProductID=v.ProductID WHERE v.ReservedStock>0 ORDER BY v.VariantID;
SELECT @Last=v.VariantID,@LastShop=p.ShopID FROM dbo.ProductVariant v JOIN dbo.Product p ON p.ProductID=v.ProductID WHERE v.SKU='DEMO-P12-A';
SELECT TOP(1) @CartVariant=v.VariantID,@CartShop=p.ShopID FROM dbo.ProductVariant v JOIN dbo.Product p ON p.ProductID=v.ProductID WHERE v.ReservedStock=0 AND EXISTS(SELECT 1 FROM dbo.CartItem c WHERE c.VariantID=v.VariantID) AND NOT EXISTS(SELECT 1 FROM dbo.OrderItem i WHERE i.VariantID=v.VariantID) ORDER BY v.VariantID;
IF @Shop IS NULL OR @OtherShop IS NULL OR @Reserved IS NULL OR @Last IS NULL THROW 51399,'Required O2 fixtures missing.',1;
-- All positive changes roll back as one bundle. Procedures use the O1 nested-transaction protocol.
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.usp_InsertProductVariant @Shop,@Product,N'O3-TEST-SKU',N'Test variant',125000,8;
    SELECT @New=VariantID FROM dbo.ProductVariant WHERE ProductID=@Product AND SKU='O3-TEST-SKU';
    IF @New IS NULL OR NOT EXISTS(SELECT 1 FROM dbo.ProductVariant WHERE VariantID=@New AND ReservedStock=0 AND PhysicalStock=8 AND Price=125000) THROW 51399,'Insert result incorrect.',1;
    EXEC dbo.usp_InsertProductVariant @OtherShop,@OtherProduct,N'O3-TEST-SKU',N'Other shop',125000,2;
    SELECT @NewOther=VariantID FROM dbo.ProductVariant WHERE ProductID=@OtherProduct AND SKU='O3-TEST-SKU';
    IF @NewOther IS NULL THROW 51399,'Same SKU in a different shop must be allowed.',1;
    EXEC dbo.usp_UpdateProductVariant @Shop,@New,N'O3-TEST-SKU',N'Updated variant',135000,10,N'Blue',N'L';
    IF NOT EXISTS(SELECT 1 FROM dbo.ProductVariant WHERE VariantID=@New AND ProductID=@Product AND Price=135000 AND PhysicalStock=10 AND ReservedStock=0 AND Color='Blue' AND Size='L') THROW 51399,'Update result incorrect.',1;
    EXEC dbo.usp_DeleteProductVariant @Shop,@New;
    IF EXISTS(SELECT 1 FROM dbo.ProductVariant WHERE VariantID=@New) THROW 51399,'Delete result incorrect.',1;
    EXEC dbo.usp_DeleteProductVariant @OtherShop,@NewOther;
    -- Existing historical prices must not change after a catalogue edit.
    DECLARE @OrderID INT=(SELECT OrderID FROM dbo.SalesOrder WHERE DeliveryGroupCode='DEMO-ORDER-06');
    EXEC dbo.usp_UpdateProductVariant @Shop,@Purchased,N'DEMO-P01-A',N'Black / M',199000,75,N'Black',N'M';
    IF ISNULL(dbo.fn_CalculateOrderAmount(@OrderID),-1)<>195000 THROW 51399,'Historical purchase amount changed.',1;
    ROLLBACK TRANSACTION;
    SELECT 'PASS: insert, cross-shop SKU, update, delete, historical snapshots' AS Result;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

-- duplicate shop SKU
BEGIN TRY

    EXEC dbo.usp_InsertProductVariant @Shop,@Product,N'DEMO-P01-A',N'Duplicate',1000,1;
    
    THROW 51399, 'Expected rejection did not occur: duplicate shop SKU.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50120 THROW;
    SELECT 'PASS: duplicate shop SKU' AS Result, ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS Detail;
END CATCH;

-- wrong product shop
BEGIN TRY

    EXEC dbo.usp_InsertProductVariant @OtherShop,@Product,N'O3-X',N'Test',1000,1;
    
    THROW 51399, 'Expected rejection did not occur: wrong product shop.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50201 THROW;
    SELECT 'PASS: wrong product shop' AS Result, ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS Detail;
END CATCH;

-- blank SKU
BEGIN TRY

    EXEC dbo.usp_InsertProductVariant @Shop,@Product,N'  ',N'Test',1000,1;
    
    THROW 51399, 'Expected rejection did not occur: blank SKU.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50302 THROW;
    SELECT 'PASS: blank SKU' AS Result, ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS Detail;
END CATCH;

-- blank label
BEGIN TRY

    EXEC dbo.usp_InsertProductVariant @Shop,@Product,N'O3-X',NULL,1000,1;
    
    THROW 51399, 'Expected rejection did not occur: blank label.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50303 THROW;
    SELECT 'PASS: blank label' AS Result, ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS Detail;
END CATCH;

-- invalid price
BEGIN TRY

    EXEC dbo.usp_InsertProductVariant @Shop,@Product,N'O3-X',N'Test',0,1;
    
    THROW 51399, 'Expected rejection did not occur: invalid price.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50305 THROW;
    SELECT 'PASS: invalid price' AS Result, ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS Detail;
END CATCH;

-- fractional VND
BEGIN TRY

    EXEC dbo.usp_InsertProductVariant @Shop,@Product,N'O3-X',N'Test',1000.5,1;
    
    THROW 51399, 'Expected rejection did not occur: fractional VND.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50305 THROW;
    SELECT 'PASS: fractional VND' AS Result, ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS Detail;
END CATCH;

-- negative stock
BEGIN TRY

    EXEC dbo.usp_InsertProductVariant @Shop,@Product,N'O3-X',N'Test',1000,-1;
    
    THROW 51399, 'Expected rejection did not occur: negative stock.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50306 THROW;
    SELECT 'PASS: negative stock' AS Result, ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS Detail;
END CATCH;

-- Fractional stock must not be silently rounded to an integer.
BEGIN TRY
    EXEC dbo.usp_InsertProductVariant @Shop,@Product,N'O3-X',N'Test',1000,1.5;
    THROW 51399,'Expected fractional stock rejection.',1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50306 THROW;
    SELECT 'PASS: fractional stock' AS Result;
END CATCH;
-- overlong SKU
BEGIN TRY

    DECLARE @LongSKU NVARCHAR(MAX)=REPLICATE(N'X',81); EXEC dbo.usp_InsertProductVariant @Shop,@Product,@LongSKU,N'Test',1000,1;
    
    THROW 51399, 'Expected rejection did not occur: overlong SKU.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50302 THROW;
    SELECT 'PASS: overlong SKU' AS Result, ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS Detail;
END CATCH;

-- update below reserved stock
BEGIN TRY

    EXEC dbo.usp_UpdateProductVariant @ReservedShop,@Reserved,N'O3-X',N'Test',1000,0;
    
    THROW 51399, 'Expected rejection did not occur: update below reserved stock.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50104 THROW;
    SELECT 'PASS: update below reserved stock' AS Result, ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS Detail;
END CATCH;

-- update duplicate SKU
BEGIN TRY

    DECLARE @Second INT=(SELECT VariantID FROM dbo.ProductVariant WHERE SKU='DEMO-P01-B'); EXEC dbo.usp_UpdateProductVariant @Shop,@Second,N'DEMO-P01-A',N'Test',1000,30;
    
    THROW 51399, 'Expected rejection did not occur: update duplicate SKU.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50120 THROW;
    SELECT 'PASS: update duplicate SKU' AS Result, ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS Detail;
END CATCH;

-- update wrong shop
BEGIN TRY

    EXEC dbo.usp_UpdateProductVariant @OtherShop,@Purchased,N'O3-X',N'Test',1000,80;
    
    THROW 51399, 'Expected rejection did not occur: update wrong shop.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50201 THROW;
    SELECT 'PASS: update wrong shop' AS Result, ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS Detail;
END CATCH;

-- delete reserved variant
BEGIN TRY

    EXEC dbo.usp_DeleteProductVariant @ReservedShop,@Reserved;
    
    THROW 51399, 'Expected rejection did not occur: delete reserved variant.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50104 THROW;
    SELECT 'PASS: delete reserved variant' AS Result, ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS Detail;
END CATCH;

-- delete historical variant
BEGIN TRY

    EXEC dbo.usp_DeleteProductVariant @Shop,@Purchased;
    
    THROW 51399, 'Expected rejection did not occur: delete historical variant.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50307 THROW;
    SELECT 'PASS: delete historical variant' AS Result, ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS Detail;
END CATCH;

-- delete last variant
BEGIN TRY

    EXEC dbo.usp_DeleteProductVariant @LastShop,@Last;
    
    THROW 51399, 'Expected rejection did not occur: delete last variant.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50121 THROW;
    SELECT 'PASS: delete last variant' AS Result, ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS Detail;
END CATCH;

-- delete wrong shop
BEGIN TRY

    EXEC dbo.usp_DeleteProductVariant @OtherShop,@Purchased;
    
    THROW 51399, 'Expected rejection did not occur: delete wrong shop.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50201 THROW;
    SELECT 'PASS: delete wrong shop' AS Result, ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS Detail;
END CATCH;

-- Create a cart-only reference in a scratch transaction, then confirm that deletion rejects it.
DECLARE @Buyer INT=(SELECT TOP(1) AccountID FROM dbo.BuyerProfile WHERE BuyingStatus='ACTIVE' ORDER BY AccountID);
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.usp_InsertProductVariant @Shop,@Product,N'O3-CART-ONLY',N'Cart test',10000,10;
    SELECT @New=VariantID FROM dbo.ProductVariant WHERE ProductID=@Product AND SKU='O3-CART-ONLY';
    EXEC dbo.usp_SetCartItem @BuyerAccountID=@Buyer,@VariantID=@New,@Quantity=1,@UpdatedAt='2026-11-02T12:00:00';
    EXEC dbo.usp_DeleteProductVariant @Shop,@New;
    THROW 51399,'Expected cart-only deletion rejection.',1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50308 THROW;
    SELECT 'PASS: delete cart-referenced SKU' AS Result;
END CATCH;
IF EXISTS(SELECT 1 FROM dbo.ProductVariant WHERE SKU IN ('O3-TEST-SKU','O3-CART-ONLY','O3-X')) THROW 51399,'CRUD test leaked data.',1;
SELECT 'PASS: CRUD tests' AS Result;
GO

-- ===== 02_queries.sql =====
USE ShopeeDB_O3_Test;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
IF DB_NAME()<>'ShopeeDB_O3_Test' OR @@TRANCOUNT<>0 THROW 51301,'Use the isolated O3 scratch database and a fresh connection.',1;
DECLARE @Shop INT=(SELECT ShopID FROM dbo.Shop WHERE ShopName='Demo Launch Shop');
DECLARE @Shop1 INT=(SELECT p.ShopID FROM dbo.Product p JOIN dbo.ProductVariant v ON v.ProductID=p.ProductID WHERE v.SKU='DEMO-P01-A');
DECLARE @Cat INT=(SELECT CategoryID FROM dbo.Product WHERE ProductID=(SELECT ProductID FROM dbo.ProductVariant WHERE SKU='DEMO-P01-A'));
DECLARE @List TABLE(VariantID INT,ProductID INT,ShopID INT,ShopName NVARCHAR(150),CategoryID INT,CategoryName NVARCHAR(150),Title NVARCHAR(200),ListingStatus VARCHAR(16),SKU NVARCHAR(80),VariantLabel NVARCHAR(120),Color NVARCHAR(80),Size NVARCHAR(80),Price DECIMAL(19,0),PhysicalStock INT,ReservedStock INT,AvailableStock INT);
INSERT @List EXEC dbo.usp_SearchProductVariants @ShopID=@Shop1;
IF (SELECT COUNT(*) FROM @List)<>4 OR EXISTS(SELECT 1 FROM @List WHERE ShopID<>@Shop1 OR AvailableStock<>PhysicalStock-ReservedStock) THROW 51399,'Unfiltered search mismatch.',1;
DELETE @List;
INSERT @List EXEC dbo.usp_SearchProductVariants @ShopID=@Shop1,@Keyword=N'Cotton',@CategoryID=@Cat,@MinPrice=115000,@MaxPrice=115000,@ListingStatus='ACTIVE',@SortBy='PRICE',@SortDirection='DESC';
IF (SELECT COUNT(*) FROM @List)<>1 OR NOT EXISTS(SELECT 1 FROM @List WHERE SKU='DEMO-P01-A') THROW 51399,'Combined filters mismatch.',1;
DELETE @List;
INSERT @List EXEC dbo.usp_SearchProductVariants @ShopID=@Shop,@ListingStatus='DRAFT';
IF (SELECT COUNT(*) FROM @List)<>2 THROW 51399,'Draft filter mismatch.',1;
DELETE @List;
INSERT @List EXEC dbo.usp_SearchProductVariants @ShopID=@Shop1,@Keyword=N'%';
IF EXISTS(SELECT 1 FROM @List) THROW 51399,'Keyword should be literal, not wildcard.',1;
DELETE @List;
INSERT @List EXEC dbo.usp_SearchProductVariants @ShopID=@Shop1,@Keyword=N'not-found-xyz';
IF EXISTS(SELECT 1 FROM @List) THROW 51399,'Empty search mismatch.',1;
DECLARE @Report TABLE(ShopID INT,ShopName NVARCHAR(150),Method VARCHAR(20),PaidOrders BIGINT,GrossPaidAmount DECIMAL(38,0));
INSERT @Report EXEC dbo.usp_GetShopSalesReport @Shop1,'2026-10-01','2026-12-01',0;
IF (SELECT COUNT(*) FROM @Report)<>2 OR NOT EXISTS(SELECT 1 FROM @Report WHERE Method='SHOPEEPAY' AND PaidOrders=1 AND GrossPaidAmount=380000) OR NOT EXISTS(SELECT 1 FROM @Report WHERE Method='CARD' AND PaidOrders=1 AND GrossPaidAmount=195000) THROW 51399,'Report total or status filters incorrect.',1;
DELETE @Report;
INSERT @Report EXEC dbo.usp_GetShopSalesReport @Shop1,'2026-10-01','2026-12-01',200000;
IF (SELECT COUNT(*) FROM @Report)<>1 OR NOT EXISTS(SELECT 1 FROM @Report WHERE GrossPaidAmount=380000) THROW 51399,'HAVING filter mismatch.',1;
DELETE @Report;
INSERT @Report EXEC dbo.usp_GetShopSalesReport @Shop1,'2026-10-21T09:45:00','2026-10-26T09:10:00',0;
IF (SELECT COUNT(*) FROM @Report)<>1 OR NOT EXISTS(SELECT 1 FROM @Report WHERE Method='SHOPEEPAY') THROW 51399,'Half-open date range mismatch.',1;
DELETE @Report;
INSERT @Report EXEC dbo.usp_GetShopSalesReport @Shop,'2026-10-01','2026-12-01',0;
IF EXISTS(SELECT 1 FROM @Report) THROW 51399,'Empty report mismatch.',1;
SELECT 'PASS: query result sets and filters' AS Result;
-- Ordered result sets for visual verification (INSERT EXEC does not guarantee retrieval order).
EXEC dbo.usp_SearchProductVariants @Shop1,@SortBy='PRICE',@SortDirection='ASC';
EXEC dbo.usp_SearchProductVariants @Shop1,@SortBy='STOCK',@SortDirection='DESC';
EXEC dbo.usp_SearchProductVariants @Shop1,@SortBy='NAME',@SortDirection='ASC';
EXEC dbo.usp_GetShopSalesReport @Shop1,'2026-10-01','2026-12-01',0;

-- reversed price range
BEGIN TRY

    EXEC dbo.usp_SearchProductVariants @Shop1,@MinPrice=200000,@MaxPrice=100000;
    
    THROW 51399, 'Expected rejection did not occur: reversed price range.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50311 THROW;
    SELECT 'PASS: reversed price range' AS Result, ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS Detail;
END CATCH;

-- invalid sort
BEGIN TRY

    EXEC dbo.usp_SearchProductVariants @Shop1,@SortBy='INVALID';
    
    THROW 51399, 'Expected rejection did not occur: invalid sort.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50313 THROW;
    SELECT 'PASS: invalid sort' AS Result, ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS Detail;
END CATCH;

-- invalid date range
BEGIN TRY

    EXEC dbo.usp_GetShopSalesReport @Shop1,'2026-12-01','2026-10-01',0;
    
    THROW 51399, 'Expected rejection did not occur: invalid date range.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50314 THROW;
    SELECT 'PASS: invalid date range' AS Result, ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS Detail;
END CATCH;

-- negative report minimum
BEGIN TRY

    EXEC dbo.usp_GetShopSalesReport @Shop1,'2026-10-01','2026-12-01',-1;
    
    THROW 51399, 'Expected rejection did not occur: negative report minimum.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50315 THROW;
    SELECT 'PASS: negative report minimum' AS Result, ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS Detail;
END CATCH;

GO

-- ===== 03_functions.sql =====
USE ShopeeDB_O3_Test;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
IF DB_NAME()<>'ShopeeDB_O3_Test' OR @@TRANCOUNT<>0 THROW 51301,'Use the isolated O3 scratch database and a fresh connection.',1;
DECLARE @OrderID INT=(SELECT OrderID FROM dbo.SalesOrder WHERE DeliveryGroupCode='DEMO-ORDER-06');
DECLARE @Returned INT=(SELECT OrderID FROM dbo.SalesOrder WHERE DeliveryGroupCode='DEMO-CHECKOUT-01-S1');
DECLARE @Partial INT=(SELECT OrderID FROM dbo.SalesOrder WHERE DeliveryGroupCode='DEMO-ORDER-04');
IF ISNULL(dbo.fn_CalculateOrderAmount(@OrderID),-1)<>195000 THROW 51399,'Expected historical payable 195000.',1;
IF EXISTS(SELECT 1 FROM dbo.v_OrderFinancials f WHERE ISNULL(dbo.fn_CalculateOrderAmount(f.OrderID),-1)<>f.AmountPayable) THROW 51399,'Order function mismatch.',1;
IF dbo.fn_CalculateOrderAmount(NULL) IS NOT NULL OR dbo.fn_CalculateOrderAmount(-1) IS NOT NULL OR dbo.fn_CalculateOrderAmount(2147483647) IS NOT NULL THROW 51399,'Invalid order must yield NULL.',1;
IF ISNULL(dbo.fn_ReturnableQuantity(@Returned,1),-1)<>0 OR ISNULL(dbo.fn_ReturnableQuantity(@Partial,1),-1)<>3 OR ISNULL(dbo.fn_ReturnableQuantity(@OrderID,1),-1)<>2 THROW 51399,'Returnable function fixture mismatch.',1;
IF EXISTS(SELECT 1 FROM dbo.OrderItem i OUTER APPLY(SELECT COALESCE(SUM(CONVERT(BIGINT,r.ApprovedQty)),0) AS Approved FROM dbo.ReturnItem r WHERE r.OrderID=i.OrderID AND r.[LineNo]=i.[LineNo]) a WHERE ISNULL(dbo.fn_ReturnableQuantity(i.OrderID,i.[LineNo]),-1)<>i.Quantity-a.Approved) THROW 51399,'Returnable function mismatch.',1;
IF dbo.fn_ReturnableQuantity(NULL,1) IS NOT NULL OR dbo.fn_ReturnableQuantity(@OrderID,0) IS NOT NULL OR dbo.fn_ReturnableQuantity(@OrderID,2147483647) IS NOT NULL OR dbo.fn_ReturnableQuantity(@OrderID,NULL) IS NOT NULL THROW 51399,'Invalid returnable input must yield NULL.',1;
SELECT o.DeliveryGroupCode,dbo.fn_CalculateOrderAmount(o.OrderID) AS CursorAmount,f.AmountPayable AS ViewAmount FROM dbo.SalesOrder o JOIN dbo.v_OrderFinancials f ON f.OrderID=o.OrderID ORDER BY o.OrderID;
SELECT o.DeliveryGroupCode,i.[LineNo],i.Quantity,dbo.fn_ReturnableQuantity(i.OrderID,i.[LineNo]) AS Remaining FROM dbo.OrderItem i JOIN dbo.SalesOrder o ON o.OrderID=i.OrderID ORDER BY i.OrderID,i.[LineNo];
SELECT 'PASS: both cursor functions, all 12 orders and 22 lines, invalid inputs' AS Result;
GO

-- ===== 04_triggers.sql =====
USE ShopeeDB_O3_Test;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
IF DB_NAME()<>'ShopeeDB_O3_Test' OR @@TRANCOUNT<>0 THROW 51301,'Use the isolated O3 scratch database and a fresh connection.',1;
DECLARE @Order1 INT=(SELECT OrderID FROM dbo.SalesOrder WHERE DeliveryGroupCode='DEMO-CHECKOUT-01-S1');
DECLARE @Order2 INT=(SELECT OrderID FROM dbo.SalesOrder WHERE DeliveryGroupCode='DEMO-CHECKOUT-01-S2');
DECLARE @Order6 INT=(SELECT OrderID FROM dbo.SalesOrder WHERE DeliveryGroupCode='DEMO-ORDER-06');
DECLARE @Return1 INT=(SELECT ReturnID FROM dbo.ReturnRequest WHERE OrderID=@Order1 AND Status='COMPLETED');
DECLARE @Ship INT=(SELECT s.ShipmentID FROM dbo.Shipment s JOIN dbo.SalesOrder o ON o.OrderID=s.OrderID WHERE o.DeliveryGroupCode='DEMO-ORDER-07');
IF @Ship IS NULL OR @Return1 IS NULL OR @Order6 IS NULL THROW 51399,'Trigger fixtures missing.',1;
IF ISNULL(dbo.fn_ReturnableQuantity(@Order1,1),-1)<>0 THROW 51399,'R10 positive baseline not found.',1;
-- Valid set-based insert, then update, on two requests for the same purchased line.
BEGIN TRY
    BEGIN TRANSACTION; EXEC dbo.usp_AcquireWriteLock;
    DECLARE @R1 INT,@R2 INT;
    INSERT dbo.ReturnRequest(OrderID,Reason,Status,RequestedAt,RefundAmount) VALUES(@Order6,N'O3 test one','APPROVED','2026-11-02',0);
    SET @R1=CONVERT(INT,SCOPE_IDENTITY());
    INSERT dbo.ReturnRequest(OrderID,Reason,Status,RequestedAt,RefundAmount) VALUES(@Order6,N'O3 test two','APPROVED','2026-11-02',0);
    SET @R2=CONVERT(INT,SCOPE_IDENTITY());
    INSERT dbo.ReturnItem(ReturnID,OrderID,[LineNo],RequestedQty,ApprovedQty) VALUES(@R1,@Order6,1,1,1),(@R2,@Order6,1,1,1);
    IF ISNULL(dbo.fn_ReturnableQuantity(@Order6,1),-1)<>0 THROW 51399,'R10 valid multi-row insert mismatch.',1;
    UPDATE dbo.ReturnItem SET ApprovedQty=0 WHERE ReturnID IN (@R1,@R2);
    IF ISNULL(dbo.fn_ReturnableQuantity(@Order6,1),-1)<>2 THROW 51399,'R10 multi-row update mismatch.',1;
    ROLLBACK TRANSACTION;
    SELECT 'PASS: R10 valid multi-row insert and update' AS Result;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION; THROW;
END CATCH;

-- R10 cumulative update excess
BEGIN TRY
    BEGIN TRANSACTION; EXEC dbo.usp_AcquireWriteLock;
    UPDATE dbo.ReturnItem SET RequestedQty=2,ApprovedQty=2 WHERE ReturnID=@Return1 AND OrderID=@Order1 AND [LineNo]=1;
    ROLLBACK TRANSACTION;
    THROW 51399, 'Expected rejection did not occur: R10 cumulative update excess.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50110 THROW;
    SELECT 'PASS: R10 cumulative update excess' AS Result, ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS Detail;
END CATCH;

-- R10 cumulative multi-row insert excess
BEGIN TRY
    BEGIN TRANSACTION; EXEC dbo.usp_AcquireWriteLock;
    INSERT dbo.ReturnRequest(OrderID,Reason,Status,RequestedAt,RefundAmount) VALUES(@Order6,N'O3 excess one','APPROVED','2026-11-02',0); SET @R1=CONVERT(INT,SCOPE_IDENTITY()); INSERT dbo.ReturnRequest(OrderID,Reason,Status,RequestedAt,RefundAmount) VALUES(@Order6,N'O3 excess two','APPROVED','2026-11-02',0); SET @R2=CONVERT(INT,SCOPE_IDENTITY()); INSERT dbo.ReturnItem(ReturnID,OrderID,[LineNo],RequestedQty,ApprovedQty) VALUES(@R1,@Order6,1,2,2),(@R2,@Order6,1,2,2);
    ROLLBACK TRANSACTION;
    THROW 51399, 'Expected rejection did not occur: R10 cumulative multi-row insert excess.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50110 THROW;
    SELECT 'PASS: R10 cumulative multi-row insert excess' AS Result, ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS Detail;
END CATCH;

-- R12 wrong original order
BEGIN TRY
    BEGIN TRANSACTION; EXEC dbo.usp_AcquireWriteLock;
    INSERT dbo.ReturnItem(ReturnID,OrderID,[LineNo],RequestedQty,ApprovedQty) VALUES(@Return1,@Order2,1,1,0);
    ROLLBACK TRANSACTION;
    THROW 51399, 'Expected rejection did not occur: R12 wrong original order.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50112 THROW;
    SELECT 'PASS: R12 wrong original order' AS Result, ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS Detail;
END CATCH;

-- Derived cache: valid INSERT -> UPDATE -> DELETE. Roll back the complete demo.
DECLARE @Next INT=(SELECT MAX(EventNo)+1 FROM dbo.ShipmentEvent WHERE ShipmentID=@Ship);
DECLARE @LastTime DATETIME2(3)=(SELECT MAX(EventTime) FROM dbo.ShipmentEvent WHERE ShipmentID=@Ship);
DECLARE @NewTime DATETIME2(3)=DATEADD(hour,1,@LastTime);
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@Ship,@EventTime=@NewTime,@EventStatus='AT_HUB';
    IF NOT EXISTS(SELECT 1 FROM dbo.Shipment WHERE ShipmentID=@Ship AND CurrentStatus='AT_HUB') THROW 51399,'Derived insert mismatch.',1;
    EXEC dbo.usp_CorrectShipmentEvent @ShipmentID=@Ship,@EventNo=@Next,@EventTime=@NewTime,@EventStatus='OUT_FOR_DELIVERY';
    IF NOT EXISTS(SELECT 1 FROM dbo.Shipment WHERE ShipmentID=@Ship AND CurrentStatus='OUT_FOR_DELIVERY') THROW 51399,'Derived update mismatch.',1;
    EXEC dbo.usp_CorrectShipmentEvent @ShipmentID=@Ship,@EventNo=@Next,@Delete=1;
    IF NOT EXISTS(SELECT 1 FROM dbo.Shipment WHERE ShipmentID=@Ship AND CurrentStatus='DELIVERY_FAILED') THROW 51399,'Derived delete mismatch.',1;
    ROLLBACK TRANSACTION;
    SELECT 'PASS: CurrentStatus recomputed after INSERT, UPDATE, DELETE' AS Result;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION; THROW;
END CATCH;

-- R08 nonchronological event
BEGIN TRY
    BEGIN TRANSACTION; EXEC dbo.usp_AcquireWriteLock;
    INSERT dbo.ShipmentEvent(ShipmentID,EventNo,EventTime,EventStatus) VALUES(@Ship,@Next,DATEADD(day,-1,@LastTime),'AT_HUB');
    ROLLBACK TRANSACTION;
    THROW 51399, 'Expected rejection did not occur: R08 nonchronological event.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50108 THROW;
    SELECT 'PASS: R08 nonchronological event' AS Result, ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS Detail;
END CATCH;

-- R08 confirmed milestone deletion
BEGIN TRY
    BEGIN TRANSACTION; EXEC dbo.usp_AcquireWriteLock;
    DELETE dbo.ShipmentEvent WHERE ShipmentID=@Ship AND EventNo=1;
    ROLLBACK TRANSACTION;
    THROW 51399, 'Expected rejection did not occur: R08 confirmed milestone deletion.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50108 THROW;
    SELECT 'PASS: R08 confirmed milestone deletion' AS Result, ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS Detail;
END CATCH;

IF ISNULL(dbo.fn_ReturnableQuantity(@Order1,1),-1)<>0 OR ISNULL(dbo.fn_ReturnableQuantity(@Order6,1),-1)<>2 OR NOT EXISTS(SELECT 1 FROM dbo.Shipment WHERE ShipmentID=@Ship AND CurrentStatus='DELIVERY_FAILED') THROW 51399,'Trigger test leaked changes.',1;
SELECT 'PASS: both graded trigger groups' AS Result;
GO

-- ===== 05_permissions.sql =====
USE ShopeeDB_O3_Test;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
IF DB_NAME()<>'ShopeeDB_O3_Test' OR @@TRANCOUNT<>0 THROW 51301,'Use the isolated O3 scratch database and a fresh connection.',1;
IF DATABASE_PRINCIPAL_ID('o3_app_test') IS NOT NULL THROW 51399,'Test user already exists; review prior run.',1;
CREATE USER o3_app_test WITHOUT LOGIN;
ALTER ROLE shopee_app ADD MEMBER o3_app_test;
DECLARE @Shop INT,@Product INT,@VariantID INT;
SELECT @Shop=p.ShopID,@Product=p.ProductID FROM dbo.Product p JOIN dbo.ProductVariant v ON v.ProductID=p.ProductID WHERE v.SKU='DEMO-P01-A';
BEGIN TRY
    BEGIN TRANSACTION;
    EXECUTE AS USER='o3_app_test';
    EXEC dbo.usp_SearchProductVariants @Shop;
    EXEC dbo.usp_GetShopSalesReport @Shop,'2026-10-01','2026-12-01',0;
    EXEC dbo.usp_InsertProductVariant @Shop,@Product,N'O3-ROLE-TEST',N'Role test',10000,1;
    REVERT;
    IF NOT EXISTS(SELECT 1 FROM dbo.ProductVariant WHERE ProductID=@Product AND SKU='O3-ROLE-TEST') THROW 51399,'App procedure insert failed.',1;
    SELECT @VariantID=VariantID FROM dbo.ProductVariant WHERE ProductID=@Product AND SKU='O3-ROLE-TEST';
    EXECUTE AS USER='o3_app_test';
    EXEC dbo.usp_UpdateProductVariant @Shop,@VariantID,N'O3-ROLE-TEST',N'Role updated',12000,2;
    REVERT;
    IF NOT EXISTS(SELECT 1 FROM dbo.ProductVariant WHERE VariantID=@VariantID AND Price=12000 AND PhysicalStock=2) THROW 51399,'App procedure update failed.',1;
    EXECUTE AS USER='o3_app_test';
    EXEC dbo.usp_DeleteProductVariant @Shop,@VariantID;
    REVERT;
    IF EXISTS(SELECT 1 FROM dbo.ProductVariant WHERE VariantID=@VariantID) THROW 51399,'App procedure delete failed.',1;
    ROLLBACK TRANSACTION;
    EXECUTE AS USER='o3_app_test';
    IF ISNULL(HAS_PERMS_BY_NAME('dbo.ProductVariant','OBJECT','INSERT'),0)<>0 OR ISNULL(HAS_PERMS_BY_NAME('dbo.ProductVariant','OBJECT','UPDATE'),0)<>0 OR ISNULL(HAS_PERMS_BY_NAME('dbo.ProductVariant','OBJECT','DELETE'),0)<>0 OR ISNULL(HAS_PERMS_BY_NAME('dbo.usp_PlaceOrder','OBJECT','EXECUTE'),0)<>0
        THROW 51399,'Application role has excess privileges.',1;
    REVERT;
    DROP USER o3_app_test;
    SELECT 'PASS: application procedure access and direct DML denial' AS Result;
END TRY
BEGIN CATCH
    IF USER_NAME()='o3_app_test' REVERT;
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF DATABASE_PRINCIPAL_ID('o3_app_test') IS NOT NULL DROP USER o3_app_test;
    THROW;
END CATCH;
GO

-- ===== 06_verify_baseline.sql =====
USE ShopeeDB_O3_Test;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
DECLARE @o2Counts TABLE(TableName sysname, ExpectedRows INT, ActualRows BIGINT);
INSERT @o2Counts SELECT 'Account', 12, COUNT_BIG(*) FROM dbo.[Account];
INSERT @o2Counts SELECT 'BuyerProfile', 7, COUNT_BIG(*) FROM dbo.[BuyerProfile];
INSERT @o2Counts SELECT 'SellerProfile', 6, COUNT_BIG(*) FROM dbo.[SellerProfile];
INSERT @o2Counts SELECT 'Address', 12, COUNT_BIG(*) FROM dbo.[Address];
INSERT @o2Counts SELECT 'Shop', 6, COUNT_BIG(*) FROM dbo.[Shop];
INSERT @o2Counts SELECT 'Category', 8, COUNT_BIG(*) FROM dbo.[Category];
INSERT @o2Counts SELECT 'Product', 12, COUNT_BIG(*) FROM dbo.[Product];
INSERT @o2Counts SELECT 'ProductVariant', 20, COUNT_BIG(*) FROM dbo.[ProductVariant];
INSERT @o2Counts SELECT 'ProductImage', 18, COUNT_BIG(*) FROM dbo.[ProductImage];
INSERT @o2Counts SELECT 'Cart', 7, COUNT_BIG(*) FROM dbo.[Cart];
INSERT @o2Counts SELECT 'CartItem', 12, COUNT_BIG(*) FROM dbo.[CartItem];
INSERT @o2Counts SELECT 'SalesOrder', 12, COUNT_BIG(*) FROM dbo.[SalesOrder];
INSERT @o2Counts SELECT 'OrderItem', 22, COUNT_BIG(*) FROM dbo.[OrderItem];
INSERT @o2Counts SELECT 'PaymentAttempt', 16, COUNT_BIG(*) FROM dbo.[PaymentAttempt];
INSERT @o2Counts SELECT 'Carrier', 5, COUNT_BIG(*) FROM dbo.[Carrier];
INSERT @o2Counts SELECT 'ShopCarrier', 10, COUNT_BIG(*) FROM dbo.[ShopCarrier];
INSERT @o2Counts SELECT 'Shipment', 7, COUNT_BIG(*) FROM dbo.[Shipment];
INSERT @o2Counts SELECT 'ShipmentEvent', 35, COUNT_BIG(*) FROM dbo.[ShipmentEvent];
INSERT @o2Counts SELECT 'ShopVoucher', 6, COUNT_BIG(*) FROM dbo.[ShopVoucher];
INSERT @o2Counts SELECT 'Review', 8, COUNT_BIG(*) FROM dbo.[Review];
INSERT @o2Counts SELECT 'ReturnRequest', 5, COUNT_BIG(*) FROM dbo.[ReturnRequest];
INSERT @o2Counts SELECT 'ReturnItem', 7, COUNT_BIG(*) FROM dbo.[ReturnItem];
IF EXISTS(SELECT 1 FROM @o2Counts WHERE ExpectedRows<>ActualRows) THROW 51002, 'O2 row-count mismatch.', 1;
SELECT * FROM @o2Counts ORDER BY TableName;
SELECT SUM(ExpectedRows) AS ExpectedTotal, SUM(ActualRows) AS ActualTotal FROM @o2Counts;
DECLARE @o2Orders TABLE(GroupCode NVARCHAR(80), Status VARCHAR(16), Subtotal DECIMAL(19,0), Fee DECIMAL(19,0), Discount DECIMAL(19,0), Payable DECIMAL(19,0), Lines INT);
INSERT @o2Orders VALUES
(N'DEMO-CHECKOUT-01-S1',N'DELIVERED',385000,15000,20000,380000,2),
(N'DEMO-CHECKOUT-01-S2',N'DELIVERED',500000,22000,35000,487000,2),
(N'DEMO-ORDER-03',N'DELIVERED',295000,18000,15000,298000,2),
(N'DEMO-ORDER-04',N'DELIVERED',310000,20000,10000,320000,2),
(N'DEMO-ORDER-05',N'DELIVERED',335000,22000,25000,332000,2),
(N'DEMO-ORDER-06',N'DELIVERED',200000,15000,20000,195000,1),
(N'DEMO-ORDER-07',N'SHIPPED',730000,20000,35000,715000,2),
(N'DEMO-ORDER-08',N'CREATED',365000,22000,15000,372000,2),
(N'DEMO-ORDER-09',N'CONFIRMED',155000,18000,7750,165250,2),
(N'DEMO-ORDER-10',N'PROCESSING',310000,20000,25000,305000,2),
(N'DEMO-ORDER-11',N'CANCELLED',185000,22000,20000,187000,2),
(N'DEMO-ORDER-12',N'EXPIRED',90000,18000,0,108000,1);
IF EXISTS (SELECT * FROM @o2Orders EXCEPT SELECT o.DeliveryGroupCode,o.OrderStatus,f.ItemSubtotal,f.ShippingFeeSnapshot,f.ShopVoucherDiscountSnapshot,f.AmountPayable,(SELECT COUNT(*) FROM dbo.OrderItem i WHERE i.OrderID=o.OrderID) FROM dbo.SalesOrder o JOIN dbo.v_OrderFinancials f ON f.OrderID=o.OrderID) THROW 51002, 'O2 order financial or state mismatch.', 1;
DECLARE @o2Stock TABLE(SKU NVARCHAR(80), Price DECIMAL(19,0), Physical INT, Reserved INT, Available INT);
INSERT @o2Stock VALUES
(N'DEMO-P01-A',115000,75,0,75),
(N'DEMO-P02-A',85000,59,0,59),
(N'DEMO-P03-A',320000,47,0,47),
(N'DEMO-P04-A',90000,67,0,67),
(N'DEMO-P05-A',75000,43,1,42),
(N'DEMO-P06-A',145000,34,2,32),
(N'DEMO-P07-A',45000,96,2,94),
(N'DEMO-P08-A',65000,68,1,67),
(N'DEMO-P09-A',120000,38,1,37),
(N'DEMO-P10-A',95000,54,2,52),
(N'DEMO-P11-A',110000,20,0,20),
(N'DEMO-P12-A',70000,12,0,12),
(N'DEMO-P01-B',110000,30,0,30),
(N'DEMO-P02-B',90000,5,0,5),
(N'DEMO-P03-B',330000,25,0,25),
(N'DEMO-P04-B',130000,0,0,0),
(N'DEMO-P05-B',95000,18,0,18),
(N'DEMO-P07-B',48000,40,0,40),
(N'DEMO-P09-B',150000,8,0,8),
(N'DEMO-P11-B',125000,15,0,15);
IF EXISTS (SELECT * FROM @o2Stock EXCEPT SELECT SKU,Price,PhysicalStock,ReservedStock,AvailableStock FROM dbo.v_ProductVariantAvailability) THROW 51002, 'O2 stock ledger mismatch.', 1;
DECLARE @o2Payments TABLE(GroupCode NVARCHAR(80), Method VARCHAR(20), Status VARCHAR(16), Amount DECIMAL(19,0));
INSERT @o2Payments VALUES
(N'DEMO-CHECKOUT-01-S1',N'CARD',N'FAILED',380000),
(N'DEMO-CHECKOUT-01-S1',N'SHOPEEPAY',N'SUCCESS',380000),
(N'DEMO-CHECKOUT-01-S2',N'COD',N'SUCCESS',487000),
(N'DEMO-ORDER-03',N'NAPAS',N'EXPIRED',298000),
(N'DEMO-ORDER-03',N'BANK_TRANSFER',N'SUCCESS',298000),
(N'DEMO-ORDER-04',N'CARD',N'FAILED',320000),
(N'DEMO-ORDER-04',N'NAPAS',N'SUCCESS',320000),
(N'DEMO-ORDER-05',N'COD',N'SUCCESS',332000),
(N'DEMO-ORDER-06',N'CARD',N'SUCCESS',195000),
(N'DEMO-ORDER-07',N'COD',N'PENDING',715000),
(N'DEMO-ORDER-08',N'SHOPEEPAY',N'EXPIRED',372000),
(N'DEMO-ORDER-08',N'BANK_TRANSFER',N'PENDING',372000),
(N'DEMO-ORDER-09',N'CARD',N'SUCCESS',165250),
(N'DEMO-ORDER-10',N'COD',N'PENDING',305000),
(N'DEMO-ORDER-11',N'CARD',N'FAILED',187000),
(N'DEMO-ORDER-12',N'NAPAS',N'EXPIRED',108000);
IF EXISTS (SELECT * FROM @o2Payments EXCEPT SELECT o.DeliveryGroupCode,p.Method,p.Status,p.Amount FROM dbo.PaymentAttempt p JOIN dbo.SalesOrder o ON o.OrderID=p.OrderID) THROW 51002, 'O2 payment history mismatch.', 1;
IF (SELECT COUNT(*) FROM dbo.SalesOrder o JOIN dbo.PaymentAttempt p ON p.OrderID=o.OrderID AND p.Status='SUCCESS' WHERE o.OrderStatus='DELIVERED')<>6 THROW 51002, 'O2 six delivered and paid orders required.', 1;
IF (SELECT COUNT(*) FROM dbo.Shipment WHERE CurrentStatus='DELIVERED')<>6 OR (SELECT COUNT(*) FROM dbo.Shipment WHERE CurrentStatus='DELIVERY_FAILED')<>1 OR EXISTS(SELECT ShipmentID FROM dbo.ShipmentEvent GROUP BY ShipmentID HAVING COUNT(*)<>5) THROW 51002, 'O2 shipment history mismatch.', 1;
IF NOT EXISTS (SELECT 1 FROM dbo.SalesOrder o JOIN dbo.OrderItem i ON i.OrderID=o.OrderID JOIN dbo.ProductVariant v ON v.VariantID=i.VariantID JOIN dbo.Product p ON p.ProductID=v.ProductID JOIN dbo.Address a ON a.AccountID=o.BuyerAccountID AND a.IsDefault=1 WHERE o.DeliveryGroupCode='DEMO-CHECKOUT-01-S1' AND v.SKU='DEMO-P01-A' AND i.UnitPriceSnapshot=100000 AND v.Price=115000 AND i.ProductNameSnapshot='Cotton T-Shirt' AND p.Title='Cotton T-Shirt - Updated' AND o.StreetSnapshot='1 Demo Street' AND a.StreetDetail='99 Demo New Street') THROW 51002, 'O2 historical snapshots not retained.', 1;
IF (SELECT COUNT(*) FROM dbo.BuyerProfile b JOIN dbo.SellerProfile s ON s.AccountID=b.AccountID)<>2 OR (SELECT COUNT(*) FROM dbo.Account a WHERE IsAdmin=1 AND NOT EXISTS(SELECT 1 FROM dbo.BuyerProfile b WHERE b.AccountID=a.AccountID) AND NOT EXISTS(SELECT 1 FROM dbo.SellerProfile s WHERE s.AccountID=a.AccountID))<>1 THROW 51002, 'O2 profile specialization mismatch.', 1;
IF NOT EXISTS(SELECT 1 FROM dbo.ProductVariant v WHERE v.SKU='DEMO-P03-B' AND v.ReservedStock=0 AND NOT EXISTS(SELECT 1 FROM dbo.OrderItem i WHERE i.VariantID=v.VariantID) AND NOT EXISTS(SELECT 1 FROM dbo.CartItem c WHERE c.VariantID=v.VariantID) AND EXISTS(SELECT 1 FROM dbo.ProductVariant x WHERE x.ProductID=v.ProductID AND x.VariantID<>v.VariantID)) THROW 51002, 'O2 safe deletion fixture missing.', 1;
IF NOT EXISTS (SELECT 1 FROM dbo.SalesOrder o JOIN dbo.OrderItem i ON i.OrderID=o.OrderID WHERE o.DeliveryGroupCode='DEMO-CHECKOUT-01-S1' AND i.[LineNo]=1 AND i.Quantity=3 AND (SELECT SUM(r.ApprovedQty) FROM dbo.ReturnItem r WHERE r.OrderID=i.OrderID AND r.[LineNo]=i.[LineNo])=3 AND (SELECT COUNT(*) FROM dbo.ReturnItem r WHERE r.OrderID=i.OrderID AND r.[LineNo]=i.[LineNo] AND r.ApprovedQty>0)=2) THROW 51002, 'O2 partial return fixture missing.', 1;
IF (SELECT COUNT(*) FROM dbo.ReturnRequest WHERE Status='APPROVED')<>2 OR (SELECT COUNT(*) FROM dbo.ReturnRequest WHERE Status='COMPLETED')<>1 OR (SELECT COUNT(*) FROM dbo.ReturnRequest WHERE Status='REJECTED')<>1 OR (SELECT COUNT(*) FROM dbo.ReturnRequest WHERE Status='REQUESTED')<>1 THROW 51002, 'O2 return status mismatch.', 1;
IF NOT EXISTS(SELECT 1 FROM dbo.Product p JOIN dbo.v_ProductRating r ON r.ProductID=p.ProductID WHERE p.Title='Cotton T-Shirt - Updated' AND r.AverageRating=4.0000) OR NOT EXISTS(SELECT 1 FROM dbo.v_ProductRating WHERE AverageRating IS NULL) THROW 51002, 'O2 rating fixture mismatch.', 1;
IF (SELECT COUNT(*) FROM dbo.BuyerProfile WHERE BuyingStatus='SUSPENDED')<>1 OR (SELECT COUNT(*) FROM dbo.Account WHERE AccountStatus='SUSPENDED')<>1 THROW 51002, 'O2 suspended account/profile fixture mismatch.', 1;
IF (SELECT COUNT(*) FROM dbo.ShopVoucher WHERE EndAt<='2026-11-02T00:00:00')<>1 OR EXISTS(SELECT 1 FROM dbo.ShopVoucher v OUTER APPLY (SELECT COUNT(*) AS UsedCount FROM dbo.SalesOrder o WHERE o.VoucherID=v.VoucherID AND o.OrderStatus NOT IN ('CANCELLED','EXPIRED')) x WHERE x.UsedCount<>CASE WHEN v.Code='DEMO-EXPIRED' THEN 0 ELSE 2 END) THROW 51002, 'O2 voucher usage mismatch.', 1;
DECLARE @o2Returns TABLE(GroupCode NVARCHAR(80), Status VARCHAR(16), Refund DECIMAL(19,0), [LineNo] INT, Requested INT, Approved INT);
INSERT @o2Returns VALUES
(N'DEMO-CHECKOUT-01-S1',N'COMPLETED',175000,1,1,1),
(N'DEMO-CHECKOUT-01-S1',N'COMPLETED',175000,2,1,1),
(N'DEMO-CHECKOUT-01-S1',N'APPROVED',190000,1,2,2),
(N'DEMO-CHECKOUT-01-S2',N'REJECTED',0,1,1,0),
(N'DEMO-CHECKOUT-01-S2',N'REJECTED',0,2,1,0),
(N'DEMO-ORDER-03',N'REQUESTED',0,1,1,0),
(N'DEMO-ORDER-04',N'APPROVED',45000,1,1,1);
IF EXISTS(SELECT * FROM @o2Returns EXCEPT SELECT o.DeliveryGroupCode,r.Status,r.RefundAmount,i.[LineNo],i.RequestedQty,i.ApprovedQty FROM dbo.ReturnRequest r JOIN dbo.SalesOrder o ON o.OrderID=r.OrderID JOIN dbo.ReturnItem i ON i.ReturnID=r.ReturnID) THROW 51002, 'O2 return detail mismatch.', 1;
-- Run after O1, O2 or O3. Change USE to ShopeeDB_O1_Test to audit scratch data.
SET NOCOUNT ON;
DECLARE @issues TABLE(RuleName VARCHAR(30), EntityID INT, Details NVARCHAR(200));
INSERT @issues SELECT 'BuyerCart',b.AccountID,N'Buyer has no maintained cart' FROM dbo.BuyerProfile b WHERE NOT EXISTS(SELECT 1 FROM dbo.Cart c WHERE c.BuyerAccountID=b.AccountID);
INSERT @issues SELECT 'ProductBundle',p.ProductID,N'Missing variant, invalid image count or cover' FROM dbo.Product p WHERE NOT EXISTS(SELECT 1 FROM dbo.ProductVariant v WHERE v.ProductID=p.ProductID)
 OR (SELECT COUNT(*) FROM dbo.ProductImage i WHERE i.ProductID=p.ProductID) NOT BETWEEN 1 AND 9 OR (SELECT COUNT(*) FROM dbo.ProductImage i WHERE i.ProductID=p.ProductID AND i.IsCover=1)<>1;
 ;WITH Ancestors AS (
 SELECT CategoryID AS StartID,ParentCategoryID AS NextID,CAST('/'+CONVERT(VARCHAR(12),CategoryID)+'/' AS VARCHAR(MAX)) AS PathText,CAST(0 AS INT) AS HasCycle FROM dbo.Category
 UNION ALL
 SELECT a.StartID,c.ParentCategoryID,CAST(a.PathText+CONVERT(VARCHAR(12),c.CategoryID)+'/' AS VARCHAR(MAX)),CASE WHEN CHARINDEX('/'+CONVERT(VARCHAR(12),c.CategoryID)+'/',a.PathText)>0 THEN 1 ELSE 0 END
 FROM Ancestors a JOIN dbo.Category c ON c.CategoryID=a.NextID WHERE a.HasCycle=0
 ) INSERT @issues SELECT DISTINCT 'R03',StartID,N'Category cycle detected' FROM Ancestors WHERE HasCycle=1 OPTION(MAXRECURSION 32767);
INSERT @issues SELECT 'R04',v.VariantID,N'ReservedStock differs from total pre-handover demand' FROM dbo.ProductVariant v OUTER APPLY
 (SELECT SUM(CONVERT(BIGINT,i.Quantity)) AS Q FROM dbo.OrderItem i JOIN dbo.SalesOrder o ON o.OrderID=i.OrderID WHERE i.VariantID=v.VariantID AND o.OrderStatus IN ('CREATED','CONFIRMED','PROCESSING')) x WHERE v.ReservedStock<>COALESCE(x.Q,0);
INSERT @issues SELECT 'R05',o.OrderID,N'Order contains another shop variant' FROM dbo.SalesOrder o JOIN dbo.OrderItem i ON i.OrderID=o.OrderID JOIN dbo.ProductVariant v ON v.VariantID=i.VariantID JOIN dbo.Product p ON p.ProductID=v.ProductID WHERE o.ShopID<>p.ShopID;
INSERT @issues SELECT 'R07/R14',p.PaymentID,N'Wrong amount/mode or payment timing' FROM dbo.PaymentAttempt p JOIN dbo.SalesOrder o ON o.OrderID=p.OrderID JOIN dbo.v_OrderFinancials f ON f.OrderID=o.OrderID LEFT JOIN dbo.Shipment s ON s.OrderID=o.OrderID
 WHERE p.Amount<>f.AmountPayable OR (p.Method='COD' AND o.PaymentMode<>'COD') OR (p.Method<>'COD' AND o.PaymentMode<>'PREPAID_ONLINE') OR (p.Status='SUCCESS' AND p.Method='COD' AND (s.DeliveredAt IS NULL OR p.ConfirmedAt<s.DeliveredAt)) OR (p.Status='SUCCESS' AND p.Method<>'COD' AND s.CollectedAt IS NOT NULL AND p.ConfirmedAt>s.CollectedAt);
INSERT @issues SELECT 'R07',s.ShipmentID,N'Prepaid shipment lacks prior successful payment' FROM dbo.Shipment s JOIN dbo.SalesOrder o ON o.OrderID=s.OrderID WHERE s.CollectedAt IS NOT NULL AND o.PaymentMode='PREPAID_ONLINE' AND NOT EXISTS(SELECT 1 FROM dbo.PaymentAttempt p WHERE p.OrderID=o.OrderID AND p.Status='SUCCESS' AND p.ConfirmedAt<=s.CollectedAt);
INSERT @issues SELECT 'R08',s.ShipmentID,N'Shipment cache/milestones do not match event history' FROM dbo.Shipment s OUTER APPLY(SELECT TOP(1) e.EventStatus FROM dbo.ShipmentEvent e WHERE e.ShipmentID=s.ShipmentID ORDER BY EventNo DESC) lastEvent
 OUTER APPLY(SELECT MIN(CASE WHEN EventStatus='COLLECTED' THEN EventTime END) AS C,MIN(CASE WHEN EventStatus='DELIVERED' THEN EventTime END) AS D FROM dbo.ShipmentEvent e WHERE e.ShipmentID=s.ShipmentID) m
 WHERE lastEvent.EventStatus IS NULL OR lastEvent.EventStatus<>s.CurrentStatus OR EXISTS(SELECT s.CollectedAt,s.DeliveredAt EXCEPT SELECT m.C,m.D) OR NOT EXISTS(SELECT 1 FROM dbo.ShipmentEvent e WHERE e.ShipmentID=s.ShipmentID AND e.EventNo=1 AND e.EventStatus='CREATED' AND e.EventTime=s.CreatedAt);
INSERT @issues SELECT 'R08',x.ShipmentID,N'Event chronology decreases' FROM (SELECT ShipmentID,EventTime,LAG(EventTime) OVER(PARTITION BY ShipmentID ORDER BY EventNo) AS PrevTime FROM dbo.ShipmentEvent) x WHERE x.EventTime<x.PrevTime;
INSERT @issues SELECT 'R08',o.OrderID,N'Order status conflicts with shipment milestone' FROM dbo.SalesOrder o LEFT JOIN dbo.Shipment s ON s.OrderID=o.OrderID WHERE (o.OrderStatus='SHIPPED' AND (s.CollectedAt IS NULL OR s.DeliveredAt IS NOT NULL)) OR (o.OrderStatus='DELIVERED' AND s.DeliveredAt IS NULL) OR (o.OrderStatus NOT IN ('SHIPPED','DELIVERED') AND s.CollectedAt IS NOT NULL);
INSERT @issues SELECT 'R09',r.ReviewID,N'Review is not eligible' FROM dbo.Review r JOIN dbo.SalesOrder o ON o.OrderID=r.OrderID LEFT JOIN dbo.Shipment s ON s.OrderID=o.OrderID WHERE r.BuyerAccountID<>o.BuyerAccountID OR s.DeliveredAt IS NULL OR s.DeliveredAt>r.CreatedAt OR NOT EXISTS(SELECT 1 FROM dbo.OrderItem i JOIN dbo.ProductVariant v ON v.VariantID=i.VariantID WHERE i.OrderID=o.OrderID AND v.ProductID=r.ProductID);
INSERT @issues SELECT 'R10',oi.OrderID,N'Approved return quantity exceeds purchased quantity' FROM dbo.OrderItem oi JOIN dbo.ReturnItem r ON r.OrderID=oi.OrderID AND r.[LineNo]=oi.[LineNo] GROUP BY oi.OrderID,oi.[LineNo],oi.Quantity HAVING SUM(CONVERT(BIGINT,r.ApprovedQty))>oi.Quantity;
INSERT @issues SELECT 'R11',v.VoucherID,N'Voucher usage exceeds limit' FROM dbo.ShopVoucher v JOIN dbo.SalesOrder o ON o.VoucherID=v.VoucherID AND o.OrderStatus IN ('CREATED','CONFIRMED','PROCESSING','SHIPPED','DELIVERED') GROUP BY v.VoucherID,v.UsageLimit HAVING COUNT_BIG(*)>v.UsageLimit;
INSERT @issues SELECT 'R11',o.OrderID,N'Voucher belongs to another shop' FROM dbo.SalesOrder o JOIN dbo.ShopVoucher v ON v.VoucherID=o.VoucherID WHERE o.ShopID<>v.ShopID;
INSERT @issues SELECT 'R12',r.ReturnID,N'Return request has no lines or wrong original order' FROM dbo.ReturnRequest r WHERE NOT EXISTS(SELECT 1 FROM dbo.ReturnItem i WHERE i.ReturnID=r.ReturnID) OR EXISTS(SELECT 1 FROM dbo.ReturnItem i WHERE i.ReturnID=r.ReturnID AND i.OrderID<>r.OrderID);
INSERT @issues SELECT 'R13',s.ShopID,N'Active shop lacks enabled active carrier' FROM dbo.Shop s WHERE s.ShopStatus='ACTIVE' AND NOT EXISTS(SELECT 1 FROM dbo.ShopCarrier sc JOIN dbo.Carrier c ON c.CarrierID=sc.CarrierID WHERE sc.ShopID=s.ShopID AND sc.IsEnabled=1 AND c.Status='ACTIVE');
INSERT @issues SELECT 'R15',p.ProductID,N'Product category is not a leaf' FROM dbo.Product p WHERE EXISTS(SELECT 1 FROM dbo.Category c WHERE c.ParentCategoryID=p.CategoryID);
INSERT @issues SELECT 'SKU',MIN(v.VariantID),N'Duplicate SKU within shop' FROM dbo.ProductVariant v JOIN dbo.Product p ON p.ProductID=v.ProductID GROUP BY p.ShopID,v.SKU HAVING COUNT_BIG(*)>1;
INSERT @issues SELECT 'R16',a.AccountID,N'More than ten addresses' FROM dbo.Address a GROUP BY a.AccountID HAVING COUNT_BIG(*)>10;
INSERT @issues SELECT 'R17',o.OrderID,N'Order has no lines or discount exceeds subtotal' FROM dbo.SalesOrder o JOIN dbo.v_OrderFinancials f ON f.OrderID=o.OrderID WHERE NOT EXISTS(SELECT 1 FROM dbo.OrderItem i WHERE i.OrderID=o.OrderID) OR o.ShopVoucherDiscountSnapshot>f.ItemSubtotal;
SELECT * FROM @issues ORDER BY RuleName,EntityID;
IF EXISTS(SELECT 1 FROM @issues) THROW 50901,'Invariant audit found inconsistent data.',1;
SELECT 'PASS: checked current-state invariants (historical conditions require operation tests)' AS Result;
SELECT 'PASS: O2 exact baseline and current-state invariants' AS Result;
GO
