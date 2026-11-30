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
