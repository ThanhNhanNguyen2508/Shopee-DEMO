-- GENERATED FILE - do not edit. Source: TV3_Purchasing_Nhan/sql/{03_triggers,04_procedures,11_application/03_*}.
-- Regenerate: node TV3_Purchasing_Nhan/sql/12_upgrade/build_upgrade.mjs
-- Applies the current TV3 trigger/procedure definitions to an EXISTING ShopeeDB / scratch database built from
-- shared/sql/build_*.sql. Idempotent (CREATE OR ALTER keeps object IDs and existing GRANTs). No data is changed.
-- Run: sqlcmd -S <server> -E -b -d <ShopeeDB | ShopeeDB_O3_Test> -i TV3_Purchasing_Nhan/sql/12_upgrade/01_apply_tv3_upgrade.sql
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;
GO
IF OBJECT_ID(N'dbo.SalesOrder', N'U') IS NULL OR OBJECT_ID(N'dbo.usp_ValidateVoucherForOrder', N'P') IS NULL OR OBJECT_ID(N'dbo.usp_AcquireWriteLock', N'P') IS NULL
    THROW 50400, 'Run this upgrade inside a database built with shared/sql/build_all.sql or build_o1_o2_o3.sql (or a scratch build).', 1;
GO
-- ===== 03_triggers/03_purchasing.sql
-- TV3 | Purchasing integrity triggers (Task 1.1 support for R01, R05, R06 and the order lifecycle).
-- Both triggers are set-based: they never assume a single-row INSERT/UPDATE/DELETE.

-- SalesOrder guard
--   INSERT : a new order starts in CREATED and its buyer/shop must be allowed to trade (R01).
--   UPDATE : identity and checkout snapshots are frozen (R06, R02, R17); only OrderStatus may change,
--            and only along the agreed lifecycle (same table as dbo.usp_TransitionOrder).
--   DELETE : orders are historical records and are never deleted (R06).
CREATE OR ALTER TRIGGER dbo.trg_OrderSnapshotsGuard ON dbo.SalesOrder
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted) RETURN;
    IF EXISTS (SELECT 1 FROM deleted d LEFT JOIN inserted i ON i.OrderID=d.OrderID WHERE i.OrderID IS NULL)
        THROW 50106, 'R06: Historical orders cannot be deleted.', 1;
    IF NOT EXISTS (SELECT 1 FROM deleted)
    BEGIN
        IF EXISTS (SELECT 1 FROM inserted WHERE OrderStatus<>'CREATED')
            THROW 50104, 'A new order must start in CREATED status; use dbo.usp_TransitionOrder afterwards.', 1;
        IF EXISTS (SELECT 1 FROM inserted i
                   LEFT JOIN dbo.Account a ON a.AccountID=i.BuyerAccountID AND a.AccountStatus='ACTIVE'
                   LEFT JOIN dbo.BuyerProfile b ON b.AccountID=i.BuyerAccountID AND b.BuyingStatus='ACTIVE'
                   WHERE a.AccountID IS NULL OR b.AccountID IS NULL)
            THROW 50101, 'R01: Buyer account and buying profile must both be active when the order is created.', 1;
        IF EXISTS (SELECT 1 FROM inserted i LEFT JOIN dbo.Shop s ON s.ShopID=i.ShopID AND s.ShopStatus='ACTIVE' WHERE s.ShopID IS NULL)
            THROW 50101, 'R01: Only active shops accept new orders.', 1;
        RETURN;
    END;
    IF EXISTS (SELECT OrderID,BuyerAccountID,ShopID,VoucherID,CreatedAt,DeliveryGroupCode,PaymentMode,RecipientNameSnapshot,RecipientPhoneSnapshot,StreetSnapshot,WardSnapshot,ProvinceSnapshot,ShippingFeeSnapshot,ShopVoucherDiscountSnapshot FROM inserted
               EXCEPT SELECT OrderID,BuyerAccountID,ShopID,VoucherID,CreatedAt,DeliveryGroupCode,PaymentMode,RecipientNameSnapshot,RecipientPhoneSnapshot,StreetSnapshot,WardSnapshot,ProvinceSnapshot,ShippingFeeSnapshot,ShopVoucherDiscountSnapshot FROM deleted)
        THROW 50106, 'R06: Accepted order snapshots and identity are immutable.', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.OrderID=i.OrderID
               WHERE i.OrderStatus<>d.OrderStatus
                 AND NOT ((d.OrderStatus='CREATED' AND i.OrderStatus='CONFIRMED')
                       OR (d.OrderStatus='CONFIRMED' AND i.OrderStatus='PROCESSING')
                       OR (d.OrderStatus IN ('CREATED','CONFIRMED','PROCESSING') AND i.OrderStatus IN ('SHIPPED','CANCELLED','EXPIRED'))
                       OR (d.OrderStatus='SHIPPED' AND i.OrderStatus='DELIVERED')))
        THROW 50104, 'Order status transition is not allowed by the order lifecycle.', 1;
