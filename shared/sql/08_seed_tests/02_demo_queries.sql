USE ShopeeDB;
GO
-- Read-only queries: no mutation; use stable fixture keys instead of assuming identity values.
SELECT s.ShopName,p.Title,v.SKU,v.VariantLabel,v.Price,v.PhysicalStock,v.ReservedStock,v.AvailableStock,p.ListingStatus
FROM dbo.v_ProductVariantAvailability v JOIN dbo.Product p ON p.ProductID=v.ProductID JOIN dbo.Shop s ON s.ShopID=p.ShopID ORDER BY s.ShopName,p.Title,v.SKU;
SELECT o.DeliveryGroupCode,a.Username,s.ShopName,o.OrderStatus,o.PaymentMode,f.ItemSubtotal,f.ShippingFeeSnapshot,f.ShopVoucherDiscountSnapshot,f.AmountPayable
FROM dbo.SalesOrder o JOIN dbo.Account a ON a.AccountID=o.BuyerAccountID JOIN dbo.Shop s ON s.ShopID=o.ShopID JOIN dbo.v_OrderFinancials f ON f.OrderID=o.OrderID ORDER BY o.CreatedAt,o.OrderID;
SELECT o.DeliveryGroupCode,p.Method,p.Status,p.Amount,p.CreatedAt,p.ConfirmedAt FROM dbo.PaymentAttempt p JOIN dbo.SalesOrder o ON o.OrderID=p.OrderID ORDER BY o.OrderID,p.CreatedAt;
SELECT s.TrackingNo,s.CurrentStatus,e.EventNo,e.EventStatus,e.EventTime,e.Location,e.Note FROM dbo.Shipment s JOIN dbo.ShipmentEvent e ON e.ShipmentID=s.ShipmentID ORDER BY s.TrackingNo,e.EventNo;
SELECT o.DeliveryGroupCode,i.[LineNo],i.Quantity,COALESCE(SUM(r.ApprovedQty),0) AS ApprovedQty,i.Quantity-COALESCE(SUM(r.ApprovedQty),0) AS ReturnableQty FROM dbo.OrderItem i JOIN dbo.SalesOrder o ON o.OrderID=i.OrderID LEFT JOIN dbo.ReturnItem r ON r.OrderID=i.OrderID AND r.[LineNo]=i.[LineNo] GROUP BY o.DeliveryGroupCode,i.[LineNo],i.Quantity ORDER BY o.DeliveryGroupCode,i.[LineNo];
-- Reference result for the future O3 report (all shops, Oct-Nov baseline; not graded procedure).
SELECT s.ShopName,p.Method,COUNT(*) AS PaidOrders,SUM(p.Amount) AS GrossPaidAmount FROM dbo.Shop s JOIN dbo.SalesOrder o ON o.ShopID=s.ShopID JOIN dbo.PaymentAttempt p ON p.OrderID=o.OrderID WHERE o.OrderStatus='DELIVERED' AND p.Status='SUCCESS' AND p.ConfirmedAt>='2026-10-01' AND p.ConfirmedAt<'2026-12-01' GROUP BY s.ShopName,p.Method ORDER BY GrossPaidAmount DESC,s.ShopName,p.Method;
SELECT p.Title,r.AverageRating FROM dbo.Product p JOIN dbo.v_ProductRating r ON r.ProductID=p.ProductID ORDER BY p.ProductID;
SELECT s.ShopName,r.AverageShopRating FROM dbo.Shop s JOIN dbo.v_ShopRating r ON r.ShopID=s.ShopID ORDER BY s.ShopID;
GO
