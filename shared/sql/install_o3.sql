:ON ERROR EXIT
USE ShopeeDB;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;
GO
IF DB_NAME() NOT IN ('ShopeeDB','ShopeeDB_O3_Test') THROW 51300, 'Unexpected database.', 1;
IF @@TRANCOUNT<>0 THROW 51300, 'Use a fresh connection without an open transaction.', 1;
IF (SELECT COUNT(*) FROM sys.tables WHERE is_ms_shipped=0)<>22
   OR OBJECT_ID('dbo.v_OrderFinancials','V') IS NULL
   OR OBJECT_ID('dbo.usp_AcquireWriteLock','P') IS NULL
   OR DATABASE_PRINCIPAL_ID('shopee_app') IS NULL OR DATABASE_PRINCIPAL_ID('shopee_writer') IS NULL
   OR (SELECT COUNT(*) FROM sys.triggers WHERE name IN ('trg_ReturnItem_Validate','trg_ShipmentEvent_Reconcile') AND is_disabled=0)<>2
    THROW 51300, 'O1 foundation or required enabled triggers are missing.', 1;
GO
-- ===== 01_variant_crud.sql =====
-- TV2 | Task 2.1 | ProductVariant is the only application write target.
CREATE OR ALTER PROCEDURE dbo.usp_InsertProductVariant
    @ShopID INT, @ProductID INT, @SKU NVARCHAR(MAX), @VariantLabel NVARCHAR(MAX), @Price DECIMAL(38,10), @PhysicalStock DECIMAL(38,10),
    @Color NVARCHAR(MAX)=NULL, @Size NVARCHAR(MAX)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
    IF @ShopID IS NULL OR @ShopID<=0 THROW 50301, 'ShopID must be a positive integer.', 1;
    IF NOT EXISTS(SELECT 1 FROM dbo.Shop WHERE ShopID=@ShopID) THROW 50201, 'Shop not found.', 1;
    IF @ProductID IS NULL OR @ProductID<=0 THROW 50301, 'ProductID must be a positive integer.', 1;
    IF NOT EXISTS(SELECT 1 FROM dbo.Product WHERE ProductID=@ProductID AND ShopID=@ShopID)
        THROW 50201, 'Product not found in the selected shop.', 1;
    IF @SKU IS NULL OR LEN(LTRIM(RTRIM(@SKU)))=0 OR DATALENGTH(@SKU)>160
        THROW 50302, 'SKU is required and must fit in 80 Unicode code units.', 1;
    IF @VariantLabel IS NULL OR LEN(LTRIM(RTRIM(@VariantLabel)))=0 OR DATALENGTH(@VariantLabel)>240
        THROW 50303, 'Variant label is required and must fit in 120 Unicode code units.', 1;
    IF DATALENGTH(@Color)>160 OR DATALENGTH(@Size)>160
        THROW 50304, 'Color and size must each fit in 80 Unicode code units.', 1;
    IF @Price IS NULL OR @Price<=0 OR @Price>9999999999999999999 OR @Price<>FLOOR(@Price)
        THROW 50305, 'Price must be a positive whole VND amount within DECIMAL(19,0).', 1;
    IF @PhysicalStock IS NULL OR @PhysicalStock<0 OR @PhysicalStock>2147483647 OR @PhysicalStock<>FLOOR(@PhysicalStock)
        THROW 50306, 'Physical stock must be an integer from 0 to 2147483647.', 1;
    IF EXISTS(SELECT 1 FROM dbo.ProductVariant v JOIN dbo.Product p ON p.ProductID=v.ProductID
              WHERE p.ShopID=@ShopID AND v.SKU=@SKU)
        THROW 50120, 'SKU must be unique within its shop.', 1;
    INSERT dbo.ProductVariant(ProductID,SKU,VariantLabel,Color,Size,Price,PhysicalStock,ReservedStock)
    VALUES(@ProductID,@SKU,@VariantLabel,@Color,@Size,@Price,@PhysicalStock,0);
    DECLARE @NewID INT=CONVERT(INT,SCOPE_IDENTITY());
        COMMIT TRANSACTION;
        SELECT @NewID AS VariantID;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_UpdateProductVariant
    @ShopID INT, @VariantID INT, @SKU NVARCHAR(MAX), @VariantLabel NVARCHAR(MAX), @Price DECIMAL(38,10), @PhysicalStock DECIMAL(38,10),
    @Color NVARCHAR(MAX)=NULL, @Size NVARCHAR(MAX)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
    IF @ShopID IS NULL OR @ShopID<=0 THROW 50301, 'ShopID must be a positive integer.', 1;
    IF NOT EXISTS(SELECT 1 FROM dbo.Shop WHERE ShopID=@ShopID) THROW 50201, 'Shop not found.', 1;
    IF @VariantID IS NULL OR @VariantID<=0 THROW 50301, 'VariantID must be a positive integer.', 1;
    DECLARE @ProductID INT, @ReservedStock INT;
    SELECT @ProductID=v.ProductID,@ReservedStock=v.ReservedStock
    FROM dbo.ProductVariant v JOIN dbo.Product p ON p.ProductID=v.ProductID
    WHERE v.VariantID=@VariantID AND p.ShopID=@ShopID;
    IF @ProductID IS NULL THROW 50201, 'Variant not found in the selected shop.', 1;
    IF @SKU IS NULL OR LEN(LTRIM(RTRIM(@SKU)))=0 OR DATALENGTH(@SKU)>160
        THROW 50302, 'SKU is required and must fit in 80 Unicode code units.', 1;
    IF @VariantLabel IS NULL OR LEN(LTRIM(RTRIM(@VariantLabel)))=0 OR DATALENGTH(@VariantLabel)>240
        THROW 50303, 'Variant label is required and must fit in 120 Unicode code units.', 1;
    IF DATALENGTH(@Color)>160 OR DATALENGTH(@Size)>160
        THROW 50304, 'Color and size must each fit in 80 Unicode code units.', 1;
    IF @Price IS NULL OR @Price<=0 OR @Price>9999999999999999999 OR @Price<>FLOOR(@Price)
        THROW 50305, 'Price must be a positive whole VND amount within DECIMAL(19,0).', 1;
    IF @PhysicalStock IS NULL OR @PhysicalStock<0 OR @PhysicalStock>2147483647 OR @PhysicalStock<>FLOOR(@PhysicalStock)
        THROW 50306, 'Physical stock must be an integer from 0 to 2147483647.', 1;
    IF @PhysicalStock<@ReservedStock THROW 50104, 'Physical stock cannot be below reserved stock.', 1;
    IF EXISTS(SELECT 1 FROM dbo.ProductVariant v JOIN dbo.Product p ON p.ProductID=v.ProductID
              WHERE p.ShopID=@ShopID AND v.SKU=@SKU AND v.VariantID<>@VariantID)
        THROW 50120, 'SKU must be unique within its shop.', 1;
    UPDATE dbo.ProductVariant SET SKU=@SKU,VariantLabel=@VariantLabel,Color=@Color,Size=@Size,
        Price=@Price,PhysicalStock=@PhysicalStock WHERE VariantID=@VariantID;
        COMMIT TRANSACTION;
        SELECT @VariantID AS VariantID;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_DeleteProductVariant
    @ShopID INT, @VariantID INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
    IF @ShopID IS NULL OR @ShopID<=0 THROW 50301, 'ShopID must be a positive integer.', 1;
    IF NOT EXISTS(SELECT 1 FROM dbo.Shop WHERE ShopID=@ShopID) THROW 50201, 'Shop not found.', 1;
    IF @VariantID IS NULL OR @VariantID<=0 THROW 50301, 'VariantID must be a positive integer.', 1;
    DECLARE @ProductID INT, @ReservedStock INT;
    SELECT @ProductID=v.ProductID,@ReservedStock=v.ReservedStock
    FROM dbo.ProductVariant v JOIN dbo.Product p ON p.ProductID=v.ProductID
    WHERE v.VariantID=@VariantID AND p.ShopID=@ShopID;
    IF @ProductID IS NULL THROW 50201, 'Variant not found in the selected shop.', 1;
    IF @ReservedStock<>0 THROW 50104, 'Cannot delete a variant with reserved stock.', 1;
    IF EXISTS(SELECT 1 FROM dbo.OrderItem WHERE VariantID=@VariantID)
        THROW 50307, 'Cannot delete a variant referenced by an order; retain purchase history.', 1;
    IF EXISTS(SELECT 1 FROM dbo.CartItem WHERE VariantID=@VariantID)
        THROW 50308, 'Cannot delete a variant referenced by a cart.', 1;
    IF NOT EXISTS(SELECT 1 FROM dbo.ProductVariant WHERE ProductID=@ProductID AND VariantID<>@VariantID)
        THROW 50121, 'A product must retain at least one variant.', 1;
    DELETE dbo.ProductVariant WHERE VariantID=@VariantID;
        COMMIT TRANSACTION;
        SELECT @VariantID AS VariantID;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- ===== 02_search.sql =====
