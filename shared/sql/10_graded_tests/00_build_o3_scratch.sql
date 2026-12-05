:ON ERROR EXIT
-- Generated from the modular source files. Run in SSMS SQLCMD Mode or sqlcmd -b.

-- ===== sql/00_database.sql =====
USE master;
GO
IF DB_ID(N'ShopeeDB_O3_Test') IS NULL
    EXEC(N'CREATE DATABASE ShopeeDB_O3_Test COLLATE Latin1_General_100_CI_AS_SC');
GO
USE ShopeeDB_O3_Test;
GO
-- Build into an empty database only. Never drop an existing database.
IF EXISTS (SELECT 1 FROM sys.tables WHERE is_ms_shipped=0)
    THROW 50000, 'ShopeeDB_O3_Test is not empty. Use a clean database for the O1 build.', 1;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;
GO

-- ===== sql/01_schema/01_accounts.sql =====
CREATE TABLE dbo.Account (
    AccountID INT IDENTITY(1,1) NOT NULL,
    Username NVARCHAR(80) NOT NULL,
    Email NVARCHAR(254) NULL,
    Phone VARCHAR(16) NOT NULL,
    PasswordHash NVARCHAR(255) NOT NULL,
    AccountStatus VARCHAR(16) NOT NULL,
    IsAdmin BIT NOT NULL,
    CreatedAt DATETIME2(3) NOT NULL,
    CONSTRAINT PK_Account PRIMARY KEY (AccountID),
    CONSTRAINT UQ_Account_Username UNIQUE (Username),
    CONSTRAINT UQ_Account_Phone UNIQUE (Phone),
    CONSTRAINT CK_Account_Status CHECK (AccountStatus IN ('ACTIVE','SUSPENDED')),
    CONSTRAINT CK_Account_Phone CHECK (LEN(Phone) BETWEEN 8 AND 16 AND (CASE WHEN LEFT(Phone,1)='+' THEN SUBSTRING(Phone,2,16) ELSE Phone END) COLLATE Latin1_General_100_BIN2 NOT LIKE '%[^0-9]%' AND LEN(REPLACE(Phone,'+','')) BETWEEN 8 AND 15),
    CONSTRAINT CK_Account_Email CHECK (Email IS NULL OR (Email LIKE '%_@_%._%' AND Email NOT LIKE '% %' AND LEN(Email)-LEN(REPLACE(Email,'@',''))=1)),
    CONSTRAINT CK_Account_Required CHECK (LEN(LTRIM(RTRIM(Username)))>0 AND LEN(LTRIM(RTRIM(PasswordHash)))>0)
);
GO
CREATE UNIQUE INDEX UX_Account_Email ON dbo.Account(Email) WHERE Email IS NOT NULL;
GO
CREATE TABLE dbo.BuyerProfile (
    AccountID INT NOT NULL,
    NotifyPreference VARCHAR(24) NOT NULL,
    BuyingStatus VARCHAR(16) NOT NULL,
    ActivatedAt DATETIME2(3) NOT NULL,
    CONSTRAINT PK_BuyerProfile PRIMARY KEY (AccountID),
    CONSTRAINT FK_BuyerProfile_AccountID FOREIGN KEY (AccountID) REFERENCES dbo.Account (AccountID),
    CONSTRAINT CK_BuyerProfile_Notify CHECK (NotifyPreference IN ('IN_APP','IN_APP_AND_EMAIL')),
    CONSTRAINT CK_BuyerProfile_Status CHECK (BuyingStatus IN ('ACTIVE','SUSPENDED'))
);
GO
CREATE TABLE dbo.SellerProfile (
    AccountID INT NOT NULL,
    VerificationStatus VARCHAR(16) NOT NULL,
    BusinessRegNo NVARCHAR(80) NULL,
    SellerType VARCHAR(16) NOT NULL,
    ActivatedAt DATETIME2(3) NOT NULL,
    CONSTRAINT PK_SellerProfile PRIMARY KEY (AccountID),
    CONSTRAINT FK_SellerProfile_AccountID FOREIGN KEY (AccountID) REFERENCES dbo.Account (AccountID),
    CONSTRAINT CK_SellerProfile_Verification CHECK (VerificationStatus IN ('PENDING','VERIFIED','REJECTED')),
    CONSTRAINT CK_SellerProfile_Type CHECK (SellerType IN ('INDIVIDUAL','BUSINESS'))
);
GO
CREATE TABLE dbo.Address (
    AddressID INT IDENTITY(1,1) NOT NULL,
    AccountID INT NOT NULL,
    ReceiverName NVARCHAR(120) NOT NULL,
    ReceiverPhone VARCHAR(16) NOT NULL,
    StreetDetail NVARCHAR(250) NOT NULL,
    Ward NVARCHAR(120) NOT NULL,
    Province NVARCHAR(120) NOT NULL,
    IsDefault BIT NOT NULL,
    CONSTRAINT PK_Address PRIMARY KEY (AddressID),
    CONSTRAINT FK_Address_AccountID FOREIGN KEY (AccountID) REFERENCES dbo.Account (AccountID),
    CONSTRAINT CK_Address_Phone CHECK (LEN(ReceiverPhone) BETWEEN 8 AND 16 AND (CASE WHEN LEFT(ReceiverPhone,1)='+' THEN SUBSTRING(ReceiverPhone,2,16) ELSE ReceiverPhone END) COLLATE Latin1_General_100_BIN2 NOT LIKE '%[^0-9]%' AND LEN(REPLACE(ReceiverPhone,'+','')) BETWEEN 8 AND 15),
    CONSTRAINT CK_Address_Required CHECK (LEN(LTRIM(RTRIM(ReceiverName)))>0 AND LEN(LTRIM(RTRIM(StreetDetail)))>0 AND LEN(LTRIM(RTRIM(Ward)))>0 AND LEN(LTRIM(RTRIM(Province)))>0)
);
GO
CREATE UNIQUE INDEX UX_Address_Default ON dbo.Address(AccountID) WHERE IsDefault=1;
CREATE INDEX IX_Address_Account ON dbo.Address(AccountID);
GO

-- ===== sql/01_schema/02_catalogue.sql =====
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

-- ===== sql/01_schema/03_voucher_dependency.sql =====
CREATE TABLE dbo.ShopVoucher (
    VoucherID INT IDENTITY(1,1) NOT NULL,
    ShopID INT NOT NULL,
    Code NVARCHAR(60) NOT NULL,
    DiscountType VARCHAR(8) NOT NULL,
    DiscountValue DECIMAL(19,4) NOT NULL,
    MinSpend DECIMAL(19,0) NOT NULL,
    MaxDiscount DECIMAL(19,0) NOT NULL,
    StartAt DATETIME2(3) NOT NULL,
    EndAt DATETIME2(3) NOT NULL,
    UsageLimit INT NOT NULL,
    CONSTRAINT PK_ShopVoucher PRIMARY KEY (VoucherID),
    CONSTRAINT FK_ShopVoucher_ShopID FOREIGN KEY (ShopID) REFERENCES dbo.Shop (ShopID),
    CONSTRAINT UQ_ShopVoucher_ShopCode UNIQUE (ShopID, Code),
    CONSTRAINT CK_ShopVoucher_Discount CHECK (DiscountValue>0 AND ((DiscountType='PERCENT' AND DiscountValue<=100) OR (DiscountType='FIXED' AND DiscountValue=ROUND(DiscountValue,0)))),
    CONSTRAINT CK_ShopVoucher_Limits CHECK (MinSpend>=0 AND MaxDiscount>=0 AND UsageLimit>0),
    CONSTRAINT CK_ShopVoucher_Period CHECK (StartAt<EndAt),
    CONSTRAINT CK_ShopVoucher_Code CHECK (LEN(LTRIM(RTRIM(Code)))>0)
);
GO

-- ===== sql/01_schema/04_purchasing.sql =====
CREATE TABLE dbo.Cart (
    CartID INT IDENTITY(1,1) NOT NULL,
    BuyerAccountID INT NOT NULL,
    CreatedAt DATETIME2(3) NOT NULL,
    UpdatedAt DATETIME2(3) NOT NULL,
    CONSTRAINT PK_Cart PRIMARY KEY (CartID),
    CONSTRAINT FK_Cart_BuyerAccountID FOREIGN KEY (BuyerAccountID) REFERENCES dbo.BuyerProfile (AccountID),
    CONSTRAINT UQ_Cart_Buyer UNIQUE (BuyerAccountID),
    CONSTRAINT CK_Cart_Time CHECK (CreatedAt<=UpdatedAt)
);
GO
CREATE TABLE dbo.CartItem (
    CartID INT NOT NULL,
    VariantID INT NOT NULL,
    Quantity INT NOT NULL,
    CONSTRAINT PK_CartItem PRIMARY KEY (CartID, VariantID),
    CONSTRAINT FK_CartItem_CartID FOREIGN KEY (CartID) REFERENCES dbo.Cart (CartID),
    CONSTRAINT FK_CartItem_VariantID FOREIGN KEY (VariantID) REFERENCES dbo.ProductVariant (VariantID),
    CONSTRAINT CK_CartItem_Qty CHECK (Quantity>0)
);
GO
CREATE TABLE dbo.SalesOrder (
    OrderID INT IDENTITY(1,1) NOT NULL,
    BuyerAccountID INT NOT NULL,
    ShopID INT NOT NULL,
    VoucherID INT NULL,
    CreatedAt DATETIME2(3) NOT NULL,
    OrderStatus VARCHAR(16) NOT NULL,
    DeliveryGroupCode NVARCHAR(80) NOT NULL,
    PaymentMode VARCHAR(16) NOT NULL,
    RecipientNameSnapshot NVARCHAR(120) NOT NULL,
    RecipientPhoneSnapshot VARCHAR(16) NOT NULL,
    StreetSnapshot NVARCHAR(250) NOT NULL,
    WardSnapshot NVARCHAR(120) NOT NULL,
    ProvinceSnapshot NVARCHAR(120) NOT NULL,
    ShippingFeeSnapshot DECIMAL(19,0) NOT NULL,
    ShopVoucherDiscountSnapshot DECIMAL(19,0) NOT NULL,
    CONSTRAINT PK_SalesOrder PRIMARY KEY (OrderID),
    CONSTRAINT FK_SalesOrder_BuyerAccountID FOREIGN KEY (BuyerAccountID) REFERENCES dbo.BuyerProfile (AccountID),
    CONSTRAINT FK_SalesOrder_ShopID FOREIGN KEY (ShopID) REFERENCES dbo.Shop (ShopID),
    CONSTRAINT FK_SalesOrder_VoucherID FOREIGN KEY (VoucherID) REFERENCES dbo.ShopVoucher (VoucherID),
    CONSTRAINT CK_SalesOrder_Status CHECK (OrderStatus IN ('CREATED','CONFIRMED','PROCESSING','SHIPPED','DELIVERED','CANCELLED','EXPIRED')),
    CONSTRAINT CK_SalesOrder_Mode CHECK (PaymentMode IN ('PREPAID_ONLINE','COD')),
    CONSTRAINT CK_SalesOrder_Fees CHECK (ShippingFeeSnapshot>=0 AND ShopVoucherDiscountSnapshot>=0 AND (VoucherID IS NOT NULL OR ShopVoucherDiscountSnapshot=0)),
    CONSTRAINT CK_SalesOrder_Phone CHECK (LEN(RecipientPhoneSnapshot) BETWEEN 8 AND 16 AND (CASE WHEN LEFT(RecipientPhoneSnapshot,1)='+' THEN SUBSTRING(RecipientPhoneSnapshot,2,16) ELSE RecipientPhoneSnapshot END) COLLATE Latin1_General_100_BIN2 NOT LIKE '%[^0-9]%' AND LEN(REPLACE(RecipientPhoneSnapshot,'+','')) BETWEEN 8 AND 15),
    CONSTRAINT CK_SalesOrder_Required CHECK (LEN(LTRIM(RTRIM(DeliveryGroupCode)))>0 AND LEN(LTRIM(RTRIM(RecipientNameSnapshot)))>0 AND LEN(LTRIM(RTRIM(StreetSnapshot)))>0 AND LEN(LTRIM(RTRIM(WardSnapshot)))>0 AND LEN(LTRIM(RTRIM(ProvinceSnapshot)))>0)
);
GO
CREATE TABLE dbo.OrderItem (
    OrderID INT NOT NULL,
    [LineNo] INT NOT NULL,
    VariantID INT NOT NULL,
    Quantity INT NOT NULL,
    ProductNameSnapshot NVARCHAR(200) NOT NULL,
    VariantLabelSnapshot NVARCHAR(120) NOT NULL,
    UnitPriceSnapshot DECIMAL(19,0) NOT NULL,
    CONSTRAINT PK_OrderItem PRIMARY KEY (OrderID, [LineNo]),
    CONSTRAINT FK_OrderItem_OrderID FOREIGN KEY (OrderID) REFERENCES dbo.SalesOrder (OrderID),
    CONSTRAINT FK_OrderItem_VariantID FOREIGN KEY (VariantID) REFERENCES dbo.ProductVariant (VariantID),
    CONSTRAINT CK_OrderItem_Quantity CHECK ([LineNo]>0 AND Quantity>0 AND UnitPriceSnapshot>0),
    CONSTRAINT CK_OrderItem_Required CHECK (LEN(LTRIM(RTRIM(ProductNameSnapshot)))>0 AND LEN(LTRIM(RTRIM(VariantLabelSnapshot)))>0)
);
GO
CREATE INDEX IX_SalesOrder_Buyer ON dbo.SalesOrder(BuyerAccountID);
CREATE INDEX IX_SalesOrder_Shop ON dbo.SalesOrder(ShopID,OrderStatus);
CREATE INDEX IX_SalesOrder_Voucher ON dbo.SalesOrder(VoucherID,OrderStatus);
CREATE INDEX IX_OrderItem_Variant ON dbo.OrderItem(VariantID);
CREATE INDEX IX_CartItem_Variant ON dbo.CartItem(VariantID);
GO

-- ===== sql/01_schema/05_payment_delivery.sql =====
CREATE TABLE dbo.PaymentAttempt (
    PaymentID INT IDENTITY(1,1) NOT NULL,
    OrderID INT NOT NULL,
    Method VARCHAR(20) NOT NULL,
    Amount DECIMAL(19,0) NOT NULL,
    Status VARCHAR(16) NOT NULL,
    CreatedAt DATETIME2(3) NOT NULL,
    ExpiresAt DATETIME2(3) NULL,
    ConfirmedAt DATETIME2(3) NULL,
    GatewayRef NVARCHAR(120) NULL,
    FailureReason NVARCHAR(250) NULL,
    CONSTRAINT PK_PaymentAttempt PRIMARY KEY (PaymentID),
    CONSTRAINT FK_PaymentAttempt_OrderID FOREIGN KEY (OrderID) REFERENCES dbo.SalesOrder (OrderID),
    CONSTRAINT CK_PaymentAttempt_Method CHECK (Method IN ('SHOPEEPAY','CARD','NAPAS','BANK_TRANSFER','COD')),
    CONSTRAINT CK_PaymentAttempt_Status CHECK (Status IN ('PENDING','SUCCESS','FAILED','EXPIRED')),
    CONSTRAINT CK_PaymentAttempt_Amount CHECK (Amount>=0),
    CONSTRAINT CK_PaymentAttempt_Expiry CHECK ((Method='COD' OR ExpiresAt IS NOT NULL) AND (ExpiresAt IS NULL OR ExpiresAt>CreatedAt)),
    CONSTRAINT CK_PaymentAttempt_Confirmation CHECK ((Status='SUCCESS' AND ConfirmedAt IS NOT NULL AND ConfirmedAt>=CreatedAt AND (ExpiresAt IS NULL OR ConfirmedAt<=ExpiresAt)) OR (Status<>'SUCCESS' AND ConfirmedAt IS NULL))
);
GO
CREATE UNIQUE INDEX UX_PaymentAttempt_Success ON dbo.PaymentAttempt(OrderID) WHERE Status='SUCCESS';
CREATE INDEX IX_PaymentAttempt_Order ON dbo.PaymentAttempt(OrderID,Status);
GO
CREATE TABLE dbo.Carrier (
    CarrierID INT IDENTITY(1,1) NOT NULL,
    CarrierName NVARCHAR(120) NOT NULL,
    HotlinePhone VARCHAR(16) NOT NULL,
    TrackingURL NVARCHAR(400) NOT NULL,
    SupportsCOD BIT NOT NULL,
    Status VARCHAR(16) NOT NULL,
    CONSTRAINT PK_Carrier PRIMARY KEY (CarrierID),
    CONSTRAINT UQ_Carrier_Name UNIQUE (CarrierName),
    CONSTRAINT CK_Carrier_Phone CHECK (LEN(HotlinePhone) BETWEEN 8 AND 16 AND (CASE WHEN LEFT(HotlinePhone,1)='+' THEN SUBSTRING(HotlinePhone,2,16) ELSE HotlinePhone END) COLLATE Latin1_General_100_BIN2 NOT LIKE '%[^0-9]%' AND LEN(REPLACE(HotlinePhone,'+','')) BETWEEN 8 AND 15),
    CONSTRAINT CK_Carrier_Status CHECK (Status IN ('ACTIVE','INACTIVE')),
    CONSTRAINT CK_Carrier_Required CHECK (LEN(LTRIM(RTRIM(CarrierName)))>0 AND LEN(LTRIM(RTRIM(TrackingURL)))>0)
);
GO
CREATE TABLE dbo.ShopCarrier (
    ShopID INT NOT NULL,
    CarrierID INT NOT NULL,
    EnabledAt DATETIME2(3) NOT NULL,
    IsEnabled BIT NOT NULL,
    CONSTRAINT PK_ShopCarrier PRIMARY KEY (ShopID, CarrierID),
    CONSTRAINT FK_ShopCarrier_ShopID FOREIGN KEY (ShopID) REFERENCES dbo.Shop (ShopID),
    CONSTRAINT FK_ShopCarrier_CarrierID FOREIGN KEY (CarrierID) REFERENCES dbo.Carrier (CarrierID)
);
GO
CREATE TABLE dbo.Shipment (
    ShipmentID INT IDENTITY(1,1) NOT NULL,
    OrderID INT NOT NULL,
    CarrierID INT NOT NULL,
    TrackingNo NVARCHAR(100) NOT NULL,
    CarrierFee DECIMAL(19,0) NOT NULL,
    WeightGrams INT NOT NULL,
    ShipByDate DATE NOT NULL,
    CreatedAt DATETIME2(3) NOT NULL,
    CollectedAt DATETIME2(3) NULL,
    DeliveredAt DATETIME2(3) NULL,
    CurrentStatus VARCHAR(20) NOT NULL CONSTRAINT DF_Shipment_CurrentStatus DEFAULT ('CREATED'),
    CONSTRAINT PK_Shipment PRIMARY KEY (ShipmentID),
    CONSTRAINT FK_Shipment_OrderID FOREIGN KEY (OrderID) REFERENCES dbo.SalesOrder (OrderID),
    CONSTRAINT FK_Shipment_CarrierID FOREIGN KEY (CarrierID) REFERENCES dbo.Carrier (CarrierID),
    CONSTRAINT UQ_Shipment_Order UNIQUE (OrderID),
    CONSTRAINT UQ_Shipment_Tracking UNIQUE (TrackingNo),
    CONSTRAINT CK_Shipment_Amounts CHECK (CarrierFee>=0 AND WeightGrams>0),
    CONSTRAINT CK_Shipment_Chronology CHECK ((CollectedAt IS NULL OR CollectedAt>=CreatedAt) AND (DeliveredAt IS NULL OR (CollectedAt IS NOT NULL AND DeliveredAt>=CollectedAt))),
    CONSTRAINT CK_Shipment_Status CHECK (CurrentStatus IN ('CREATED','COLLECTED','AT_HUB','OUT_FOR_DELIVERY','DELIVERY_FAILED','DELIVERED','RETURNING','LOST')),
    CONSTRAINT CK_Shipment_Tracking CHECK (LEN(LTRIM(RTRIM(TrackingNo)))>0)
);
GO
CREATE TABLE dbo.ShipmentEvent (
    ShipmentID INT NOT NULL,
    EventNo INT NOT NULL,
    EventTime DATETIME2(3) NOT NULL,
    EventStatus VARCHAR(20) NOT NULL,
    Location NVARCHAR(200) NULL,
    Note NVARCHAR(500) NULL,
    CONSTRAINT PK_ShipmentEvent PRIMARY KEY (ShipmentID, EventNo),
    CONSTRAINT FK_ShipmentEvent_ShipmentID FOREIGN KEY (ShipmentID) REFERENCES dbo.Shipment (ShipmentID),
    CONSTRAINT CK_ShipmentEvent_Number CHECK (EventNo>0),
    CONSTRAINT CK_ShipmentEvent_Status CHECK (EventStatus IN ('CREATED','COLLECTED','AT_HUB','OUT_FOR_DELIVERY','DELIVERY_FAILED','DELIVERED','RETURNING','LOST'))
);
GO
CREATE INDEX IX_ShopCarrier_Carrier ON dbo.ShopCarrier(CarrierID,ShopID);
GO

