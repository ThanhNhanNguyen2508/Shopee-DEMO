-- Destructive-to-cleanliness test fixture: run ONLY in a fresh scratch database.
USE ShopeeDB_O1_Test;
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;
IF EXISTS(SELECT 1 FROM dbo.Account) THROW 50902,'Smoke requires a fresh scratch build.',1;
DECLARE @a INT,@b INT,@carta INT,@cartb INT,@shop INT,@shop2 INT,@root INT,@leaf INT,@leaf2 INT,
 @p INT,@v INT,@p2 INT,@v2 INT,@carrier INT,@carrier2 INT,@address INT,@otherAddress INT,@voucher INT,@voucher2 INT,
 @order INT,@cod INT,@cancel INT,@expired INT,@order2 INT,@payment INT,@payment2 INT,@codpay INT,@ship INT,@codship INT,
 @review INT,@ret1 INT,@ret2 INT,@ret3 INT,@retA INT,@retB INT,@dummy INT,@extra INT,@i INT;
DECLARE @images dbo.ProductImageInput,@lines dbo.OrderLineInput,@otherLines dbo.OrderLineInput,
 @rLines dbo.ReturnLineInput,@approve dbo.ReturnApprovalInput;
INSERT @images VALUES(N'https://example.invalid/test-image.jpg',1);
BEGIN TRY
 BEGIN TRANSACTION;
 EXEC dbo.usp_CreateAccount @Username=N'o1_buyer',@Phone='0900000001',@PasswordHash=N'TEST_ONLY_NOT_A_REAL_PASSWORD_HASH',@CreatedAt='2026-10-01',@AccountID=@a OUTPUT;
 EXEC dbo.usp_CreateAccount @Username=N'o1_other',@Phone='0900000002',@PasswordHash=N'TEST_ONLY_NOT_A_REAL_PASSWORD_HASH',@CreatedAt='2026-10-01',@AccountID=@b OUTPUT;
 EXEC dbo.usp_CreateBuyerWithCart @a,'IN_APP','2026-10-01',@carta OUTPUT;
 EXEC dbo.usp_CreateBuyerWithCart @b,'IN_APP_AND_EMAIL','2026-10-01',@cartb OUTPUT;
 EXEC dbo.usp_CreateSellerProfile @a,'INDIVIDUAL','2026-10-01';
 EXEC dbo.usp_CreateSellerProfile @b,'BUSINESS','2026-10-01';
 EXEC dbo.usp_CreateShop @a,N'O1 Test Shop','2026-10-01',@shop OUTPUT;
 EXEC dbo.usp_CreateShop @b,N'O1 Other Shop','2026-10-01',@shop2 OUTPUT;
 EXEC dbo.usp_CreateCategory N'Root',@root OUTPUT;
 EXEC dbo.usp_CreateCategory N'Leaf',@leaf OUTPUT,@root;
 EXEC dbo.usp_CreateCategory N'Other Leaf',@leaf2 OUTPUT,@root;
 EXEC dbo.usp_CreateCarrier N'O1 COD Carrier','0900000010',N'https://example.invalid/tracking',1,@carrier OUTPUT;
 EXEC dbo.usp_CreateCarrier N'O1 Online Carrier','0900000011',N'https://example.invalid/tracking',0,@carrier2 OUTPUT;
 EXEC dbo.usp_SetCarrierConfig @carrier,'2026-10-01',@shop,1;
 EXEC dbo.usp_SetCarrierConfig @carrier,'2026-10-01',@shop2,1;
 EXEC dbo.usp_SetShopStatus @shop,'ACTIVE';
 EXEC dbo.usp_SetShopStatus @shop2,'ACTIVE';
 EXEC dbo.usp_CreateProductBundle @shop,@leaf,N'O1 Shirt',N'Test product','NEW','ACTIVE','2026-10-01',N'TEST-SKU',N'Blue',100000,100,@images,@p OUTPUT,@v OUTPUT;
 EXEC dbo.usp_CreateProductBundle @shop2,@leaf2,N'O1 Other Product',N'Test product','NEW','ACTIVE','2026-10-01',N'TEST-SKU',N'Other',100000,100,@images,@p2 OUTPUT,@v2 OUTPUT;
 EXEC dbo.usp_SaveAddress @a,N'Buyer','0900000001',N'Original street',N'Ward',N'Province',1,@address OUTPUT;
 EXEC dbo.usp_SaveAddress @b,N'Other','0900000002',N'Other street',N'Ward',N'Province',1,@otherAddress OUTPUT;
 EXEC dbo.usp_SaveVoucher @shop,N'O1-20K','FIXED',20000,0,20000,'2026-10-01','2026-11-01',1,@voucher OUTPUT;
 EXEC dbo.usp_SaveVoucher @shop,N'O1-PERCENT','PERCENT',10,0,99999,'2026-10-01','2026-11-01',1,@voucher2 OUTPUT;
 INSERT @lines VALUES(@v,3); INSERT @otherLines VALUES(@v2,1);
 EXEC dbo.usp_SetCartItem @a,@v,3,'2026-10-02';
 IF (SELECT ReservedStock FROM dbo.ProductVariant WHERE VariantID=@v)<>0 THROW 50903,'Cart must not reserve stock.',1;
 EXEC dbo.usp_PlaceOrder @a,@shop,N'G1','PREPAID_ONLINE','2026-10-02',15000,@lines,@order OUTPUT,@voucher,@address;
 IF (SELECT AmountPayable FROM dbo.v_OrderFinancials WHERE OrderID=@order)<>295000 THROW 50903,'Wrong order amount.',1;
 IF (SELECT ReservedStock FROM dbo.ProductVariant WHERE VariantID=@v)<>3 THROW 50903,'Wrong reservation.',1;
 EXEC dbo.usp_CreatePaymentAttempt @order,'CARD','2026-10-02T01:00:00',@payment OUTPUT,'2026-10-03';
 EXEC dbo.usp_SetPaymentStatus @payment,'FAILED',@FailureReason=N'Test retry';
 EXEC dbo.usp_CreatePaymentAttempt @order,'NAPAS','2026-10-02T02:00:00',@payment2 OUTPUT,'2026-10-03';
 EXEC dbo.usp_CreateShipment @order,@carrier,N'O1-TRACK',10000,500,'2026-10-03','2026-10-02T03:00:00',@ship OUTPUT;
 COMMIT TRANSACTION;