END;
GO

-- OrderItem guard
--   UPDATE/DELETE : accepted lines are immutable history (R06).
--   INSERT        : variant must belong to the order's shop (R05); snapshots must equal the current
--                   catalogue values (R06); lines can only be written together with a new CREATED
--                   order, never appended to an order that already has lines.
CREATE OR ALTER TRIGGER dbo.trg_OrderItemIntegrity ON dbo.OrderItem
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted)
        THROW 50106, 'R06: Accepted order lines cannot be updated or deleted.', 1;
    IF NOT EXISTS (SELECT 1 FROM inserted) RETURN;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.SalesOrder o ON o.OrderID=i.OrderID
               JOIN dbo.ProductVariant v ON v.VariantID=i.VariantID JOIN dbo.Product p ON p.ProductID=v.ProductID
               WHERE o.ShopID<>p.ShopID)
        THROW 50105, 'R05: Order line variant must belong to the order shop.', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.ProductVariant v ON v.VariantID=i.VariantID JOIN dbo.Product p ON p.ProductID=v.ProductID
               WHERE i.UnitPriceSnapshot<>v.Price OR i.ProductNameSnapshot<>p.Title OR i.VariantLabelSnapshot<>v.VariantLabel)
        THROW 50106, 'R06: New lines must capture current catalogue values.', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.SalesOrder o ON o.OrderID=i.OrderID WHERE o.OrderStatus<>'CREATED')
        THROW 50106, 'R06: Lines cannot be added after the order has left CREATED.', 1;
    IF EXISTS (SELECT 1 FROM dbo.OrderItem oi
               WHERE oi.OrderID IN (SELECT OrderID FROM inserted)
                 AND NOT EXISTS (SELECT 1 FROM inserted i WHERE i.OrderID=oi.OrderID AND i.[LineNo]=oi.[LineNo]))
        THROW 50106, 'R06: An accepted order is frozen; all of its lines must be created together at checkout.', 1;
END;
GO

-- ===== 04_procedures/04_purchasing.sql
-- TV3 | Purchasing write procedures (Task 1.1 support): cart, checkout, order lifecycle.
-- Protocol shared by every write routine: SET XACT_ABORT ON, one transaction, the shared
-- application lock (dbo.usp_AcquireWriteLock) before any business read, THROW with a specific
-- error number/message, and ROLLBACK of the whole transaction on failure.
-- TV3 input-validation codes: 50130 payment mode, 50131 delivery group, 50132 timestamp,
-- 50133 cart quantity/variant, 50134 order status input.

-- Add, change or remove one cart line. Quantity 0 removes the line. A cart never reserves stock (R04).
CREATE OR ALTER PROCEDURE dbo.usp_SetCartItem
@BuyerAccountID INT, @VariantID INT, @Quantity INT, @UpdatedAt DATETIME2(3)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        DECLARE @CartID INT, @CartCreatedAt DATETIME2(3);
        SELECT @CartID=CartID,@CartCreatedAt=CreatedAt FROM dbo.Cart WHERE BuyerAccountID=@BuyerAccountID;
        IF @CartID IS NULL THROW 50201, 'Buyer cart not found.', 1;
        IF @Quantity IS NULL OR @Quantity<0 THROW 50202, 'Cart quantity must be zero or positive.', 1;
        IF @VariantID IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.ProductVariant WHERE VariantID=@VariantID)
            THROW 50133, 'Variant not found; a cart line must reference an existing SKU.', 1;
        IF @UpdatedAt IS NULL OR @UpdatedAt<@CartCreatedAt
            THROW 50132, 'Cart update time is required and cannot be earlier than the cart creation time.', 1;
        IF @Quantity=0 DELETE dbo.CartItem WHERE CartID=@CartID AND VariantID=@VariantID;
        ELSE
        BEGIN
            UPDATE dbo.CartItem SET Quantity=@Quantity WHERE CartID=@CartID AND VariantID=@VariantID;
            IF @@ROWCOUNT=0 INSERT dbo.CartItem(CartID,VariantID,Quantity) VALUES(@CartID,@VariantID,@Quantity);
        END;
        UPDATE dbo.Cart SET UpdatedAt=CASE WHEN UpdatedAt>@UpdatedAt THEN UpdatedAt ELSE @UpdatedAt END WHERE CartID=@CartID;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- Checkout for ONE shop / delivery group. Creates SalesOrder + all OrderItem rows atomically,
