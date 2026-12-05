CREATE PROCEDURE dbo.usp_CreateReview
@BuyerAccountID INT, @OrderID INT, @ProductID INT, @Rating INT, @CreatedAt DATETIME2(3), @ReviewID INT OUTPUT, @Comment NVARCHAR(2000)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        INSERT dbo.Review(OrderID,ProductID,BuyerAccountID,Rating,Comment,CreatedAt) VALUES(@OrderID,@ProductID,@BuyerAccountID,@Rating,@Comment,@CreatedAt);
        SET @ReviewID=CONVERT(INT,SCOPE_IDENTITY());
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_CreateReturnRequest
@BuyerAccountID INT, @OrderID INT, @Reason NVARCHAR(500), @RequestedAt DATETIME2(3), @Lines dbo.ReturnLineInput READONLY, @ReturnID INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        IF NOT EXISTS (SELECT 1 FROM dbo.SalesOrder WHERE OrderID=@OrderID AND BuyerAccountID=@BuyerAccountID AND CreatedAt<=@RequestedAt)
            THROW 50112, 'R12: Only the original buyer may request a return for this order.', 1;
        IF NOT EXISTS(SELECT 1 FROM @Lines) THROW 50112, 'R12: Return request must contain at least one line.', 1;
        IF EXISTS (SELECT 1 FROM @Lines l LEFT JOIN dbo.OrderItem oi ON oi.OrderID=@OrderID AND oi.[LineNo]=l.[LineNo] WHERE oi.OrderID IS NULL)
            THROW 50112, 'R12: Return request references a missing original order line.', 1;
        INSERT dbo.ReturnRequest(OrderID,Reason,Status,RequestedAt,RefundAmount) VALUES(@OrderID,@Reason,'REQUESTED',@RequestedAt,0);
        SET @ReturnID=CONVERT(INT,SCOPE_IDENTITY());
        INSERT dbo.ReturnItem(ReturnID,OrderID,[LineNo],RequestedQty,ApprovedQty) SELECT @ReturnID,@OrderID,[LineNo],RequestedQty,0 FROM @Lines;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_ApproveReturn
@ShopID INT, @ReturnID INT, @Status VARCHAR(16), @RefundAmount DECIMAL(19,0), @Approvals dbo.ReturnApprovalInput READONLY
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        DECLARE @OldStatus VARCHAR(16);
        SELECT @OldStatus=r.Status FROM dbo.ReturnRequest r JOIN dbo.SalesOrder o ON o.OrderID=r.OrderID WHERE r.ReturnID=@ReturnID AND o.ShopID=@ShopID;
        IF @OldStatus IS NULL THROW 50112, 'R12: Return request must belong to the processing shop.', 1;
        IF @Status IS NULL OR NOT ((@OldStatus='REQUESTED' AND @Status IN ('APPROVED','REJECTED')) OR (@OldStatus='APPROVED' AND @Status IN ('APPROVED','COMPLETED')))
            THROW 50112, 'Return status transition is not allowed.', 1;
        IF EXISTS (SELECT [LineNo] FROM @Approvals EXCEPT SELECT [LineNo] FROM dbo.ReturnItem WHERE ReturnID=@ReturnID)
         OR EXISTS (SELECT [LineNo] FROM dbo.ReturnItem WHERE ReturnID=@ReturnID EXCEPT SELECT [LineNo] FROM @Approvals)
            THROW 50112, 'Approval must specify exactly the lines of the return request.', 1;
        IF @Status='REJECTED' AND EXISTS (SELECT 1 FROM @Approvals WHERE ApprovedQty<>0) THROW 50110, 'Rejected return must approve zero units.', 1;
        IF @Status IN ('APPROVED','COMPLETED') AND NOT EXISTS (SELECT 1 FROM @Approvals WHERE ApprovedQty>0) THROW 50110, 'Approved return must contain an approved quantity.', 1;
        IF @Status='COMPLETED' AND (EXISTS(SELECT 1 FROM @Approvals a JOIN dbo.ReturnItem i ON i.ReturnID=@ReturnID AND i.[LineNo]=a.[LineNo] WHERE a.ApprovedQty<>i.ApprovedQty)
            OR EXISTS (SELECT 1 FROM dbo.ReturnRequest WHERE ReturnID=@ReturnID AND RefundAmount<>@RefundAmount))
            THROW 50110, 'Completion must preserve the approved quantities and refund amount.', 1;
        UPDATE i SET ApprovedQty=a.ApprovedQty FROM dbo.ReturnItem i JOIN @Approvals a ON a.[LineNo]=i.[LineNo] WHERE i.ReturnID=@ReturnID;
        UPDATE dbo.ReturnRequest SET Status=@Status,RefundAmount=@RefundAmount WHERE ReturnID=@ReturnID;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
