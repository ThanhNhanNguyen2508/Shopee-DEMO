CREATE PROCEDURE dbo.usp_CreateShop
@SellerAccountID INT, @ShopName NVARCHAR(150), @CreatedAt DATETIME2(3), @ShopID INT OUTPUT,
@Description NVARCHAR(MAX)=NULL, @FollowerCount INT=0
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        INSERT dbo.Shop(SellerAccountID,ShopName,Description,FollowerCount,ShopStatus,CreatedAt)
        VALUES(@SellerAccountID,@ShopName,@Description,@FollowerCount,'SETUP',@CreatedAt);
        SET @ShopID=CONVERT(INT,SCOPE_IDENTITY());
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_SetShopStatus
@ShopID INT, @ShopStatus VARCHAR(16)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        IF @ShopStatus='ACTIVE' AND NOT EXISTS (SELECT 1 FROM dbo.ShopCarrier sc JOIN dbo.Carrier c ON c.CarrierID=sc.CarrierID WHERE sc.ShopID=@ShopID AND sc.IsEnabled=1 AND c.Status='ACTIVE')
            THROW 50113, 'R13: Active shop needs an enabled active carrier.', 1;
        UPDATE dbo.Shop SET ShopStatus=@ShopStatus WHERE ShopID=@ShopID;
        IF @@ROWCOUNT=0 THROW 50201, 'Shop not found.', 1;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_CreateCategory
@CategoryName NVARCHAR(150), @CategoryID INT OUTPUT, @ParentCategoryID INT=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        INSERT dbo.Category(CategoryName,ParentCategoryID) VALUES(@CategoryName,@ParentCategoryID);
        SET @CategoryID=CONVERT(INT,SCOPE_IDENTITY());
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_SetCategoryParent
@CategoryID INT, @ParentCategoryID INT=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        UPDATE dbo.Category SET ParentCategoryID=@ParentCategoryID WHERE CategoryID=@CategoryID;
        IF @@ROWCOUNT=0 THROW 50201, 'Category not found.', 1;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_CreateProductBundle
@ShopID INT, @CategoryID INT, @Title NVARCHAR(200), @Description NVARCHAR(MAX), @Condition VARCHAR(8),
@ListingStatus VARCHAR(16), @CreatedAt DATETIME2(3), @SKU NVARCHAR(80), @VariantLabel NVARCHAR(120),
@Price DECIMAL(19,0), @PhysicalStock INT, @Images dbo.ProductImageInput READONLY,
@ProductID INT OUTPUT, @VariantID INT OUTPUT, @Brand NVARCHAR(100)=NULL, @Color NVARCHAR(80)=NULL, @Size NVARCHAR(80)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        IF (SELECT COUNT(*) FROM @Images) NOT BETWEEN 1 AND 9 OR (SELECT COUNT(*) FROM @Images WHERE IsCover=1)<>1
            THROW 50122, 'A product requires one to nine images and exactly one cover.', 1;
        INSERT dbo.Product(ShopID,CategoryID,Title,Description,Brand,[Condition],ListingStatus,CreatedAt)
        VALUES(@ShopID,@CategoryID,@Title,@Description,@Brand,@Condition,@ListingStatus,@CreatedAt);
        SET @ProductID=CONVERT(INT,SCOPE_IDENTITY());
        INSERT dbo.ProductVariant(ProductID,VariantLabel,SKU,Color,Size,Price,PhysicalStock,ReservedStock)
        VALUES(@ProductID,@VariantLabel,@SKU,@Color,@Size,@Price,@PhysicalStock,0);
        SET @VariantID=CONVERT(INT,SCOPE_IDENTITY());
        INSERT dbo.ProductImage(ProductID,ImageURL,IsCover) SELECT @ProductID,ImageURL,IsCover FROM @Images;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_ReplaceProductImages
@ProductID INT, @Images dbo.ProductImageInput READONLY
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        IF NOT EXISTS (SELECT 1 FROM dbo.Product WHERE ProductID=@ProductID) THROW 50201, 'Product not found.', 1;
        IF (SELECT COUNT(*) FROM @Images) NOT BETWEEN 1 AND 9 OR (SELECT COUNT(*) FROM @Images WHERE IsCover=1)<>1
            THROW 50122, 'A product requires one to nine images and exactly one cover.', 1;
        DELETE dbo.ProductImage WHERE ProductID=@ProductID;
        INSERT dbo.ProductImage(ProductID,ImageURL,IsCover) SELECT @ProductID,ImageURL,IsCover FROM @Images;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_UpdateProduct
@ProductID INT, @CategoryID INT, @Title NVARCHAR(200), @Description NVARCHAR(MAX), @Condition VARCHAR(8), @ListingStatus VARCHAR(16), @Brand NVARCHAR(100)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        UPDATE dbo.Product SET CategoryID=@CategoryID,Title=@Title,Description=@Description,[Condition]=@Condition,ListingStatus=@ListingStatus,Brand=@Brand WHERE ProductID=@ProductID;
        IF @@ROWCOUNT=0 THROW 50201, 'Product not found.', 1;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