-- ===== sql/01_schema/06_after_sales.sql =====
CREATE TABLE dbo.Review (
    ReviewID INT IDENTITY(1,1) NOT NULL,
    OrderID INT NOT NULL,
    ProductID INT NOT NULL,
    BuyerAccountID INT NOT NULL,
    Rating INT NOT NULL,
    Comment NVARCHAR(2000) NULL,
    CreatedAt DATETIME2(3) NOT NULL,
    CONSTRAINT PK_Review PRIMARY KEY (ReviewID),
    CONSTRAINT FK_Review_OrderID FOREIGN KEY (OrderID) REFERENCES dbo.SalesOrder (OrderID),
    CONSTRAINT FK_Review_ProductID FOREIGN KEY (ProductID) REFERENCES dbo.Product (ProductID),
    CONSTRAINT FK_Review_BuyerAccountID FOREIGN KEY (BuyerAccountID) REFERENCES dbo.BuyerProfile (AccountID),
    CONSTRAINT UQ_Review_OrderProduct UNIQUE (OrderID,ProductID),
    CONSTRAINT CK_Review_Rating CHECK (Rating BETWEEN 1 AND 5)
);
GO
CREATE TABLE dbo.ReturnRequest (
    ReturnID INT IDENTITY(1,1) NOT NULL,
    OrderID INT NOT NULL,
    Reason NVARCHAR(500) NOT NULL,
    Status VARCHAR(16) NOT NULL,
    RequestedAt DATETIME2(3) NOT NULL,
    RefundAmount DECIMAL(19,0) NOT NULL,
    CONSTRAINT PK_ReturnRequest PRIMARY KEY (ReturnID),
    CONSTRAINT FK_ReturnRequest_OrderID FOREIGN KEY (OrderID) REFERENCES dbo.SalesOrder (OrderID),
    CONSTRAINT CK_ReturnRequest_Status CHECK (Status IN ('REQUESTED','APPROVED','REJECTED','COMPLETED')),
    CONSTRAINT CK_ReturnRequest_Refund CHECK (RefundAmount>=0 AND (Status NOT IN ('REQUESTED','REJECTED') OR RefundAmount=0)),
    CONSTRAINT CK_ReturnRequest_Reason CHECK (LEN(LTRIM(RTRIM(Reason)))>0)
);
GO
CREATE TABLE dbo.ReturnItem (
    ReturnID INT NOT NULL,
    OrderID INT NOT NULL,
    [LineNo] INT NOT NULL,
    RequestedQty INT NOT NULL,
    ApprovedQty INT NOT NULL,
    CONSTRAINT PK_ReturnItem PRIMARY KEY (ReturnID, OrderID, [LineNo]),
    CONSTRAINT FK_ReturnItem_ReturnID FOREIGN KEY (ReturnID) REFERENCES dbo.ReturnRequest (ReturnID),
    CONSTRAINT FK_ReturnItem_OrderItem FOREIGN KEY (OrderID,[LineNo]) REFERENCES dbo.OrderItem (OrderID,[LineNo]),
    CONSTRAINT CK_ReturnItem_Qty CHECK (RequestedQty>0 AND ApprovedQty>=0 AND ApprovedQty<=RequestedQty)
);
GO
CREATE INDEX IX_ReturnItem_OriginalLine ON dbo.ReturnItem(OrderID,[LineNo]) INCLUDE (ApprovedQty);
CREATE INDEX IX_Review_Product ON dbo.Review(ProductID) INCLUDE (Rating);
GO

-- ===== sql/01_schema/07_types.sql =====
CREATE TYPE dbo.OrderLineInput AS TABLE (VariantID INT NOT NULL PRIMARY KEY, Quantity INT NOT NULL CHECK (Quantity>0));
GO
CREATE TYPE dbo.ProductImageInput AS TABLE (ImageURL NVARCHAR(400) NOT NULL PRIMARY KEY, IsCover BIT NOT NULL);
GO
CREATE TYPE dbo.ReturnLineInput AS TABLE ([LineNo] INT NOT NULL PRIMARY KEY, RequestedQty INT NOT NULL CHECK (RequestedQty>0));
GO
CREATE TYPE dbo.ReturnApprovalInput AS TABLE ([LineNo] INT NOT NULL PRIMARY KEY, ApprovedQty INT NOT NULL CHECK (ApprovedQty>=0));
GO

-- ===== sql/02_views_functions/01_views.sql =====
CREATE VIEW dbo.v_ProductVariantAvailability AS
SELECT v.*, v.PhysicalStock-v.ReservedStock AS AvailableStock FROM dbo.ProductVariant v;
GO
CREATE VIEW dbo.v_OrderLineAmounts AS
SELECT oi.*, CAST(CAST(Quantity AS DECIMAL(19,0))*UnitPriceSnapshot AS DECIMAL(19,0)) AS LineAmount FROM dbo.OrderItem oi;
GO
CREATE VIEW dbo.v_OrderFinancials AS
SELECT o.OrderID, CAST(COALESCE(x.ItemSubtotal,0) AS DECIMAL(19,0)) AS ItemSubtotal,
       o.ShippingFeeSnapshot, o.ShopVoucherDiscountSnapshot,
       CAST(COALESCE(x.ItemSubtotal,0)+o.ShippingFeeSnapshot-o.ShopVoucherDiscountSnapshot AS DECIMAL(19,0)) AS AmountPayable
FROM dbo.SalesOrder o OUTER APPLY (SELECT SUM(LineAmount) AS ItemSubtotal FROM dbo.v_OrderLineAmounts l WHERE l.OrderID=o.OrderID) x;
GO
CREATE VIEW dbo.v_ProductRating AS
SELECT p.ProductID, CAST(AVG(CAST(r.Rating AS DECIMAL(10,4))) AS DECIMAL(10,4)) AS AverageRating
FROM dbo.Product p LEFT JOIN dbo.Review r ON r.ProductID=p.ProductID GROUP BY p.ProductID;
GO
CREATE VIEW dbo.v_ShopRating AS
SELECT s.ShopID, CAST(AVG(CAST(r.Rating AS DECIMAL(10,4))) AS DECIMAL(10,4)) AS AverageShopRating
FROM dbo.Shop s LEFT JOIN dbo.Product p ON p.ShopID=s.ShopID LEFT JOIN dbo.Review r ON r.ProductID=p.ProductID GROUP BY s.ShopID;
GO

-- ===== sql/03_triggers/01_accounts.sql =====
CREATE TRIGGER dbo.trg_AddressLimit ON dbo.Address
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
IF EXISTS (SELECT 1 FROM dbo.Address a JOIN (SELECT DISTINCT AccountID FROM inserted) i ON i.AccountID=a.AccountID GROUP BY a.AccountID HAVING COUNT_BIG(*)>10)
        THROW 50116, 'R16: An account may have at most ten saved addresses.', 1;
END;
GO

-- ===== sql/03_triggers/02_catalogue.sql =====
CREATE TRIGGER dbo.trg_CategoryIntegrity ON dbo.Category
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
DECLARE @cycle INT=0;
    ;WITH Ancestors AS (
        SELECT i.CategoryID AS StartID,i.ParentCategoryID AS NextID,
               CAST('/'+CONVERT(VARCHAR(12),i.CategoryID)+'/' AS VARCHAR(MAX)) AS PathText,
               CAST(0 AS INT) AS HasCycle
        FROM inserted i
        UNION ALL
        SELECT a.StartID,c.ParentCategoryID,
               CAST(a.PathText+CONVERT(VARCHAR(12),c.CategoryID)+'/' AS VARCHAR(MAX)),
               CASE WHEN CHARINDEX('/'+CONVERT(VARCHAR(12),c.CategoryID)+'/',a.PathText)>0 THEN 1 ELSE 0 END
        FROM Ancestors a JOIN dbo.Category c ON c.CategoryID=a.NextID
        WHERE a.HasCycle=0
    ) SELECT @cycle=COALESCE(MAX(HasCycle),0) FROM Ancestors OPTION(MAXRECURSION 32767);
    IF @cycle=1 THROW 50103, 'R03: Category hierarchy cannot contain a cycle.', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.Product p ON p.CategoryID=i.ParentCategoryID)
        THROW 50115, 'R15: Move products before adding a child to their category.', 1;
END;
GO

CREATE TRIGGER dbo.trg_ProductCategoryLeaf ON dbo.Product
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.Category c ON c.ParentCategoryID=i.CategoryID)
        THROW 50115, 'R15: Product category must be a leaf.', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.ProductID=i.ProductID WHERE d.ShopID<>i.ShopID)
        THROW 50105, 'R05: Product shop cannot be reassigned.', 1;
END;
GO

CREATE TRIGGER dbo.trg_VariantSKUIntegrity ON dbo.ProductVariant
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.VariantID=i.VariantID WHERE i.ProductID<>d.ProductID)
        THROW 50105, 'R05: Variant product cannot be reassigned.', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.Product p ON p.ProductID=i.ProductID
               JOIN dbo.Product p2 ON p2.ShopID=p.ShopID JOIN dbo.ProductVariant v ON v.ProductID=p2.ProductID AND v.SKU=i.SKU AND v.VariantID<>i.VariantID)
        THROW 50120, 'SKU must be unique within its shop.', 1;
    IF EXISTS (SELECT 1 FROM deleted d WHERE NOT EXISTS (SELECT 1 FROM dbo.ProductVariant v WHERE v.ProductID=d.ProductID))
        THROW 50121, 'A product must retain at least one variant.', 1;
    IF EXISTS (SELECT 1 FROM deleted d WHERE d.ReservedStock>0 AND NOT EXISTS (SELECT 1 FROM inserted i WHERE i.VariantID=d.VariantID))
        THROW 50104, 'R04: Cannot delete a variant with reserved stock.', 1;
END;
GO

CREATE TRIGGER dbo.trg_ProductImageLimit ON dbo.ProductImage
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
IF EXISTS (SELECT 1 FROM dbo.ProductImage pi JOIN (SELECT DISTINCT ProductID FROM inserted) i ON i.ProductID=pi.ProductID GROUP BY pi.ProductID HAVING COUNT_BIG(*)>9)
        THROW 50122, 'A product may have at most nine images.', 1;
END;
GO

-- ===== sql/03_triggers/03_purchasing.sql =====
-- TV3 | Purchasing integrity triggers (Task 1.1 support for R01, R05, R06 and the order lifecycle).
-- Both triggers are set-based: they never assume a single-row INSERT/UPDATE/DELETE.

-- SalesOrder guard
--   INSERT : a new order starts in CREATED and its buyer/shop must be allowed to trade (R01).
--   UPDATE : identity and checkout snapshots are frozen (R06, R02, R17); only OrderStatus may change,
--            and only along the agreed lifecycle (same table as dbo.usp_TransitionOrder).
--   DELETE : orders are historical records and are never deleted (R06).
CREATE TRIGGER dbo.trg_OrderSnapshotsGuard ON dbo.SalesOrder
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted) RETURN;
    IF EXISTS (SELECT 1 FROM deleted d LEFT JOIN inserted i ON i.OrderID=d.OrderID WHERE i.OrderID IS NULL)
        THROW 50106, 'R06: Historical orders cannot be deleted.', 1;
    IF NOT EXISTS (SELECT 1 FROM deleted)
    BEGIN
        IF EXISTS (SELECT 1 FROM inserted WHERE OrderStatus<>'CREATED')
            THROW 50104, 'A new order must start in CREATED status; use dbo.usp_TransitionOrder afterwards.', 1;
        IF EXISTS (SELECT 1 FROM inserted i
                   LEFT JOIN dbo.Account a ON a.AccountID=i.BuyerAccountID AND a.AccountStatus='ACTIVE'
                   LEFT JOIN dbo.BuyerProfile b ON b.AccountID=i.BuyerAccountID AND b.BuyingStatus='ACTIVE'
                   WHERE a.AccountID IS NULL OR b.AccountID IS NULL)
            THROW 50101, 'R01: Buyer account and buying profile must both be active when the order is created.', 1;
        IF EXISTS (SELECT 1 FROM inserted i LEFT JOIN dbo.Shop s ON s.ShopID=i.ShopID AND s.ShopStatus='ACTIVE' WHERE s.ShopID IS NULL)
            THROW 50101, 'R01: Only active shops accept new orders.', 1;
        RETURN;
    END;
    IF EXISTS (SELECT OrderID,BuyerAccountID,ShopID,VoucherID,CreatedAt,DeliveryGroupCode,PaymentMode,RecipientNameSnapshot,RecipientPhoneSnapshot,StreetSnapshot,WardSnapshot,ProvinceSnapshot,ShippingFeeSnapshot,ShopVoucherDiscountSnapshot FROM inserted
               EXCEPT SELECT OrderID,BuyerAccountID,ShopID,VoucherID,CreatedAt,DeliveryGroupCode,PaymentMode,RecipientNameSnapshot,RecipientPhoneSnapshot,StreetSnapshot,WardSnapshot,ProvinceSnapshot,ShippingFeeSnapshot,ShopVoucherDiscountSnapshot FROM deleted)
        THROW 50106, 'R06: Accepted order snapshots and identity are immutable.', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.OrderID=i.OrderID
               WHERE i.OrderStatus<>d.OrderStatus
                 AND NOT ((d.OrderStatus='CREATED' AND i.OrderStatus='CONFIRMED')
                       OR (d.OrderStatus='CONFIRMED' AND i.OrderStatus='PROCESSING')
                       OR (d.OrderStatus IN ('CREATED','CONFIRMED','PROCESSING') AND i.OrderStatus IN ('SHIPPED','CANCELLED','EXPIRED'))
                       OR (d.OrderStatus='SHIPPED' AND i.OrderStatus='DELIVERED')))
        THROW 50104, 'Order status transition is not allowed by the order lifecycle.', 1;
END;
GO

-- OrderItem guard
--   UPDATE/DELETE : accepted lines are immutable history (R06).
--   INSERT        : variant must belong to the order's shop (R05); snapshots must equal the current
--                   catalogue values (R06); lines can only be written together with a new CREATED
--                   order, never appended to an order that already has lines.
CREATE TRIGGER dbo.trg_OrderItemIntegrity ON dbo.OrderItem
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted)
        THROW 50106, 'R06: Accepted order lines cannot be updated or deleted.', 1;
    IF NOT EXISTS (SELECT 1 FROM inserted) RETURN;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.SalesOrder o ON o.OrderID=i.OrderID
               JOIN dbo.ProductVariant v ON v.VariantID=i.VariantID JOIN dbo.Product p ON p.ProductID=v.ProductID
               WHERE o.ShopID<>p.ShopID)
        THROW 50105, 'R05: Order line variant must belong to the order shop.', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.ProductVariant v ON v.VariantID=i.VariantID JOIN dbo.Product p ON p.ProductID=v.ProductID
               WHERE i.UnitPriceSnapshot<>v.Price OR i.ProductNameSnapshot<>p.Title OR i.VariantLabelSnapshot<>v.VariantLabel)
        THROW 50106, 'R06: New lines must capture current catalogue values.', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.SalesOrder o ON o.OrderID=i.OrderID WHERE o.OrderStatus<>'CREATED')
        THROW 50106, 'R06: Lines cannot be added after the order has left CREATED.', 1;
    IF EXISTS (SELECT 1 FROM dbo.OrderItem oi
               WHERE oi.OrderID IN (SELECT OrderID FROM inserted)
                 AND NOT EXISTS (SELECT 1 FROM inserted i WHERE i.OrderID=oi.OrderID AND i.[LineNo]=oi.[LineNo]))
        THROW 50106, 'R06: An accepted order is frozen; all of its lines must be created together at checkout.', 1;
END;
GO

-- ===== sql/03_triggers/04_payment_delivery.sql =====
CREATE TRIGGER dbo.trg_PaymentIntegrity ON dbo.PaymentAttempt
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
IF EXISTS (SELECT 1 FROM deleted d LEFT JOIN inserted i ON i.PaymentID=d.PaymentID WHERE i.PaymentID IS NULL)
        THROW 50114, 'R14: Payment attempts are retained for history.', 1;
    IF EXISTS (SELECT 1 FROM deleted d JOIN inserted i ON i.PaymentID=d.PaymentID
        WHERE d.Status<>'PENDING' OR i.OrderID<>d.OrderID OR i.Method<>d.Method OR i.Amount<>d.Amount OR i.CreatedAt<>d.CreatedAt
        OR EXISTS (SELECT i.ExpiresAt EXCEPT SELECT d.ExpiresAt))
        THROW 50114, 'R14: Only pending payment attempts may change status; identity and amount are immutable.', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.SalesOrder o ON o.OrderID=i.OrderID
        JOIN dbo.v_OrderFinancials f ON f.OrderID=o.OrderID
        WHERE i.Amount<>f.AmountPayable OR i.CreatedAt<o.CreatedAt OR (i.Method='COD' AND o.PaymentMode<>'COD') OR (i.Method<>'COD' AND o.PaymentMode<>'PREPAID_ONLINE'))
        THROW 50114, 'R07/R14: Payment amount, method or creation time does not match the order.', 1;
    IF EXISTS (SELECT 1 FROM inserted i LEFT JOIN deleted d ON d.PaymentID=i.PaymentID JOIN dbo.SalesOrder o ON o.OrderID=i.OrderID
        WHERE d.PaymentID IS NULL AND (i.Status<>'PENDING' OR o.OrderStatus IN ('CANCELLED','EXPIRED') OR EXISTS (SELECT 1 FROM dbo.PaymentAttempt p WHERE p.OrderID=i.OrderID AND p.Status='SUCCESS' AND p.PaymentID<>i.PaymentID)))
        THROW 50114, 'R14: New attempts must be pending and cannot be added to paid or closed orders.', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.SalesOrder o ON o.OrderID=i.OrderID LEFT JOIN dbo.Shipment s ON s.OrderID=o.OrderID
        WHERE i.Status='SUCCESS' AND (o.OrderStatus IN ('CANCELLED','EXPIRED') OR (i.Method='COD' AND (s.DeliveredAt IS NULL OR i.ConfirmedAt<s.DeliveredAt)) OR (i.Method<>'COD' AND s.CollectedAt IS NOT NULL AND i.ConfirmedAt>s.CollectedAt)))
        THROW 50107, 'R07: Payment success violates handover, delivery or order timing.', 1;
END;
GO

