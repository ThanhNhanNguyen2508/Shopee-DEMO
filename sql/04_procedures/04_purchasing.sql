CREATE PROCEDURE dbo.usp_SetCartItem
@BuyerAccountID INT, @VariantID INT, @Quantity INT, @UpdatedAt DATETIME2(3)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        DECLARE @CartID INT;
        SELECT @CartID=CartID FROM dbo.Cart WHERE BuyerAccountID=@BuyerAccountID;
        IF @CartID IS NULL THROW 50201, 'Buyer cart not found.', 1;
        IF @Quantity IS NULL OR @Quantity<0 THROW 50202, 'Cart quantity must be zero or positive.', 1;
        IF @Quantity=0 DELETE dbo.CartItem WHERE CartID=@CartID AND VariantID=@VariantID;
        ELSE
        BEGIN
            UPDATE dbo.CartItem SET Quantity=@Quantity WHERE CartID=@CartID AND VariantID=@VariantID;
            IF @@ROWCOUNT=0 INSERT dbo.CartItem(CartID,VariantID,Quantity) VALUES(@CartID,@VariantID,@Quantity);
        END;
        UPDATE dbo.Cart SET UpdatedAt=@UpdatedAt WHERE CartID=@CartID;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_PlaceOrder
@BuyerAccountID INT, @ShopID INT, @DeliveryGroupCode NVARCHAR(80), @PaymentMode VARCHAR(16),
@CreatedAt DATETIME2(3), @ShippingFee DECIMAL(19,0), @Lines dbo.OrderLineInput READONLY, @OrderID INT OUTPUT,
@VoucherID INT=NULL, @AddressID INT=NULL, @RecipientName NVARCHAR(120)=NULL, @RecipientPhone VARCHAR(16)=NULL,
@Street NVARCHAR(250)=NULL, @Ward NVARCHAR(120)=NULL, @Province NVARCHAR(120)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        IF NOT EXISTS (SELECT 1 FROM dbo.Account a JOIN dbo.BuyerProfile b ON b.AccountID=a.AccountID
                       WHERE a.AccountID=@BuyerAccountID AND a.AccountStatus='ACTIVE' AND b.BuyingStatus='ACTIVE')
            THROW 50101, 'R01: Buyer account and buying profile must both be active.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.Shop WHERE ShopID=@ShopID AND ShopStatus='ACTIVE')
            THROW 50101, 'R01: Only active shops accept new orders.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.ShopCarrier sc JOIN dbo.Carrier c ON c.CarrierID=sc.CarrierID WHERE sc.ShopID=@ShopID AND sc.IsEnabled=1 AND c.Status='ACTIVE')
            THROW 50113, 'R13: Shop must have an enabled active carrier.', 1;
        IF NOT EXISTS (SELECT 1 FROM @Lines) THROW 50117, 'R17: An order must contain at least one line.', 1;
        IF EXISTS (SELECT 1 FROM @Lines l LEFT JOIN dbo.ProductVariant v ON v.VariantID=l.VariantID LEFT JOIN dbo.Product p ON p.ProductID=v.ProductID
            WHERE v.VariantID IS NULL OR p.ShopID<>@ShopID OR p.ListingStatus<>'ACTIVE')
            THROW 50105, 'R05: All order lines must be active listings in the selected shop.', 1;
        IF EXISTS (SELECT 1 FROM @Lines l JOIN dbo.ProductVariant v ON v.VariantID=l.VariantID WHERE l.Quantity>v.PhysicalStock-v.ReservedStock)
            THROW 50104, 'R04: Insufficient available stock.', 1;
        IF @AddressID IS NOT NULL
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.Address WHERE AddressID=@AddressID AND AccountID=@BuyerAccountID)
                THROW 50102, 'R02: Saved address must belong to the buyer.', 1;
            SELECT @RecipientName=ReceiverName,@RecipientPhone=ReceiverPhone,@Street=StreetDetail,@Ward=Ward,@Province=Province
            FROM dbo.Address WHERE AddressID=@AddressID;
        END;
        IF @RecipientName IS NULL OR @RecipientPhone IS NULL OR @Street IS NULL OR @Ward IS NULL OR @Province IS NULL
            THROW 50102, 'R02: Complete delivery details are required.', 1;
        DECLARE @Subtotal DECIMAL(19,0), @Discount DECIMAL(19,0);
        SELECT @Subtotal=SUM(CAST(l.Quantity AS DECIMAL(19,0))*v.Price) FROM @Lines l JOIN dbo.ProductVariant v ON v.VariantID=l.VariantID;
        EXEC dbo.usp_ValidateVoucherForOrder @VoucherID,@ShopID,@CreatedAt,@Subtotal,@Discount OUTPUT;
        IF @ShippingFee IS NULL OR @ShippingFee<0 OR @Discount<0 OR @Discount>@Subtotal
            THROW 50117, 'R17: Invalid shipping fee or discount.', 1;
        -- Fail before writing if the final amount exceeds the agreed money domain.
        DECLARE @Payable DECIMAL(19,0)=@Subtotal+@ShippingFee-@Discount;
        INSERT dbo.SalesOrder(BuyerAccountID,ShopID,VoucherID,CreatedAt,OrderStatus,DeliveryGroupCode,PaymentMode,
            RecipientNameSnapshot,RecipientPhoneSnapshot,StreetSnapshot,WardSnapshot,ProvinceSnapshot,ShippingFeeSnapshot,ShopVoucherDiscountSnapshot)
        VALUES(@BuyerAccountID,@ShopID,@VoucherID,@CreatedAt,'CREATED',@DeliveryGroupCode,@PaymentMode,@RecipientName,@RecipientPhone,@Street,@Ward,@Province,@ShippingFee,@Discount);
        SET @OrderID=CONVERT(INT,SCOPE_IDENTITY());
        INSERT dbo.OrderItem(OrderID,LineNo,VariantID,Quantity,ProductNameSnapshot,VariantLabelSnapshot,UnitPriceSnapshot)
        SELECT @OrderID,CONVERT(INT,ROW_NUMBER() OVER(ORDER BY l.VariantID)),l.VariantID,l.Quantity,p.Title,v.VariantLabel,v.Price
        FROM @Lines l JOIN dbo.ProductVariant v ON v.VariantID=l.VariantID JOIN dbo.Product p ON p.ProductID=v.ProductID;
        UPDATE v SET ReservedStock=v.ReservedStock+l.Quantity FROM dbo.ProductVariant v JOIN @Lines l ON l.VariantID=v.VariantID;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_TransitionOrder
