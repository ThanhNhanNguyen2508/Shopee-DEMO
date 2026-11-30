CREATE PROCEDURE dbo.usp_SaveVoucher
@ShopID INT, @Code NVARCHAR(60), @DiscountType VARCHAR(8), @DiscountValue DECIMAL(19,4),
@MinSpend DECIMAL(19,0), @MaxDiscount DECIMAL(19,0), @StartAt DATETIME2(3), @EndAt DATETIME2(3), @UsageLimit INT, @VoucherID INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        IF @VoucherID IS NULL
        BEGIN
            INSERT dbo.ShopVoucher(ShopID,Code,DiscountType,DiscountValue,MinSpend,MaxDiscount,StartAt,EndAt,UsageLimit)
            VALUES(@ShopID,@Code,@DiscountType,@DiscountValue,@MinSpend,@MaxDiscount,@StartAt,@EndAt,@UsageLimit);
            SET @VoucherID=CONVERT(INT,SCOPE_IDENTITY());
        END
        ELSE
        BEGIN
            IF NOT EXISTS(SELECT 1 FROM dbo.ShopVoucher WHERE VoucherID=@VoucherID AND ShopID=@ShopID) THROW 50111, 'R11: Voucher does not belong to the shop.', 1;
            IF @UsageLimit<(SELECT COUNT_BIG(*) FROM dbo.SalesOrder WHERE VoucherID=@VoucherID AND OrderStatus IN ('CREATED','CONFIRMED','PROCESSING','SHIPPED','DELIVERED'))
                THROW 50111, 'R11: Usage limit cannot be lower than existing counted orders.', 1;
            UPDATE dbo.ShopVoucher SET Code=@Code,DiscountType=@DiscountType,DiscountValue=@DiscountValue,MinSpend=@MinSpend,MaxDiscount=@MaxDiscount,StartAt=@StartAt,EndAt=@EndAt,UsageLimit=@UsageLimit WHERE VoucherID=@VoucherID;
        END;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_ValidateVoucherForOrder
@VoucherID INT, @ShopID INT, @CreatedAt DATETIME2(3), @ItemSubtotal DECIMAL(19,0), @Discount DECIMAL(19,0) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
IF @@TRANCOUNT=0 OR APPLOCK_MODE('public','ShopeeDB.Write','Transaction')<>'Exclusive'
        THROW 50200, 'Voucher validation requires the shared write lock.', 1;
    SET @Discount=0;
    IF @VoucherID IS NULL RETURN;
    DECLARE @Type VARCHAR(8), @Value DECIMAL(19,4), @Cap DECIMAL(19,0), @Limit INT;
    SELECT @Type=DiscountType,@Value=DiscountValue,@Cap=MaxDiscount,@Limit=UsageLimit FROM dbo.ShopVoucher
    WHERE VoucherID=@VoucherID AND ShopID=@ShopID AND @CreatedAt>=StartAt AND @CreatedAt<EndAt AND @ItemSubtotal>=MinSpend;
    IF @Type IS NULL THROW 50111, 'R11: Voucher shop, period or minimum spend is not eligible.', 1;
    IF (SELECT COUNT_BIG(*) FROM dbo.SalesOrder WHERE VoucherID=@VoucherID AND OrderStatus IN ('CREATED','CONFIRMED','PROCESSING','SHIPPED','DELIVERED'))>=@Limit
        THROW 50111, 'R11: Voucher usage limit reached.', 1;
    DECLARE @raw DECIMAL(38,4);
    SET @raw=CASE WHEN @Type='FIXED' THEN @Value ELSE ROUND(@ItemSubtotal*(CAST(CASE WHEN @Type='PERCENT' THEN @Value ELSE 0 END AS DECIMAL(9,4))/CAST(100 AS DECIMAL(5,0))),0) END;
    SET @Discount=CAST(CASE WHEN @raw>@Cap AND @Cap<=@ItemSubtotal THEN @Cap WHEN @raw>@ItemSubtotal THEN @ItemSubtotal ELSE @raw END AS DECIMAL(19,0));
END;
GO
