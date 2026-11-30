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
