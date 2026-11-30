CREATE PROCEDURE dbo.usp_CreateCarrier
@CarrierName NVARCHAR(120), @HotlinePhone VARCHAR(16), @TrackingURL NVARCHAR(400), @SupportsCOD BIT, @CarrierID INT OUTPUT, @Status VARCHAR(16)='ACTIVE'
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        INSERT dbo.Carrier(CarrierName,HotlinePhone,TrackingURL,SupportsCOD,Status) VALUES(@CarrierName,@HotlinePhone,@TrackingURL,@SupportsCOD,@Status);
        SET @CarrierID=CONVERT(INT,SCOPE_IDENTITY());
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_SetCarrierConfig
@CarrierID INT, @ChangedAt DATETIME2(3), @ShopID INT=NULL, @IsEnabled BIT=NULL, @CarrierStatus VARCHAR(16)=NULL, @SupportsCOD BIT=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        IF NOT EXISTS(SELECT 1 FROM dbo.Carrier WHERE CarrierID=@CarrierID) THROW 50201, 'Carrier not found.', 1;
        IF (@ShopID IS NULL AND @IsEnabled IS NOT NULL) OR (@ShopID IS NOT NULL AND @IsEnabled IS NULL)
            THROW 50113, 'R13: Shop ID and enabled flag must be supplied together.', 1;
        UPDATE dbo.Carrier SET Status=COALESCE(@CarrierStatus,Status),SupportsCOD=COALESCE(@SupportsCOD,SupportsCOD) WHERE CarrierID=@CarrierID;
        IF @ShopID IS NOT NULL
        BEGIN
            UPDATE dbo.ShopCarrier SET IsEnabled=@IsEnabled,EnabledAt=CASE WHEN IsEnabled=0 AND @IsEnabled=1 THEN @ChangedAt ELSE EnabledAt END WHERE ShopID=@ShopID AND CarrierID=@CarrierID;
            IF @@ROWCOUNT=0 INSERT dbo.ShopCarrier(ShopID,CarrierID,EnabledAt,IsEnabled) VALUES(@ShopID,@CarrierID,@ChangedAt,@IsEnabled);
        END;
        IF EXISTS (SELECT 1 FROM dbo.Shop s WHERE s.ShopStatus='ACTIVE' AND NOT EXISTS
            (SELECT 1 FROM dbo.ShopCarrier sc JOIN dbo.Carrier c ON c.CarrierID=sc.CarrierID WHERE sc.ShopID=s.ShopID AND sc.IsEnabled=1 AND c.Status='ACTIVE'))
            THROW 50113, 'R13: Cannot remove the last enabled active carrier of an active shop.', 1;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_CreatePaymentAttempt
@OrderID INT, @Method VARCHAR(20), @CreatedAt DATETIME2(3), @PaymentID INT OUTPUT, @ExpiresAt DATETIME2(3)=NULL, @GatewayRef NVARCHAR(120)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        DECLARE @Amount DECIMAL(19,0);
        SELECT @Amount=AmountPayable FROM dbo.v_OrderFinancials WHERE OrderID=@OrderID;
        IF @Amount IS NULL THROW 50201, 'Order not found.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.OrderItem WHERE OrderID=@OrderID) THROW 50117, 'Order has no lines.', 1;
        INSERT dbo.PaymentAttempt(OrderID,Method,Amount,Status,CreatedAt,ExpiresAt,ConfirmedAt,GatewayRef,FailureReason)
        VALUES(@OrderID,@Method,@Amount,'PENDING',@CreatedAt,@ExpiresAt,NULL,@GatewayRef,NULL);
        SET @PaymentID=CONVERT(INT,SCOPE_IDENTITY());
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_SetPaymentStatus
@PaymentID INT, @Status VARCHAR(16), @ConfirmedAt DATETIME2(3)=NULL, @CashCollected BIT=0,
@GatewayRef NVARCHAR(120)=NULL, @FailureReason NVARCHAR(250)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        DECLARE @Method VARCHAR(20), @Old VARCHAR(16);
        SELECT @Method=Method,@Old=Status FROM dbo.PaymentAttempt WHERE PaymentID=@PaymentID;
        IF @Old IS NULL THROW 50201, 'Payment attempt not found.', 1;
        IF @Old<>'PENDING' OR @Status IS NULL OR @Status NOT IN ('SUCCESS','FAILED','EXPIRED')
            THROW 50114, 'R14: Only pending attempts may become successful, failed or expired.', 1;
        IF @Status='SUCCESS' AND @Method='COD' AND ISNULL(@CashCollected,0)<>1
            THROW 50107, 'R07: COD success requires carrier-confirmed cash collection.', 1;
        UPDATE dbo.PaymentAttempt SET Status=@Status,ConfirmedAt=@ConfirmedAt,GatewayRef=COALESCE(@GatewayRef,GatewayRef),FailureReason=@FailureReason WHERE PaymentID=@PaymentID;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_CreateShipment
