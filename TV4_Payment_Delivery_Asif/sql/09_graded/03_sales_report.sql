-- TV4 | Task 2.3.2 | Gross successful payments, not net revenue.
CREATE OR ALTER PROCEDURE dbo.usp_GetShopSalesReport
    @ShopID INT, @FromDate DATETIME2(3), @ToDateExclusive DATETIME2(3),
    @MinSuccessfulAmount DECIMAL(38,10)=0
AS
BEGIN
    SET NOCOUNT ON;
    IF @ShopID IS NULL OR @ShopID<=0 THROW 50301, 'ShopID must be a positive integer.', 1;
    IF NOT EXISTS(SELECT 1 FROM dbo.Shop WHERE ShopID=@ShopID) THROW 50201, 'Shop not found.', 1;
    IF @FromDate IS NULL OR @ToDateExclusive IS NULL OR @FromDate>=@ToDateExclusive
        THROW 50314, 'Report requires a nonempty date range [FromDate, ToDateExclusive).', 1;
    IF @MinSuccessfulAmount IS NULL OR @MinSuccessfulAmount<0 OR @MinSuccessfulAmount<>FLOOR(@MinSuccessfulAmount)
        THROW 50315, 'Minimum gross paid amount must be a nonnegative whole VND amount.', 1;
    SELECT s.ShopID,s.ShopName,p.Method,COUNT_BIG(*) AS PaidOrders,SUM(p.Amount) AS GrossPaidAmount
    FROM dbo.Shop s JOIN dbo.SalesOrder o ON o.ShopID=s.ShopID
    JOIN dbo.PaymentAttempt p ON p.OrderID=o.OrderID
    WHERE s.ShopID=@ShopID AND o.OrderStatus='DELIVERED' AND p.Status='SUCCESS'
      AND p.ConfirmedAt>=@FromDate AND p.ConfirmedAt<@ToDateExclusive
    GROUP BY s.ShopID,s.ShopName,p.Method
    HAVING SUM(p.Amount)>=@MinSuccessfulAmount
    ORDER BY GrossPaidAmount DESC,p.Method ASC;
END;
GO