-- freezes snapshots (R02, R06), applies the voucher (R11), reserves stock (R04).
-- @RemoveFromCart=1 also deletes the purchased variants from the buyer's cart in the same transaction.
CREATE OR ALTER PROCEDURE dbo.usp_PlaceOrder
@BuyerAccountID INT, @ShopID INT, @DeliveryGroupCode NVARCHAR(80), @PaymentMode VARCHAR(16),
@CreatedAt DATETIME2(3), @ShippingFee DECIMAL(19,0), @Lines dbo.OrderLineInput READONLY, @OrderID INT OUTPUT,
@VoucherID INT=NULL, @AddressID INT=NULL, @RecipientName NVARCHAR(120)=NULL, @RecipientPhone VARCHAR(16)=NULL,
@Street NVARCHAR(250)=NULL, @Ward NVARCHAR(120)=NULL, @Province NVARCHAR(120)=NULL, @RemoveFromCart BIT=0
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        SET @OrderID=NULL;
        -- 1. Plain input validation (no table access needed).
        IF @PaymentMode IS NULL OR @PaymentMode NOT IN ('PREPAID_ONLINE','COD')
            THROW 50130, 'Payment mode must be PREPAID_ONLINE or COD.', 1;
        IF @DeliveryGroupCode IS NULL OR LEN(LTRIM(RTRIM(@DeliveryGroupCode)))=0
            THROW 50131, 'Delivery group code is required.', 1;
        IF @CreatedAt IS NULL THROW 50132, 'Order creation time is required.', 1;
        -- 2. R01 buyer/shop eligibility and R13 carrier readiness.
        IF NOT EXISTS (SELECT 1 FROM dbo.Account a JOIN dbo.BuyerProfile b ON b.AccountID=a.AccountID
                       WHERE a.AccountID=@BuyerAccountID AND a.AccountStatus='ACTIVE' AND b.BuyingStatus='ACTIVE')
            THROW 50101, 'R01: Buyer account and buying profile must both be active.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.Shop WHERE ShopID=@ShopID AND ShopStatus='ACTIVE')
            THROW 50101, 'R01: Only active shops accept new orders.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.ShopCarrier sc JOIN dbo.Carrier c ON c.CarrierID=sc.CarrierID WHERE sc.ShopID=@ShopID AND sc.IsEnabled=1 AND c.Status='ACTIVE')
            THROW 50113, 'R13: Shop must have an enabled active carrier.', 1;
        IF @PaymentMode='COD' AND NOT EXISTS (SELECT 1 FROM dbo.ShopCarrier sc JOIN dbo.Carrier c ON c.CarrierID=sc.CarrierID
                                               WHERE sc.ShopID=@ShopID AND sc.IsEnabled=1 AND c.Status='ACTIVE' AND c.SupportsCOD=1)
            THROW 50113, 'R13: A COD order needs an enabled active carrier that supports cash on delivery.', 1;
        -- 3. Lines: at least one, all purchasable in this shop (R05), enough available stock (R04).
        IF NOT EXISTS (SELECT 1 FROM @Lines) THROW 50117, 'R17: An order must contain at least one line.', 1;
        IF EXISTS (SELECT 1 FROM @Lines l LEFT JOIN dbo.ProductVariant v ON v.VariantID=l.VariantID LEFT JOIN dbo.Product p ON p.ProductID=v.ProductID
            WHERE v.VariantID IS NULL OR p.ShopID<>@ShopID OR p.ListingStatus<>'ACTIVE')
            THROW 50105, 'R05: All order lines must be active listings in the selected shop.', 1;
        DECLARE @ShortVariant INT, @Available INT, @Wanted INT, @Msg NVARCHAR(400);
        SELECT TOP (1) @ShortVariant=v.VariantID, @Available=v.PhysicalStock-v.ReservedStock, @Wanted=l.Quantity
        FROM @Lines l JOIN dbo.ProductVariant v ON v.VariantID=l.VariantID
        WHERE l.Quantity>v.PhysicalStock-v.ReservedStock ORDER BY v.VariantID;
        IF @ShortVariant IS NOT NULL
        BEGIN
            SET @Msg=CONCAT(N'R04: Insufficient available stock for VariantID ', @ShortVariant, N' (available ', @Available, N', requested ', @Wanted, N').');
            THROW 50104, @Msg, 1;
        END;
        -- 4. Delivery details (R02): saved address of the buyer, or complete directly entered details.
        IF @AddressID IS NOT NULL
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.Address WHERE AddressID=@AddressID AND AccountID=@BuyerAccountID)
                THROW 50102, 'R02: Saved address must belong to the buyer.', 1;
            SELECT @RecipientName=ReceiverName,@RecipientPhone=ReceiverPhone,@Street=StreetDetail,@Ward=Ward,@Province=Province
            FROM dbo.Address WHERE AddressID=@AddressID;
        END;
        IF LEN(LTRIM(RTRIM(ISNULL(@RecipientName,N''))))=0 OR LEN(LTRIM(RTRIM(ISNULL(@Street,N''))))=0
           OR LEN(LTRIM(RTRIM(ISNULL(@Ward,N''))))=0 OR LEN(LTRIM(RTRIM(ISNULL(@Province,N''))))=0 OR @RecipientPhone IS NULL
            THROW 50102, 'R02: Complete delivery details are required (recipient, phone, street, ward, province).', 1;
        IF LEN(@RecipientPhone) NOT BETWEEN 8 AND 16
           OR (CASE WHEN LEFT(@RecipientPhone,1)='+' THEN SUBSTRING(@RecipientPhone,2,16) ELSE @RecipientPhone END) COLLATE Latin1_General_100_BIN2 LIKE '%[^0-9]%'
           OR LEN(REPLACE(@RecipientPhone,'+','')) NOT BETWEEN 8 AND 15
            THROW 50102, 'R02: Recipient phone must contain 8-15 digits, optionally starting with +.', 1;
        -- 5. Money (R11, R17): subtotal from current prices, voucher discount, payable within DECIMAL(19,0).
        IF @ShippingFee IS NULL OR @ShippingFee<0 THROW 50117, 'R17: Invalid shipping fee or discount.', 1;
        DECLARE @Subtotal38 DECIMAL(38,0), @Subtotal DECIMAL(19,0), @Discount DECIMAL(19,0);
        SELECT @Subtotal38=SUM(CAST(l.Quantity AS DECIMAL(38,0))*v.Price) FROM @Lines l JOIN dbo.ProductVariant v ON v.VariantID=l.VariantID;
        IF @Subtotal38+@ShippingFee>9999999999999999999
            THROW 50117, 'R17: Order amount exceeds the supported money range DECIMAL(19,0).', 1;
        SET @Subtotal=CONVERT(DECIMAL(19,0),@Subtotal38);
        EXEC dbo.usp_ValidateVoucherForOrder @VoucherID,@ShopID,@CreatedAt,@Subtotal,@Discount OUTPUT;
        IF @Discount IS NULL OR @Discount<0 OR @Discount>@Subtotal
            THROW 50117, 'R17: Invalid shipping fee or discount.', 1;
        -- 6. Write header, lines and reservations in one transaction.
        INSERT dbo.SalesOrder(BuyerAccountID,ShopID,VoucherID,CreatedAt,OrderStatus,DeliveryGroupCode,PaymentMode,
            RecipientNameSnapshot,RecipientPhoneSnapshot,StreetSnapshot,WardSnapshot,ProvinceSnapshot,ShippingFeeSnapshot,ShopVoucherDiscountSnapshot)
        VALUES(@BuyerAccountID,@ShopID,@VoucherID,@CreatedAt,'CREATED',@DeliveryGroupCode,@PaymentMode,@RecipientName,@RecipientPhone,@Street,@Ward,@Province,@ShippingFee,@Discount);
        SET @OrderID=CONVERT(INT,SCOPE_IDENTITY());
        INSERT dbo.OrderItem(OrderID,[LineNo],VariantID,Quantity,ProductNameSnapshot,VariantLabelSnapshot,UnitPriceSnapshot)
        SELECT @OrderID,CONVERT(INT,ROW_NUMBER() OVER(ORDER BY l.VariantID)),l.VariantID,l.Quantity,p.Title,v.VariantLabel,v.Price
        FROM @Lines l JOIN dbo.ProductVariant v ON v.VariantID=l.VariantID JOIN dbo.Product p ON p.ProductID=v.ProductID;
        UPDATE v SET ReservedStock=v.ReservedStock+l.Quantity FROM dbo.ProductVariant v JOIN @Lines l ON l.VariantID=v.VariantID;
        IF @RemoveFromCart=1
        BEGIN
            DELETE ci FROM dbo.CartItem ci JOIN dbo.Cart c ON c.CartID=ci.CartID JOIN @Lines l ON l.VariantID=ci.VariantID
            WHERE c.BuyerAccountID=@BuyerAccountID;
            IF @@ROWCOUNT>0
                UPDATE dbo.Cart SET UpdatedAt=CASE WHEN UpdatedAt>@CreatedAt THEN UpdatedAt ELSE @CreatedAt END WHERE BuyerAccountID=@BuyerAccountID;
        END;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        SET @OrderID=NULL;
        THROW;
    END CATCH;
