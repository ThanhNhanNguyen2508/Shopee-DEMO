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