END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK TRANSACTION; THROW; END CATCH;
PRINT 'PASS: baseline account/catalogue/checkout and payment retry fixture';
BEGIN TRY

 EXEC dbo.usp_AppendShipmentEvent @ship,'2026-10-02T04:00:00','COLLECTED';

 THROW 50999,'Expected rejection: R07 prepaid collection before success',1;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 IF ERROR_NUMBER() NOT IN (50107) THROW;
 PRINT 'PASS: R07 prepaid collection before success rejected';
END CATCH;
EXEC dbo.usp_SetPaymentStatus @payment2,'SUCCESS','2026-10-02T03:30:00';
EXEC dbo.usp_AppendShipmentEvent @ship,'2026-10-02T04:00:00','COLLECTED';
EXEC dbo.usp_AppendShipmentEvent @ship,'2026-10-02T05:00:00','AT_HUB';
IF (SELECT CurrentStatus FROM dbo.Shipment WHERE ShipmentID=@ship)<>'AT_HUB' THROW 50903,'Derived status insert failed.',1;
EXEC dbo.usp_CorrectShipmentEvent @ship,3,0,'2026-10-02T05:00:00','OUT_FOR_DELIVERY';
IF (SELECT CurrentStatus FROM dbo.Shipment WHERE ShipmentID=@ship)<>'OUT_FOR_DELIVERY' THROW 50903,'Derived status update failed.',1;
EXEC dbo.usp_CorrectShipmentEvent @ship,3,1;
IF (SELECT CurrentStatus FROM dbo.Shipment WHERE ShipmentID=@ship)<>'COLLECTED' THROW 50903,'Derived status delete failed.',1;
IF EXISTS(SELECT 1 FROM dbo.ProductVariant WHERE VariantID=@v AND (PhysicalStock<>97 OR ReservedStock<>0)) THROW 50903,'Handover stock mismatch.',1;
PRINT 'PASS: R04 stock fulfilment and derived trigger I/U/D';
BEGIN TRY

 EXEC dbo.usp_AppendShipmentEvent @ship,'2026-10-02T03:00:00','AT_HUB';

 THROW 50999,'Expected rejection: R08 decreasing event time',1;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 IF ERROR_NUMBER() NOT IN (50108) THROW;
 PRINT 'PASS: R08 decreasing event time rejected';