END;
GO

-- Order lifecycle (A1 section 4): CREATED -> CONFIRMED -> PROCESSING -> SHIPPED -> DELIVERED;
-- any pre-handover state -> CANCELLED / EXPIRED. Stock: SHIPPED consumes the reservation
-- (Physical and Reserved both decrease); CANCELLED/EXPIRED only release Reserved.
-- Voucher usage is derived from OrderStatus, so closing an order releases the use automatically.
CREATE OR ALTER PROCEDURE dbo.usp_TransitionOrder
@OrderID INT, @NewStatus VARCHAR(16)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        IF @NewStatus IS NULL OR @NewStatus NOT IN ('CREATED','CONFIRMED','PROCESSING','SHIPPED','DELIVERED','CANCELLED','EXPIRED')
            THROW 50134, 'Target order status must be CONFIRMED, PROCESSING, SHIPPED, DELIVERED, CANCELLED or EXPIRED.', 1;
        DECLARE @Old VARCHAR(16), @Mode VARCHAR(16), @Msg NVARCHAR(400);
        SELECT @Old=OrderStatus,@Mode=PaymentMode FROM dbo.SalesOrder WHERE OrderID=@OrderID;
        IF @Old IS NULL THROW 50201, 'Order not found.', 1;
        IF NOT ((@Old='CREATED' AND @NewStatus='CONFIRMED') OR (@Old='CONFIRMED' AND @NewStatus='PROCESSING')
         OR (@Old IN ('CREATED','CONFIRMED','PROCESSING') AND @NewStatus IN ('SHIPPED','CANCELLED','EXPIRED')) OR (@Old='SHIPPED' AND @NewStatus='DELIVERED'))
        BEGIN
            SET @Msg=CONCAT(N'Order status transition ', @Old, N' -> ', @NewStatus, N' is not allowed.');
            THROW 50104, @Msg, 1;
        END;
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