-- TV1 | Task 2.3.1 | Literal substring search, no dynamic SQL.
CREATE OR ALTER PROCEDURE dbo.usp_SearchProductVariants
    @ShopID INT, @Keyword NVARCHAR(MAX)=NULL, @CategoryID INT=NULL,
    @MinPrice DECIMAL(38,10)=NULL, @MaxPrice DECIMAL(38,10)=NULL,
    @ListingStatus VARCHAR(MAX)=NULL, @SortBy VARCHAR(MAX)='NAME', @SortDirection VARCHAR(MAX)='ASC'
AS
BEGIN
    SET NOCOUNT ON;
    IF @ShopID IS NULL OR @ShopID<=0 THROW 50301, 'ShopID must be a positive integer.', 1;
    IF NOT EXISTS(SELECT 1 FROM dbo.Shop WHERE ShopID=@ShopID) THROW 50201, 'Shop not found.', 1;
    IF @CategoryID IS NOT NULL AND NOT EXISTS(SELECT 1 FROM dbo.Category WHERE CategoryID=@CategoryID)
        THROW 50309, 'Category not found.', 1;
    IF DATALENGTH(@Keyword)>400 THROW 50310, 'Search keyword must fit in 200 Unicode code units.', 1;
    IF (@MinPrice IS NOT NULL AND (@MinPrice<0 OR @MinPrice>9999999999999999999 OR @MinPrice<>FLOOR(@MinPrice)))
       OR (@MaxPrice IS NOT NULL AND (@MaxPrice<0 OR @MaxPrice>9999999999999999999 OR @MaxPrice<>FLOOR(@MaxPrice)))
       OR @MinPrice>@MaxPrice THROW 50311, 'Price range must contain valid whole VND bounds in ascending order.', 1;
    IF @ListingStatus IS NOT NULL AND @ListingStatus NOT IN ('ACTIVE','DRAFT','INACTIVE')
        THROW 50312, 'Listing status must be ACTIVE, DRAFT or INACTIVE.', 1;
    IF @SortBy IS NULL OR @SortBy NOT IN ('PRICE','NAME','STOCK') OR @SortDirection IS NULL OR @SortDirection NOT IN ('ASC','DESC')
        THROW 50313, 'SortBy must be PRICE, NAME or STOCK; direction must be ASC or DESC.', 1;
    SELECT v.VariantID,v.ProductID,p.ShopID,s.ShopName,p.CategoryID,c.CategoryName,
           p.Title,p.ListingStatus,v.SKU,v.VariantLabel,v.Color,v.Size,v.Price,
           v.PhysicalStock,v.ReservedStock,v.PhysicalStock-v.ReservedStock AS AvailableStock
    FROM dbo.ProductVariant v
    JOIN dbo.Product p ON p.ProductID=v.ProductID
    JOIN dbo.Shop s ON s.ShopID=p.ShopID
    JOIN dbo.Category c ON c.CategoryID=p.CategoryID
    WHERE p.ShopID=@ShopID
      AND (@CategoryID IS NULL OR p.CategoryID=@CategoryID)
      AND (@MinPrice IS NULL OR v.Price>=@MinPrice)
      AND (@MaxPrice IS NULL OR v.Price<=@MaxPrice)
      AND (@ListingStatus IS NULL OR p.ListingStatus=@ListingStatus)
      AND (@Keyword IS NULL OR LEN(LTRIM(RTRIM(@Keyword)))=0
           OR CHARINDEX(@Keyword,p.Title)>0 OR CHARINDEX(@Keyword,v.SKU)>0 OR CHARINDEX(@Keyword,v.VariantLabel)>0)
    ORDER BY CASE WHEN @SortBy='NAME' AND @SortDirection='ASC' THEN p.Title END ASC,
             CASE WHEN @SortBy='NAME' AND @SortDirection='DESC' THEN p.Title END DESC,
             CASE WHEN @SortBy='PRICE' AND @SortDirection='ASC' THEN v.Price END ASC,
             CASE WHEN @SortBy='PRICE' AND @SortDirection='DESC' THEN v.Price END DESC,
             CASE WHEN @SortBy='STOCK' AND @SortDirection='ASC' THEN v.PhysicalStock-v.ReservedStock END ASC,
             CASE WHEN @SortBy='STOCK' AND @SortDirection='DESC' THEN v.PhysicalStock-v.ReservedStock END DESC,
             v.VariantID ASC;