END CATCH;
BEGIN TRY

 EXEC dbo.usp_CorrectShipmentEvent @ship,2,1;

 THROW 50999,'Expected rejection: R08 protected milestone delete',1;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 IF ERROR_NUMBER() NOT IN (50108) THROW;
 PRINT 'PASS: R08 protected milestone delete rejected';
END CATCH;
BEGIN TRY

 EXEC dbo.usp_CreateReview @a,@order,@p,5,'2026-10-02T05:00:00',@dummy OUTPUT;

 THROW 50999,'Expected rejection: R09 review before delivery',1;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 IF ERROR_NUMBER() NOT IN (50109) THROW;
 PRINT 'PASS: R09 review before delivery rejected';
END CATCH;
EXEC dbo.usp_AppendShipmentEvent @ship,'2026-10-03','DELIVERED';
EXEC dbo.usp_CreateReview @a,@order,@p,5,'2026-10-04',@review OUTPUT;
IF (SELECT AverageRating FROM dbo.v_ProductRating WHERE ProductID=@p)<>5 THROW 50903,'Product rating mismatch.',1;
IF (SELECT AverageShopRating FROM dbo.v_ShopRating WHERE ShopID=@shop)<>5 THROW 50903,'Shop rating mismatch.',1;
EXEC dbo.usp_SaveAddress @a,N'Buyer','0900000001',N'Changed street',N'Ward',N'Province',1,@address OUTPUT;
IF (SELECT StreetSnapshot FROM dbo.SalesOrder WHERE OrderID=@order)<>N'Original street' THROW 50903,'Snapshot changed.',1;
EXEC dbo.usp_DeleteAddress @a,@address;
EXEC dbo.usp_UpdateProduct @p,@leaf,N'New name',N'Test product','NEW','ACTIVE';
IF (SELECT ProductNameSnapshot FROM dbo.OrderItem WHERE OrderID=@order AND [LineNo]=1)<>N'O1 Shirt' THROW 50903,'Title snapshot changed.',1;
PRINT 'PASS: R02/R06 historical snapshots and R09 review';
EXEC dbo.usp_SetAccountStatus @a,'SUSPENDED';
BEGIN TRY

 EXEC dbo.usp_PlaceOrder @a,@shop,N'G2','COD','2026-10-04',0,@lines,@dummy OUTPUT,@RecipientName=N'Test',@RecipientPhone='0900000001',@Street=N'Street',@Ward=N'Ward',@Province=N'Province';

 THROW 50999,'Expected rejection: R01 suspended buyer',1;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 IF ERROR_NUMBER() NOT IN (50101) THROW;
 PRINT 'PASS: R01 suspended buyer rejected';
END CATCH;
EXEC dbo.usp_SetAccountStatus @a,'ACTIVE';
BEGIN TRY

 EXEC dbo.usp_PlaceOrder @a,@shop,N'G2','COD','2026-10-04',0,@lines,@dummy OUTPUT,@AddressID=@otherAddress;

 THROW 50999,'Expected rejection: R02 another buyer address',1;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 IF ERROR_NUMBER() NOT IN (50102) THROW;
 PRINT 'PASS: R02 another buyer address rejected';
