CREATE TRIGGER dbo.trg_OrderSnapshotsGuard ON dbo.SalesOrder
AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
IF EXISTS (SELECT 1 FROM deleted d LEFT JOIN inserted i ON i.OrderID=d.OrderID WHERE i.OrderID IS NULL)
        THROW 50106, 'R06: Historical orders cannot be deleted.', 1;
    IF EXISTS (SELECT OrderID,BuyerAccountID,ShopID,VoucherID,CreatedAt,DeliveryGroupCode,PaymentMode,RecipientNameSnapshot,RecipientPhoneSnapshot,StreetSnapshot,WardSnapshot,ProvinceSnapshot,ShippingFeeSnapshot,ShopVoucherDiscountSnapshot FROM inserted
               EXCEPT SELECT OrderID,BuyerAccountID,ShopID,VoucherID,CreatedAt,DeliveryGroupCode,PaymentMode,RecipientNameSnapshot,RecipientPhoneSnapshot,StreetSnapshot,WardSnapshot,ProvinceSnapshot,ShippingFeeSnapshot,ShopVoucherDiscountSnapshot FROM deleted)
        THROW 50106, 'R06: Accepted order snapshots and identity are immutable.', 1;
END;
GO

CREATE TRIGGER dbo.trg_OrderItemIntegrity ON dbo.OrderItem
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
IF EXISTS (SELECT 1 FROM deleted)
        THROW 50106, 'R06: Accepted order lines cannot be updated or deleted.', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.SalesOrder o ON o.OrderID=i.OrderID
               JOIN dbo.ProductVariant v ON v.VariantID=i.VariantID JOIN dbo.Product p ON p.ProductID=v.ProductID
               WHERE o.ShopID<>p.ShopID)
        THROW 50105, 'R05: Order line variant must belong to the order shop.', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.ProductVariant v ON v.VariantID=i.VariantID JOIN dbo.Product p ON p.ProductID=v.ProductID
               WHERE i.UnitPriceSnapshot<>v.Price OR i.ProductNameSnapshot<>p.Title OR i.VariantLabelSnapshot<>v.VariantLabel)
        THROW 50106, 'R06: New lines must capture current catalogue values.', 1;
END;
GO