CREATE TRIGGER dbo.trg_ShipmentEvent_Reconcile ON dbo.ShipmentEvent
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
IF EXISTS (SELECT 1 FROM deleted d WHERE d.EventStatus IN ('CREATED','COLLECTED','DELIVERED'))
        THROW 50108, 'R08: Creation and confirmed milestones cannot be edited or deleted.', 1;
    IF EXISTS (SELECT 1 FROM deleted) AND EXISTS (SELECT 1 FROM inserted)
    BEGIN
        IF EXISTS (SELECT ShipmentID,EventNo FROM inserted EXCEPT SELECT ShipmentID,EventNo FROM deleted)
           OR EXISTS (SELECT ShipmentID,EventNo FROM deleted EXCEPT SELECT ShipmentID,EventNo FROM inserted)
           OR EXISTS (SELECT 1 FROM inserted WHERE EventStatus IN ('CREATED','COLLECTED','DELIVERED'))
            THROW 50108, 'R08: Corrections cannot move events or introduce milestones.', 1;
    END;
    DECLARE @affected TABLE (ShipmentID INT PRIMARY KEY);
    INSERT @affected SELECT ShipmentID FROM inserted UNION SELECT ShipmentID FROM deleted;
    IF EXISTS (SELECT 1 FROM @affected a JOIN dbo.Shipment s ON s.ShipmentID=a.ShipmentID
        WHERE NOT EXISTS (SELECT 1 FROM dbo.ShipmentEvent e WHERE e.ShipmentID=a.ShipmentID AND e.EventNo=1 AND e.EventStatus='CREATED' AND e.EventTime=s.CreatedAt))
        THROW 50108, 'R08: Shipment must keep its first CREATED event.', 1;
    IF EXISTS (SELECT 1 FROM dbo.ShipmentEvent e JOIN @affected a ON a.ShipmentID=e.ShipmentID WHERE e.EventStatus='CREATED' AND e.EventNo<>1)
        THROW 50108, 'R08: CREATED is allowed only at event number one.', 1;
    IF EXISTS (SELECT 1 FROM (SELECT e.EventTime,LAG(e.EventTime) OVER(PARTITION BY e.ShipmentID ORDER BY e.EventNo) AS PreviousTime
               FROM dbo.ShipmentEvent e JOIN @affected a ON a.ShipmentID=e.ShipmentID) x WHERE x.EventTime<x.PreviousTime)
        THROW 50108, 'R08: Event time must not decrease as event number increases.', 1;
    IF EXISTS (SELECT 1 FROM dbo.ShipmentEvent e JOIN @affected a ON a.ShipmentID=e.ShipmentID WHERE e.EventStatus IN ('COLLECTED','DELIVERED') GROUP BY e.ShipmentID,e.EventStatus HAVING COUNT_BIG(*)>1)
        THROW 50108, 'R08: Each confirmed milestone may occur only once.', 1;
    IF EXISTS (SELECT 1 FROM dbo.ShipmentEvent e JOIN @affected a ON a.ShipmentID=e.ShipmentID
        WHERE e.EventStatus NOT IN ('CREATED','COLLECTED') AND NOT EXISTS (SELECT 1 FROM dbo.ShipmentEvent c WHERE c.ShipmentID=e.ShipmentID AND c.EventStatus='COLLECTED' AND c.EventNo<e.EventNo))
        THROW 50108, 'R08: Transit and delivery events require earlier collection.', 1;
    IF EXISTS (SELECT 1 FROM dbo.ShipmentEvent e JOIN @affected a ON a.ShipmentID=e.ShipmentID
        JOIN dbo.Shipment s ON s.ShipmentID=e.ShipmentID JOIN dbo.SalesOrder o ON o.OrderID=s.OrderID
        WHERE e.EventStatus='COLLECTED' AND o.PaymentMode='PREPAID_ONLINE' AND NOT EXISTS
        (SELECT 1 FROM dbo.PaymentAttempt p WHERE p.OrderID=o.OrderID AND p.Status='SUCCESS' AND p.Method<>'COD' AND p.ConfirmedAt<=e.EventTime))
        THROW 50107, 'R07: Successful prepaid payment is required before collection.', 1;
    UPDATE s SET CurrentStatus=lastEvent.EventStatus,CollectedAt=m.CollectedAt,DeliveredAt=m.DeliveredAt
    FROM dbo.Shipment s JOIN @affected a ON a.ShipmentID=s.ShipmentID
    CROSS APPLY (SELECT TOP (1) e.EventStatus FROM dbo.ShipmentEvent e WHERE e.ShipmentID=s.ShipmentID ORDER BY e.EventNo DESC) lastEvent
    CROSS APPLY (SELECT MIN(CASE WHEN e.EventStatus='COLLECTED' THEN e.EventTime END) AS CollectedAt,
                        MIN(CASE WHEN e.EventStatus='DELIVERED' THEN e.EventTime END) AS DeliveredAt
                 FROM dbo.ShipmentEvent e WHERE e.ShipmentID=s.ShipmentID) m;
END;
GO

-- ===== sql/03_triggers/05_after_sales.sql =====
CREATE TRIGGER dbo.trg_ReviewEligibility ON dbo.Review
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.SalesOrder o ON o.OrderID=i.OrderID LEFT JOIN dbo.Shipment s ON s.OrderID=o.OrderID
        WHERE i.BuyerAccountID<>o.BuyerAccountID OR s.DeliveredAt IS NULL OR s.DeliveredAt>i.CreatedAt OR NOT EXISTS
        (SELECT 1 FROM dbo.OrderItem oi JOIN dbo.ProductVariant v ON v.VariantID=oi.VariantID WHERE oi.OrderID=i.OrderID AND v.ProductID=i.ProductID))
        THROW 50109, 'R09: Review requires the actual buyer, purchased product and completed delivery.', 1;
END;
GO

CREATE TRIGGER dbo.trg_ReturnItem_Validate ON dbo.ReturnItem
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.ReturnRequest r ON r.ReturnID=i.ReturnID WHERE r.OrderID<>i.OrderID)
        THROW 50112, 'R12: Return line must belong to the request order.', 1;
    IF EXISTS (SELECT 1 FROM (SELECT OrderID,[LineNo] FROM inserted UNION SELECT OrderID,[LineNo] FROM deleted) a
        JOIN dbo.OrderItem oi ON oi.OrderID=a.OrderID AND oi.[LineNo]=a.[LineNo]
        JOIN dbo.ReturnItem ri ON ri.OrderID=a.OrderID AND ri.[LineNo]=a.[LineNo]
        GROUP BY oi.OrderID,oi.[LineNo],oi.Quantity HAVING SUM(CONVERT(BIGINT,ri.ApprovedQty))>oi.Quantity)
        THROW 50110, 'R10: Cumulative approved returns exceed the purchased quantity.', 1;
END;
GO

CREATE TRIGGER dbo.trg_ReturnRequestOrderGuard ON dbo.ReturnRequest
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.ReturnID=i.ReturnID WHERE i.OrderID<>d.OrderID)
        THROW 50112, 'R12: Return request order cannot be changed.', 1;
END;
GO

-- ===== sql/04_procedures/00_write_lock.sql =====
CREATE PROCEDURE dbo.usp_AcquireWriteLock

AS
BEGIN
    SET NOCOUNT ON;
IF @@TRANCOUNT=0 THROW 50200, 'A write transaction is required.', 1;
    DECLARE @rc INT;
    EXEC @rc=sys.sp_getapplock @Resource=N'ShopeeDB.Write', @LockMode='Exclusive', @LockOwner='Transaction', @LockTimeout=10000, @DbPrincipal='public';
    IF @rc<0 THROW 50200, 'Could not acquire the shared database write lock.', 1;
END;
GO

-- ===== sql/04_procedures/01_accounts.sql =====
CREATE PROCEDURE dbo.usp_CreateAccount
@Username NVARCHAR(80), @Phone VARCHAR(16), @PasswordHash NVARCHAR(255), @CreatedAt DATETIME2(3),
@AccountID INT OUTPUT, @Email NVARCHAR(254)=NULL, @IsAdmin BIT=0
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        INSERT dbo.Account(Username,Email,Phone,PasswordHash,AccountStatus,IsAdmin,CreatedAt)
        VALUES(@Username,@Email,@Phone,@PasswordHash,'ACTIVE',@IsAdmin,@CreatedAt);
        SET @AccountID=CONVERT(INT,SCOPE_IDENTITY());
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_CreateBuyerWithCart
@AccountID INT, @NotifyPreference VARCHAR(24), @ActivatedAt DATETIME2(3), @CartID INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        INSERT dbo.BuyerProfile(AccountID,NotifyPreference,BuyingStatus,ActivatedAt) VALUES(@AccountID,@NotifyPreference,'ACTIVE',@ActivatedAt);
        INSERT dbo.Cart(BuyerAccountID,CreatedAt,UpdatedAt) VALUES(@AccountID,@ActivatedAt,@ActivatedAt);
        SET @CartID=CONVERT(INT,SCOPE_IDENTITY());
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_CreateSellerProfile
@AccountID INT, @SellerType VARCHAR(16), @ActivatedAt DATETIME2(3), @BusinessRegNo NVARCHAR(80)=NULL, @VerificationStatus VARCHAR(16)='PENDING'
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        INSERT dbo.SellerProfile(AccountID,VerificationStatus,BusinessRegNo,SellerType,ActivatedAt)
        VALUES(@AccountID,@VerificationStatus,@BusinessRegNo,@SellerType,@ActivatedAt);
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_SetAccountStatus
@AccountID INT, @AccountStatus VARCHAR(16), @BuyingStatus VARCHAR(16)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        UPDATE dbo.Account SET AccountStatus=@AccountStatus WHERE AccountID=@AccountID;
        IF @@ROWCOUNT=0 THROW 50201, 'Account not found.', 1;
        IF @BuyingStatus IS NOT NULL
        BEGIN
            UPDATE dbo.BuyerProfile SET BuyingStatus=@BuyingStatus WHERE AccountID=@AccountID;
            IF @@ROWCOUNT=0 THROW 50201, 'Buyer profile not found.', 1;
        END;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_SaveAddress
@AccountID INT, @ReceiverName NVARCHAR(120), @ReceiverPhone VARCHAR(16), @StreetDetail NVARCHAR(250),
@Ward NVARCHAR(120), @Province NVARCHAR(120), @IsDefault BIT, @AddressID INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        IF @AddressID IS NOT NULL AND NOT EXISTS(SELECT 1 FROM dbo.Address WHERE AddressID=@AddressID AND AccountID=@AccountID)
            THROW 50102, 'R02: Address does not belong to the account.', 1;
        IF @IsDefault=1 UPDATE dbo.Address SET IsDefault=0 WHERE AccountID=@AccountID AND IsDefault=1;
        IF @AddressID IS NULL
        BEGIN
            INSERT dbo.Address(AccountID,ReceiverName,ReceiverPhone,StreetDetail,Ward,Province,IsDefault)
            VALUES(@AccountID,@ReceiverName,@ReceiverPhone,@StreetDetail,@Ward,@Province,@IsDefault);
            SET @AddressID=CONVERT(INT,SCOPE_IDENTITY());
        END
        ELSE UPDATE dbo.Address SET ReceiverName=@ReceiverName,ReceiverPhone=@ReceiverPhone,StreetDetail=@StreetDetail,Ward=@Ward,Province=@Province,IsDefault=@IsDefault WHERE AddressID=@AddressID;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_DeleteAddress
@AccountID INT, @AddressID INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        DELETE dbo.Address WHERE AccountID=@AccountID AND AddressID=@AddressID;
        IF @@ROWCOUNT=0 THROW 50102, 'R02: Address does not belong to the account.', 1;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- ===== sql/04_procedures/02_catalogue.sql =====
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

-- ===== sql/04_procedures/03_voucher.sql =====
CREATE PROCEDURE dbo.usp_SaveVoucher
@ShopID INT, @Code NVARCHAR(60), @DiscountType VARCHAR(8), @DiscountValue DECIMAL(19,4),
@MinSpend DECIMAL(19,0), @MaxDiscount DECIMAL(19,0), @StartAt DATETIME2(3), @EndAt DATETIME2(3), @UsageLimit INT, @VoucherID INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        IF @VoucherID IS NULL
        BEGIN
            INSERT dbo.ShopVoucher(ShopID,Code,DiscountType,DiscountValue,MinSpend,MaxDiscount,StartAt,EndAt,UsageLimit)
            VALUES(@ShopID,@Code,@DiscountType,@DiscountValue,@MinSpend,@MaxDiscount,@StartAt,@EndAt,@UsageLimit);
            SET @VoucherID=CONVERT(INT,SCOPE_IDENTITY());
        END
        ELSE
        BEGIN
            IF NOT EXISTS(SELECT 1 FROM dbo.ShopVoucher WHERE VoucherID=@VoucherID AND ShopID=@ShopID) THROW 50111, 'R11: Voucher does not belong to the shop.', 1;
            IF @UsageLimit<(SELECT COUNT_BIG(*) FROM dbo.SalesOrder WHERE VoucherID=@VoucherID AND OrderStatus IN ('CREATED','CONFIRMED','PROCESSING','SHIPPED','DELIVERED'))
                THROW 50111, 'R11: Usage limit cannot be lower than existing counted orders.', 1;
            UPDATE dbo.ShopVoucher SET Code=@Code,DiscountType=@DiscountType,DiscountValue=@DiscountValue,MinSpend=@MinSpend,MaxDiscount=@MaxDiscount,StartAt=@StartAt,EndAt=@EndAt,UsageLimit=@UsageLimit WHERE VoucherID=@VoucherID;
        END;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_ValidateVoucherForOrder
@VoucherID INT, @ShopID INT, @CreatedAt DATETIME2(3), @ItemSubtotal DECIMAL(19,0), @Discount DECIMAL(19,0) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
IF @@TRANCOUNT=0 OR APPLOCK_MODE('public','ShopeeDB.Write','Transaction')<>'Exclusive'
        THROW 50200, 'Voucher validation requires the shared write lock.', 1;
    SET @Discount=0;
    IF @VoucherID IS NULL RETURN;
    DECLARE @Type VARCHAR(8), @Value DECIMAL(19,4), @Cap DECIMAL(19,0), @Limit INT;
    SELECT @Type=DiscountType,@Value=DiscountValue,@Cap=MaxDiscount,@Limit=UsageLimit FROM dbo.ShopVoucher
    WHERE VoucherID=@VoucherID AND ShopID=@ShopID AND @CreatedAt>=StartAt AND @CreatedAt<EndAt AND @ItemSubtotal>=MinSpend;
    IF @Type IS NULL THROW 50111, 'R11: Voucher shop, period or minimum spend is not eligible.', 1;
    IF (SELECT COUNT_BIG(*) FROM dbo.SalesOrder WHERE VoucherID=@VoucherID AND OrderStatus IN ('CREATED','CONFIRMED','PROCESSING','SHIPPED','DELIVERED'))>=@Limit
        THROW 50111, 'R11: Voucher usage limit reached.', 1;
    DECLARE @raw DECIMAL(38,4);
    SET @raw=CASE WHEN @Type='FIXED' THEN @Value ELSE ROUND(@ItemSubtotal*(CAST(CASE WHEN @Type='PERCENT' THEN @Value ELSE 0 END AS DECIMAL(9,4))/CAST(100 AS DECIMAL(5,0))),0) END;
    SET @Discount=CAST(CASE WHEN @raw>@Cap AND @Cap<=@ItemSubtotal THEN @Cap WHEN @raw>@ItemSubtotal THEN @ItemSubtotal ELSE @raw END AS DECIMAL(19,0));
END;
GO

-- ===== sql/04_procedures/04_purchasing.sql =====
-- TV3 | Purchasing write procedures (Task 1.1 support): cart, checkout, order lifecycle.
-- Protocol shared by every write routine: SET XACT_ABORT ON, one transaction, the shared
-- application lock (dbo.usp_AcquireWriteLock) before any business read, THROW with a specific
-- error number/message, and ROLLBACK of the whole transaction on failure.
-- TV3 input-validation codes: 50130 payment mode, 50131 delivery group, 50132 timestamp,
-- 50133 cart quantity/variant, 50134 order status input.

-- Add, change or remove one cart line. Quantity 0 removes the line. A cart never reserves stock (R04).
CREATE PROCEDURE dbo.usp_SetCartItem
@BuyerAccountID INT, @VariantID INT, @Quantity INT, @UpdatedAt DATETIME2(3)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        DECLARE @CartID INT, @CartCreatedAt DATETIME2(3);
        SELECT @CartID=CartID,@CartCreatedAt=CreatedAt FROM dbo.Cart WHERE BuyerAccountID=@BuyerAccountID;
        IF @CartID IS NULL THROW 50201, 'Buyer cart not found.', 1;
        IF @Quantity IS NULL OR @Quantity<0 THROW 50202, 'Cart quantity must be zero or positive.', 1;
        IF @VariantID IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.ProductVariant WHERE VariantID=@VariantID)
            THROW 50133, 'Variant not found; a cart line must reference an existing SKU.', 1;
        IF @UpdatedAt IS NULL OR @UpdatedAt<@CartCreatedAt
            THROW 50132, 'Cart update time is required and cannot be earlier than the cart creation time.', 1;
        IF @Quantity=0 DELETE dbo.CartItem WHERE CartID=@CartID AND VariantID=@VariantID;
        ELSE
        BEGIN
            UPDATE dbo.CartItem SET Quantity=@Quantity WHERE CartID=@CartID AND VariantID=@VariantID;
            IF @@ROWCOUNT=0 INSERT dbo.CartItem(CartID,VariantID,Quantity) VALUES(@CartID,@VariantID,@Quantity);
        END;
        UPDATE dbo.Cart SET UpdatedAt=CASE WHEN UpdatedAt>@UpdatedAt THEN UpdatedAt ELSE @UpdatedAt END WHERE CartID=@CartID;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- Checkout for ONE shop / delivery group. Creates SalesOrder + all OrderItem rows atomically,