END CATCH;
BEGIN TRY

 EXEC dbo.usp_SetCategoryParent @root,@leaf;

 THROW 50999,'Expected rejection: R03 category cycle',1;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 IF ERROR_NUMBER() NOT IN (50103) THROW;
 PRINT 'PASS: R03 category cycle rejected';
END CATCH;
BEGIN TRY

 EXEC dbo.usp_PlaceOrder @a,@shop,N'G2','COD','2026-10-04',0,@otherLines,@dummy OUTPUT,@RecipientName=N'Test',@RecipientPhone='0900000001',@Street=N'Street',@Ward=N'Ward',@Province=N'Province';

 THROW 50999,'Expected rejection: R05 wrong shop variant',1;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 IF ERROR_NUMBER() NOT IN (50105) THROW;
 PRINT 'PASS: R05 wrong shop variant rejected';
END CATCH;
UPDATE @lines SET Quantity=98;
BEGIN TRY

 EXEC dbo.usp_PlaceOrder @a,@shop,N'G2','COD','2026-10-04',0,@lines,@dummy OUTPUT,@RecipientName=N'Test',@RecipientPhone='0900000001',@Street=N'Street',@Ward=N'Ward',@Province=N'Province';

 THROW 50999,'Expected rejection: R04 insufficient stock',1;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 IF ERROR_NUMBER() NOT IN (50104) THROW;
 PRINT 'PASS: R04 insufficient stock rejected';
END CATCH;
UPDATE @lines SET Quantity=1;
BEGIN TRY
 BEGIN TRANSACTION; EXEC dbo.usp_AcquireWriteLock;
 UPDATE dbo.OrderItem SET Quantity=4 WHERE OrderID=@order AND [LineNo]=1;
 COMMIT TRANSACTION;
 THROW 50999,'Expected rejection: R06 immutable order item',1;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 IF ERROR_NUMBER() NOT IN (50106) THROW;
 PRINT 'PASS: R06 immutable order item rejected';
END CATCH;
BEGIN TRY
 BEGIN TRANSACTION; EXEC dbo.usp_AcquireWriteLock;
 UPDATE dbo.SalesOrder SET ShippingFeeSnapshot=0 WHERE OrderID=@order;
 COMMIT TRANSACTION;
 THROW 50999,'Expected rejection: R06 immutable shipping snapshot',1;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 IF ERROR_NUMBER() NOT IN (50106) THROW;
 PRINT 'PASS: R06 immutable shipping snapshot rejected';
END CATCH;

BEGIN TRY

 EXEC dbo.usp_CreateReview @a,@order,@p2,5,'2026-10-04',@dummy OUTPUT;

 THROW 50999,'Expected rejection: R09 product not purchased',1;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 IF ERROR_NUMBER() NOT IN (50109) THROW;
 PRINT 'PASS: R09 product not purchased rejected';
END CATCH;
BEGIN TRY

 EXEC dbo.usp_PlaceOrder @a,@shop,N'G2','COD','2026-10-04',0,@lines,@dummy OUTPUT,@VoucherID=@voucher,@RecipientName=N'Test',@RecipientPhone='0900000001',@Street=N'Street',@Ward=N'Ward',@Province=N'Province';

 THROW 50999,'Expected rejection: R11 usage limit',1;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 IF ERROR_NUMBER() NOT IN (50111) THROW;
 PRINT 'PASS: R11 usage limit rejected';
END CATCH;
BEGIN TRY

 EXEC dbo.usp_PlaceOrder @a,@shop,N'G2','COD','2026-11-01',0,@lines,@dummy OUTPUT,@VoucherID=@voucher2,@RecipientName=N'Test',@RecipientPhone='0900000001',@Street=N'Street',@Ward=N'Ward',@Province=N'Province';

 THROW 50999,'Expected rejection: R11 expired voucher',1;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 IF ERROR_NUMBER() NOT IN (50111) THROW;
 PRINT 'PASS: R11 expired voucher rejected';
