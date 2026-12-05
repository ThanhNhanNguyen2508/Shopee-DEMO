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