-- freezes snapshots (R02, R06), applies the voucher (R11), reserves stock (R04).
-- @RemoveFromCart=1 also deletes the purchased variants from the buyer's cart in the same transaction.
CREATE PROCEDURE dbo.usp_PlaceOrder
@BuyerAccountID INT, @ShopID INT, @DeliveryGroupCode NVARCHAR(80), @PaymentMode VARCHAR(16),
@CreatedAt DATETIME2(3), @ShippingFee DECIMAL(19,0), @Lines dbo.OrderLineInput READONLY, @OrderID INT OUTPUT,
@VoucherID INT=NULL, @AddressID INT=NULL, @RecipientName NVARCHAR(120)=NULL, @RecipientPhone VARCHAR(16)=NULL,
@Street NVARCHAR(250)=NULL, @Ward NVARCHAR(120)=NULL, @Province NVARCHAR(120)=NULL, @RemoveFromCart BIT=0
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        SET @OrderID=NULL;
        -- 1. Plain input validation (no table access needed).
        IF @PaymentMode IS NULL OR @PaymentMode NOT IN ('PREPAID_ONLINE','COD')
            THROW 50130, 'Payment mode must be PREPAID_ONLINE or COD.', 1;
        IF @DeliveryGroupCode IS NULL OR LEN(LTRIM(RTRIM(@DeliveryGroupCode)))=0
            THROW 50131, 'Delivery group code is required.', 1;
        IF @CreatedAt IS NULL THROW 50132, 'Order creation time is required.', 1;
        -- 2. R01 buyer/shop eligibility and R13 carrier readiness.
        IF NOT EXISTS (SELECT 1 FROM dbo.Account a JOIN dbo.BuyerProfile b ON b.AccountID=a.AccountID
                       WHERE a.AccountID=@BuyerAccountID AND a.AccountStatus='ACTIVE' AND b.BuyingStatus='ACTIVE')
            THROW 50101, 'R01: Buyer account and buying profile must both be active.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.Shop WHERE ShopID=@ShopID AND ShopStatus='ACTIVE')
            THROW 50101, 'R01: Only active shops accept new orders.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.ShopCarrier sc JOIN dbo.Carrier c ON c.CarrierID=sc.CarrierID WHERE sc.ShopID=@ShopID AND sc.IsEnabled=1 AND c.Status='ACTIVE')
            THROW 50113, 'R13: Shop must have an enabled active carrier.', 1;
        IF @PaymentMode='COD' AND NOT EXISTS (SELECT 1 FROM dbo.ShopCarrier sc JOIN dbo.Carrier c ON c.CarrierID=sc.CarrierID
                                               WHERE sc.ShopID=@ShopID AND sc.IsEnabled=1 AND c.Status='ACTIVE' AND c.SupportsCOD=1)
            THROW 50113, 'R13: A COD order needs an enabled active carrier that supports cash on delivery.', 1;
        -- 3. Lines: at least one, all purchasable in this shop (R05), enough available stock (R04).
        IF NOT EXISTS (SELECT 1 FROM @Lines) THROW 50117, 'R17: An order must contain at least one line.', 1;
        IF EXISTS (SELECT 1 FROM @Lines l LEFT JOIN dbo.ProductVariant v ON v.VariantID=l.VariantID LEFT JOIN dbo.Product p ON p.ProductID=v.ProductID
            WHERE v.VariantID IS NULL OR p.ShopID<>@ShopID OR p.ListingStatus<>'ACTIVE')
            THROW 50105, 'R05: All order lines must be active listings in the selected shop.', 1;
        DECLARE @ShortVariant INT, @Available INT, @Wanted INT, @Msg NVARCHAR(400);
        SELECT TOP (1) @ShortVariant=v.VariantID, @Available=v.PhysicalStock-v.ReservedStock, @Wanted=l.Quantity
        FROM @Lines l JOIN dbo.ProductVariant v ON v.VariantID=l.VariantID
        WHERE l.Quantity>v.PhysicalStock-v.ReservedStock ORDER BY v.VariantID;
        IF @ShortVariant IS NOT NULL
        BEGIN
            SET @Msg=CONCAT(N'R04: Insufficient available stock for VariantID ', @ShortVariant, N' (available ', @Available, N', requested ', @Wanted, N').');
            THROW 50104, @Msg, 1;
        END;
        -- 4. Delivery details (R02): saved address of the buyer, or complete directly entered details.
        IF @AddressID IS NOT NULL
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.Address WHERE AddressID=@AddressID AND AccountID=@BuyerAccountID)
                THROW 50102, 'R02: Saved address must belong to the buyer.', 1;
            SELECT @RecipientName=ReceiverName,@RecipientPhone=ReceiverPhone,@Street=StreetDetail,@Ward=Ward,@Province=Province
            FROM dbo.Address WHERE AddressID=@AddressID;
        END;
        IF LEN(LTRIM(RTRIM(ISNULL(@RecipientName,N''))))=0 OR LEN(LTRIM(RTRIM(ISNULL(@Street,N''))))=0
           OR LEN(LTRIM(RTRIM(ISNULL(@Ward,N''))))=0 OR LEN(LTRIM(RTRIM(ISNULL(@Province,N''))))=0 OR @RecipientPhone IS NULL
            THROW 50102, 'R02: Complete delivery details are required (recipient, phone, street, ward, province).', 1;
        IF LEN(@RecipientPhone) NOT BETWEEN 8 AND 16
           OR (CASE WHEN LEFT(@RecipientPhone,1)='+' THEN SUBSTRING(@RecipientPhone,2,16) ELSE @RecipientPhone END) COLLATE Latin1_General_100_BIN2 LIKE '%[^0-9]%'
           OR LEN(REPLACE(@RecipientPhone,'+','')) NOT BETWEEN 8 AND 15
            THROW 50102, 'R02: Recipient phone must contain 8-15 digits, optionally starting with +.', 1;
        -- 5. Money (R11, R17): subtotal from current prices, voucher discount, payable within DECIMAL(19,0).
        IF @ShippingFee IS NULL OR @ShippingFee<0 THROW 50117, 'R17: Invalid shipping fee or discount.', 1;
        DECLARE @Subtotal38 DECIMAL(38,0), @Subtotal DECIMAL(19,0), @Discount DECIMAL(19,0);
        SELECT @Subtotal38=SUM(CAST(l.Quantity AS DECIMAL(38,0))*v.Price) FROM @Lines l JOIN dbo.ProductVariant v ON v.VariantID=l.VariantID;
        IF @Subtotal38+@ShippingFee>9999999999999999999
            THROW 50117, 'R17: Order amount exceeds the supported money range DECIMAL(19,0).', 1;
        SET @Subtotal=CONVERT(DECIMAL(19,0),@Subtotal38);
        EXEC dbo.usp_ValidateVoucherForOrder @VoucherID,@ShopID,@CreatedAt,@Subtotal,@Discount OUTPUT;
        IF @Discount IS NULL OR @Discount<0 OR @Discount>@Subtotal
            THROW 50117, 'R17: Invalid shipping fee or discount.', 1;
        -- 6. Write header, lines and reservations in one transaction.
        INSERT dbo.SalesOrder(BuyerAccountID,ShopID,VoucherID,CreatedAt,OrderStatus,DeliveryGroupCode,PaymentMode,
            RecipientNameSnapshot,RecipientPhoneSnapshot,StreetSnapshot,WardSnapshot,ProvinceSnapshot,ShippingFeeSnapshot,ShopVoucherDiscountSnapshot)
        VALUES(@BuyerAccountID,@ShopID,@VoucherID,@CreatedAt,'CREATED',@DeliveryGroupCode,@PaymentMode,@RecipientName,@RecipientPhone,@Street,@Ward,@Province,@ShippingFee,@Discount);
        SET @OrderID=CONVERT(INT,SCOPE_IDENTITY());
        INSERT dbo.OrderItem(OrderID,[LineNo],VariantID,Quantity,ProductNameSnapshot,VariantLabelSnapshot,UnitPriceSnapshot)
        SELECT @OrderID,CONVERT(INT,ROW_NUMBER() OVER(ORDER BY l.VariantID)),l.VariantID,l.Quantity,p.Title,v.VariantLabel,v.Price
        FROM @Lines l JOIN dbo.ProductVariant v ON v.VariantID=l.VariantID JOIN dbo.Product p ON p.ProductID=v.ProductID;
        UPDATE v SET ReservedStock=v.ReservedStock+l.Quantity FROM dbo.ProductVariant v JOIN @Lines l ON l.VariantID=v.VariantID;
        IF @RemoveFromCart=1
        BEGIN
            DELETE ci FROM dbo.CartItem ci JOIN dbo.Cart c ON c.CartID=ci.CartID JOIN @Lines l ON l.VariantID=ci.VariantID
            WHERE c.BuyerAccountID=@BuyerAccountID;
            IF @@ROWCOUNT>0
                UPDATE dbo.Cart SET UpdatedAt=CASE WHEN UpdatedAt>@CreatedAt THEN UpdatedAt ELSE @CreatedAt END WHERE BuyerAccountID=@BuyerAccountID;
        END;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        SET @OrderID=NULL;
        THROW;
    END CATCH;
END;
GO

-- Order lifecycle (A1 section 4): CREATED -> CONFIRMED -> PROCESSING -> SHIPPED -> DELIVERED;
-- any pre-handover state -> CANCELLED / EXPIRED. Stock: SHIPPED consumes the reservation
-- (Physical and Reserved both decrease); CANCELLED/EXPIRED only release Reserved.
-- Voucher usage is derived from OrderStatus, so closing an order releases the use automatically.
CREATE PROCEDURE dbo.usp_TransitionOrder
@OrderID INT, @NewStatus VARCHAR(16)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        IF @NewStatus IS NULL OR @NewStatus NOT IN ('CREATED','CONFIRMED','PROCESSING','SHIPPED','DELIVERED','CANCELLED','EXPIRED')
            THROW 50134, 'Target order status must be CONFIRMED, PROCESSING, SHIPPED, DELIVERED, CANCELLED or EXPIRED.', 1;
        DECLARE @Old VARCHAR(16), @Mode VARCHAR(16), @Msg NVARCHAR(400);
        SELECT @Old=OrderStatus,@Mode=PaymentMode FROM dbo.SalesOrder WHERE OrderID=@OrderID;
        IF @Old IS NULL THROW 50201, 'Order not found.', 1;
        IF NOT ((@Old='CREATED' AND @NewStatus='CONFIRMED') OR (@Old='CONFIRMED' AND @NewStatus='PROCESSING')
         OR (@Old IN ('CREATED','CONFIRMED','PROCESSING') AND @NewStatus IN ('SHIPPED','CANCELLED','EXPIRED')) OR (@Old='SHIPPED' AND @NewStatus='DELIVERED'))
        BEGIN
            SET @Msg=CONCAT(N'Order status transition ', @Old, N' -> ', @NewStatus, N' is not allowed.');
            THROW 50104, @Msg, 1;
        END;
        IF @NewStatus IN ('CANCELLED','EXPIRED')
        BEGIN
            IF EXISTS (SELECT 1 FROM dbo.PaymentAttempt WHERE OrderID=@OrderID AND Status='SUCCESS')
                THROW 50104, 'Paid order cancellation/expiry is blocked because refunds are outside the current scope.', 1;
            IF @NewStatus='EXPIRED' AND @Mode<>'PREPAID_ONLINE' THROW 50104, 'Only unpaid online orders can expire.', 1;
            IF EXISTS (SELECT 1 FROM dbo.Shipment WHERE OrderID=@OrderID AND CollectedAt IS NOT NULL) THROW 50104, 'Collected orders cannot be cancelled or expired.', 1;
        END;
        IF @NewStatus='SHIPPED' AND NOT EXISTS (SELECT 1 FROM dbo.Shipment WHERE OrderID=@OrderID AND CollectedAt IS NOT NULL)
            THROW 50108, 'R08: SHIPPED requires confirmed collection.', 1;
        IF @NewStatus='DELIVERED' AND NOT EXISTS (SELECT 1 FROM dbo.Shipment WHERE OrderID=@OrderID AND DeliveredAt IS NOT NULL)
            THROW 50108, 'R08: DELIVERED requires confirmed delivery.', 1;
        IF @NewStatus IN ('SHIPPED','CANCELLED','EXPIRED')
        BEGIN
            ;WITH qty AS (SELECT VariantID,SUM(CONVERT(BIGINT,Quantity)) AS Q FROM dbo.OrderItem WHERE OrderID=@OrderID GROUP BY VariantID)
            UPDATE v SET ReservedStock=v.ReservedStock-q.Q,PhysicalStock=v.PhysicalStock-CASE WHEN @NewStatus='SHIPPED' THEN q.Q ELSE 0 END
            FROM dbo.ProductVariant v JOIN qty q ON q.VariantID=v.VariantID;
        END;
        UPDATE dbo.SalesOrder SET OrderStatus=@NewStatus WHERE OrderID=@OrderID;
        IF @NewStatus IN ('CANCELLED','EXPIRED')
            UPDATE dbo.PaymentAttempt SET Status=CASE WHEN @NewStatus='EXPIRED' THEN 'EXPIRED' ELSE 'FAILED' END,FailureReason=N'Order closed before handover.'
            WHERE OrderID=@OrderID AND Status='PENDING';
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- ===== sql/04_procedures/05_payment_delivery.sql =====
CREATE PROCEDURE dbo.usp_CreateCarrier
@CarrierName NVARCHAR(120), @HotlinePhone VARCHAR(16), @TrackingURL NVARCHAR(400), @SupportsCOD BIT, @CarrierID INT OUTPUT, @Status VARCHAR(16)='ACTIVE'
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        INSERT dbo.Carrier(CarrierName,HotlinePhone,TrackingURL,SupportsCOD,Status) VALUES(@CarrierName,@HotlinePhone,@TrackingURL,@SupportsCOD,@Status);
        SET @CarrierID=CONVERT(INT,SCOPE_IDENTITY());
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_SetCarrierConfig
@CarrierID INT, @ChangedAt DATETIME2(3), @ShopID INT=NULL, @IsEnabled BIT=NULL, @CarrierStatus VARCHAR(16)=NULL, @SupportsCOD BIT=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        IF NOT EXISTS(SELECT 1 FROM dbo.Carrier WHERE CarrierID=@CarrierID) THROW 50201, 'Carrier not found.', 1;
        IF (@ShopID IS NULL AND @IsEnabled IS NOT NULL) OR (@ShopID IS NOT NULL AND @IsEnabled IS NULL)
            THROW 50113, 'R13: Shop ID and enabled flag must be supplied together.', 1;
        UPDATE dbo.Carrier SET Status=COALESCE(@CarrierStatus,Status),SupportsCOD=COALESCE(@SupportsCOD,SupportsCOD) WHERE CarrierID=@CarrierID;
        IF @ShopID IS NOT NULL
        BEGIN
            UPDATE dbo.ShopCarrier SET IsEnabled=@IsEnabled,EnabledAt=CASE WHEN IsEnabled=0 AND @IsEnabled=1 THEN @ChangedAt ELSE EnabledAt END WHERE ShopID=@ShopID AND CarrierID=@CarrierID;
            IF @@ROWCOUNT=0 INSERT dbo.ShopCarrier(ShopID,CarrierID,EnabledAt,IsEnabled) VALUES(@ShopID,@CarrierID,@ChangedAt,@IsEnabled);
        END;
        IF EXISTS (SELECT 1 FROM dbo.Shop s WHERE s.ShopStatus='ACTIVE' AND NOT EXISTS
            (SELECT 1 FROM dbo.ShopCarrier sc JOIN dbo.Carrier c ON c.CarrierID=sc.CarrierID WHERE sc.ShopID=s.ShopID AND sc.IsEnabled=1 AND c.Status='ACTIVE'))
            THROW 50113, 'R13: Cannot remove the last enabled active carrier of an active shop.', 1;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_CreatePaymentAttempt
@OrderID INT, @Method VARCHAR(20), @CreatedAt DATETIME2(3), @PaymentID INT OUTPUT, @ExpiresAt DATETIME2(3)=NULL, @GatewayRef NVARCHAR(120)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        DECLARE @Amount DECIMAL(19,0);
        SELECT @Amount=AmountPayable FROM dbo.v_OrderFinancials WHERE OrderID=@OrderID;
        IF @Amount IS NULL THROW 50201, 'Order not found.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.OrderItem WHERE OrderID=@OrderID) THROW 50117, 'Order has no lines.', 1;
        INSERT dbo.PaymentAttempt(OrderID,Method,Amount,Status,CreatedAt,ExpiresAt,ConfirmedAt,GatewayRef,FailureReason)
        VALUES(@OrderID,@Method,@Amount,'PENDING',@CreatedAt,@ExpiresAt,NULL,@GatewayRef,NULL);
        SET @PaymentID=CONVERT(INT,SCOPE_IDENTITY());
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_SetPaymentStatus
@PaymentID INT, @Status VARCHAR(16), @ConfirmedAt DATETIME2(3)=NULL, @CashCollected BIT=0,
@GatewayRef NVARCHAR(120)=NULL, @FailureReason NVARCHAR(250)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        DECLARE @Method VARCHAR(20), @Old VARCHAR(16);
        SELECT @Method=Method,@Old=Status FROM dbo.PaymentAttempt WHERE PaymentID=@PaymentID;
        IF @Old IS NULL THROW 50201, 'Payment attempt not found.', 1;
        IF @Old<>'PENDING' OR @Status IS NULL OR @Status NOT IN ('SUCCESS','FAILED','EXPIRED')
            THROW 50114, 'R14: Only pending attempts may become successful, failed or expired.', 1;
        IF @Status='SUCCESS' AND @Method='COD' AND ISNULL(@CashCollected,0)<>1
            THROW 50107, 'R07: COD success requires carrier-confirmed cash collection.', 1;
        UPDATE dbo.PaymentAttempt SET Status=@Status,ConfirmedAt=@ConfirmedAt,GatewayRef=COALESCE(@GatewayRef,GatewayRef),FailureReason=@FailureReason WHERE PaymentID=@PaymentID;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_CreateShipment
@OrderID INT, @CarrierID INT, @TrackingNo NVARCHAR(100), @CarrierFee DECIMAL(19,0), @WeightGrams INT,
@ShipByDate DATE, @CreatedAt DATETIME2(3), @ShipmentID INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        IF NOT EXISTS (SELECT 1 FROM dbo.SalesOrder o JOIN dbo.ShopCarrier sc ON sc.ShopID=o.ShopID AND sc.CarrierID=@CarrierID
            JOIN dbo.Carrier c ON c.CarrierID=sc.CarrierID WHERE o.OrderID=@OrderID AND o.OrderStatus IN ('CREATED','CONFIRMED','PROCESSING')
            AND @CreatedAt>=o.CreatedAt AND sc.IsEnabled=1 AND sc.EnabledAt<=@CreatedAt AND c.Status='ACTIVE' AND (o.PaymentMode<>'COD' OR c.SupportsCOD=1))
            THROW 50113, 'R13: Shipment requires an eligible order and an enabled active carrier supporting its payment mode.', 1;
        INSERT dbo.Shipment(OrderID,CarrierID,TrackingNo,CarrierFee,WeightGrams,ShipByDate,CreatedAt,CollectedAt,DeliveredAt)
        VALUES(@OrderID,@CarrierID,@TrackingNo,@CarrierFee,@WeightGrams,@ShipByDate,@CreatedAt,NULL,NULL);
        SET @ShipmentID=CONVERT(INT,SCOPE_IDENTITY());
        INSERT dbo.ShipmentEvent(ShipmentID,EventNo,EventTime,EventStatus,Location,Note) VALUES(@ShipmentID,1,@CreatedAt,'CREATED',NULL,NULL);
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_AppendShipmentEvent
@ShipmentID INT, @EventTime DATETIME2(3), @EventStatus VARCHAR(20), @Location NVARCHAR(200)=NULL, @Note NVARCHAR(500)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        DECLARE @OrderID INT,@EventNo INT,@OrderStatus VARCHAR(16);
        SELECT @OrderID=s.OrderID,@OrderStatus=o.OrderStatus FROM dbo.Shipment s JOIN dbo.SalesOrder o ON o.OrderID=s.OrderID WHERE s.ShipmentID=@ShipmentID;
        IF @OrderID IS NULL THROW 50201, 'Shipment not found.', 1;
        IF @OrderStatus IN ('CANCELLED','EXPIRED','DELIVERED') OR @EventStatus='CREATED'
            THROW 50108, 'R08: Cannot append events to a closed shipment or repeat CREATED.', 1;
        SELECT @EventNo=MAX(EventNo)+1 FROM dbo.ShipmentEvent WHERE ShipmentID=@ShipmentID;
        INSERT dbo.ShipmentEvent(ShipmentID,EventNo,EventTime,EventStatus,Location,Note) VALUES(@ShipmentID,@EventNo,@EventTime,@EventStatus,@Location,@Note);
        IF @EventStatus='COLLECTED' EXEC dbo.usp_TransitionOrder @OrderID,'SHIPPED';
        IF @EventStatus='DELIVERED' EXEC dbo.usp_TransitionOrder @OrderID,'DELIVERED';
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_CorrectShipmentEvent
@ShipmentID INT, @EventNo INT, @Delete BIT=0, @EventTime DATETIME2(3)=NULL, @EventStatus VARCHAR(20)=NULL,
@Location NVARCHAR(200)=NULL, @Note NVARCHAR(500)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        IF @Delete=1 DELETE dbo.ShipmentEvent WHERE ShipmentID=@ShipmentID AND EventNo=@EventNo;
        ELSE UPDATE dbo.ShipmentEvent SET EventTime=@EventTime,EventStatus=@EventStatus,Location=@Location,Note=@Note WHERE ShipmentID=@ShipmentID AND EventNo=@EventNo;
        IF @@ROWCOUNT=0 THROW 50201, 'Shipment event not found.', 1;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- ===== sql/04_procedures/06_after_sales.sql =====
