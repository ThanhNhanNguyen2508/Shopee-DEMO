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
DECLARE @Order1 INT=(SELECT OrderID FROM dbo.SalesOrder WHERE DeliveryGroupCode='DEMO-CHECKOUT-01-S1');
DECLARE @Order2 INT=(SELECT OrderID FROM dbo.SalesOrder WHERE DeliveryGroupCode='DEMO-CHECKOUT-01-S2');
DECLARE @Order6 INT=(SELECT OrderID FROM dbo.SalesOrder WHERE DeliveryGroupCode='DEMO-ORDER-06');
DECLARE @Return1 INT=(SELECT ReturnID FROM dbo.ReturnRequest WHERE OrderID=@Order1 AND Status='COMPLETED');
DECLARE @Ship INT=(SELECT s.ShipmentID FROM dbo.Shipment s JOIN dbo.SalesOrder o ON o.OrderID=s.OrderID WHERE o.DeliveryGroupCode='DEMO-ORDER-07');
IF @Ship IS NULL OR @Return1 IS NULL OR @Order6 IS NULL THROW 51399,'Trigger fixtures missing.',1;
IF ISNULL(dbo.fn_ReturnableQuantity(@Order1,1),-1)<>0 THROW 51399,'R10 positive baseline not found.',1;
-- Valid set-based insert, then update, on two requests for the same purchased line.
BEGIN TRY
    BEGIN TRANSACTION; EXEC dbo.usp_AcquireWriteLock;
    DECLARE @R1 INT,@R2 INT;
    INSERT dbo.ReturnRequest(OrderID,Reason,Status,RequestedAt,RefundAmount) VALUES(@Order6,N'O3 test one','APPROVED','2026-11-02',0);
    SET @R1=CONVERT(INT,SCOPE_IDENTITY());
    INSERT dbo.ReturnRequest(OrderID,Reason,Status,RequestedAt,RefundAmount) VALUES(@Order6,N'O3 test two','APPROVED','2026-11-02',0);
    SET @R2=CONVERT(INT,SCOPE_IDENTITY());
    INSERT dbo.ReturnItem(ReturnID,OrderID,[LineNo],RequestedQty,ApprovedQty) VALUES(@R1,@Order6,1,1,1),(@R2,@Order6,1,1,1);
    IF ISNULL(dbo.fn_ReturnableQuantity(@Order6,1),-1)<>0 THROW 51399,'R10 valid multi-row insert mismatch.',1;
    UPDATE dbo.ReturnItem SET ApprovedQty=0 WHERE ReturnID IN (@R1,@R2);
    IF ISNULL(dbo.fn_ReturnableQuantity(@Order6,1),-1)<>2 THROW 51399,'R10 multi-row update mismatch.',1;
    ROLLBACK TRANSACTION;
    SELECT 'PASS: R10 valid multi-row insert and update' AS Result;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION; THROW;
END CATCH;

-- R10 cumulative update excess
BEGIN TRY
    BEGIN TRANSACTION; EXEC dbo.usp_AcquireWriteLock;
    UPDATE dbo.ReturnItem SET RequestedQty=2,ApprovedQty=2 WHERE ReturnID=@Return1 AND OrderID=@Order1 AND [LineNo]=1;
    ROLLBACK TRANSACTION;
    THROW 51399, 'Expected rejection did not occur: R10 cumulative update excess.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50110 THROW;
    SELECT 'PASS: R10 cumulative update excess' AS Result, ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS Detail;
END CATCH;

-- R10 cumulative multi-row insert excess
BEGIN TRY
    BEGIN TRANSACTION; EXEC dbo.usp_AcquireWriteLock;
    INSERT dbo.ReturnRequest(OrderID,Reason,Status,RequestedAt,RefundAmount) VALUES(@Order6,N'O3 excess one','APPROVED','2026-11-02',0); SET @R1=CONVERT(INT,SCOPE_IDENTITY()); INSERT dbo.ReturnRequest(OrderID,Reason,Status,RequestedAt,RefundAmount) VALUES(@Order6,N'O3 excess two','APPROVED','2026-11-02',0); SET @R2=CONVERT(INT,SCOPE_IDENTITY()); INSERT dbo.ReturnItem(ReturnID,OrderID,[LineNo],RequestedQty,ApprovedQty) VALUES(@R1,@Order6,1,2,2),(@R2,@Order6,1,2,2);
    ROLLBACK TRANSACTION;
    THROW 51399, 'Expected rejection did not occur: R10 cumulative multi-row insert excess.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50110 THROW;
    SELECT 'PASS: R10 cumulative multi-row insert excess' AS Result, ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS Detail;