@OrderID INT, @NewStatus VARCHAR(16)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        DECLARE @Old VARCHAR(16), @Mode VARCHAR(16);
        SELECT @Old=OrderStatus,@Mode=PaymentMode FROM dbo.SalesOrder WHERE OrderID=@OrderID;
        IF @Old IS NULL THROW 50201, 'Order not found.', 1;
        IF @NewStatus IS NULL OR NOT ((@Old='CREATED' AND @NewStatus='CONFIRMED') OR (@Old='CONFIRMED' AND @NewStatus='PROCESSING')
         OR (@Old IN ('CREATED','CONFIRMED','PROCESSING') AND @NewStatus IN ('SHIPPED','CANCELLED','EXPIRED')) OR (@Old='SHIPPED' AND @NewStatus='DELIVERED'))
            THROW 50104, 'Order status transition is not allowed.', 1;
        IF @NewStatus IN ('CANCELLED','EXPIRED')
        BEGIN
            IF EXISTS (SELECT 1 FROM dbo.PaymentAttempt WHERE OrderID=@OrderID AND Status='SUCCESS')
                THROW 50104, 'Paid order cancellation/expiry is blocked because refunds are outside the current scope.', 1;
            IF @NewStatus='EXPIRED' AND @Mode<>'PREPAID_ONLINE' THROW 50104, 'Only unpaid online orders can expire.', 1;
            IF EXISTS (SELECT 1 FROM dbo.Shipment WHERE OrderID=@OrderID AND CollectedAt IS NOT NULL) THROW 50104, 'Collected orders cannot be cancelled or expired.', 1;
        END;
        IF @NewStatus='SHIPPED' AND NOT EXISTS (SELECT 1 FROM dbo.Shipment WHERE OrderID=@OrderID AND CollectedAt IS NOT NULL)
            THROW 50108, 'R08: SHIPPED requires confirmed collection.', 1;
        IF @NewStatus='DELIVERED' AND NOT EXISTS (SELECT 1 FROM dbo.Shipment WHERE OrderID=@OrderID AND DeliveredAt IS NOT NULL)
            THROW 50108, 'R08: DELIVERED requires confirmed delivery.', 1;
        IF @NewStatus IN ('SHIPPED','CANCELLED','EXPIRED')
        BEGIN
            ;WITH qty AS (SELECT VariantID,SUM(CONVERT(BIGINT,Quantity)) AS Q FROM dbo.OrderItem WHERE OrderID=@OrderID GROUP BY VariantID)
            UPDATE v SET ReservedStock=v.ReservedStock-q.Q,PhysicalStock=v.PhysicalStock-CASE WHEN @NewStatus='SHIPPED' THEN q.Q ELSE 0 END
            FROM dbo.ProductVariant v JOIN qty q ON q.VariantID=v.VariantID;
        END;
        UPDATE dbo.SalesOrder SET OrderStatus=@NewStatus WHERE OrderID=@OrderID;
        IF @NewStatus IN ('CANCELLED','EXPIRED')
            UPDATE dbo.PaymentAttempt SET Status=CASE WHEN @NewStatus='EXPIRED' THEN 'EXPIRED' ELSE 'FAILED' END,FailureReason=N'Order closed before handover.'
            WHERE OrderID=@OrderID AND Status='PENDING';
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
