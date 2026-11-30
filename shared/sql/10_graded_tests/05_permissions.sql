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