END CATCH;
BEGIN TRY

 EXEC dbo.usp_SetCarrierConfig @carrier,'2026-10-04',@shop,0;

 THROW 50999,'Expected rejection: R13 last carrier disable',1;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 IF ERROR_NUMBER() NOT IN (50113) THROW;
 PRINT 'PASS: R13 last carrier disable rejected';
END CATCH;
BEGIN TRY

 EXEC dbo.usp_CreatePaymentAttempt @order,'CARD','2026-10-04',@dummy OUTPUT,'2026-10-05';

 THROW 50999,'Expected rejection: R14 new attempt after success',1;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 IF ERROR_NUMBER() NOT IN (50114) THROW;
 PRINT 'PASS: R14 new attempt after success rejected';
END CATCH;
BEGIN TRY

 EXEC dbo.usp_UpdateProduct @p,@root,N'Test',N'Test','NEW','ACTIVE';

 THROW 50999,'Expected rejection: R15 non-leaf category',1;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 IF ERROR_NUMBER() NOT IN (50115) THROW;
 PRINT 'PASS: R15 non-leaf category rejected';
END CATCH;
BEGIN TRY

 EXEC dbo.usp_CreateCategory N'Invalid child',@dummy OUTPUT,@leaf;

 THROW 50999,'Expected rejection: R15 adding child to product category',1;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 IF ERROR_NUMBER() NOT IN (50115) THROW;
 PRINT 'PASS: R15 adding child to product category rejected';
END CATCH;
SET @i=1;
WHILE @i<=10
BEGIN
 SET @extra=NULL;
 EXEC dbo.usp_SaveAddress @a,N'Test','0900000001',N'Street',N'Ward',N'Province',0,@extra OUTPUT;
 SET @i+=1;
END;
BEGIN TRY

 SET @extra=NULL; EXEC dbo.usp_SaveAddress @a,N'Test','0900000001',N'Street',N'Ward',N'Province',0,@extra OUTPUT;

 THROW 50999,'Expected rejection: R16 eleventh address',1;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 IF ERROR_NUMBER() NOT IN (50116) THROW;
 PRINT 'PASS: R16 eleventh address rejected';
END CATCH;
BEGIN TRY

 DELETE @lines; EXEC dbo.usp_PlaceOrder @a,@shop,N'G2','COD','2026-10-04',0,@lines,@dummy OUTPUT,@RecipientName=N'Test',@RecipientPhone='0900000001',@Street=N'Street',@Ward=N'Ward',@Province=N'Province';

 THROW 50999,'Expected rejection: R17 no lines',1;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 IF ERROR_NUMBER() NOT IN (50117) THROW;
 PRINT 'PASS: R17 no lines rejected';
END CATCH;
INSERT @lines VALUES(@v,1);
EXEC dbo.usp_PlaceOrder @a,@shop,N'G2','COD','2026-10-04',0,@lines,@cod OUTPUT,@RecipientName=N'Test',@RecipientPhone='0900000001',@Street=N'Street',@Ward=N'Ward',@Province=N'Province';
EXEC dbo.usp_CreatePaymentAttempt @cod,'COD','2026-10-04T01:00:00',@codpay OUTPUT;
EXEC dbo.usp_SetCarrierConfig @carrier2,'2026-10-04',@shop,1;
BEGIN TRY

 EXEC dbo.usp_SetPaymentStatus @codpay,'SUCCESS','2026-10-04T02:00:00',1;

 THROW 50999,'Expected rejection: R07 premature COD success',1;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 IF ERROR_NUMBER() NOT IN (50107) THROW;
 PRINT 'PASS: R07 premature COD success rejected';
END CATCH;
BEGIN TRY

 EXEC dbo.usp_CreateShipment @cod,@carrier2,N'BAD-COD',1000,200,'2026-10-05','2026-10-04T02:00:00',@dummy OUTPUT;

 THROW 50999,'Expected rejection: R13 COD unsupported carrier',1;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 IF ERROR_NUMBER() NOT IN (50113) THROW;
 PRINT 'PASS: R13 COD unsupported carrier rejected';
