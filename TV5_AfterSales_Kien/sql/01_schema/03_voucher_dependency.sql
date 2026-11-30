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
