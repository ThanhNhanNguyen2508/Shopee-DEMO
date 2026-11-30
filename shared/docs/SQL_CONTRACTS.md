# Supporting SQL procedure contracts

All procedures are in `dbo`. Write procedures acquire the same exclusive transaction-owned application lock before reading/writing; they roll back the entire current transaction on error. Use parameter binding. Identity outputs use `OUTPUT`. The caller must supply legitimate UTC times and trusted actor IDs; these are classroom/demo routines, not production authorization. `usp_ValidateVoucherForOrder` is internal and assumes the lock. `usp_AcquireWriteLock` requires an active transaction.

## 00_write_lock

### `usp_AcquireWriteLock`

```sql
-- no parameters
```

## 01_accounts

### `usp_CreateAccount`

```sql
@Username NVARCHAR(80), @Phone VARCHAR(16), @PasswordHash NVARCHAR(255), @CreatedAt DATETIME2(3),
@AccountID INT OUTPUT, @Email NVARCHAR(254)=NULL, @IsAdmin BIT=0
```

### `usp_CreateBuyerWithCart`

```sql
@AccountID INT, @NotifyPreference VARCHAR(24), @ActivatedAt DATETIME2(3), @CartID INT OUTPUT
```

### `usp_CreateSellerProfile`

```sql
@AccountID INT, @SellerType VARCHAR(16), @ActivatedAt DATETIME2(3), @BusinessRegNo NVARCHAR(80)=NULL, @VerificationStatus VARCHAR(16)='PENDING'
```

### `usp_SetAccountStatus`

```sql
@AccountID INT, @AccountStatus VARCHAR(16), @BuyingStatus VARCHAR(16)=NULL
```

### `usp_SaveAddress`

```sql
@AccountID INT, @ReceiverName NVARCHAR(120), @ReceiverPhone VARCHAR(16), @StreetDetail NVARCHAR(250),
@Ward NVARCHAR(120), @Province NVARCHAR(120), @IsDefault BIT, @AddressID INT OUTPUT
```

### `usp_DeleteAddress`

```sql
@AccountID INT, @AddressID INT
```

## 02_catalogue

### `usp_CreateShop`

```sql
@SellerAccountID INT, @ShopName NVARCHAR(150), @CreatedAt DATETIME2(3), @ShopID INT OUTPUT,
@Description NVARCHAR(MAX)=NULL, @FollowerCount INT=0
```

### `usp_SetShopStatus`

```sql
@ShopID INT, @ShopStatus VARCHAR(16)
```

### `usp_CreateCategory`

```sql
@CategoryName NVARCHAR(150), @CategoryID INT OUTPUT, @ParentCategoryID INT=NULL
```

### `usp_SetCategoryParent`

```sql
@CategoryID INT, @ParentCategoryID INT=NULL
```

### `usp_CreateProductBundle`

```sql
@ShopID INT, @CategoryID INT, @Title NVARCHAR(200), @Description NVARCHAR(MAX), @Condition VARCHAR(8),
@ListingStatus VARCHAR(16), @CreatedAt DATETIME2(3), @SKU NVARCHAR(80), @VariantLabel NVARCHAR(120),
@Price DECIMAL(19,0), @PhysicalStock INT, @Images dbo.ProductImageInput READONLY,
@ProductID INT OUTPUT, @VariantID INT OUTPUT, @Brand NVARCHAR(100)=NULL, @Color NVARCHAR(80)=NULL, @Size NVARCHAR(80)=NULL
```

### `usp_ReplaceProductImages`

```sql
@ProductID INT, @Images dbo.ProductImageInput READONLY
```

### `usp_UpdateProduct`

```sql
@ProductID INT, @CategoryID INT, @Title NVARCHAR(200), @Description NVARCHAR(MAX), @Condition VARCHAR(8), @ListingStatus VARCHAR(16), @Brand NVARCHAR(100)=NULL
```

## 03_voucher

### `usp_SaveVoucher`

```sql
@ShopID INT, @Code NVARCHAR(60), @DiscountType VARCHAR(8), @DiscountValue DECIMAL(19,4),
@MinSpend DECIMAL(19,0), @MaxDiscount DECIMAL(19,0), @StartAt DATETIME2(3), @EndAt DATETIME2(3), @UsageLimit INT, @VoucherID INT OUTPUT
```