CREATE PROCEDURE dbo.usp_CreateReview
@BuyerAccountID INT, @OrderID INT, @ProductID INT, @Rating INT, @CreatedAt DATETIME2(3), @ReviewID INT OUTPUT, @Comment NVARCHAR(2000)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        INSERT dbo.Review(OrderID,ProductID,BuyerAccountID,Rating,Comment,CreatedAt) VALUES(@OrderID,@ProductID,@BuyerAccountID,@Rating,@Comment,@CreatedAt);
        SET @ReviewID=CONVERT(INT,SCOPE_IDENTITY());
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_CreateReturnRequest
@BuyerAccountID INT, @OrderID INT, @Reason NVARCHAR(500), @RequestedAt DATETIME2(3), @Lines dbo.ReturnLineInput READONLY, @ReturnID INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        IF NOT EXISTS (SELECT 1 FROM dbo.SalesOrder WHERE OrderID=@OrderID AND BuyerAccountID=@BuyerAccountID AND CreatedAt<=@RequestedAt)
            THROW 50112, 'R12: Only the original buyer may request a return for this order.', 1;
        IF NOT EXISTS(SELECT 1 FROM @Lines) THROW 50112, 'R12: Return request must contain at least one line.', 1;
        IF EXISTS (SELECT 1 FROM @Lines l LEFT JOIN dbo.OrderItem oi ON oi.OrderID=@OrderID AND oi.[LineNo]=l.[LineNo] WHERE oi.OrderID IS NULL)
            THROW 50112, 'R12: Return request references a missing original order line.', 1;
        INSERT dbo.ReturnRequest(OrderID,Reason,Status,RequestedAt,RefundAmount) VALUES(@OrderID,@Reason,'REQUESTED',@RequestedAt,0);
        SET @ReturnID=CONVERT(INT,SCOPE_IDENTITY());
        INSERT dbo.ReturnItem(ReturnID,OrderID,[LineNo],RequestedQty,ApprovedQty) SELECT @ReturnID,@OrderID,[LineNo],RequestedQty,0 FROM @Lines;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_ApproveReturn
@ShopID INT, @ReturnID INT, @Status VARCHAR(16), @RefundAmount DECIMAL(19,0), @Approvals dbo.ReturnApprovalInput READONLY
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        DECLARE @OldStatus VARCHAR(16);
        SELECT @OldStatus=r.Status FROM dbo.ReturnRequest r JOIN dbo.SalesOrder o ON o.OrderID=r.OrderID WHERE r.ReturnID=@ReturnID AND o.ShopID=@ShopID;
        IF @OldStatus IS NULL THROW 50112, 'R12: Return request must belong to the processing shop.', 1;
        IF @Status IS NULL OR NOT ((@OldStatus='REQUESTED' AND @Status IN ('APPROVED','REJECTED')) OR (@OldStatus='APPROVED' AND @Status IN ('APPROVED','COMPLETED')))
            THROW 50112, 'Return status transition is not allowed.', 1;
        IF EXISTS (SELECT [LineNo] FROM @Approvals EXCEPT SELECT [LineNo] FROM dbo.ReturnItem WHERE ReturnID=@ReturnID)
         OR EXISTS (SELECT [LineNo] FROM dbo.ReturnItem WHERE ReturnID=@ReturnID EXCEPT SELECT [LineNo] FROM @Approvals)
            THROW 50112, 'Approval must specify exactly the lines of the return request.', 1;
        IF @Status='REJECTED' AND EXISTS (SELECT 1 FROM @Approvals WHERE ApprovedQty<>0) THROW 50110, 'Rejected return must approve zero units.', 1;
        IF @Status IN ('APPROVED','COMPLETED') AND NOT EXISTS (SELECT 1 FROM @Approvals WHERE ApprovedQty>0) THROW 50110, 'Approved return must contain an approved quantity.', 1;
        IF @Status='COMPLETED' AND (EXISTS(SELECT 1 FROM @Approvals a JOIN dbo.ReturnItem i ON i.ReturnID=@ReturnID AND i.[LineNo]=a.[LineNo] WHERE a.ApprovedQty<>i.ApprovedQty)
            OR EXISTS (SELECT 1 FROM dbo.ReturnRequest WHERE ReturnID=@ReturnID AND RefundAmount<>@RefundAmount))
            THROW 50110, 'Completion must preserve the approved quantities and refund amount.', 1;
        UPDATE i SET ApprovedQty=a.ApprovedQty FROM dbo.ReturnItem i JOIN @Approvals a ON a.[LineNo]=i.[LineNo] WHERE i.ReturnID=@ReturnID;
        UPDATE dbo.ReturnRequest SET Status=@Status,RefundAmount=@RefundAmount WHERE ReturnID=@ReturnID;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- ===== sql/05_permissions.sql =====
CREATE ROLE shopee_writer AUTHORIZATION dbo;
GO
CREATE ROLE shopee_app AUTHORIZATION dbo;
GO
-- Never grant either role db_owner or db_datawriter. Do not combine the roles.
DENY INSERT, UPDATE, DELETE ON SCHEMA::dbo TO shopee_writer;
DENY INSERT, UPDATE, DELETE ON SCHEMA::dbo TO shopee_app;
GO
GRANT SELECT ON SCHEMA::dbo TO shopee_writer;
GRANT SELECT ON dbo.Product TO shopee_app;
GRANT SELECT ON dbo.Category TO shopee_app;
GRANT SELECT ON dbo.Shop TO shopee_app;
GO
GRANT EXECUTE, REFERENCES ON TYPE::dbo.OrderLineInput TO shopee_writer;
GRANT EXECUTE, REFERENCES ON TYPE::dbo.ProductImageInput TO shopee_writer;
GRANT EXECUTE, REFERENCES ON TYPE::dbo.ReturnLineInput TO shopee_writer;
GRANT EXECUTE, REFERENCES ON TYPE::dbo.ReturnApprovalInput TO shopee_writer;
GO
-- Explicit grants below. Helper procedures stay private; ownership chaining handles calls.
GRANT EXECUTE ON dbo.usp_CreateAccount TO shopee_writer;
GRANT EXECUTE ON dbo.usp_CreateBuyerWithCart TO shopee_writer;
GRANT EXECUTE ON dbo.usp_CreateSellerProfile TO shopee_writer;
GRANT EXECUTE ON dbo.usp_SetAccountStatus TO shopee_writer;
GRANT EXECUTE ON dbo.usp_SaveAddress TO shopee_writer;
GRANT EXECUTE ON dbo.usp_DeleteAddress TO shopee_writer;
GRANT EXECUTE ON dbo.usp_CreateShop TO shopee_writer;
GRANT EXECUTE ON dbo.usp_SetShopStatus TO shopee_writer;
GRANT EXECUTE ON dbo.usp_CreateCategory TO shopee_writer;
GRANT EXECUTE ON dbo.usp_SetCategoryParent TO shopee_writer;
GRANT EXECUTE ON dbo.usp_CreateProductBundle TO shopee_writer;
GRANT EXECUTE ON dbo.usp_ReplaceProductImages TO shopee_writer;
GRANT EXECUTE ON dbo.usp_UpdateProduct TO shopee_writer;
GRANT EXECUTE ON dbo.usp_SaveVoucher TO shopee_writer;
GRANT EXECUTE ON dbo.usp_SetCartItem TO shopee_writer;
GRANT EXECUTE ON dbo.usp_PlaceOrder TO shopee_writer;
GRANT EXECUTE ON dbo.usp_TransitionOrder TO shopee_writer;
GRANT EXECUTE ON dbo.usp_CreateCarrier TO shopee_writer;
GRANT EXECUTE ON dbo.usp_SetCarrierConfig TO shopee_writer;
GRANT EXECUTE ON dbo.usp_CreatePaymentAttempt TO shopee_writer;
GRANT EXECUTE ON dbo.usp_SetPaymentStatus TO shopee_writer;
GRANT EXECUTE ON dbo.usp_CreateShipment TO shopee_writer;
GRANT EXECUTE ON dbo.usp_AppendShipmentEvent TO shopee_writer;
GRANT EXECUTE ON dbo.usp_CorrectShipmentEvent TO shopee_writer;
GRANT EXECUTE ON dbo.usp_CreateReview TO shopee_writer;
GRANT EXECUTE ON dbo.usp_CreateReturnRequest TO shopee_writer;
GRANT EXECUTE ON dbo.usp_ApproveReturn TO shopee_writer;
GO

-- ===== O2 atomic sample dataset =====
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
-- O2 baseline: one all-or-nothing transaction, no constraints disabled.
-- Execute as the database owner (extra variants and snapshot demonstration use locked DML).
IF @@TRANCOUNT<>0 THROW 51000, 'Start O2 in a fresh session without an open transaction.', 1;
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.usp_AcquireWriteLock;
    IF EXISTS (SELECT 1 FROM dbo.[Account]) THROW 51001, 'O2 requires an empty O1 database (Account has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[BuyerProfile]) THROW 51001, 'O2 requires an empty O1 database (BuyerProfile has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[SellerProfile]) THROW 51001, 'O2 requires an empty O1 database (SellerProfile has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[Address]) THROW 51001, 'O2 requires an empty O1 database (Address has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[Shop]) THROW 51001, 'O2 requires an empty O1 database (Shop has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[Category]) THROW 51001, 'O2 requires an empty O1 database (Category has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[Product]) THROW 51001, 'O2 requires an empty O1 database (Product has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[ProductVariant]) THROW 51001, 'O2 requires an empty O1 database (ProductVariant has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[ProductImage]) THROW 51001, 'O2 requires an empty O1 database (ProductImage has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[Cart]) THROW 51001, 'O2 requires an empty O1 database (Cart has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[CartItem]) THROW 51001, 'O2 requires an empty O1 database (CartItem has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[SalesOrder]) THROW 51001, 'O2 requires an empty O1 database (SalesOrder has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[OrderItem]) THROW 51001, 'O2 requires an empty O1 database (OrderItem has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[PaymentAttempt]) THROW 51001, 'O2 requires an empty O1 database (PaymentAttempt has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[Carrier]) THROW 51001, 'O2 requires an empty O1 database (Carrier has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[ShopCarrier]) THROW 51001, 'O2 requires an empty O1 database (ShopCarrier has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[Shipment]) THROW 51001, 'O2 requires an empty O1 database (Shipment has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[ShipmentEvent]) THROW 51001, 'O2 requires an empty O1 database (ShipmentEvent has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[ShopVoucher]) THROW 51001, 'O2 requires an empty O1 database (ShopVoucher has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[Review]) THROW 51001, 'O2 requires an empty O1 database (Review has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[ReturnRequest]) THROW 51001, 'O2 requires an empty O1 database (ReturnRequest has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[ReturnItem]) THROW 51001, 'O2 requires an empty O1 database (ReturnItem has data).', 1;
-- ===== 01_accounts.sql =====
    DECLARE @a1 INT, @a2 INT, @a3 INT, @a4 INT, @a5 INT, @a6 INT, @a7 INT, @a8 INT, @a9 INT, @a10 INT, @a11 INT, @a12 INT;
    DECLARE @cart1 INT, @cart2 INT, @cart3 INT, @cart4 INT, @cart5 INT, @cart6 INT, @cart7 INT;
    DECLARE @addr1 INT, @addr2 INT, @addr3 INT, @addr4 INT, @addr5 INT, @addr6 INT, @addr7 INT, @addr8 INT, @addr9 INT, @addr10 INT, @addr11 INT, @addr12 INT;
    EXEC dbo.usp_CreateAccount @Username=N'demo_an', @Phone=N'0001000001', @PasswordHash=N'DEMO-DISABLED:c4eef8e9ce4ae8f0655b1c4c3ff347a307a1534b3944dd2ee5b145a20400aa0a', @CreatedAt=N'2026-10-01T08:00:00', @AccountID=@a1 OUTPUT, @Email=N'an@example.invalid', @IsAdmin=0;
    EXEC dbo.usp_CreateAccount @Username=N'demo_binh', @Phone=N'0001000002', @PasswordHash=N'DEMO-DISABLED:c65efafee5e1fbd5def5c0c3d12113cb83e0655874f1977ee59b17d188799357', @CreatedAt=N'2026-10-01T08:00:00', @AccountID=@a2 OUTPUT, @Email=N'binh@example.invalid', @IsAdmin=0;
    EXEC dbo.usp_CreateAccount @Username=N'demo_chi', @Phone=N'0001000003', @PasswordHash=N'DEMO-DISABLED:145b94686466363c306eedceecde219f857f9231ec0feb95965e697a726c43c2', @CreatedAt=N'2026-10-01T08:00:00', @AccountID=@a3 OUTPUT, @Email=N'chi@example.invalid', @IsAdmin=0;
    EXEC dbo.usp_CreateAccount @Username=N'demo_dung', @Phone=N'0001000004', @PasswordHash=N'DEMO-DISABLED:6d59ca89ab156c1193b38d0db20171eeea8850e478d1551e8ff965ae7869fadd', @CreatedAt=N'2026-10-01T08:00:00', @AccountID=@a4 OUTPUT, @Email=NULL, @IsAdmin=0;
    EXEC dbo.usp_CreateAccount @Username=N'demo_giang', @Phone=N'0001000005', @PasswordHash=N'DEMO-DISABLED:b3c717dee2524185c34eda6cd1940acb3a7fcc0da2091754ff0c8c7f98f8a445', @CreatedAt=N'2026-10-01T08:00:00', @AccountID=@a5 OUTPUT, @Email=N'giang@example.invalid', @IsAdmin=0;
    EXEC dbo.usp_CreateAccount @Username=N'demo_hoa', @Phone=N'0001000006', @PasswordHash=N'DEMO-DISABLED:ef0cb6116c6383046872b7acb3f1df780be8f63ac67fb13caa1d907b6b6ebbe0', @CreatedAt=N'2026-10-01T08:00:00', @AccountID=@a6 OUTPUT, @Email=N'hoa@example.invalid', @IsAdmin=0;
    EXEC dbo.usp_CreateAccount @Username=N'demo_khanh', @Phone=N'0001000007', @PasswordHash=N'DEMO-DISABLED:e5428c59d1866def337fab5df94885aca9a5d489774bdafd9cfba0a89c280ae8', @CreatedAt=N'2026-10-01T08:00:00', @AccountID=@a7 OUTPUT, @Email=NULL, @IsAdmin=0;
    EXEC dbo.usp_CreateAccount @Username=N'demo_lan', @Phone=N'0001000008', @PasswordHash=N'DEMO-DISABLED:87af864a66efaafc6f66fd9d08235b9d004485f0673fcae62bbb787393f29094', @CreatedAt=N'2026-10-01T08:00:00', @AccountID=@a8 OUTPUT, @Email=N'lan@example.invalid', @IsAdmin=0;
    EXEC dbo.usp_CreateAccount @Username=N'demo_minh', @Phone=N'0001000009', @PasswordHash=N'DEMO-DISABLED:6334ccf4f63dfd8b2cb4188714e53f0f9fd562656e70d75d4484fa20f1e4bf5a', @CreatedAt=N'2026-10-01T08:00:00', @AccountID=@a9 OUTPUT, @Email=N'minh@example.invalid', @IsAdmin=0;
    EXEC dbo.usp_CreateAccount @Username=N'demo_phuc', @Phone=N'0001000010', @PasswordHash=N'DEMO-DISABLED:1a378bf38b17336e21d6af2fc9d543836f3c2e4641e05f04a9be12a9ff5771d6', @CreatedAt=N'2026-10-01T08:00:00', @AccountID=@a10 OUTPUT, @Email=N'phuc@example.invalid', @IsAdmin=0;
    EXEC dbo.usp_CreateAccount @Username=N'demo_quynh', @Phone=N'0001000011', @PasswordHash=N'DEMO-DISABLED:0e81064d5510e9479317af7ec7805e44306e351aa5947929d5a2d93d9cc7c936', @CreatedAt=N'2026-10-01T08:00:00', @AccountID=@a11 OUTPUT, @Email=N'quynh@example.invalid', @IsAdmin=0;
    EXEC dbo.usp_CreateAccount @Username=N'demo_admin', @Phone=N'0001000012', @PasswordHash=N'DEMO-DISABLED:10f1b6d853573154a1647e044a69d5cedad278502c86dec461377d3774b9c01d', @CreatedAt=N'2026-10-01T08:00:00', @AccountID=@a12 OUTPUT, @Email=NULL, @IsAdmin=1;
    EXEC dbo.usp_CreateBuyerWithCart @AccountID=@a1, @NotifyPreference=N'IN_APP', @ActivatedAt=N'2026-10-02T08:00:00', @CartID=@cart1 OUTPUT;
    EXEC dbo.usp_CreateBuyerWithCart @AccountID=@a2, @NotifyPreference=N'IN_APP_AND_EMAIL', @ActivatedAt=N'2026-10-02T08:00:00', @CartID=@cart2 OUTPUT;
    EXEC dbo.usp_CreateBuyerWithCart @AccountID=@a3, @NotifyPreference=N'IN_APP', @ActivatedAt=N'2026-10-02T08:00:00', @CartID=@cart3 OUTPUT;
    EXEC dbo.usp_CreateBuyerWithCart @AccountID=@a4, @NotifyPreference=N'IN_APP_AND_EMAIL', @ActivatedAt=N'2026-10-02T08:00:00', @CartID=@cart4 OUTPUT;
    EXEC dbo.usp_CreateBuyerWithCart @AccountID=@a5, @NotifyPreference=N'IN_APP', @ActivatedAt=N'2026-10-02T08:00:00', @CartID=@cart5 OUTPUT;
    EXEC dbo.usp_CreateBuyerWithCart @AccountID=@a6, @NotifyPreference=N'IN_APP_AND_EMAIL', @ActivatedAt=N'2026-10-02T08:00:00', @CartID=@cart6 OUTPUT;
    EXEC dbo.usp_CreateBuyerWithCart @AccountID=@a7, @NotifyPreference=N'IN_APP', @ActivatedAt=N'2026-10-02T08:00:00', @CartID=@cart7 OUTPUT;
    EXEC dbo.usp_CreateSellerProfile @AccountID=@a6, @SellerType=N'BUSINESS', @ActivatedAt=N'2026-10-02T08:00:00', @BusinessRegNo=N'DEMO-BIZ-6', @VerificationStatus=N'VERIFIED';
    EXEC dbo.usp_CreateSellerProfile @AccountID=@a7, @SellerType=N'INDIVIDUAL', @ActivatedAt=N'2026-10-02T08:00:00', @BusinessRegNo=NULL, @VerificationStatus=N'VERIFIED';
    EXEC dbo.usp_CreateSellerProfile @AccountID=@a8, @SellerType=N'BUSINESS', @ActivatedAt=N'2026-10-02T08:00:00', @BusinessRegNo=N'DEMO-BIZ-8', @VerificationStatus=N'VERIFIED';
    EXEC dbo.usp_CreateSellerProfile @AccountID=@a9, @SellerType=N'INDIVIDUAL', @ActivatedAt=N'2026-10-02T08:00:00', @BusinessRegNo=NULL, @VerificationStatus=N'VERIFIED';
    EXEC dbo.usp_CreateSellerProfile @AccountID=@a10, @SellerType=N'BUSINESS', @ActivatedAt=N'2026-10-02T08:00:00', @BusinessRegNo=N'DEMO-BIZ-10', @VerificationStatus=N'VERIFIED';
    EXEC dbo.usp_CreateSellerProfile @AccountID=@a11, @SellerType=N'INDIVIDUAL', @ActivatedAt=N'2026-10-02T08:00:00', @BusinessRegNo=NULL, @VerificationStatus=N'PENDING';
    EXEC dbo.usp_SaveAddress @AccountID=@a1, @ReceiverName=N'Demo An', @ReceiverPhone=N'0002000001', @StreetDetail=N'1 Demo Street', @Ward=N'Demo Ward', @Province=N'Ho Chi Minh City', @IsDefault=1, @AddressID=@addr1 OUTPUT;
    EXEC dbo.usp_SaveAddress @AccountID=@a2, @ReceiverName=N'Demo Binh', @ReceiverPhone=N'0002000002', @StreetDetail=N'2 Demo Street', @Ward=N'Demo Ward', @Province=N'Dong Nai', @IsDefault=1, @AddressID=@addr2 OUTPUT;
    EXEC dbo.usp_SaveAddress @AccountID=@a3, @ReceiverName=N'Demo Chi', @ReceiverPhone=N'0002000003', @StreetDetail=N'3 Demo Street', @Ward=N'Demo Ward', @Province=N'Da Nang', @IsDefault=1, @AddressID=@addr3 OUTPUT;
    EXEC dbo.usp_SaveAddress @AccountID=@a4, @ReceiverName=N'Demo Dung', @ReceiverPhone=N'0002000004', @StreetDetail=N'4 Demo Street', @Ward=N'Demo Ward', @Province=N'Ha Noi', @IsDefault=1, @AddressID=@addr4 OUTPUT;
    EXEC dbo.usp_SaveAddress @AccountID=@a5, @ReceiverName=N'Demo Giang', @ReceiverPhone=N'0002000005', @StreetDetail=N'5 Demo Street', @Ward=N'Demo Ward', @Province=N'Ho Chi Minh City', @IsDefault=1, @AddressID=@addr5 OUTPUT;
    EXEC dbo.usp_SaveAddress @AccountID=@a6, @ReceiverName=N'Demo Hoa', @ReceiverPhone=N'0002000006', @StreetDetail=N'6 Demo Street', @Ward=N'Demo Ward', @Province=N'Dong Nai', @IsDefault=1, @AddressID=@addr6 OUTPUT;
    EXEC dbo.usp_SaveAddress @AccountID=@a7, @ReceiverName=N'Demo Khanh', @ReceiverPhone=N'0002000007', @StreetDetail=N'7 Demo Street', @Ward=N'Demo Ward', @Province=N'Da Nang', @IsDefault=1, @AddressID=@addr7 OUTPUT;
    EXEC dbo.usp_SaveAddress @AccountID=@a1, @ReceiverName=N'Demo An', @ReceiverPhone=N'0002000008', @StreetDetail=N'8 Demo Street', @Ward=N'Demo Ward', @Province=N'Ho Chi Minh City', @IsDefault=0, @AddressID=@addr8 OUTPUT;
    EXEC dbo.usp_SaveAddress @AccountID=@a2, @ReceiverName=N'Demo Binh', @ReceiverPhone=N'0002000009', @StreetDetail=N'9 Demo Street', @Ward=N'Demo Ward', @Province=N'Dong Nai', @IsDefault=0, @AddressID=@addr9 OUTPUT;
    EXEC dbo.usp_SaveAddress @AccountID=@a3, @ReceiverName=N'Demo Chi', @ReceiverPhone=N'0002000010', @StreetDetail=N'10 Demo Street', @Ward=N'Demo Ward', @Province=N'Da Nang', @IsDefault=0, @AddressID=@addr10 OUTPUT;
    EXEC dbo.usp_SaveAddress @AccountID=@a8, @ReceiverName=N'Demo Lan', @ReceiverPhone=N'0002000011', @StreetDetail=N'11 Demo Street', @Ward=N'Demo Ward', @Province=N'Ha Noi', @IsDefault=1, @AddressID=@addr11 OUTPUT;
    EXEC dbo.usp_SaveAddress @AccountID=@a9, @ReceiverName=N'Demo Minh', @ReceiverPhone=N'0002000012', @StreetDetail=N'12 Demo Street', @Ward=N'Demo Ward', @Province=N'Ho Chi Minh City', @IsDefault=1, @AddressID=@addr12 OUTPUT;
    EXEC dbo.usp_SetAccountStatus @AccountID=@a7, @AccountStatus=N'ACTIVE', @BuyingStatus=N'SUSPENDED';
    EXEC dbo.usp_SetAccountStatus @AccountID=@a11, @AccountStatus=N'SUSPENDED';
