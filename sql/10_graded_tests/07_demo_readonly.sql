USE ShopeeDB;
GO
DECLARE @Shop INT=(SELECT p.ShopID FROM dbo.Product p JOIN dbo.ProductVariant v ON v.ProductID=p.ProductID WHERE v.SKU='DEMO-P01-A');
DECLARE @Order INT=(SELECT OrderID FROM dbo.SalesOrder WHERE DeliveryGroupCode='DEMO-ORDER-06');
DECLARE @ReturnOrder INT=(SELECT OrderID FROM dbo.SalesOrder WHERE DeliveryGroupCode='DEMO-CHECKOUT-01-S1');
EXEC dbo.usp_SearchProductVariants @ShopID=@Shop,@Keyword=N'Cotton',@SortBy='PRICE',@SortDirection='ASC';
EXEC dbo.usp_GetShopSalesReport @Shop,'2026-10-01','2026-12-01',0;
EXEC dbo.usp_GetShopSalesReport @Shop,'2026-10-01','2026-12-01',200000;
SELECT dbo.fn_CalculateOrderAmount(@Order) AS Expected195000,dbo.fn_ReturnableQuantity(@ReturnOrder,1) AS Expected0,dbo.fn_ReturnableQuantity(@Order,1) AS Expected2;
GO