END;
GO

-- ===== 03_sales_report.sql =====
-- TV4 | Task 2.3.2 | Gross successful payments, not net revenue.
CREATE OR ALTER PROCEDURE dbo.usp_GetShopSalesReport
    @ShopID INT, @FromDate DATETIME2(3), @ToDateExclusive DATETIME2(3),
    @MinSuccessfulAmount DECIMAL(38,10)=0
AS
BEGIN
    SET NOCOUNT ON;
    IF @ShopID IS NULL OR @ShopID<=0 THROW 50301, 'ShopID must be a positive integer.', 1;
    IF NOT EXISTS(SELECT 1 FROM dbo.Shop WHERE ShopID=@ShopID) THROW 50201, 'Shop not found.', 1;
    IF @FromDate IS NULL OR @ToDateExclusive IS NULL OR @FromDate>=@ToDateExclusive
        THROW 50314, 'Report requires a nonempty date range [FromDate, ToDateExclusive).', 1;
    IF @MinSuccessfulAmount IS NULL OR @MinSuccessfulAmount<0 OR @MinSuccessfulAmount<>FLOOR(@MinSuccessfulAmount)
        THROW 50315, 'Minimum gross paid amount must be a nonnegative whole VND amount.', 1;
    SELECT s.ShopID,s.ShopName,p.Method,COUNT_BIG(*) AS PaidOrders,SUM(p.Amount) AS GrossPaidAmount
    FROM dbo.Shop s JOIN dbo.SalesOrder o ON o.ShopID=s.ShopID
    JOIN dbo.PaymentAttempt p ON p.OrderID=o.OrderID
    WHERE s.ShopID=@ShopID AND o.OrderStatus='DELIVERED' AND p.Status='SUCCESS'
      AND p.ConfirmedAt>=@FromDate AND p.ConfirmedAt<@ToDateExclusive
    GROUP BY s.ShopID,s.ShopName,p.Method
    HAVING SUM(p.Amount)>=@MinSuccessfulAmount
    ORDER BY GrossPaidAmount DESC,p.Method ASC;
