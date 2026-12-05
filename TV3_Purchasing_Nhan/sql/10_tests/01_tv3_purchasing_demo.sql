-- TV3 | Purchasing demo + regression script (R01, R02, R04, R05, R06, R13, R17, lifecycle, fn_CalculateOrderAmount).
-- Target : the seeded O3 scratch database ShopeeDB_O3_Test (shared/sql/10_graded_tests/00_build_o3_scratch.sql),
--          after applying TV3_Purchasing_Nhan/sql/12_upgrade/01_apply_tv3_upgrade.sql.
-- Effect : NET ZERO on data. Negative cases fail before writing; positive cases run inside one outer
--          transaction that is rolled back at the end. Only IDENTITY counters may advance.
-- Run    : sqlcmd -S localhost -E -b -i TV3_Purchasing_Nhan/sql/10_tests/01_tv3_purchasing_demo.sql
USE ShopeeDB_O3_Test;
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
IF DB_NAME()<>N'ShopeeDB_O3_Test' OR @@TRANCOUNT<>0 THROW 51501, 'Use the isolated O3 scratch database and a fresh connection.', 1;

-------------------------------------------------------------------------------------------------
-- 0. Fixture lookup from the O2 seed (no hard-coded IDs).
-------------------------------------------------------------------------------------------------
DECLARE @Order06 INT, @Buyer INT, @Shop INT, @Addr INT, @OtherAddr INT, @Variant INT, @ForeignVariant INT,
        @Suspended INT, @Delivered INT, @Dummy INT, @NewOrder INT, @Before INT, @After INT, @Msg NVARCHAR(400);
DECLARE @lines dbo.OrderLineInput, @empty dbo.OrderLineInput, @foreign dbo.OrderLineInput, @huge dbo.OrderLineInput;
SELECT @Order06=OrderID, @Buyer=BuyerAccountID, @Shop=ShopID FROM dbo.SalesOrder WHERE DeliveryGroupCode=N'DEMO-ORDER-06';
SELECT TOP (1) @Addr=AddressID FROM dbo.Address WHERE AccountID=@Buyer ORDER BY IsDefault DESC, AddressID;
SELECT TOP (1) @OtherAddr=AddressID FROM dbo.Address WHERE AccountID<>@Buyer ORDER BY AddressID;
SELECT TOP (1) @Variant=v.VariantID FROM dbo.ProductVariant v JOIN dbo.Product p ON p.ProductID=v.ProductID
WHERE p.ShopID=@Shop AND p.ListingStatus='ACTIVE' AND v.PhysicalStock-v.ReservedStock>=2 ORDER BY v.VariantID;
SELECT TOP (1) @ForeignVariant=v.VariantID FROM dbo.ProductVariant v JOIN dbo.Product p ON p.ProductID=v.ProductID
WHERE p.ShopID<>@Shop AND p.ListingStatus='ACTIVE' ORDER BY v.VariantID;
SELECT TOP (1) @Suspended=b.AccountID FROM dbo.BuyerProfile b JOIN dbo.Account a ON a.AccountID=b.AccountID
WHERE b.BuyingStatus<>'ACTIVE' OR a.AccountStatus<>'ACTIVE' ORDER BY b.AccountID;
SELECT TOP (1) @Delivered=OrderID FROM dbo.SalesOrder WHERE OrderStatus='DELIVERED' ORDER BY OrderID;
IF @Order06 IS NULL OR @Addr IS NULL OR @OtherAddr IS NULL OR @Variant IS NULL OR @ForeignVariant IS NULL OR @Suspended IS NULL OR @Delivered IS NULL
    THROW 51502, 'Seed fixture not found. Build the O3 scratch database with the O2 dataset first.', 1;
INSERT @lines VALUES (@Variant, 2);
INSERT @foreign VALUES (@ForeignVariant, 1);
INSERT @huge SELECT @Variant, 2147483647;
PRINT CONCAT(N'Fixture: buyer=', @Buyer, N' shop=', @Shop, N' address=', @Addr, N' variant=', @Variant, N' suspendedBuyer=', @Suspended);

-------------------------------------------------------------------------------------------------
-- 1. Negative cases: each must be rejected with the documented error number.
-------------------------------------------------------------------------------------------------
BEGIN TRY
    EXEC dbo.usp_PlaceOrder @Suspended, @Shop, N'TV3-N1', 'PREPAID_ONLINE', '2026-11-20', 15000, @lines, @Dummy OUTPUT,
         @RecipientName=N'Test', @RecipientPhone='0900000001', @Street=N'Street', @Ward=N'Ward', @Province=N'Province';
    THROW 51599, 'Expected rejection N1.', 1;