END CATCH;

-- R12 wrong original order
BEGIN TRY
    BEGIN TRANSACTION; EXEC dbo.usp_AcquireWriteLock;
    INSERT dbo.ReturnItem(ReturnID,OrderID,[LineNo],RequestedQty,ApprovedQty) VALUES(@Return1,@Order2,1,1,0);
    ROLLBACK TRANSACTION;
    THROW 51399, 'Expected rejection did not occur: R12 wrong original order.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50112 THROW;
    SELECT 'PASS: R12 wrong original order' AS Result, ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS Detail;
END CATCH;

-- Derived cache: valid INSERT -> UPDATE -> DELETE. Roll back the complete demo.
DECLARE @Next INT=(SELECT MAX(EventNo)+1 FROM dbo.ShipmentEvent WHERE ShipmentID=@Ship);
DECLARE @LastTime DATETIME2(3)=(SELECT MAX(EventTime) FROM dbo.ShipmentEvent WHERE ShipmentID=@Ship);
DECLARE @NewTime DATETIME2(3)=DATEADD(hour,1,@LastTime);
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@Ship,@EventTime=@NewTime,@EventStatus='AT_HUB';
    IF NOT EXISTS(SELECT 1 FROM dbo.Shipment WHERE ShipmentID=@Ship AND CurrentStatus='AT_HUB') THROW 51399,'Derived insert mismatch.',1;
    EXEC dbo.usp_CorrectShipmentEvent @ShipmentID=@Ship,@EventNo=@Next,@EventTime=@NewTime,@EventStatus='OUT_FOR_DELIVERY';
    IF NOT EXISTS(SELECT 1 FROM dbo.Shipment WHERE ShipmentID=@Ship AND CurrentStatus='OUT_FOR_DELIVERY') THROW 51399,'Derived update mismatch.',1;
    EXEC dbo.usp_CorrectShipmentEvent @ShipmentID=@Ship,@EventNo=@Next,@Delete=1;
    IF NOT EXISTS(SELECT 1 FROM dbo.Shipment WHERE ShipmentID=@Ship AND CurrentStatus='DELIVERY_FAILED') THROW 51399,'Derived delete mismatch.',1;
    ROLLBACK TRANSACTION;
    SELECT 'PASS: CurrentStatus recomputed after INSERT, UPDATE, DELETE' AS Result;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION; THROW;
END CATCH;

-- R08 nonchronological event
BEGIN TRY
    BEGIN TRANSACTION; EXEC dbo.usp_AcquireWriteLock;
    INSERT dbo.ShipmentEvent(ShipmentID,EventNo,EventTime,EventStatus) VALUES(@Ship,@Next,DATEADD(day,-1,@LastTime),'AT_HUB');
    ROLLBACK TRANSACTION;
    THROW 51399, 'Expected rejection did not occur: R08 nonchronological event.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50108 THROW;
    SELECT 'PASS: R08 nonchronological event' AS Result, ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS Detail;
END CATCH;

-- R08 confirmed milestone deletion
BEGIN TRY
    BEGIN TRANSACTION; EXEC dbo.usp_AcquireWriteLock;
    DELETE dbo.ShipmentEvent WHERE ShipmentID=@Ship AND EventNo=1;
    ROLLBACK TRANSACTION;
    THROW 51399, 'Expected rejection did not occur: R08 confirmed milestone deletion.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50108 THROW;
    SELECT 'PASS: R08 confirmed milestone deletion' AS Result, ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS Detail;
END CATCH;

IF ISNULL(dbo.fn_ReturnableQuantity(@Order1,1),-1)<>0 OR ISNULL(dbo.fn_ReturnableQuantity(@Order6,1),-1)<>2 OR NOT EXISTS(SELECT 1 FROM dbo.Shipment WHERE ShipmentID=@Ship AND CurrentStatus='DELIVERY_FAILED') THROW 51399,'Trigger test leaked changes.',1;
SELECT 'PASS: both graded trigger groups' AS Result;
GO