END;
GO

-- ===== 04_functions.sql =====
-- TV3 | Task 2.4.1 | Cursor operates on immutable order-line snapshots.
CREATE OR ALTER FUNCTION dbo.fn_CalculateOrderAmount(@OrderID INT)
RETURNS DECIMAL(19,0)
AS
BEGIN
    IF @OrderID IS NULL OR @OrderID<=0 RETURN NULL;
    DECLARE @Fee DECIMAL(19,0), @Discount DECIMAL(19,0), @VoucherID INT;
    SELECT @Fee=ShippingFeeSnapshot,@Discount=ShopVoucherDiscountSnapshot,@VoucherID=VoucherID
    FROM dbo.SalesOrder WHERE OrderID=@OrderID;
    IF @Fee IS NULL OR @Discount IS NULL OR @Fee<0 OR @Discount<0 OR (@VoucherID IS NULL AND @Discount<>0) RETURN NULL;
    DECLARE @Qty INT,@Unit DECIMAL(19,0),@Subtotal DECIMAL(38,0)=0,@Line DECIMAL(38,0),@Valid BIT=1,@Seen BIT=0;
    DECLARE lines CURSOR LOCAL FORWARD_ONLY READ_ONLY FOR
        SELECT Quantity,UnitPriceSnapshot FROM dbo.OrderItem WHERE OrderID=@OrderID ORDER BY [LineNo];
    OPEN lines;
    FETCH NEXT FROM lines INTO @Qty,@Unit;
    WHILE @@FETCH_STATUS=0
    BEGIN
        SET @Seen=1;
        IF @Qty IS NULL OR @Qty<=0 OR @Unit IS NULL OR @Unit<=0 SET @Valid=0;
        ELSE
        BEGIN
            SET @Line=CONVERT(DECIMAL(19,0),@Qty)*@Unit;
            SET @Subtotal=@Subtotal+@Line;
            IF @Subtotal>9999999999999999999 SET @Valid=0;
        END;
        IF @Valid=0 BREAK;
        FETCH NEXT FROM lines INTO @Qty,@Unit;
    END;
    CLOSE lines;
    DEALLOCATE lines;
    IF @Seen=0 OR @Valid=0 OR @Discount>@Subtotal RETURN NULL;
    DECLARE @Payable DECIMAL(38,0)=@Subtotal+@Fee-@Discount;
    IF @Payable<0 OR @Payable>9999999999999999999 RETURN NULL;
    RETURN CONVERT(DECIMAL(19,0),@Payable);