-- ===== 02_catalogue.sql =====
    DECLARE @shop1 INT, @shop2 INT, @shop3 INT, @shop4 INT, @shop5 INT, @shop6 INT;
    DECLARE @cat1 INT, @cat2 INT, @cat3 INT, @cat4 INT, @cat5 INT, @cat6 INT, @cat7 INT, @cat8 INT;
    DECLARE @p1 INT, @p2 INT, @p3 INT, @p4 INT, @p5 INT, @p6 INT, @p7 INT, @p8 INT, @p9 INT, @p10 INT, @p11 INT, @p12 INT;
    DECLARE @v1 INT, @v2 INT, @v3 INT, @v4 INT, @v5 INT, @v6 INT, @v7 INT, @v8 INT, @v9 INT, @v10 INT, @v11 INT, @v12 INT, @v13 INT, @v14 INT, @v15 INT, @v16 INT, @v17 INT, @v18 INT, @v19 INT, @v20 INT;
    EXEC dbo.usp_CreateShop @SellerAccountID=@a6, @ShopName=N'Demo Cotton Studio', @CreatedAt=N'2026-10-02T08:00:00', @ShopID=@shop1 OUTPUT, @Description=N'Synthetic marketplace storefront', @FollowerCount=120;
    EXEC dbo.usp_CreateShop @SellerAccountID=@a7, @ShopName=N'Demo Tech Corner', @CreatedAt=N'2026-10-02T08:00:00', @ShopID=@shop2 OUTPUT, @Description=N'Synthetic marketplace storefront', @FollowerCount=350;
    EXEC dbo.usp_CreateShop @SellerAccountID=@a8, @ShopName=N'Demo Home Basics', @CreatedAt=N'2026-10-02T08:00:00', @ShopID=@shop3 OUTPUT, @Description=N'Synthetic marketplace storefront', @FollowerCount=90;
    EXEC dbo.usp_CreateShop @SellerAccountID=@a9, @ShopName=N'Demo Study Station', @CreatedAt=N'2026-10-02T08:00:00', @ShopID=@shop4 OUTPUT, @Description=N'Synthetic marketplace storefront', @FollowerCount=60;
    EXEC dbo.usp_CreateShop @SellerAccountID=@a10, @ShopName=N'Demo Active Life', @CreatedAt=N'2026-10-02T08:00:00', @ShopID=@shop5 OUTPUT, @Description=N'Synthetic marketplace storefront', @FollowerCount=210;
    EXEC dbo.usp_CreateShop @SellerAccountID=@a11, @ShopName=N'Demo Launch Shop', @CreatedAt=N'2026-10-02T08:00:00', @ShopID=@shop6 OUTPUT, @Description=N'Synthetic marketplace storefront', @FollowerCount=0;
    EXEC dbo.usp_CreateCategory @CategoryName=N'Lifestyle', @CategoryID=@cat1 OUTPUT, @ParentCategoryID=NULL;
    EXEC dbo.usp_CreateCategory @CategoryName=N'Electronics and supplies', @CategoryID=@cat2 OUTPUT, @ParentCategoryID=NULL;
    EXEC dbo.usp_CreateCategory @CategoryName=N'Clothing', @CategoryID=@cat3 OUTPUT, @ParentCategoryID=@cat1;
    EXEC dbo.usp_CreateCategory @CategoryName=N'Homeware', @CategoryID=@cat4 OUTPUT, @ParentCategoryID=@cat1;
    EXEC dbo.usp_CreateCategory @CategoryName=N'Sports', @CategoryID=@cat5 OUTPUT, @ParentCategoryID=@cat1;
    EXEC dbo.usp_CreateCategory @CategoryName=N'Computer accessories', @CategoryID=@cat6 OUTPUT, @ParentCategoryID=@cat2;
    EXEC dbo.usp_CreateCategory @CategoryName=N'Stationery', @CategoryID=@cat7 OUTPUT, @ParentCategoryID=@cat2;
    EXEC dbo.usp_CreateCategory @CategoryName=N'Mobile accessories', @CategoryID=@cat8 OUTPUT, @ParentCategoryID=@cat2;
    DECLARE @images dbo.ProductImageInput;
    DELETE FROM @images;
    INSERT @images(ImageURL,IsCover) VALUES (N'https://images.example.invalid/shopee/p01-cover.png',1), (N'https://images.example.invalid/shopee/p01-detail.png',0);
    EXEC dbo.usp_CreateProductBundle @ShopID=@shop1, @CategoryID=@cat3, @Title=N'Cotton T-Shirt', @Description=N'Synthetic listing for Cotton T-Shirt.', @Condition=N'NEW', @ListingStatus=N'ACTIVE', @CreatedAt=N'2026-10-03T08:00:00', @SKU=N'DEMO-P01-A', @VariantLabel=N'Black / M', @Price=100000, @PhysicalStock=80, @Images=@images, @ProductID=@p1 OUTPUT, @VariantID=@v1 OUTPUT, @Brand=N'Demo House', @Color=N'Black', @Size=N'M';
    DELETE FROM @images;
    INSERT @images(ImageURL,IsCover) VALUES (N'https://images.example.invalid/shopee/p02-cover.png',1), (N'https://images.example.invalid/shopee/p02-detail.png',0);
    EXEC dbo.usp_CreateProductBundle @ShopID=@shop1, @CategoryID=@cat3, @Title=N'Canvas Tote Bag', @Description=N'Synthetic listing for Canvas Tote Bag.', @Condition=N'NEW', @ListingStatus=N'ACTIVE', @CreatedAt=N'2026-10-03T08:00:00', @SKU=N'DEMO-P02-A', @VariantLabel=N'Natural', @Price=85000, @PhysicalStock=60, @Images=@images, @ProductID=@p2 OUTPUT, @VariantID=@v2 OUTPUT, @Brand=N'Demo House', @Color=N'Natural', @Size=NULL;
    DELETE FROM @images;
    INSERT @images(ImageURL,IsCover) VALUES (N'https://images.example.invalid/shopee/p03-cover.png',1), (N'https://images.example.invalid/shopee/p03-detail.png',0);
    EXEC dbo.usp_CreateProductBundle @ShopID=@shop2, @CategoryID=@cat6, @Title=N'Wireless Mouse', @Description=N'Synthetic listing for Wireless Mouse.', @Condition=N'NEW', @ListingStatus=N'ACTIVE', @CreatedAt=N'2026-10-03T08:00:00', @SKU=N'DEMO-P03-A', @VariantLabel=N'Black', @Price=320000, @PhysicalStock=50, @Images=@images, @ProductID=@p3 OUTPUT, @VariantID=@v3 OUTPUT, @Brand=NULL, @Color=N'Black', @Size=NULL;
    DELETE FROM @images;
    INSERT @images(ImageURL,IsCover) VALUES (N'https://images.example.invalid/shopee/p04-cover.png',1), (N'https://images.example.invalid/shopee/p04-detail.png',0);
    EXEC dbo.usp_CreateProductBundle @ShopID=@shop2, @CategoryID=@cat8, @Title=N'USB-C Cable', @Description=N'Synthetic listing for USB-C Cable.', @Condition=N'NEW', @ListingStatus=N'ACTIVE', @CreatedAt=N'2026-10-03T08:00:00', @SKU=N'DEMO-P04-A', @VariantLabel=N'1 metre', @Price=90000, @PhysicalStock=70, @Images=@images, @ProductID=@p4 OUTPUT, @VariantID=@v4 OUTPUT, @Brand=N'Demo House', @Color=N'White', @Size=N'1 m';
    DELETE FROM @images;
    INSERT @images(ImageURL,IsCover) VALUES (N'https://images.example.invalid/shopee/p05-cover.png',1), (N'https://images.example.invalid/shopee/p05-detail.png',0);
    EXEC dbo.usp_CreateProductBundle @ShopID=@shop3, @CategoryID=@cat4, @Title=N'Ceramic Mug', @Description=N'Synthetic listing for Ceramic Mug.', @Condition=N'NEW', @ListingStatus=N'ACTIVE', @CreatedAt=N'2026-10-03T08:00:00', @SKU=N'DEMO-P05-A', @VariantLabel=N'350 ml', @Price=75000, @PhysicalStock=45, @Images=@images, @ProductID=@p5 OUTPUT, @VariantID=@v5 OUTPUT, @Brand=N'Demo House', @Color=N'Blue', @Size=N'350 ml';
    DELETE FROM @images;
    INSERT @images(ImageURL,IsCover) VALUES (N'https://images.example.invalid/shopee/p06-cover.png',1), (N'https://images.example.invalid/shopee/p06-detail.png',0);
    EXEC dbo.usp_CreateProductBundle @ShopID=@shop3, @CategoryID=@cat4, @Title=N'Desk Organizer', @Description=N'Synthetic listing for Desk Organizer.', @Condition=N'NEW', @ListingStatus=N'ACTIVE', @CreatedAt=N'2026-10-03T08:00:00', @SKU=N'DEMO-P06-A', @VariantLabel=N'Standard', @Price=145000, @PhysicalStock=35, @Images=@images, @ProductID=@p6 OUTPUT, @VariantID=@v6 OUTPUT, @Brand=NULL, @Color=NULL, @Size=NULL;
    DELETE FROM @images;
    INSERT @images(ImageURL,IsCover) VALUES (N'https://images.example.invalid/shopee/p07-cover.png',1);
    EXEC dbo.usp_CreateProductBundle @ShopID=@shop4, @CategoryID=@cat7, @Title=N'A5 Notebook', @Description=N'Synthetic listing for A5 Notebook.', @Condition=N'NEW', @ListingStatus=N'ACTIVE', @CreatedAt=N'2026-10-03T08:00:00', @SKU=N'DEMO-P07-A', @VariantLabel=N'Ruled', @Price=45000, @PhysicalStock=100, @Images=@images, @ProductID=@p7 OUTPUT, @VariantID=@v7 OUTPUT, @Brand=N'Demo House', @Color=NULL, @Size=N'A5';
    DELETE FROM @images;
    INSERT @images(ImageURL,IsCover) VALUES (N'https://images.example.invalid/shopee/p08-cover.png',1);
    EXEC dbo.usp_CreateProductBundle @ShopID=@shop4, @CategoryID=@cat7, @Title=N'Gel Pen Set', @Description=N'Synthetic listing for Gel Pen Set.', @Condition=N'NEW', @ListingStatus=N'ACTIVE', @CreatedAt=N'2026-10-03T08:00:00', @SKU=N'DEMO-P08-A', @VariantLabel=N'Pack of 6', @Price=65000, @PhysicalStock=70, @Images=@images, @ProductID=@p8 OUTPUT, @VariantID=@v8 OUTPUT, @Brand=N'Demo House', @Color=N'Mixed', @Size=NULL;
    DELETE FROM @images;
    INSERT @images(ImageURL,IsCover) VALUES (N'https://images.example.invalid/shopee/p09-cover.png',1);
    EXEC dbo.usp_CreateProductBundle @ShopID=@shop5, @CategoryID=@cat5, @Title=N'Resistance Band', @Description=N'Synthetic listing for Resistance Band.', @Condition=N'NEW', @ListingStatus=N'ACTIVE', @CreatedAt=N'2026-10-03T08:00:00', @SKU=N'DEMO-P09-A', @VariantLabel=N'Medium', @Price=120000, @PhysicalStock=40, @Images=@images, @ProductID=@p9 OUTPUT, @VariantID=@v9 OUTPUT, @Brand=NULL, @Color=N'Green', @Size=N'M';
    DELETE FROM @images;
    INSERT @images(ImageURL,IsCover) VALUES (N'https://images.example.invalid/shopee/p10-cover.png',1);
    EXEC dbo.usp_CreateProductBundle @ShopID=@shop5, @CategoryID=@cat5, @Title=N'Sports Bottle', @Description=N'Synthetic listing for Sports Bottle.', @Condition=N'NEW', @ListingStatus=N'ACTIVE', @CreatedAt=N'2026-10-03T08:00:00', @SKU=N'DEMO-P10-A', @VariantLabel=N'750 ml', @Price=95000, @PhysicalStock=55, @Images=@images, @ProductID=@p10 OUTPUT, @VariantID=@v10 OUTPUT, @Brand=N'Demo House', @Color=N'Blue', @Size=N'750 ml';
    DELETE FROM @images;
    INSERT @images(ImageURL,IsCover) VALUES (N'https://images.example.invalid/shopee/p11-cover.png',1);
    EXEC dbo.usp_CreateProductBundle @ShopID=@shop6, @CategoryID=@cat8, @Title=N'Preview Phone Stand', @Description=N'Synthetic listing for Preview Phone Stand.', @Condition=N'NEW', @ListingStatus=N'DRAFT', @CreatedAt=N'2026-10-03T08:00:00', @SKU=N'DEMO-P11-A', @VariantLabel=N'Standard', @Price=110000, @PhysicalStock=20, @Images=@images, @ProductID=@p11 OUTPUT, @VariantID=@v11 OUTPUT, @Brand=N'Demo House', @Color=NULL, @Size=NULL;
    DELETE FROM @images;
    INSERT @images(ImageURL,IsCover) VALUES (N'https://images.example.invalid/shopee/p12-cover.png',1);
    EXEC dbo.usp_CreateProductBundle @ShopID=@shop6, @CategoryID=@cat3, @Title=N'Retired Travel Pouch', @Description=N'Synthetic listing for Retired Travel Pouch.', @Condition=N'USED', @ListingStatus=N'INACTIVE', @CreatedAt=N'2026-10-03T08:00:00', @SKU=N'DEMO-P12-A', @VariantLabel=N'Grey', @Price=70000, @PhysicalStock=12, @Images=@images, @ProductID=@p12 OUTPUT, @VariantID=@v12 OUTPUT, @Brand=NULL, @Color=N'Grey', @Size=NULL;
    INSERT dbo.ProductVariant(ProductID,VariantLabel,SKU,Color,Size,Price,PhysicalStock,ReservedStock) VALUES(@p1,N'White / L',N'DEMO-P01-B',N'White',N'L',110000,30,0);
    SET @v13=CONVERT(INT,SCOPE_IDENTITY());
    INSERT dbo.ProductVariant(ProductID,VariantLabel,SKU,Color,Size,Price,PhysicalStock,ReservedStock) VALUES(@p2,N'Black',N'DEMO-P02-B',N'Black',NULL,90000,5,0);
    SET @v14=CONVERT(INT,SCOPE_IDENTITY());
    INSERT dbo.ProductVariant(ProductID,VariantLabel,SKU,Color,Size,Price,PhysicalStock,ReservedStock) VALUES(@p3,N'White',N'DEMO-P03-B',N'White',NULL,330000,25,0);
    SET @v15=CONVERT(INT,SCOPE_IDENTITY());
    INSERT dbo.ProductVariant(ProductID,VariantLabel,SKU,Color,Size,Price,PhysicalStock,ReservedStock) VALUES(@p4,N'2 metres',N'DEMO-P04-B',N'Black',N'2 m',130000,0,0);
    SET @v16=CONVERT(INT,SCOPE_IDENTITY());
    INSERT dbo.ProductVariant(ProductID,VariantLabel,SKU,Color,Size,Price,PhysicalStock,ReservedStock) VALUES(@p5,N'500 ml',N'DEMO-P05-B',N'White',N'500 ml',95000,18,0);
    SET @v17=CONVERT(INT,SCOPE_IDENTITY());
    INSERT dbo.ProductVariant(ProductID,VariantLabel,SKU,Color,Size,Price,PhysicalStock,ReservedStock) VALUES(@p7,N'Blank',N'DEMO-P07-B',NULL,N'A5',48000,40,0);
    SET @v18=CONVERT(INT,SCOPE_IDENTITY());
    INSERT dbo.ProductVariant(ProductID,VariantLabel,SKU,Color,Size,Price,PhysicalStock,ReservedStock) VALUES(@p9,N'Heavy',N'DEMO-P09-B',N'Red',N'L',150000,8,0);
    SET @v19=CONVERT(INT,SCOPE_IDENTITY());
    INSERT dbo.ProductVariant(ProductID,VariantLabel,SKU,Color,Size,Price,PhysicalStock,ReservedStock) VALUES(@p11,N'Foldable',N'DEMO-P11-B',NULL,NULL,125000,15,0);
    SET @v20=CONVERT(INT,SCOPE_IDENTITY());