-- ===== 11_application/03_grant_order_overview.sql
-- TV3 | O4 order overview endpoint (GET /api/orders): least-privilege read access for shopee_app.
-- Column-level SELECT on SalesOrder exposes no recipient/address snapshot (personal data).
-- v_OrderFinancials and fn_CalculateOrderAmount reach the base tables through dbo ownership chaining.
-- Still no INSERT/UPDATE/DELETE: the schema-level DENY in shared/sql/05_permissions.sql remains in force.
-- Skipped on an O1-only database (no role or no graded function yet); rerun after O3 is installed.
IF DATABASE_PRINCIPAL_ID(N'shopee_app') IS NOT NULL AND OBJECT_ID(N'dbo.fn_CalculateOrderAmount', N'FN') IS NOT NULL
BEGIN
    GRANT SELECT ON dbo.SalesOrder (OrderID, ShopID, CreatedAt, OrderStatus, PaymentMode) TO shopee_app;
    GRANT SELECT ON dbo.v_OrderFinancials TO shopee_app;
    GRANT EXECUTE ON OBJECT::dbo.fn_CalculateOrderAmount TO shopee_app;
    PRINT 'Order overview grants applied to shopee_app.';
END
ELSE PRINT 'Order overview grants skipped: install O1-O3 first.';
GO
PRINT 'TV3 upgrade applied to ' + DB_NAME() + '.';
GO