### `usp_ValidateVoucherForOrder`

```sql
@VoucherID INT, @ShopID INT, @CreatedAt DATETIME2(3), @ItemSubtotal DECIMAL(19,0), @Discount DECIMAL(19,0) OUTPUT
```

## 04_purchasing

### `usp_SetCartItem`

```sql
@BuyerAccountID INT, @VariantID INT, @Quantity INT, @UpdatedAt DATETIME2(3)
```

### `usp_PlaceOrder`

```sql
@BuyerAccountID INT, @ShopID INT, @DeliveryGroupCode NVARCHAR(80), @PaymentMode VARCHAR(16),
@CreatedAt DATETIME2(3), @ShippingFee DECIMAL(19,0), @Lines dbo.OrderLineInput READONLY, @OrderID INT OUTPUT,
@VoucherID INT=NULL, @AddressID INT=NULL, @RecipientName NVARCHAR(120)=NULL, @RecipientPhone VARCHAR(16)=NULL,
@Street NVARCHAR(250)=NULL, @Ward NVARCHAR(120)=NULL, @Province NVARCHAR(120)=NULL
```

### `usp_TransitionOrder`

```sql
@OrderID INT, @NewStatus VARCHAR(16)
```

## 05_payment_delivery

### `usp_CreateCarrier`

```sql
@CarrierName NVARCHAR(120), @HotlinePhone VARCHAR(16), @TrackingURL NVARCHAR(400), @SupportsCOD BIT, @CarrierID INT OUTPUT, @Status VARCHAR(16)='ACTIVE'
```

### `usp_SetCarrierConfig`

```sql
@CarrierID INT, @ChangedAt DATETIME2(3), @ShopID INT=NULL, @IsEnabled BIT=NULL, @CarrierStatus VARCHAR(16)=NULL, @SupportsCOD BIT=NULL
```

### `usp_CreatePaymentAttempt`

```sql
@OrderID INT, @Method VARCHAR(20), @CreatedAt DATETIME2(3), @PaymentID INT OUTPUT, @ExpiresAt DATETIME2(3)=NULL, @GatewayRef NVARCHAR(120)=NULL
```

### `usp_SetPaymentStatus`

```sql
@PaymentID INT, @Status VARCHAR(16), @ConfirmedAt DATETIME2(3)=NULL, @CashCollected BIT=0,
@GatewayRef NVARCHAR(120)=NULL, @FailureReason NVARCHAR(250)=NULL
```

### `usp_CreateShipment`

```sql
@OrderID INT, @CarrierID INT, @TrackingNo NVARCHAR(100), @CarrierFee DECIMAL(19,0), @WeightGrams INT,
@ShipByDate DATE, @CreatedAt DATETIME2(3), @ShipmentID INT OUTPUT
```

### `usp_AppendShipmentEvent`

```sql
@ShipmentID INT, @EventTime DATETIME2(3), @EventStatus VARCHAR(20), @Location NVARCHAR(200)=NULL, @Note NVARCHAR(500)=NULL
```

### `usp_CorrectShipmentEvent`

```sql
@ShipmentID INT, @EventNo INT, @Delete BIT=0, @EventTime DATETIME2(3)=NULL, @EventStatus VARCHAR(20)=NULL,
@Location NVARCHAR(200)=NULL, @Note NVARCHAR(500)=NULL
```

## 06_after_sales

### `usp_CreateReview`

```sql
@BuyerAccountID INT, @OrderID INT, @ProductID INT, @Rating INT, @CreatedAt DATETIME2(3), @ReviewID INT OUTPUT, @Comment NVARCHAR(2000)=NULL
```

### `usp_CreateReturnRequest`

```sql
@BuyerAccountID INT, @OrderID INT, @Reason NVARCHAR(500), @RequestedAt DATETIME2(3), @Lines dbo.ReturnLineInput READONLY, @ReturnID INT OUTPUT
```

### `usp_ApproveReturn`

```sql
@ShopID INT, @ReturnID INT, @Status VARCHAR(16), @RefundAmount DECIMAL(19,0), @Approvals dbo.ReturnApprovalInput READONLY
```