@OrderID INT, @CarrierID INT, @TrackingNo NVARCHAR(100), @CarrierFee DECIMAL(19,0), @WeightGrams INT,
@ShipByDate DATE, @CreatedAt DATETIME2(3), @ShipmentID INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        IF NOT EXISTS (SELECT 1 FROM dbo.SalesOrder o JOIN dbo.ShopCarrier sc ON sc.ShopID=o.ShopID AND sc.CarrierID=@CarrierID
            JOIN dbo.Carrier c ON c.CarrierID=sc.CarrierID WHERE o.OrderID=@OrderID AND o.OrderStatus IN ('CREATED','CONFIRMED','PROCESSING')
            AND @CreatedAt>=o.CreatedAt AND sc.IsEnabled=1 AND sc.EnabledAt<=@CreatedAt AND c.Status='ACTIVE' AND (o.PaymentMode<>'COD' OR c.SupportsCOD=1))
            THROW 50113, 'R13: Shipment requires an eligible order and an enabled active carrier supporting its payment mode.', 1;
        INSERT dbo.Shipment(OrderID,CarrierID,TrackingNo,CarrierFee,WeightGrams,ShipByDate,CreatedAt,CollectedAt,DeliveredAt)
        VALUES(@OrderID,@CarrierID,@TrackingNo,@CarrierFee,@WeightGrams,@ShipByDate,@CreatedAt,NULL,NULL);
        SET @ShipmentID=CONVERT(INT,SCOPE_IDENTITY());
        INSERT dbo.ShipmentEvent(ShipmentID,EventNo,EventTime,EventStatus,Location,Note) VALUES(@ShipmentID,1,@CreatedAt,'CREATED',NULL,NULL);
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_AppendShipmentEvent
@ShipmentID INT, @EventTime DATETIME2(3), @EventStatus VARCHAR(20), @Location NVARCHAR(200)=NULL, @Note NVARCHAR(500)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        DECLARE @OrderID INT,@EventNo INT,@OrderStatus VARCHAR(16);
        SELECT @OrderID=s.OrderID,@OrderStatus=o.OrderStatus FROM dbo.Shipment s JOIN dbo.SalesOrder o ON o.OrderID=s.OrderID WHERE s.ShipmentID=@ShipmentID;
        IF @OrderID IS NULL THROW 50201, 'Shipment not found.', 1;
        IF @OrderStatus IN ('CANCELLED','EXPIRED','DELIVERED') OR @EventStatus='CREATED'
            THROW 50108, 'R08: Cannot append events to a closed shipment or repeat CREATED.', 1;
        SELECT @EventNo=MAX(EventNo)+1 FROM dbo.ShipmentEvent WHERE ShipmentID=@ShipmentID;
        INSERT dbo.ShipmentEvent(ShipmentID,EventNo,EventTime,EventStatus,Location,Note) VALUES(@ShipmentID,@EventNo,@EventTime,@EventStatus,@Location,@Note);
        IF @EventStatus='COLLECTED' EXEC dbo.usp_TransitionOrder @OrderID,'SHIPPED';
        IF @EventStatus='DELIVERED' EXEC dbo.usp_TransitionOrder @OrderID,'DELIVERED';
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_CorrectShipmentEvent
@ShipmentID INT, @EventNo INT, @Delete BIT=0, @EventTime DATETIME2(3)=NULL, @EventStatus VARCHAR(20)=NULL,
@Location NVARCHAR(200)=NULL, @Note NVARCHAR(500)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        IF @Delete=1 DELETE dbo.ShipmentEvent WHERE ShipmentID=@ShipmentID AND EventNo=@EventNo;
        ELSE UPDATE dbo.ShipmentEvent SET EventTime=@EventTime,EventStatus=@EventStatus,Location=@Location,Note=@Note WHERE ShipmentID=@ShipmentID AND EventNo=@EventNo;
        IF @@ROWCOUNT=0 THROW 50201, 'Shipment event not found.', 1;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