END;
GO
-- TV5 | Task 2.4.2 | Cursor accumulates approved units across requests.
CREATE OR ALTER FUNCTION dbo.fn_ReturnableQuantity(@OrderID INT,@LineNo INT)
RETURNS INT
AS
BEGIN
    IF @OrderID IS NULL OR @LineNo IS NULL OR @OrderID<=0 OR @LineNo<=0 RETURN NULL;
    DECLARE @Purchased INT;
    SELECT @Purchased=Quantity FROM dbo.OrderItem WHERE OrderID=@OrderID AND [LineNo]=@LineNo;
    IF @Purchased IS NULL OR @Purchased<=0 RETURN NULL;
    DECLARE @Approved INT,@Requested INT,@Total BIGINT=0,@Valid BIT=1;
    DECLARE returns_cursor CURSOR LOCAL FORWARD_ONLY READ_ONLY FOR
        SELECT ApprovedQty,RequestedQty FROM dbo.ReturnItem WHERE OrderID=@OrderID AND [LineNo]=@LineNo ORDER BY ReturnID;
    OPEN returns_cursor;
    FETCH NEXT FROM returns_cursor INTO @Approved,@Requested;
    WHILE @@FETCH_STATUS=0
    BEGIN
        IF @Approved IS NULL OR @Requested IS NULL OR @Requested<=0 OR @Approved<0 OR @Approved>@Requested SET @Valid=0;
        ELSE
        BEGIN
            SET @Total=@Total+CONVERT(BIGINT,@Approved);
            IF @Total>@Purchased SET @Valid=0;
        END;
        IF @Valid=0 BREAK;
        FETCH NEXT FROM returns_cursor INTO @Approved,@Requested;
    END;
    CLOSE returns_cursor;
    DEALLOCATE returns_cursor;
    IF @Valid=0 RETURN NULL;
    RETURN CONVERT(INT,@Purchased-@Total);
END;
GO

-- ===== 05_permissions.sql =====
-- App can call only graded routines (plus TV3's read-only order overview); no table DML, no supporting write routines.
GRANT EXECUTE ON dbo.usp_InsertProductVariant TO shopee_app;
GRANT EXECUTE ON dbo.usp_UpdateProductVariant TO shopee_app;
GRANT EXECUTE ON dbo.usp_DeleteProductVariant TO shopee_app;
GRANT EXECUTE ON dbo.usp_SearchProductVariants TO shopee_app;
GRANT EXECUTE ON dbo.usp_GetShopSalesReport TO shopee_app;
-- TV3 order overview (GET /api/orders): read-only, column-level, no recipient/address snapshot columns.
GRANT SELECT ON dbo.SalesOrder (OrderID, ShopID, CreatedAt, OrderStatus, PaymentMode) TO shopee_app;
GRANT SELECT ON dbo.v_OrderFinancials TO shopee_app;
GRANT EXECUTE ON OBJECT::dbo.fn_CalculateOrderAmount TO shopee_app;
GRANT EXECUTE ON dbo.usp_InsertProductVariant TO shopee_writer;
GRANT EXECUTE ON dbo.usp_UpdateProductVariant TO shopee_writer;
GRANT EXECUTE ON dbo.usp_DeleteProductVariant TO shopee_writer;
GRANT EXECUTE ON dbo.usp_SearchProductVariants TO shopee_writer;
GRANT EXECUTE ON dbo.usp_GetShopSalesReport TO shopee_writer;
GRANT EXECUTE ON OBJECT::dbo.fn_CalculateOrderAmount TO shopee_writer;
GRANT EXECUTE ON OBJECT::dbo.fn_ReturnableQuantity TO shopee_writer;
GO
