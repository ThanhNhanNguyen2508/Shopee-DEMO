-- TV3 | Task 2.4.1 | Cursor operates on immutable order-line snapshots.
CREATE OR ALTER FUNCTION dbo.fn_CalculateOrderAmount(@OrderID INT)
RETURNS DECIMAL(19,0)
AS
BEGIN
    IF @OrderID IS NULL OR @OrderID<=0 RETURN NULL;
    DECLARE @Fee DECIMAL(19,0), @Discount DECIMAL(19,0), @VoucherID INT;
    SELECT @Fee=ShippingFeeSnapshot,@Discount=ShopVoucherDiscountSnapshot,@VoucherID=VoucherID
    FROM dbo.SalesOrder WHERE OrderID=@OrderID;
    IF @Fee IS NULL OR @Discount IS NULL OR @Fee<0 OR @Discount<0 OR (@VoucherID IS NULL AND @Discount<>0) RETURN NULL;
    DECLARE @Qty INT,@Unit DECIMAL(19,0),@Subtotal DECIMAL(38,0)=0,@Line DECIMAL(38,0),@Valid BIT=1,@Seen BIT=0;
    DECLARE lines CURSOR LOCAL FORWARD_ONLY READ_ONLY FOR
        SELECT Quantity,UnitPriceSnapshot FROM dbo.OrderItem WHERE OrderID=@OrderID ORDER BY [LineNo];
    OPEN lines;
    FETCH NEXT FROM lines INTO @Qty,@Unit;
    WHILE @@FETCH_STATUS=0
    BEGIN
        SET @Seen=1;
        IF @Qty IS NULL OR @Qty<=0 OR @Unit IS NULL OR @Unit<=0 SET @Valid=0;
        ELSE
        BEGIN
            SET @Line=CONVERT(DECIMAL(19,0),@Qty)*@Unit;
            SET @Subtotal=@Subtotal+@Line;
            IF @Subtotal>9999999999999999999 SET @Valid=0;
        END;
        IF @Valid=0 BREAK;
        FETCH NEXT FROM lines INTO @Qty,@Unit;
    END;
    CLOSE lines;
    DEALLOCATE lines;
    IF @Seen=0 OR @Valid=0 OR @Discount>@Subtotal RETURN NULL;
    DECLARE @Payable DECIMAL(38,0)=@Subtotal+@Fee-@Discount;
    IF @Payable<0 OR @Payable>9999999999999999999 RETURN NULL;
    RETURN CONVERT(DECIMAL(19,0),@Payable);
END;
GO
-- TV5 | Task 2.4.2 | Cursor accumulates approved units across requests.
CREATE OR ALTER FUNCTION dbo.fn_ReturnableQuantity(@OrderID INT,@LineNo INT)
RETURNS INT
AS
BEGIN
    IF @OrderID IS NULL OR @LineNo IS NULL OR @OrderID<=0 OR @LineNo<=0 RETURN NULL;
    DECLARE @Purchased INT;
    SELECT @Purchased=Quantity FROM dbo.OrderItem WHERE OrderID=@OrderID AND [LineNo]=@LineNo;
    IF @Purchased IS NULL OR @Purchased<=0 RETURN NULL;
    DECLARE @Approved INT,@Requested INT,@Total BIGINT=0,@Valid BIT=1;
    DECLARE returns_cursor CURSOR LOCAL FORWARD_ONLY READ_ONLY FOR
        SELECT ApprovedQty,RequestedQty FROM dbo.ReturnItem WHERE OrderID=@OrderID AND [LineNo]=@LineNo ORDER BY ReturnID;
    OPEN returns_cursor;
    FETCH NEXT FROM returns_cursor INTO @Approved,@Requested;
    WHILE @@FETCH_STATUS=0
    BEGIN
        IF @Approved IS NULL OR @Requested IS NULL OR @Requested<=0 OR @Approved<0 OR @Approved>@Requested SET @Valid=0;
        ELSE
        BEGIN
            SET @Total=@Total+CONVERT(BIGINT,@Approved);
            IF @Total>@Purchased SET @Valid=0;
        END;
        IF @Valid=0 BREAK;
        FETCH NEXT FROM returns_cursor INTO @Approved,@Requested;
    END;
    CLOSE returns_cursor;
    DEALLOCATE returns_cursor;
    IF @Valid=0 RETURN NULL;
    RETURN CONVERT(INT,@Purchased-@Total);
END;
GO
