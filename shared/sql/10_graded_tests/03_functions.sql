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
IF DB_NAME()<>'ShopeeDB_O3_Test' OR @@TRANCOUNT<>0 THROW 51301,'Use the isolated O3 scratch database and a fresh connection.',1;
DECLARE @OrderID INT=(SELECT OrderID FROM dbo.SalesOrder WHERE DeliveryGroupCode='DEMO-ORDER-06');
DECLARE @Returned INT=(SELECT OrderID FROM dbo.SalesOrder WHERE DeliveryGroupCode='DEMO-CHECKOUT-01-S1');
DECLARE @Partial INT=(SELECT OrderID FROM dbo.SalesOrder WHERE DeliveryGroupCode='DEMO-ORDER-04');
IF ISNULL(dbo.fn_CalculateOrderAmount(@OrderID),-1)<>195000 THROW 51399,'Expected historical payable 195000.',1;
IF EXISTS(SELECT 1 FROM dbo.v_OrderFinancials f WHERE ISNULL(dbo.fn_CalculateOrderAmount(f.OrderID),-1)<>f.AmountPayable) THROW 51399,'Order function mismatch.',1;
IF dbo.fn_CalculateOrderAmount(NULL) IS NOT NULL OR dbo.fn_CalculateOrderAmount(-1) IS NOT NULL OR dbo.fn_CalculateOrderAmount(2147483647) IS NOT NULL THROW 51399,'Invalid order must yield NULL.',1;
IF ISNULL(dbo.fn_ReturnableQuantity(@Returned,1),-1)<>0 OR ISNULL(dbo.fn_ReturnableQuantity(@Partial,1),-1)<>3 OR ISNULL(dbo.fn_ReturnableQuantity(@OrderID,1),-1)<>2 THROW 51399,'Returnable function fixture mismatch.',1;
IF EXISTS(SELECT 1 FROM dbo.OrderItem i OUTER APPLY(SELECT COALESCE(SUM(CONVERT(BIGINT,r.ApprovedQty)),0) AS Approved FROM dbo.ReturnItem r WHERE r.OrderID=i.OrderID AND r.[LineNo]=i.[LineNo]) a WHERE ISNULL(dbo.fn_ReturnableQuantity(i.OrderID,i.[LineNo]),-1)<>i.Quantity-a.Approved) THROW 51399,'Returnable function mismatch.',1;
IF dbo.fn_ReturnableQuantity(NULL,1) IS NOT NULL OR dbo.fn_ReturnableQuantity(@OrderID,0) IS NOT NULL OR dbo.fn_ReturnableQuantity(@OrderID,2147483647) IS NOT NULL OR dbo.fn_ReturnableQuantity(@OrderID,NULL) IS NOT NULL THROW 51399,'Invalid returnable input must yield NULL.',1;
SELECT o.DeliveryGroupCode,dbo.fn_CalculateOrderAmount(o.OrderID) AS CursorAmount,f.AmountPayable AS ViewAmount FROM dbo.SalesOrder o JOIN dbo.v_OrderFinancials f ON f.OrderID=o.OrderID ORDER BY o.OrderID;
SELECT o.DeliveryGroupCode,i.[LineNo],i.Quantity,dbo.fn_ReturnableQuantity(i.OrderID,i.[LineNo]) AS Remaining FROM dbo.OrderItem i JOIN dbo.SalesOrder o ON o.OrderID=i.OrderID ORDER BY i.OrderID,i.[LineNo];
SELECT 'PASS: both cursor functions, all 12 orders and 22 lines, invalid inputs' AS Result;
GO
