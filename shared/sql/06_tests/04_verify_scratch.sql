USE ShopeeDB_O1_Test;
GO
SET NOCOUNT ON;
DECLARE @expected TABLE (TableName SYSNAME,ColumnName SYSNAME,PRIMARY KEY(TableName,ColumnName));
INSERT @expected VALUES
(N'Account',N'AccountID'),
(N'Account',N'Username'),
(N'Account',N'Email'),
(N'Account',N'Phone'),
(N'Account',N'PasswordHash'),
(N'Account',N'AccountStatus'),
(N'Account',N'IsAdmin'),
(N'Account',N'CreatedAt'),
(N'BuyerProfile',N'AccountID'),
(N'BuyerProfile',N'NotifyPreference'),
(N'BuyerProfile',N'BuyingStatus'),
(N'BuyerProfile',N'ActivatedAt'),
(N'SellerProfile',N'AccountID'),
(N'SellerProfile',N'VerificationStatus'),
(N'SellerProfile',N'BusinessRegNo'),
(N'SellerProfile',N'SellerType'),
(N'SellerProfile',N'ActivatedAt'),
(N'Address',N'AddressID'),
(N'Address',N'AccountID'),
(N'Address',N'ReceiverName'),
(N'Address',N'ReceiverPhone'),
(N'Address',N'StreetDetail'),
(N'Address',N'Ward'),
(N'Address',N'Province'),
(N'Address',N'IsDefault'),
(N'Shop',N'ShopID'),
(N'Shop',N'SellerAccountID'),
(N'Shop',N'ShopName'),
(N'Shop',N'Description'),
(N'Shop',N'FollowerCount'),
(N'Shop',N'ShopStatus'),
(N'Shop',N'CreatedAt'),
(N'Category',N'CategoryID'),
(N'Category',N'CategoryName'),
(N'Category',N'ParentCategoryID'),
(N'Product',N'ProductID'),
(N'Product',N'ShopID'),
(N'Product',N'CategoryID'),
(N'Product',N'Title'),
(N'Product',N'Description'),
(N'Product',N'Brand'),
(N'Product',N'Condition'),
(N'Product',N'ListingStatus'),
(N'Product',N'CreatedAt'),
(N'ProductVariant',N'VariantID'),
(N'ProductVariant',N'ProductID'),
(N'ProductVariant',N'VariantLabel'),
(N'ProductVariant',N'SKU'),
(N'ProductVariant',N'Color'),
(N'ProductVariant',N'Size'),
(N'ProductVariant',N'Price'),
(N'ProductVariant',N'PhysicalStock'),
(N'ProductVariant',N'ReservedStock'),
(N'ProductImage',N'ProductID'),
(N'ProductImage',N'ImageURL'),
(N'ProductImage',N'IsCover'),
(N'ShopVoucher',N'VoucherID'),
(N'ShopVoucher',N'ShopID'),
(N'ShopVoucher',N'Code'),
(N'ShopVoucher',N'DiscountType'),
(N'ShopVoucher',N'DiscountValue'),
(N'ShopVoucher',N'MinSpend'),
(N'ShopVoucher',N'MaxDiscount'),
(N'ShopVoucher',N'StartAt'),
(N'ShopVoucher',N'EndAt'),
(N'ShopVoucher',N'UsageLimit'),
(N'Cart',N'CartID'),
(N'Cart',N'BuyerAccountID'),
(N'Cart',N'CreatedAt'),
(N'Cart',N'UpdatedAt'),
(N'CartItem',N'CartID'),
(N'CartItem',N'VariantID'),
(N'CartItem',N'Quantity'),
(N'SalesOrder',N'OrderID'),
(N'SalesOrder',N'BuyerAccountID'),
(N'SalesOrder',N'ShopID'),
(N'SalesOrder',N'VoucherID'),
(N'SalesOrder',N'CreatedAt'),
(N'SalesOrder',N'OrderStatus'),
(N'SalesOrder',N'DeliveryGroupCode'),
(N'SalesOrder',N'PaymentMode'),
(N'SalesOrder',N'RecipientNameSnapshot'),
(N'SalesOrder',N'RecipientPhoneSnapshot'),
(N'SalesOrder',N'StreetSnapshot'),
(N'SalesOrder',N'WardSnapshot'),
(N'SalesOrder',N'ProvinceSnapshot'),
(N'SalesOrder',N'ShippingFeeSnapshot'),
(N'SalesOrder',N'ShopVoucherDiscountSnapshot'),
(N'OrderItem',N'OrderID'),
(N'OrderItem',N'LineNo'),
(N'OrderItem',N'VariantID'),
(N'OrderItem',N'Quantity'),
(N'OrderItem',N'ProductNameSnapshot'),
(N'OrderItem',N'VariantLabelSnapshot'),
(N'OrderItem',N'UnitPriceSnapshot'),
(N'PaymentAttempt',N'PaymentID'),
(N'PaymentAttempt',N'OrderID'),
(N'PaymentAttempt',N'Method'),
(N'PaymentAttempt',N'Amount'),
(N'PaymentAttempt',N'Status'),
(N'PaymentAttempt',N'CreatedAt'),
(N'PaymentAttempt',N'ExpiresAt'),
(N'PaymentAttempt',N'ConfirmedAt'),
(N'PaymentAttempt',N'GatewayRef'),
(N'PaymentAttempt',N'FailureReason'),
(N'Carrier',N'CarrierID'),
(N'Carrier',N'CarrierName'),
(N'Carrier',N'HotlinePhone'),
(N'Carrier',N'TrackingURL'),
(N'Carrier',N'SupportsCOD'),
(N'Carrier',N'Status'),
(N'ShopCarrier',N'ShopID'),
(N'ShopCarrier',N'CarrierID'),
(N'ShopCarrier',N'EnabledAt'),
(N'ShopCarrier',N'IsEnabled'),
(N'Shipment',N'ShipmentID'),
(N'Shipment',N'OrderID'),
(N'Shipment',N'CarrierID'),
(N'Shipment',N'TrackingNo'),
(N'Shipment',N'CarrierFee'),
(N'Shipment',N'WeightGrams'),
(N'Shipment',N'ShipByDate'),
(N'Shipment',N'CreatedAt'),
(N'Shipment',N'CollectedAt'),
(N'Shipment',N'DeliveredAt'),
(N'Shipment',N'CurrentStatus'),
(N'ShipmentEvent',N'ShipmentID'),
(N'ShipmentEvent',N'EventNo'),
(N'ShipmentEvent',N'EventTime'),
(N'ShipmentEvent',N'EventStatus'),
(N'ShipmentEvent',N'Location'),
(N'ShipmentEvent',N'Note'),
(N'Review',N'ReviewID'),
(N'Review',N'OrderID'),
(N'Review',N'ProductID'),
(N'Review',N'BuyerAccountID'),
(N'Review',N'Rating'),
(N'Review',N'Comment'),
(N'Review',N'CreatedAt'),
(N'ReturnRequest',N'ReturnID'),
(N'ReturnRequest',N'OrderID'),
(N'ReturnRequest',N'Reason'),
(N'ReturnRequest',N'Status'),
(N'ReturnRequest',N'RequestedAt'),
(N'ReturnRequest',N'RefundAmount'),
(N'ReturnItem',N'ReturnID'),
(N'ReturnItem',N'OrderID'),
(N'ReturnItem',N'LineNo'),
(N'ReturnItem',N'RequestedQty'),
(N'ReturnItem',N'ApprovedQty');
IF (SELECT COUNT(*) FROM sys.tables WHERE is_ms_shipped=0)<>22 THROW 50900,'Expected exactly 22 user tables.',1;
IF EXISTS(SELECT TableName,ColumnName FROM @expected EXCEPT SELECT t.name,c.name FROM sys.tables t JOIN sys.columns c ON c.object_id=t.object_id WHERE t.schema_id=SCHEMA_ID('dbo'))
 OR EXISTS(SELECT t.name,c.name FROM sys.tables t JOIN sys.columns c ON c.object_id=t.object_id WHERE t.schema_id=SCHEMA_ID('dbo') EXCEPT SELECT TableName,ColumnName FROM @expected)
 THROW 50900,'Schema column manifest mismatch.',1;
