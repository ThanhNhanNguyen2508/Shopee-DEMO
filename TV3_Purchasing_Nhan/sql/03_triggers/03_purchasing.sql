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