-- ===== 03_carriers_vouchers.sql =====
    DECLARE @carrier1 INT, @carrier2 INT, @carrier3 INT, @carrier4 INT, @carrier5 INT;
    DECLARE @voucher1 INT, @voucher2 INT, @voucher3 INT, @voucher4 INT, @voucher5 INT, @voucher6 INT;
    EXEC dbo.usp_CreateCarrier @CarrierName=N'Demo Express', @HotlinePhone=N'0003000001', @TrackingURL=N'https://tracking.example.invalid/carrier-1', @SupportsCOD=1, @CarrierID=@carrier1 OUTPUT, @Status=N'ACTIVE';
    EXEC dbo.usp_CreateCarrier @CarrierName=N'Demo Parcel', @HotlinePhone=N'0003000002', @TrackingURL=N'https://tracking.example.invalid/carrier-2', @SupportsCOD=1, @CarrierID=@carrier2 OUTPUT, @Status=N'ACTIVE';
    EXEC dbo.usp_CreateCarrier @CarrierName=N'Demo City Courier', @HotlinePhone=N'0003000003', @TrackingURL=N'https://tracking.example.invalid/carrier-3', @SupportsCOD=1, @CarrierID=@carrier3 OUTPUT, @Status=N'ACTIVE';
    EXEC dbo.usp_CreateCarrier @CarrierName=N'Demo Economy', @HotlinePhone=N'0003000004', @TrackingURL=N'https://tracking.example.invalid/carrier-4', @SupportsCOD=0, @CarrierID=@carrier4 OUTPUT, @Status=N'ACTIVE';
    EXEC dbo.usp_CreateCarrier @CarrierName=N'Demo Retired Carrier', @HotlinePhone=N'0003000005', @TrackingURL=N'https://tracking.example.invalid/carrier-5', @SupportsCOD=0, @CarrierID=@carrier5 OUTPUT, @Status=N'INACTIVE';
    EXEC dbo.usp_SetCarrierConfig @CarrierID=@carrier1, @ChangedAt=N'2026-10-02T08:00:00', @ShopID=@shop1, @IsEnabled=1;
    EXEC dbo.usp_SetCarrierConfig @CarrierID=@carrier4, @ChangedAt=N'2026-10-02T08:00:00', @ShopID=@shop1, @IsEnabled=1;
    EXEC dbo.usp_SetCarrierConfig @CarrierID=@carrier2, @ChangedAt=N'2026-10-02T08:00:00', @ShopID=@shop2, @IsEnabled=1;
    EXEC dbo.usp_SetCarrierConfig @CarrierID=@carrier5, @ChangedAt=N'2026-10-02T08:00:00', @ShopID=@shop2, @IsEnabled=0;
    EXEC dbo.usp_SetCarrierConfig @CarrierID=@carrier3, @ChangedAt=N'2026-10-02T08:00:00', @ShopID=@shop3, @IsEnabled=1;
    EXEC dbo.usp_SetCarrierConfig @CarrierID=@carrier1, @ChangedAt=N'2026-10-02T08:00:00', @ShopID=@shop3, @IsEnabled=1;
    EXEC dbo.usp_SetCarrierConfig @CarrierID=@carrier4, @ChangedAt=N'2026-10-02T08:00:00', @ShopID=@shop4, @IsEnabled=1;
    EXEC dbo.usp_SetCarrierConfig @CarrierID=@carrier2, @ChangedAt=N'2026-10-02T08:00:00', @ShopID=@shop4, @IsEnabled=1;
    EXEC dbo.usp_SetCarrierConfig @CarrierID=@carrier1, @ChangedAt=N'2026-10-02T08:00:00', @ShopID=@shop5, @IsEnabled=1;
    EXEC dbo.usp_SetCarrierConfig @CarrierID=@carrier3, @ChangedAt=N'2026-10-02T08:00:00', @ShopID=@shop5, @IsEnabled=1;
    EXEC dbo.usp_SetShopStatus @ShopID=@shop1, @ShopStatus=N'ACTIVE';
    EXEC dbo.usp_SetShopStatus @ShopID=@shop2, @ShopStatus=N'ACTIVE';
    EXEC dbo.usp_SetShopStatus @ShopID=@shop3, @ShopStatus=N'ACTIVE';
    EXEC dbo.usp_SetShopStatus @ShopID=@shop4, @ShopStatus=N'ACTIVE';
    EXEC dbo.usp_SetShopStatus @ShopID=@shop5, @ShopStatus=N'ACTIVE';
    EXEC dbo.usp_SaveVoucher @ShopID=@shop1, @Code=N'DEMO20K', @DiscountType=N'FIXED', @DiscountValue=20000, @MinSpend=100000, @MaxDiscount=20000, @StartAt=N'2026-10-01T00:00:00', @EndAt=N'2027-01-01T00:00:00', @UsageLimit=3, @VoucherID=@voucher1 OUTPUT;
    EXEC dbo.usp_SaveVoucher @ShopID=@shop2, @Code=N'DEMO10P', @DiscountType=N'PERCENT', @DiscountValue=10, @MinSpend=100000, @MaxDiscount=35000, @StartAt=N'2026-10-01T00:00:00', @EndAt=N'2027-01-01T00:00:00', @UsageLimit=3, @VoucherID=@voucher2 OUTPUT;
    EXEC dbo.usp_SaveVoucher @ShopID=@shop3, @Code=N'DEMO15K', @DiscountType=N'FIXED', @DiscountValue=15000, @MinSpend=70000, @MaxDiscount=15000, @StartAt=N'2026-10-01T00:00:00', @EndAt=N'2027-01-01T00:00:00', @UsageLimit=4, @VoucherID=@voucher3 OUTPUT;
    EXEC dbo.usp_SaveVoucher @ShopID=@shop4, @Code=N'DEMO5P', @DiscountType=N'PERCENT', @DiscountValue=5, @MinSpend=50000, @MaxDiscount=10000, @StartAt=N'2026-10-01T00:00:00', @EndAt=N'2027-01-01T00:00:00', @UsageLimit=5, @VoucherID=@voucher4 OUTPUT;
    EXEC dbo.usp_SaveVoucher @ShopID=@shop5, @Code=N'DEMO25K', @DiscountType=N'FIXED', @DiscountValue=25000, @MinSpend=100000, @MaxDiscount=25000, @StartAt=N'2026-10-01T00:00:00', @EndAt=N'2027-01-01T00:00:00', @UsageLimit=3, @VoucherID=@voucher5 OUTPUT;
    EXEC dbo.usp_SaveVoucher @ShopID=@shop6, @Code=N'DEMO-EXPIRED', @DiscountType=N'FIXED', @DiscountValue=10000, @MinSpend=50000, @MaxDiscount=10000, @StartAt=N'2026-10-01T00:00:00', @EndAt=N'2026-10-10T00:00:00', @UsageLimit=2, @VoucherID=@voucher6 OUTPUT;
-- ===== 04_purchasing.sql =====
    DECLARE @o1 INT, @o2 INT, @o3 INT, @o4 INT, @o5 INT, @o6 INT, @o7 INT, @o8 INT, @o9 INT, @o10 INT, @o11 INT, @o12 INT;
    DECLARE @lines dbo.OrderLineInput;
    EXEC dbo.usp_SetCartItem @BuyerAccountID=@a1, @VariantID=@v1, @Quantity=3, @UpdatedAt=N'2026-10-19T09:00:00';
    EXEC dbo.usp_SetCartItem @BuyerAccountID=@a1, @VariantID=@v3, @Quantity=1, @UpdatedAt=N'2026-10-19T09:00:00';
    EXEC dbo.usp_SetCartItem @BuyerAccountID=@a1, @VariantID=@v4, @Quantity=2, @UpdatedAt=N'2026-10-19T09:00:00';
    EXEC dbo.usp_SetCartItem @BuyerAccountID=@a2, @VariantID=@v5, @Quantity=2, @UpdatedAt=N'2026-10-19T09:00:00';
    EXEC dbo.usp_SetCartItem @BuyerAccountID=@a2, @VariantID=@v6, @Quantity=1, @UpdatedAt=N'2026-10-19T09:00:00';
    EXEC dbo.usp_SetCartItem @BuyerAccountID=@a3, @VariantID=@v7, @Quantity=4, @UpdatedAt=N'2026-10-19T09:00:00';
    EXEC dbo.usp_SetCartItem @BuyerAccountID=@a3, @VariantID=@v8, @Quantity=1, @UpdatedAt=N'2026-10-19T09:00:00';
    EXEC dbo.usp_SetCartItem @BuyerAccountID=@a4, @VariantID=@v9, @Quantity=1, @UpdatedAt=N'2026-10-19T09:00:00';
    EXEC dbo.usp_SetCartItem @BuyerAccountID=@a4, @VariantID=@v10, @Quantity=2, @UpdatedAt=N'2026-10-19T09:00:00';
    EXEC dbo.usp_SetCartItem @BuyerAccountID=@a5, @VariantID=@v13, @Quantity=1, @UpdatedAt=N'2026-10-19T09:00:00';
    EXEC dbo.usp_SetCartItem @BuyerAccountID=@a5, @VariantID=@v14, @Quantity=1, @UpdatedAt=N'2026-10-19T09:00:00';
    -- @v16 (DEMO-P04-B, shop 2, out of stock): carts may hold it because a cart never reserves stock (R04).
    -- Do not use @v15 (DEMO-P03-B): it is the unreferenced SKU reserved for the safe-delete demo (O2 verify / O3 CRUD).
    EXEC dbo.usp_SetCartItem @BuyerAccountID=@a6, @VariantID=@v16, @Quantity=1, @UpdatedAt=N'2026-10-19T09:00:00';
    DELETE FROM @lines;
    INSERT @lines(VariantID,Quantity) VALUES (@v1,3), (@v2,1);
    EXEC dbo.usp_PlaceOrder @BuyerAccountID=@a1, @ShopID=@shop1, @DeliveryGroupCode=N'DEMO-CHECKOUT-01-S1', @PaymentMode=N'PREPAID_ONLINE', @CreatedAt=N'2026-10-21T09:00:00', @ShippingFee=15000, @Lines=@lines, @OrderID=@o1 OUTPUT, @VoucherID=@voucher1, @AddressID=@addr1;
    DELETE FROM @lines;
    INSERT @lines(VariantID,Quantity) VALUES (@v3,1), (@v4,2);
    EXEC dbo.usp_PlaceOrder @BuyerAccountID=@a1, @ShopID=@shop2, @DeliveryGroupCode=N'DEMO-CHECKOUT-01-S2', @PaymentMode=N'COD', @CreatedAt=N'2026-10-21T09:00:00', @ShippingFee=22000, @Lines=@lines, @OrderID=@o2 OUTPUT, @VoucherID=@voucher2, @AddressID=@addr1;
    DELETE FROM @lines;
    INSERT @lines(VariantID,Quantity) VALUES (@v5,2), (@v6,1);
    EXEC dbo.usp_PlaceOrder @BuyerAccountID=@a2, @ShopID=@shop3, @DeliveryGroupCode=N'DEMO-ORDER-03', @PaymentMode=N'PREPAID_ONLINE', @CreatedAt=N'2026-10-23T09:00:00', @ShippingFee=18000, @Lines=@lines, @OrderID=@o3 OUTPUT, @VoucherID=@voucher3, @AddressID=@addr2;
    DELETE FROM @lines;
    INSERT @lines(VariantID,Quantity) VALUES (@v7,4), (@v8,2);
    EXEC dbo.usp_PlaceOrder @BuyerAccountID=@a3, @ShopID=@shop4, @DeliveryGroupCode=N'DEMO-ORDER-04', @PaymentMode=N'PREPAID_ONLINE', @CreatedAt=N'2026-10-24T09:00:00', @ShippingFee=20000, @Lines=@lines, @OrderID=@o4 OUTPUT, @VoucherID=@voucher4, @AddressID=@addr3;
    DELETE FROM @lines;
    INSERT @lines(VariantID,Quantity) VALUES (@v9,2), (@v10,1);
    EXEC dbo.usp_PlaceOrder @BuyerAccountID=@a4, @ShopID=@shop5, @DeliveryGroupCode=N'DEMO-ORDER-05', @PaymentMode=N'COD', @CreatedAt=N'2026-10-25T09:00:00', @ShippingFee=22000, @Lines=@lines, @OrderID=@o5 OUTPUT, @VoucherID=@voucher5, @AddressID=@addr4;
    DELETE FROM @lines;
    INSERT @lines(VariantID,Quantity) VALUES (@v1,2);
    EXEC dbo.usp_PlaceOrder @BuyerAccountID=@a5, @ShopID=@shop1, @DeliveryGroupCode=N'DEMO-ORDER-06', @PaymentMode=N'PREPAID_ONLINE', @CreatedAt=N'2026-10-26T09:00:00', @ShippingFee=15000, @Lines=@lines, @OrderID=@o6 OUTPUT, @VoucherID=@voucher1, @AddressID=@addr5;
    DELETE FROM @lines;
    INSERT @lines(VariantID,Quantity) VALUES (@v3,2), (@v4,1);
    EXEC dbo.usp_PlaceOrder @BuyerAccountID=@a6, @ShopID=@shop2, @DeliveryGroupCode=N'DEMO-ORDER-07', @PaymentMode=N'COD', @CreatedAt=N'2026-10-27T09:00:00', @ShippingFee=20000, @Lines=@lines, @OrderID=@o7 OUTPUT, @VoucherID=@voucher2, @AddressID=@addr6;
    DELETE FROM @lines;
    INSERT @lines(VariantID,Quantity) VALUES (@v5,1), (@v6,2);
    EXEC dbo.usp_PlaceOrder @BuyerAccountID=@a2, @ShopID=@shop3, @DeliveryGroupCode=N'DEMO-ORDER-08', @PaymentMode=N'PREPAID_ONLINE', @CreatedAt=N'2026-10-28T09:00:00', @ShippingFee=22000, @Lines=@lines, @OrderID=@o8 OUTPUT, @VoucherID=@voucher3, @AddressID=@addr2;
    DELETE FROM @lines;
    INSERT @lines(VariantID,Quantity) VALUES (@v7,2), (@v8,1);
    EXEC dbo.usp_PlaceOrder @BuyerAccountID=@a3, @ShopID=@shop4, @DeliveryGroupCode=N'DEMO-ORDER-09', @PaymentMode=N'PREPAID_ONLINE', @CreatedAt=N'2026-10-29T09:00:00', @ShippingFee=18000, @Lines=@lines, @OrderID=@o9 OUTPUT, @VoucherID=@voucher4, @AddressID=@addr3;
    DELETE FROM @lines;
    INSERT @lines(VariantID,Quantity) VALUES (@v9,1), (@v10,2);
    EXEC dbo.usp_PlaceOrder @BuyerAccountID=@a4, @ShopID=@shop5, @DeliveryGroupCode=N'DEMO-ORDER-10', @PaymentMode=N'COD', @CreatedAt=N'2026-10-30T09:00:00', @ShippingFee=20000, @Lines=@lines, @OrderID=@o10 OUTPUT, @VoucherID=@voucher5, @AddressID=@addr4;
    DELETE FROM @lines;
    INSERT @lines(VariantID,Quantity) VALUES (@v1,1), (@v2,1);
    EXEC dbo.usp_PlaceOrder @BuyerAccountID=@a5, @ShopID=@shop1, @DeliveryGroupCode=N'DEMO-ORDER-11', @PaymentMode=N'PREPAID_ONLINE', @CreatedAt=N'2026-10-31T09:00:00', @ShippingFee=22000, @Lines=@lines, @OrderID=@o11 OUTPUT, @VoucherID=@voucher1, @AddressID=@addr5;
    DELETE FROM @lines;
    INSERT @lines(VariantID,Quantity) VALUES (@v4,1);
    EXEC dbo.usp_PlaceOrder @BuyerAccountID=@a6, @ShopID=@shop2, @DeliveryGroupCode=N'DEMO-ORDER-12', @PaymentMode=N'PREPAID_ONLINE', @CreatedAt=N'2026-11-01T09:00:00', @ShippingFee=18000, @Lines=@lines, @OrderID=@o12 OUTPUT, @VoucherID=NULL, @AddressID=@addr6;
    EXEC dbo.usp_SaveAddress @AccountID=@a1, @ReceiverName=N'Demo An', @ReceiverPhone=N'0002000001', @StreetDetail=N'99 Demo New Street', @Ward=N'Demo Ward', @Province=N'Ho Chi Minh City', @IsDefault=1, @AddressID=@addr1 OUTPUT;
    EXEC dbo.usp_UpdateProduct @ProductID=@p1, @CategoryID=@cat3, @Title=N'Cotton T-Shirt - Updated', @Description=N'Synthetic listing with updated title.', @Condition=N'NEW', @ListingStatus=N'ACTIVE', @Brand=N'Demo House';
    -- Controlled seed-only price change, after snapshot capture. O3 owns graded CRUD.
    UPDATE dbo.ProductVariant SET Price=115000 WHERE VariantID=@v1;
