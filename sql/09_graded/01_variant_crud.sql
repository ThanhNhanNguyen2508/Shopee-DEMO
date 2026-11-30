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