IF (SELECT COUNT(*) FROM sys.key_constraints WHERE type='PK' AND parent_object_id IN (SELECT object_id FROM sys.tables WHERE schema_id=SCHEMA_ID('dbo')))<>22 THROW 50900,'Missing primary keys.',1;
IF EXISTS(SELECT 1 FROM sys.foreign_keys WHERE is_disabled=1 OR is_not_trusted=1) OR EXISTS(SELECT 1 FROM sys.check_constraints WHERE is_disabled=1 OR is_not_trusted=1)
 THROW 50900,'A foreign key or CHECK is disabled or untrusted.',1;
IF EXISTS(SELECT 1 FROM sys.triggers WHERE parent_class=1 AND is_disabled=1) THROW 50900,'A DML trigger is disabled.',1;
IF (SELECT COUNT(*) FROM sys.indexes WHERE is_unique=1 AND has_filter=1 AND is_disabled=0 AND name IN ('UX_Account_Email','UX_Address_Default','UX_ProductImage_Cover','UX_PaymentAttempt_Success'))<>4
 THROW 50900,'Missing required filtered unique index.',1;
IF (SELECT COUNT(*) FROM sys.views WHERE schema_id=SCHEMA_ID('dbo') AND name IN ('v_ProductVariantAvailability','v_OrderLineAmounts','v_OrderFinancials','v_ProductRating','v_ShopRating'))<>5
 THROW 50900,'Missing derived views.',1;
SELECT 'PASS: expected tables, columns, primary keys and selected integrity objects' AS Result;
SELECT t.name AS TableName, SUM(CASE WHEN i.index_id IN (0,1) THEN p.rows ELSE 0 END) AS ApproxRows
FROM sys.tables t JOIN sys.indexes i ON i.object_id=t.object_id JOIN sys.partitions p ON p.object_id=i.object_id AND p.index_id=i.index_id
WHERE t.is_ms_shipped=0 GROUP BY t.name ORDER BY t.name;
SELECT (SELECT COUNT(*) FROM sys.foreign_keys) AS ForeignKeys,(SELECT COUNT(*) FROM sys.check_constraints) AS CheckConstraints,
 (SELECT COUNT(*) FROM sys.triggers WHERE parent_class=1) AS Triggers,(SELECT COUNT(*) FROM sys.procedures WHERE schema_id=SCHEMA_ID('dbo')) AS Procedures;
GO

-- Run after O1, O2 or O3. Change USE to ShopeeDB_O1_Test to audit scratch data.
USE ShopeeDB_O1_Test;
GO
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
GO
