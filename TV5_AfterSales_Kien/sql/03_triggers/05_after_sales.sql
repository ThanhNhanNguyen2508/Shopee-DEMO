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