END TRY BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50101 THROW;
    PRINT CONCAT(N'PASS N1  R01 suspended buyer rejected        -> ', ERROR_NUMBER(), N' ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    EXEC dbo.usp_PlaceOrder @Buyer, @Shop, N'TV3-N2', 'PREPAID_ONLINE', '2026-11-20', 15000, @lines, @Dummy OUTPUT, @AddressID=@OtherAddr;
    THROW 51599, 'Expected rejection N2.', 1;
END TRY BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50102 THROW;
    PRINT CONCAT(N'PASS N2  R02 another buyer''s address        -> ', ERROR_NUMBER(), N' ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    EXEC dbo.usp_PlaceOrder @Buyer, @Shop, N'TV3-N3', 'PREPAID_ONLINE', '2026-11-20', 15000, @foreign, @Dummy OUTPUT, @AddressID=@Addr;
    THROW 51599, 'Expected rejection N3.', 1;
END TRY BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50105 THROW;
    PRINT CONCAT(N'PASS N3  R05 variant of another shop         -> ', ERROR_NUMBER(), N' ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    EXEC dbo.usp_PlaceOrder @Buyer, @Shop, N'TV3-N4', 'PREPAID_ONLINE', '2026-11-20', 15000, @huge, @Dummy OUTPUT, @AddressID=@Addr;
    THROW 51599, 'Expected rejection N4.', 1;
END TRY BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50104 THROW;
    PRINT CONCAT(N'PASS N4  R04 quantity above available stock  -> ', ERROR_NUMBER(), N' ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    EXEC dbo.usp_PlaceOrder @Buyer, @Shop, N'TV3-N5', 'PREPAID_ONLINE', '2026-11-20', 15000, @empty, @Dummy OUTPUT, @AddressID=@Addr;
    THROW 51599, 'Expected rejection N5.', 1;
END TRY BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50117 THROW;
    PRINT CONCAT(N'PASS N5  R17 order without lines             -> ', ERROR_NUMBER(), N' ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    EXEC dbo.usp_PlaceOrder @Buyer, @Shop, N'TV3-N6', 'PREPAID_ONLINE', '2026-11-20', -1, @lines, @Dummy OUTPUT, @AddressID=@Addr;
    THROW 51599, 'Expected rejection N6.', 1;
END TRY BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50117 THROW;
    PRINT CONCAT(N'PASS N6  R17 negative shipping fee           -> ', ERROR_NUMBER(), N' ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    EXEC dbo.usp_PlaceOrder @Buyer, @Shop, N'TV3-N7', 'CASH', '2026-11-20', 15000, @lines, @Dummy OUTPUT, @AddressID=@Addr;
    THROW 51599, 'Expected rejection N7.', 1;
END TRY BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50130 THROW;
    PRINT CONCAT(N'PASS N7  invalid payment mode                -> ', ERROR_NUMBER(), N' ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    EXEC dbo.usp_PlaceOrder @Buyer, @Shop, N'TV3-N8', 'PREPAID_ONLINE', '2026-11-20', 15000, @lines, @Dummy OUTPUT,
         @RecipientName=N'Test', @RecipientPhone='09-ABC', @Street=N'Street', @Ward=N'Ward', @Province=N'Province';
    THROW 51599, 'Expected rejection N8.', 1;
END TRY BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50102 THROW;
    PRINT CONCAT(N'PASS N8  R02 invalid recipient phone         -> ', ERROR_NUMBER(), N' ', ERROR_MESSAGE());
END CATCH;

-- Direct DML follows the lock protocol; the trigger must still reject it.
BEGIN TRY
    BEGIN TRANSACTION; EXEC dbo.usp_AcquireWriteLock;
    UPDATE dbo.OrderItem SET UnitPriceSnapshot=UnitPriceSnapshot+1 WHERE OrderID=@Order06 AND [LineNo]=1;
    COMMIT TRANSACTION;
    THROW 51599, 'Expected rejection N9.', 1;
END TRY BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50106 THROW;
    PRINT CONCAT(N'PASS N9  R06 edit of an order-line snapshot  -> ', ERROR_NUMBER(), N' ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    BEGIN TRANSACTION; EXEC dbo.usp_AcquireWriteLock;
    UPDATE dbo.SalesOrder SET StreetSnapshot=N'Rewritten street' WHERE OrderID=@Order06;
    COMMIT TRANSACTION;
    THROW 51599, 'Expected rejection N10.', 1;
END TRY BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50106 THROW;
    PRINT CONCAT(N'PASS N10 R02/R06 edit of address snapshot    -> ', ERROR_NUMBER(), N' ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    BEGIN TRANSACTION; EXEC dbo.usp_AcquireWriteLock;
    DELETE dbo.SalesOrder WHERE OrderID=@Order06;
    COMMIT TRANSACTION;
    THROW 51599, 'Expected rejection N11.', 1;
END TRY BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER() NOT IN (50106,547) THROW;
    PRINT CONCAT(N'PASS N11 R06 delete of a historical order    -> ', ERROR_NUMBER(), N' ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    BEGIN TRANSACTION; EXEC dbo.usp_AcquireWriteLock;
    UPDATE dbo.SalesOrder SET OrderStatus='CREATED' WHERE OrderID=@Delivered;
    COMMIT TRANSACTION;
    THROW 51599, 'Expected rejection N12.', 1;
END TRY BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50104 THROW;
    PRINT CONCAT(N'PASS N12 lifecycle: direct DELIVERED->CREATED -> ', ERROR_NUMBER(), N' ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    EXEC dbo.usp_TransitionOrder @Delivered, 'CANCELLED';
    THROW 51599, 'Expected rejection N13.', 1;
END TRY BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50104 THROW;
    PRINT CONCAT(N'PASS N13 lifecycle: cancel a delivered order -> ', ERROR_NUMBER(), N' ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    BEGIN TRANSACTION; EXEC dbo.usp_AcquireWriteLock;
    INSERT dbo.OrderItem(OrderID,[LineNo],VariantID,Quantity,ProductNameSnapshot,VariantLabelSnapshot,UnitPriceSnapshot)
    SELECT @Order06, 99, v.VariantID, 1, p.Title, v.VariantLabel, v.Price
    FROM dbo.ProductVariant v JOIN dbo.Product p ON p.ProductID=v.ProductID WHERE v.VariantID=@Variant;
    COMMIT TRANSACTION;
    THROW 51599, 'Expected rejection N14.', 1;
END TRY BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>50106 THROW;
    PRINT CONCAT(N'PASS N14 R06 append a line to an old order   -> ', ERROR_NUMBER(), N' ', ERROR_MESSAGE());
END CATCH;

-------------------------------------------------------------------------------------------------
-- 2. Positive end-to-end flow inside ONE outer transaction, rolled back at the end.
-------------------------------------------------------------------------------------------------
DECLARE @ReservedBefore INT, @PhysicalBefore INT, @Price DECIMAL(19,0), @Sku NVARCHAR(80), @Label NVARCHAR(120),
        @Color NVARCHAR(80), @Size NVARCHAR(80), @Street NVARCHAR(250), @CartLines INT;
SELECT @ReservedBefore=ReservedStock, @PhysicalBefore=PhysicalStock, @Price=Price, @Sku=SKU, @Label=VariantLabel, @Color=Color, @Size=Size
FROM dbo.ProductVariant WHERE VariantID=@Variant;
SELECT @Street=StreetDetail FROM dbo.Address WHERE AddressID=@Addr;

BEGIN TRANSACTION;
    -- P1 cart does not reserve stock (R04)
    EXEC dbo.usp_SetCartItem @Buyer, @Variant, 2, '2026-11-20T08:00:00';
    IF (SELECT ReservedStock FROM dbo.ProductVariant WHERE VariantID=@Variant)<>@ReservedBefore THROW 51598, 'P1 cart reserved stock.', 1;
    PRINT N'PASS P1  cart line saved; ReservedStock unchanged (R04)';

    -- P2 checkout from the saved address; reservation, snapshots, cart cleanup
    EXEC dbo.usp_PlaceOrder @Buyer, @Shop, N'TV3-P2', 'PREPAID_ONLINE', '2026-11-20T09:00:00', 15000, @lines, @NewOrder OUTPUT,
         @AddressID=@Addr, @RemoveFromCart=1;
    IF (SELECT ReservedStock FROM dbo.ProductVariant WHERE VariantID=@Variant)<>@ReservedBefore+2 THROW 51598, 'P2 reservation mismatch.', 1;
    IF (SELECT StreetSnapshot FROM dbo.SalesOrder WHERE OrderID=@NewOrder)<>@Street THROW 51598, 'P2 address snapshot mismatch.', 1;
    IF (SELECT UnitPriceSnapshot FROM dbo.OrderItem WHERE OrderID=@NewOrder AND [LineNo]=1)<>@Price THROW 51598, 'P2 price snapshot mismatch.', 1;
    IF EXISTS (SELECT 1 FROM dbo.CartItem ci JOIN dbo.Cart c ON c.CartID=ci.CartID WHERE c.BuyerAccountID=@Buyer AND ci.VariantID=@Variant)
        THROW 51598, 'P2 cart line was not removed.', 1;
    PRINT CONCAT(N'PASS P2  order ', @NewOrder, N' placed; Reserved +2, snapshots frozen, cart line removed');

    -- P3 R17 + Task 2.4.1: cursor function equals the derived view and the hand calculation
    IF dbo.fn_CalculateOrderAmount(@NewOrder)<>@Price*2+15000 THROW 51598, 'P3 function amount mismatch.', 1;
    IF dbo.fn_CalculateOrderAmount(@NewOrder)<>(SELECT AmountPayable FROM dbo.v_OrderFinancials WHERE OrderID=@NewOrder) THROW 51598, 'P3 view mismatch.', 1;
    IF dbo.fn_CalculateOrderAmount(NULL) IS NOT NULL OR dbo.fn_CalculateOrderAmount(-5) IS NOT NULL OR dbo.fn_CalculateOrderAmount(2147483647) IS NOT NULL
        THROW 51598, 'P3 invalid input must return NULL.', 1;
    PRINT CONCAT(N'PASS P3  fn_CalculateOrderAmount = v_OrderFinancials = ', dbo.fn_CalculateOrderAmount(@NewOrder));

    -- P4 R02/R06: editing the saved address and the catalogue price does not change the order
    EXEC dbo.usp_SaveAddress @AccountID=@Buyer, @ReceiverName=N'Edited Receiver', @ReceiverPhone='0909999999', @StreetDetail=N'1 Edited Street',
         @Ward=N'Edited Ward', @Province=N'Edited Province', @IsDefault=1, @AddressID=@Addr OUTPUT;
    EXEC dbo.usp_UpdateProductVariant @ShopID=@Shop, @VariantID=@Variant, @SKU=@Sku, @VariantLabel=@Label, @Price=999000,
         @PhysicalStock=@PhysicalBefore, @Color=@Color, @Size=@Size;
    IF (SELECT StreetSnapshot FROM dbo.SalesOrder WHERE OrderID=@NewOrder)<>@Street THROW 51598, 'P4 address snapshot changed.', 1;
    IF (SELECT UnitPriceSnapshot FROM dbo.OrderItem WHERE OrderID=@NewOrder AND [LineNo]=1)<>@Price THROW 51598, 'P4 price snapshot changed.', 1;
    PRINT N'PASS P4  address + price edited; order snapshots unchanged (R02, R06)';

    -- P5 lifecycle: CONFIRMED, then CANCELLED releases the reservation only
    EXEC dbo.usp_TransitionOrder @NewOrder, 'CONFIRMED';
    EXEC dbo.usp_TransitionOrder @NewOrder, 'CANCELLED';
    IF (SELECT ReservedStock FROM dbo.ProductVariant WHERE VariantID=@Variant)<>@ReservedBefore
       OR (SELECT PhysicalStock FROM dbo.ProductVariant WHERE VariantID=@Variant)<>@PhysicalBefore THROW 51598, 'P5 stock release mismatch.', 1;
    PRINT N'PASS P5  CREATED -> CONFIRMED -> CANCELLED; reservation released, physical stock unchanged';
ROLLBACK TRANSACTION;

IF (SELECT ReservedStock FROM dbo.ProductVariant WHERE VariantID=@Variant)<>@ReservedBefore OR EXISTS (SELECT 1 FROM dbo.SalesOrder WHERE DeliveryGroupCode LIKE N'TV3-%')
    THROW 51597, 'Rollback check failed: the demo left data behind.', 1;
SELECT N'PASS: TV3 purchasing demo (14 negative + 5 positive cases), database restored' AS Result;
GO
