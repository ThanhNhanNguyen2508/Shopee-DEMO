CREATE TABLE dbo.Shop (
    ShopID INT IDENTITY(1,1) NOT NULL,
    SellerAccountID INT NOT NULL,
    ShopName NVARCHAR(150) NOT NULL,
    Description NVARCHAR(MAX) NULL,
    FollowerCount INT NOT NULL,
    ShopStatus VARCHAR(16) NOT NULL,
    CreatedAt DATETIME2(3) NOT NULL,
    CONSTRAINT PK_Shop PRIMARY KEY (ShopID),
    CONSTRAINT FK_Shop_SellerAccountID FOREIGN KEY (SellerAccountID) REFERENCES dbo.SellerProfile (AccountID),
    CONSTRAINT UQ_Shop_Seller UNIQUE (SellerAccountID),
    CONSTRAINT CK_Shop_Followers CHECK (FollowerCount>=0),
    CONSTRAINT CK_Shop_Status CHECK (ShopStatus IN ('SETUP','ACTIVE','SUSPENDED','CLOSED')),
    CONSTRAINT CK_Shop_Name CHECK (LEN(LTRIM(RTRIM(ShopName)))>0)
);
GO
CREATE TABLE dbo.Category (
    CategoryID INT IDENTITY(1,1) NOT NULL,
    CategoryName NVARCHAR(150) NOT NULL,
    ParentCategoryID INT NULL,
    CONSTRAINT PK_Category PRIMARY KEY (CategoryID),
    CONSTRAINT FK_Category_ParentCategoryID FOREIGN KEY (ParentCategoryID) REFERENCES dbo.Category (CategoryID),
    CONSTRAINT CK_Category_NotSelf CHECK (ParentCategoryID IS NULL OR ParentCategoryID<>CategoryID),
    CONSTRAINT CK_Category_Name CHECK (LEN(LTRIM(RTRIM(CategoryName)))>0)
);
GO
CREATE TABLE dbo.Product (
    ProductID INT IDENTITY(1,1) NOT NULL,
    ShopID INT NOT NULL,
    CategoryID INT NOT NULL,
    Title NVARCHAR(200) NOT NULL,
    Description NVARCHAR(MAX) NOT NULL,
    Brand NVARCHAR(100) NULL,
    [Condition] VARCHAR(8) NOT NULL,
    ListingStatus VARCHAR(16) NOT NULL,
    CreatedAt DATETIME2(3) NOT NULL,
    CONSTRAINT PK_Product PRIMARY KEY (ProductID),
    CONSTRAINT FK_Product_ShopID FOREIGN KEY (ShopID) REFERENCES dbo.Shop (ShopID),
    CONSTRAINT FK_Product_CategoryID FOREIGN KEY (CategoryID) REFERENCES dbo.Category (CategoryID),
    CONSTRAINT CK_Product_Condition CHECK ([Condition] IN ('NEW','USED')),
    CONSTRAINT CK_Product_Status CHECK (ListingStatus IN ('DRAFT','ACTIVE','INACTIVE')),
    CONSTRAINT CK_Product_Title CHECK (LEN(LTRIM(RTRIM(Title)))>0)
);
GO
CREATE TABLE dbo.ProductVariant (
    VariantID INT IDENTITY(1,1) NOT NULL,
    ProductID INT NOT NULL,
    VariantLabel NVARCHAR(120) NOT NULL,
    SKU NVARCHAR(80) NOT NULL,
    Color NVARCHAR(80) NULL,
    Size NVARCHAR(80) NULL,
    Price DECIMAL(19,0) NOT NULL,
    PhysicalStock INT NOT NULL,
    ReservedStock INT NOT NULL CONSTRAINT DF_ProductVariant_Reserved DEFAULT (0),
    CONSTRAINT PK_ProductVariant PRIMARY KEY (VariantID),
    CONSTRAINT FK_ProductVariant_ProductID FOREIGN KEY (ProductID) REFERENCES dbo.Product (ProductID),
    CONSTRAINT CK_ProductVariant_Price CHECK (Price>0),
    CONSTRAINT CK_ProductVariant_Stock CHECK (PhysicalStock>=0 AND ReservedStock>=0 AND ReservedStock<=PhysicalStock),
    CONSTRAINT CK_ProductVariant_Required CHECK (LEN(LTRIM(RTRIM(SKU)))>0 AND LEN(LTRIM(RTRIM(VariantLabel)))>0)
);
GO
CREATE TABLE dbo.ProductImage (
    ProductID INT NOT NULL,
    ImageURL NVARCHAR(400) NOT NULL,
    IsCover BIT NOT NULL,
    CONSTRAINT PK_ProductImage PRIMARY KEY (ProductID, ImageURL),
    CONSTRAINT FK_ProductImage_ProductID FOREIGN KEY (ProductID) REFERENCES dbo.Product (ProductID),
    CONSTRAINT CK_ProductImage_URL CHECK (LEN(LTRIM(RTRIM(ImageURL)))>0)
);
GO
CREATE UNIQUE INDEX UX_ProductImage_Cover ON dbo.ProductImage(ProductID) WHERE IsCover=1;
CREATE INDEX IX_Category_Parent ON dbo.Category(ParentCategoryID);
CREATE INDEX IX_Product_Shop ON dbo.Product(ShopID,ProductID);
CREATE INDEX IX_Product_Category ON dbo.Product(CategoryID);
CREATE INDEX IX_ProductVariant_ProductSKU ON dbo.ProductVariant(ProductID,SKU);
GO
