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
SELECT 'PASS: O2 exact baseline and current-state invariants' AS Result;
GO
