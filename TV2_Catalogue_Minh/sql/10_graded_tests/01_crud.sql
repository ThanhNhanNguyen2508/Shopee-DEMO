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
