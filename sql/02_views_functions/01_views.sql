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