END CATCH;
BEGIN TRY
 BEGIN TRANSACTION; EXEC dbo.usp_AcquireWriteLock;
 INSERT dbo.PaymentAttempt(OrderID,Method,Amount,Status,CreatedAt) VALUES(@cod,'COD',1,'PENDING','2026-10-04T02:00:00');
 COMMIT TRANSACTION;
 THROW 50999,'Expected rejection: R14 partial payment',1;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 IF ERROR_NUMBER() NOT IN (50114) THROW;
 PRINT 'PASS: R14 partial payment rejected';
END CATCH;
EXEC dbo.usp_CreateShipment @cod,@carrier,N'O1-COD',1000,200,'2026-10-05','2026-10-04T02:00:00',@codship OUTPUT;
EXEC dbo.usp_AppendShipmentEvent @codship,'2026-10-04T03:00:00','COLLECTED';
EXEC dbo.usp_AppendShipmentEvent @codship,'2026-10-05','DELIVERED';
BEGIN TRY

 EXEC dbo.usp_SetPaymentStatus @codpay,'SUCCESS','2026-10-05T01:00:00',0;

 THROW 50999,'Expected rejection: R07 missing COD cash confirmation',1;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 IF ERROR_NUMBER() NOT IN (50107) THROW;
 PRINT 'PASS: R07 missing COD cash confirmation rejected';
END CATCH;
EXEC dbo.usp_SetPaymentStatus @codpay,'SUCCESS','2026-10-05T01:00:00',1;
BEGIN TRY
 EXEC dbo.usp_CreateReview @b,@cod,@p,5,'2026-10-06',@dummy OUTPUT;
 THROW 50999,'Expected wrong buyer rejection.',1;
END TRY BEGIN CATCH
 IF ERROR_NUMBER()<>50109 THROW;
 PRINT 'PASS: R09 wrong buyer rejected by trigger';
END CATCH;
-- Two rows in one UPDATE must be checked together (purchased quantity = 1).
INSERT @rLines VALUES(1,1);
EXEC dbo.usp_CreateReturnRequest @a,@cod,N'Multi-row A','2026-10-06',@rLines,@retA OUTPUT;
EXEC dbo.usp_CreateReturnRequest @a,@cod,N'Multi-row B','2026-10-06',@rLines,@retB OUTPUT;
BEGIN TRY
 BEGIN TRANSACTION; EXEC dbo.usp_AcquireWriteLock;
 UPDATE dbo.ReturnItem SET ApprovedQty=1 WHERE ReturnID IN (@retA,@retB);
 COMMIT TRANSACTION;
 THROW 50999,'Expected multi-row R10 rejection.',1;
END TRY BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 IF ERROR_NUMBER()<>50110 THROW;
 PRINT 'PASS: R10 multi-row approval rejected atomically';
END CATCH;
DELETE @rLines;

INSERT @rLines VALUES(1,3);
INSERT @approve VALUES(1,1);
EXEC dbo.usp_CreateReturnRequest @a,@order,N'First return','2026-10-05',@rLines,@ret1 OUTPUT;
EXEC dbo.usp_ApproveReturn @shop,@ret1,'APPROVED',100000,@approve;
EXEC dbo.usp_CreateReturnRequest @a,@order,N'Second return','2026-10-05',@rLines,@ret2 OUTPUT;
UPDATE @approve SET ApprovedQty=2;
EXEC dbo.usp_ApproveReturn @shop,@ret2,'APPROVED',200000,@approve;
EXEC dbo.usp_CreateReturnRequest @a,@order,N'Third return','2026-10-05',@rLines,@ret3 OUTPUT;
UPDATE @approve SET ApprovedQty=1;
BEGIN TRY

 EXEC dbo.usp_ApproveReturn @shop,@ret3,'APPROVED',100000,@approve;

 THROW 50999,'Expected rejection: R10 cumulative over-approval',1;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 IF ERROR_NUMBER() NOT IN (50110) THROW;
 PRINT 'PASS: R10 cumulative over-approval rejected';