-- ===== 05_payment_delivery.sql =====
    DECLARE @ship1 INT, @ship2 INT, @ship3 INT, @ship4 INT, @ship5 INT, @ship6 INT, @ship7 INT;
    DECLARE @pay1 INT, @pay2 INT, @pay3 INT, @pay4 INT, @pay5 INT, @pay6 INT, @pay7 INT, @pay8 INT, @pay9 INT, @pay10 INT, @pay11 INT, @pay12 INT, @pay13 INT, @pay14 INT, @pay15 INT, @pay16 INT;
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o1, @Method=N'CARD', @CreatedAt=N'2026-10-21T09:05:00', @PaymentID=@pay1 OUTPUT, @ExpiresAt=N'2026-10-21T09:30:00', @GatewayRef=N'DEMO-PAY-01';
    EXEC dbo.usp_SetPaymentStatus @PaymentID=@pay1, @Status=N'FAILED', @FailureReason=N'Demo decline';
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o1, @Method=N'SHOPEEPAY', @CreatedAt=N'2026-10-21T09:40:00', @PaymentID=@pay2 OUTPUT, @ExpiresAt=N'2026-10-21T10:05:00', @GatewayRef=N'DEMO-PAY-02';
    EXEC dbo.usp_SetPaymentStatus @PaymentID=@pay2, @Status=N'SUCCESS', @ConfirmedAt=N'2026-10-21T09:45:00';
    EXEC dbo.usp_TransitionOrder @OrderID=@o1, @NewStatus=N'CONFIRMED';
    EXEC dbo.usp_TransitionOrder @OrderID=@o1, @NewStatus=N'PROCESSING';
    EXEC dbo.usp_CreateShipment @OrderID=@o1, @CarrierID=@carrier1, @TrackingNo=N'DEMO-TRACK-01', @CarrierFee=13000, @WeightGrams=290, @ShipByDate=N'2026-10-22', @CreatedAt=N'2026-10-21T10:30:00', @ShipmentID=@ship1 OUTPUT;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship1, @EventTime=N'2026-10-21T11:00:00', @EventStatus=N'COLLECTED', @Location=N'Seller pickup', @Note=N'Parcel collected';
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship1, @EventTime=N'2026-10-21T15:00:00', @EventStatus=N'AT_HUB', @Location=N'Demo sorting hub', @Note=NULL;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship1, @EventTime=N'2026-10-22T09:00:00', @EventStatus=N'OUT_FOR_DELIVERY', @Location=N'Demo delivery zone', @Note=NULL;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship1, @EventTime=N'2026-10-22T10:00:00', @EventStatus=N'DELIVERED', @Location=NULL, @Note=N'Delivered to recipient';
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o2, @Method=N'COD', @CreatedAt=N'2026-10-21T09:05:00', @PaymentID=@pay3 OUTPUT, @ExpiresAt=NULL, @GatewayRef=NULL;
    EXEC dbo.usp_TransitionOrder @OrderID=@o2, @NewStatus=N'CONFIRMED';
    EXEC dbo.usp_TransitionOrder @OrderID=@o2, @NewStatus=N'PROCESSING';
    EXEC dbo.usp_CreateShipment @OrderID=@o2, @CarrierID=@carrier2, @TrackingNo=N'DEMO-TRACK-02', @CarrierFee=14000, @WeightGrams=380, @ShipByDate=N'2026-10-22', @CreatedAt=N'2026-10-21T10:30:00', @ShipmentID=@ship2 OUTPUT;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship2, @EventTime=N'2026-10-21T11:00:00', @EventStatus=N'COLLECTED', @Location=N'Seller pickup', @Note=N'Parcel collected';
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship2, @EventTime=N'2026-10-21T15:00:00', @EventStatus=N'AT_HUB', @Location=N'Demo sorting hub', @Note=NULL;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship2, @EventTime=N'2026-10-22T09:00:00', @EventStatus=N'OUT_FOR_DELIVERY', @Location=N'Demo delivery zone', @Note=NULL;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship2, @EventTime=N'2026-10-22T10:00:00', @EventStatus=N'DELIVERED', @Location=NULL, @Note=N'Delivered to recipient';
    EXEC dbo.usp_SetPaymentStatus @PaymentID=@pay3, @Status=N'SUCCESS', @ConfirmedAt=N'2026-10-22T10:10:00', @CashCollected=1;
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o3, @Method=N'NAPAS', @CreatedAt=N'2026-10-23T09:05:00', @PaymentID=@pay4 OUTPUT, @ExpiresAt=N'2026-10-23T09:30:00', @GatewayRef=N'DEMO-PAY-04';
    EXEC dbo.usp_SetPaymentStatus @PaymentID=@pay4, @Status=N'EXPIRED', @FailureReason=N'Demo payment window expired';
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o3, @Method=N'BANK_TRANSFER', @CreatedAt=N'2026-10-23T09:40:00', @PaymentID=@pay5 OUTPUT, @ExpiresAt=N'2026-10-23T10:05:00', @GatewayRef=N'DEMO-PAY-05';
    EXEC dbo.usp_SetPaymentStatus @PaymentID=@pay5, @Status=N'SUCCESS', @ConfirmedAt=N'2026-10-23T09:45:00';
    EXEC dbo.usp_TransitionOrder @OrderID=@o3, @NewStatus=N'CONFIRMED';
    EXEC dbo.usp_TransitionOrder @OrderID=@o3, @NewStatus=N'PROCESSING';
    EXEC dbo.usp_CreateShipment @OrderID=@o3, @CarrierID=@carrier3, @TrackingNo=N'DEMO-TRACK-03', @CarrierFee=15000, @WeightGrams=470, @ShipByDate=N'2026-10-24', @CreatedAt=N'2026-10-23T10:30:00', @ShipmentID=@ship3 OUTPUT;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship3, @EventTime=N'2026-10-23T11:00:00', @EventStatus=N'COLLECTED', @Location=N'Seller pickup', @Note=N'Parcel collected';
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship3, @EventTime=N'2026-10-23T15:00:00', @EventStatus=N'AT_HUB', @Location=N'Demo sorting hub', @Note=NULL;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship3, @EventTime=N'2026-10-24T09:00:00', @EventStatus=N'OUT_FOR_DELIVERY', @Location=N'Demo delivery zone', @Note=NULL;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship3, @EventTime=N'2026-10-24T10:00:00', @EventStatus=N'DELIVERED', @Location=NULL, @Note=N'Delivered to recipient';
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o4, @Method=N'CARD', @CreatedAt=N'2026-10-24T09:05:00', @PaymentID=@pay6 OUTPUT, @ExpiresAt=N'2026-10-24T09:30:00', @GatewayRef=N'DEMO-PAY-06';
    EXEC dbo.usp_SetPaymentStatus @PaymentID=@pay6, @Status=N'FAILED', @FailureReason=N'Demo decline';
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o4, @Method=N'NAPAS', @CreatedAt=N'2026-10-24T09:40:00', @PaymentID=@pay7 OUTPUT, @ExpiresAt=N'2026-10-24T10:05:00', @GatewayRef=N'DEMO-PAY-07';
    EXEC dbo.usp_SetPaymentStatus @PaymentID=@pay7, @Status=N'SUCCESS', @ConfirmedAt=N'2026-10-24T09:45:00';
    EXEC dbo.usp_TransitionOrder @OrderID=@o4, @NewStatus=N'CONFIRMED';
    EXEC dbo.usp_TransitionOrder @OrderID=@o4, @NewStatus=N'PROCESSING';
    EXEC dbo.usp_CreateShipment @OrderID=@o4, @CarrierID=@carrier4, @TrackingNo=N'DEMO-TRACK-04', @CarrierFee=16000, @WeightGrams=560, @ShipByDate=N'2026-10-25', @CreatedAt=N'2026-10-24T10:30:00', @ShipmentID=@ship4 OUTPUT;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship4, @EventTime=N'2026-10-24T11:00:00', @EventStatus=N'COLLECTED', @Location=N'Seller pickup', @Note=N'Parcel collected';
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship4, @EventTime=N'2026-10-24T15:00:00', @EventStatus=N'AT_HUB', @Location=N'Demo sorting hub', @Note=NULL;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship4, @EventTime=N'2026-10-25T09:00:00', @EventStatus=N'OUT_FOR_DELIVERY', @Location=N'Demo delivery zone', @Note=NULL;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship4, @EventTime=N'2026-10-25T10:00:00', @EventStatus=N'DELIVERED', @Location=NULL, @Note=N'Delivered to recipient';
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o5, @Method=N'COD', @CreatedAt=N'2026-10-25T09:05:00', @PaymentID=@pay8 OUTPUT, @ExpiresAt=NULL, @GatewayRef=NULL;
    EXEC dbo.usp_TransitionOrder @OrderID=@o5, @NewStatus=N'CONFIRMED';
    EXEC dbo.usp_TransitionOrder @OrderID=@o5, @NewStatus=N'PROCESSING';
    EXEC dbo.usp_CreateShipment @OrderID=@o5, @CarrierID=@carrier1, @TrackingNo=N'DEMO-TRACK-05', @CarrierFee=17000, @WeightGrams=650, @ShipByDate=N'2026-10-26', @CreatedAt=N'2026-10-25T10:30:00', @ShipmentID=@ship5 OUTPUT;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship5, @EventTime=N'2026-10-25T11:00:00', @EventStatus=N'COLLECTED', @Location=N'Seller pickup', @Note=N'Parcel collected';
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship5, @EventTime=N'2026-10-25T15:00:00', @EventStatus=N'AT_HUB', @Location=N'Demo sorting hub', @Note=NULL;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship5, @EventTime=N'2026-10-26T09:00:00', @EventStatus=N'OUT_FOR_DELIVERY', @Location=N'Demo delivery zone', @Note=NULL;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship5, @EventTime=N'2026-10-26T10:00:00', @EventStatus=N'DELIVERED', @Location=NULL, @Note=N'Delivered to recipient';
    EXEC dbo.usp_SetPaymentStatus @PaymentID=@pay8, @Status=N'SUCCESS', @ConfirmedAt=N'2026-10-26T10:10:00', @CashCollected=1;
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o6, @Method=N'CARD', @CreatedAt=N'2026-10-26T09:05:00', @PaymentID=@pay9 OUTPUT, @ExpiresAt=N'2026-10-26T09:30:00', @GatewayRef=N'DEMO-PAY-09';
    EXEC dbo.usp_SetPaymentStatus @PaymentID=@pay9, @Status=N'SUCCESS', @ConfirmedAt=N'2026-10-26T09:10:00';
    EXEC dbo.usp_TransitionOrder @OrderID=@o6, @NewStatus=N'CONFIRMED';
    EXEC dbo.usp_TransitionOrder @OrderID=@o6, @NewStatus=N'PROCESSING';
    EXEC dbo.usp_CreateShipment @OrderID=@o6, @CarrierID=@carrier1, @TrackingNo=N'DEMO-TRACK-06', @CarrierFee=18000, @WeightGrams=740, @ShipByDate=N'2026-10-27', @CreatedAt=N'2026-10-26T10:30:00', @ShipmentID=@ship6 OUTPUT;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship6, @EventTime=N'2026-10-26T11:00:00', @EventStatus=N'COLLECTED', @Location=N'Seller pickup', @Note=N'Parcel collected';
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship6, @EventTime=N'2026-10-26T15:00:00', @EventStatus=N'AT_HUB', @Location=N'Demo sorting hub', @Note=NULL;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship6, @EventTime=N'2026-10-27T09:00:00', @EventStatus=N'OUT_FOR_DELIVERY', @Location=N'Demo delivery zone', @Note=NULL;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship6, @EventTime=N'2026-10-27T10:00:00', @EventStatus=N'DELIVERED', @Location=NULL, @Note=N'Delivered to recipient';
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o7, @Method=N'COD', @CreatedAt=N'2026-10-27T09:05:00', @PaymentID=@pay10 OUTPUT, @ExpiresAt=NULL, @GatewayRef=NULL;
    EXEC dbo.usp_TransitionOrder @OrderID=@o7, @NewStatus=N'CONFIRMED';
    EXEC dbo.usp_TransitionOrder @OrderID=@o7, @NewStatus=N'PROCESSING';
    EXEC dbo.usp_CreateShipment @OrderID=@o7, @CarrierID=@carrier2, @TrackingNo=N'DEMO-TRACK-07', @CarrierFee=19000, @WeightGrams=830, @ShipByDate=N'2026-10-28', @CreatedAt=N'2026-10-27T10:30:00', @ShipmentID=@ship7 OUTPUT;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship7, @EventTime=N'2026-10-27T11:00:00', @EventStatus=N'COLLECTED', @Location=N'Seller pickup', @Note=N'Parcel collected';
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship7, @EventTime=N'2026-10-27T15:00:00', @EventStatus=N'AT_HUB', @Location=N'Demo sorting hub', @Note=NULL;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship7, @EventTime=N'2026-10-28T09:00:00', @EventStatus=N'OUT_FOR_DELIVERY', @Location=N'Demo delivery zone', @Note=NULL;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship7, @EventTime=N'2026-10-28T10:00:00', @EventStatus=N'DELIVERY_FAILED', @Location=NULL, @Note=N'Recipient unavailable; retry planned';
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o8, @Method=N'SHOPEEPAY', @CreatedAt=N'2026-10-28T09:05:00', @PaymentID=@pay11 OUTPUT, @ExpiresAt=N'2026-10-28T09:30:00', @GatewayRef=N'DEMO-PAY-11';
    EXEC dbo.usp_SetPaymentStatus @PaymentID=@pay11, @Status=N'EXPIRED', @FailureReason=N'Demo payment window expired';
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o8, @Method=N'BANK_TRANSFER', @CreatedAt=N'2026-10-28T09:40:00', @PaymentID=@pay12 OUTPUT, @ExpiresAt=N'2026-11-03T00:00:00', @GatewayRef=N'DEMO-PAY-12';
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o9, @Method=N'CARD', @CreatedAt=N'2026-10-29T09:05:00', @PaymentID=@pay13 OUTPUT, @ExpiresAt=N'2026-10-29T09:30:00', @GatewayRef=N'DEMO-PAY-13';
    EXEC dbo.usp_SetPaymentStatus @PaymentID=@pay13, @Status=N'SUCCESS', @ConfirmedAt=N'2026-10-29T09:10:00';
    EXEC dbo.usp_TransitionOrder @OrderID=@o9, @NewStatus=N'CONFIRMED';
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o10, @Method=N'COD', @CreatedAt=N'2026-10-30T09:05:00', @PaymentID=@pay14 OUTPUT, @ExpiresAt=NULL, @GatewayRef=NULL;
    EXEC dbo.usp_TransitionOrder @OrderID=@o10, @NewStatus=N'CONFIRMED';
    EXEC dbo.usp_TransitionOrder @OrderID=@o10, @NewStatus=N'PROCESSING';
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o11, @Method=N'CARD', @CreatedAt=N'2026-10-31T09:05:00', @PaymentID=@pay15 OUTPUT, @ExpiresAt=N'2026-10-31T09:30:00', @GatewayRef=N'DEMO-PAY-15';
    EXEC dbo.usp_SetPaymentStatus @PaymentID=@pay15, @Status=N'FAILED', @FailureReason=N'Demo decline';
    EXEC dbo.usp_TransitionOrder @OrderID=@o11, @NewStatus=N'CANCELLED';
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o12, @Method=N'NAPAS', @CreatedAt=N'2026-11-01T09:05:00', @PaymentID=@pay16 OUTPUT, @ExpiresAt=N'2026-11-01T09:30:00', @GatewayRef=N'DEMO-PAY-16';
    EXEC dbo.usp_SetPaymentStatus @PaymentID=@pay16, @Status=N'EXPIRED', @FailureReason=N'Demo payment window expired';
    EXEC dbo.usp_TransitionOrder @OrderID=@o12, @NewStatus=N'EXPIRED';
-- ===== 06_after_sales.sql =====
    DECLARE @review1 INT, @review2 INT, @review3 INT, @review4 INT, @review5 INT, @review6 INT, @review7 INT, @review8 INT;
    DECLARE @ret1 INT, @ret2 INT, @ret3 INT, @ret4 INT, @ret5 INT;
    DECLARE @returnLines dbo.ReturnLineInput; DECLARE @approvals dbo.ReturnApprovalInput;
    EXEC dbo.usp_CreateReview @BuyerAccountID=@a1, @OrderID=@o1, @ProductID=@p1, @Rating=5, @CreatedAt=N'2026-10-30T11:00:00', @ReviewID=@review1 OUTPUT, @Comment=N'Comfortable fabric';
    EXEC dbo.usp_CreateReview @BuyerAccountID=@a1, @OrderID=@o1, @ProductID=@p2, @Rating=4, @CreatedAt=N'2026-10-30T11:00:00', @ReviewID=@review2 OUTPUT, @Comment=N'Useful bag';
    EXEC dbo.usp_CreateReview @BuyerAccountID=@a1, @OrderID=@o2, @ProductID=@p3, @Rating=5, @CreatedAt=N'2026-10-30T11:00:00', @ReviewID=@review3 OUTPUT, @Comment=N'Works well';
    EXEC dbo.usp_CreateReview @BuyerAccountID=@a1, @OrderID=@o2, @ProductID=@p4, @Rating=3, @CreatedAt=N'2026-10-30T11:00:00', @ReviewID=@review4 OUTPUT, @Comment=N'Cable is shorter than expected';
    EXEC dbo.usp_CreateReview @BuyerAccountID=@a2, @OrderID=@o3, @ProductID=@p5, @Rating=4, @CreatedAt=N'2026-10-30T11:00:00', @ReviewID=@review5 OUTPUT, @Comment=N'Good packaging';
    EXEC dbo.usp_CreateReview @BuyerAccountID=@a3, @OrderID=@o4, @ProductID=@p7, @Rating=5, @CreatedAt=N'2026-10-30T11:00:00', @ReviewID=@review6 OUTPUT, @Comment=N'Paper quality is good';
    EXEC dbo.usp_CreateReview @BuyerAccountID=@a4, @OrderID=@o5, @ProductID=@p9, @Rating=4, @CreatedAt=N'2026-10-30T11:00:00', @ReviewID=@review7 OUTPUT, @Comment=N'Useful for home workouts';
    EXEC dbo.usp_CreateReview @BuyerAccountID=@a5, @OrderID=@o6, @ProductID=@p1, @Rating=3, @CreatedAt=N'2026-10-30T11:00:00', @ReviewID=@review8 OUTPUT, @Comment=NULL;
    DELETE FROM @returnLines; DELETE FROM @approvals;
    INSERT @returnLines([LineNo],RequestedQty) VALUES (1,1), (2,1);
    INSERT @approvals([LineNo],ApprovedQty) VALUES (1,1), (2,1);
    EXEC dbo.usp_CreateReturnRequest @BuyerAccountID=@a1, @OrderID=@o1, @Reason=N'Size exchange not available', @RequestedAt=N'2026-10-30T13:00:00', @Lines=@returnLines, @ReturnID=@ret1 OUTPUT;
    EXEC dbo.usp_ApproveReturn @ShopID=@shop1, @ReturnID=@ret1, @Status=N'APPROVED', @RefundAmount=175000, @Approvals=@approvals;
    EXEC dbo.usp_ApproveReturn @ShopID=@shop1, @ReturnID=@ret1, @Status=N'COMPLETED', @RefundAmount=175000, @Approvals=@approvals;
    DELETE FROM @returnLines; DELETE FROM @approvals;
    INSERT @returnLines([LineNo],RequestedQty) VALUES (1,2);
    INSERT @approvals([LineNo],ApprovedQty) VALUES (1,2);
    EXEC dbo.usp_CreateReturnRequest @BuyerAccountID=@a1, @OrderID=@o1, @Reason=N'Remaining shirts do not fit', @RequestedAt=N'2026-10-30T14:00:00', @Lines=@returnLines, @ReturnID=@ret2 OUTPUT;
    EXEC dbo.usp_ApproveReturn @ShopID=@shop1, @ReturnID=@ret2, @Status=N'APPROVED', @RefundAmount=190000, @Approvals=@approvals;
    DELETE FROM @returnLines; DELETE FROM @approvals;
    INSERT @returnLines([LineNo],RequestedQty) VALUES (1,1), (2,1);
    INSERT @approvals([LineNo],ApprovedQty) VALUES (1,0), (2,0);
    EXEC dbo.usp_CreateReturnRequest @BuyerAccountID=@a1, @OrderID=@o2, @Reason=N'Changed mind; request rejected', @RequestedAt=N'2026-10-31T15:00:00', @Lines=@returnLines, @ReturnID=@ret3 OUTPUT;
    EXEC dbo.usp_ApproveReturn @ShopID=@shop2, @ReturnID=@ret3, @Status=N'REJECTED', @RefundAmount=0, @Approvals=@approvals;
    DELETE FROM @returnLines; DELETE FROM @approvals;
    INSERT @returnLines([LineNo],RequestedQty) VALUES (1,1);
    INSERT @approvals([LineNo],ApprovedQty) VALUES (1,0);
    EXEC dbo.usp_CreateReturnRequest @BuyerAccountID=@a2, @OrderID=@o3, @Reason=N'Mug arrived chipped', @RequestedAt=N'2026-10-31T16:00:00', @Lines=@returnLines, @ReturnID=@ret4 OUTPUT;
    DELETE FROM @returnLines; DELETE FROM @approvals;
    INSERT @returnLines([LineNo],RequestedQty) VALUES (1,1);
    INSERT @approvals([LineNo],ApprovedQty) VALUES (1,1);
    EXEC dbo.usp_CreateReturnRequest @BuyerAccountID=@a3, @OrderID=@o4, @Reason=N'Notebook cover damaged', @RequestedAt=N'2026-10-31T17:00:00', @Lines=@returnLines, @ReturnID=@ret5 OUTPUT;
    EXEC dbo.usp_ApproveReturn @ShopID=@shop4, @ReturnID=@ret5, @Status=N'APPROVED', @RefundAmount=45000, @Approvals=@approvals;
-- ===== Acceptance checks before commit =====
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
    COMMIT TRANSACTION;
    SELECT 'PASS: O2 committed 253 sample rows across 22 tables.' AS Result;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

USE ShopeeDB_O3_Test;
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