END CATCH;
BEGIN TRY

 EXEC dbo.usp_CreateReturnRequest @b,@order,N'Wrong buyer','2026-10-05',@rLines,@dummy OUTPUT;

 THROW 50999,'Expected rejection: R12 other buyer return',1;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 IF ERROR_NUMBER() NOT IN (50112) THROW;
 PRINT 'PASS: R12 other buyer return rejected';
END CATCH;
BEGIN TRY
 BEGIN TRANSACTION; EXEC dbo.usp_AcquireWriteLock;
 INSERT dbo.ReturnItem(ReturnID,OrderID,[LineNo],RequestedQty,ApprovedQty) VALUES(@ret3,@cod,1,1,0);
 COMMIT TRANSACTION;
 THROW 50999,'Expected rejection: R12 cross-order return line',1;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 IF ERROR_NUMBER() NOT IN (50112) THROW;
 PRINT 'PASS: R12 cross-order return line rejected';
END CATCH;
IF (SELECT SUM(ApprovedQty) FROM dbo.ReturnItem WHERE OrderID=@order AND [LineNo]=1)<>3 THROW 50903,'Return approval rollback mismatch.',1;
EXEC dbo.usp_PlaceOrder @a,@shop,N'G2','COD','2026-10-04',0,@lines,@cancel OUTPUT,@VoucherID=@voucher2,@RecipientName=N'Test',@RecipientPhone='0900000001',@Street=N'Street',@Ward=N'Ward',@Province=N'Province';
IF (SELECT ShopVoucherDiscountSnapshot FROM dbo.SalesOrder WHERE OrderID=@cancel)<>10000 THROW 50903,'Percent voucher amount mismatch.',1;
EXEC dbo.usp_TransitionOrder @cancel,'CANCELLED';
EXEC dbo.usp_PlaceOrder @a,@shop,N'G2','PREPAID_ONLINE','2026-10-04',0,@lines,@expired OUTPUT,@VoucherID=@voucher2,@RecipientName=N'Test',@RecipientPhone='0900000001',@Street=N'Street',@Ward=N'Ward',@Province=N'Province';
EXEC dbo.usp_TransitionOrder @expired,'EXPIRED';
IF (SELECT ReservedStock FROM dbo.ProductVariant WHERE VariantID=@v)<>0 THROW 50903,'Cancellation/expiry did not release stock.',1;
IF EXISTS (SELECT 1 FROM dbo.SalesOrder WHERE OrderID IN (@cancel,@expired) AND OrderStatus NOT IN ('CANCELLED','EXPIRED')) THROW 50903,'Order closing failed.',1;
PRINT 'PASS: R04 and R11 cancellation/expiry release';
BEGIN TRY
 BEGIN TRANSACTION; EXEC dbo.usp_AcquireWriteLock;
 INSERT dbo.Address(AccountID,ReceiverName,ReceiverPhone,StreetDetail,Ward,Province,IsDefault)
 VALUES(@b,N'Other','0900000002',N'Other street',N'Ward',N'Province',1);
 COMMIT TRANSACTION;
 THROW 50999,'Expected duplicate default rejection.',1;
END TRY BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 IF ERROR_NUMBER() NOT IN (2601,2627) THROW;
 PRINT 'PASS: R16 filtered unique default index';
END CATCH;
BEGIN TRY
 EXEC dbo.usp_PlaceOrder @a,@shop,N'INVALID-FEE','COD','2026-10-04',-1,@lines,@dummy OUTPUT,
 @RecipientName=N'Test',@RecipientPhone='0900000001',@Street=N'Street',@Ward=N'Ward',@Province=N'Province';
 THROW 50999,'Expected invalid fee rejection.',1;
END TRY BEGIN CATCH
 IF ERROR_NUMBER()<>50117 THROW;
 PRINT 'PASS: R17 negative shipping fee rejected';
END CATCH;
SELECT 'PASS: all scripted smoke assertions reached' AS Result;
GO
