USE ShopeeDB;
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
-- O2 baseline: one all-or-nothing transaction, no constraints disabled.
-- Execute as the database owner (extra variants and snapshot demonstration use locked DML).
IF @@TRANCOUNT<>0 THROW 51000, 'Start O2 in a fresh session without an open transaction.', 1;
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.usp_AcquireWriteLock;
    IF EXISTS (SELECT 1 FROM dbo.[Account]) THROW 51001, 'O2 requires an empty O1 database (Account has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[BuyerProfile]) THROW 51001, 'O2 requires an empty O1 database (BuyerProfile has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[SellerProfile]) THROW 51001, 'O2 requires an empty O1 database (SellerProfile has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[Address]) THROW 51001, 'O2 requires an empty O1 database (Address has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[Shop]) THROW 51001, 'O2 requires an empty O1 database (Shop has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[Category]) THROW 51001, 'O2 requires an empty O1 database (Category has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[Product]) THROW 51001, 'O2 requires an empty O1 database (Product has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[ProductVariant]) THROW 51001, 'O2 requires an empty O1 database (ProductVariant has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[ProductImage]) THROW 51001, 'O2 requires an empty O1 database (ProductImage has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[Cart]) THROW 51001, 'O2 requires an empty O1 database (Cart has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[CartItem]) THROW 51001, 'O2 requires an empty O1 database (CartItem has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[SalesOrder]) THROW 51001, 'O2 requires an empty O1 database (SalesOrder has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[OrderItem]) THROW 51001, 'O2 requires an empty O1 database (OrderItem has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[PaymentAttempt]) THROW 51001, 'O2 requires an empty O1 database (PaymentAttempt has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[Carrier]) THROW 51001, 'O2 requires an empty O1 database (Carrier has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[ShopCarrier]) THROW 51001, 'O2 requires an empty O1 database (ShopCarrier has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[Shipment]) THROW 51001, 'O2 requires an empty O1 database (Shipment has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[ShipmentEvent]) THROW 51001, 'O2 requires an empty O1 database (ShipmentEvent has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[ShopVoucher]) THROW 51001, 'O2 requires an empty O1 database (ShopVoucher has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[Review]) THROW 51001, 'O2 requires an empty O1 database (Review has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[ReturnRequest]) THROW 51001, 'O2 requires an empty O1 database (ReturnRequest has data).', 1;
    IF EXISTS (SELECT 1 FROM dbo.[ReturnItem]) THROW 51001, 'O2 requires an empty O1 database (ReturnItem has data).', 1;
-- ===== 01_accounts.sql =====
    DECLARE @a1 INT, @a2 INT, @a3 INT, @a4 INT, @a5 INT, @a6 INT, @a7 INT, @a8 INT, @a9 INT, @a10 INT, @a11 INT, @a12 INT;
    DECLARE @cart1 INT, @cart2 INT, @cart3 INT, @cart4 INT, @cart5 INT, @cart6 INT, @cart7 INT;
    DECLARE @addr1 INT, @addr2 INT, @addr3 INT, @addr4 INT, @addr5 INT, @addr6 INT, @addr7 INT, @addr8 INT, @addr9 INT, @addr10 INT, @addr11 INT, @addr12 INT;
    EXEC dbo.usp_CreateAccount @Username=N'demo_an', @Phone=N'0001000001', @PasswordHash=N'DEMO-DISABLED:c4eef8e9ce4ae8f0655b1c4c3ff347a307a1534b3944dd2ee5b145a20400aa0a', @CreatedAt=N'2026-10-01T08:00:00', @AccountID=@a1 OUTPUT, @Email=N'an@example.invalid', @IsAdmin=0;
    EXEC dbo.usp_CreateAccount @Username=N'demo_binh', @Phone=N'0001000002', @PasswordHash=N'DEMO-DISABLED:c65efafee5e1fbd5def5c0c3d12113cb83e0655874f1977ee59b17d188799357', @CreatedAt=N'2026-10-01T08:00:00', @AccountID=@a2 OUTPUT, @Email=N'binh@example.invalid', @IsAdmin=0;
    EXEC dbo.usp_CreateAccount @Username=N'demo_chi', @Phone=N'0001000003', @PasswordHash=N'DEMO-DISABLED:145b94686466363c306eedceecde219f857f9231ec0feb95965e697a726c43c2', @CreatedAt=N'2026-10-01T08:00:00', @AccountID=@a3 OUTPUT, @Email=N'chi@example.invalid', @IsAdmin=0;
    EXEC dbo.usp_CreateAccount @Username=N'demo_dung', @Phone=N'0001000004', @PasswordHash=N'DEMO-DISABLED:6d59ca89ab156c1193b38d0db20171eeea8850e478d1551e8ff965ae7869fadd', @CreatedAt=N'2026-10-01T08:00:00', @AccountID=@a4 OUTPUT, @Email=NULL, @IsAdmin=0;
    EXEC dbo.usp_CreateAccount @Username=N'demo_giang', @Phone=N'0001000005', @PasswordHash=N'DEMO-DISABLED:b3c717dee2524185c34eda6cd1940acb3a7fcc0da2091754ff0c8c7f98f8a445', @CreatedAt=N'2026-10-01T08:00:00', @AccountID=@a5 OUTPUT, @Email=N'giang@example.invalid', @IsAdmin=0;
    EXEC dbo.usp_CreateAccount @Username=N'demo_hoa', @Phone=N'0001000006', @PasswordHash=N'DEMO-DISABLED:ef0cb6116c6383046872b7acb3f1df780be8f63ac67fb13caa1d907b6b6ebbe0', @CreatedAt=N'2026-10-01T08:00:00', @AccountID=@a6 OUTPUT, @Email=N'hoa@example.invalid', @IsAdmin=0;
    EXEC dbo.usp_CreateAccount @Username=N'demo_khanh', @Phone=N'0001000007', @PasswordHash=N'DEMO-DISABLED:e5428c59d1866def337fab5df94885aca9a5d489774bdafd9cfba0a89c280ae8', @CreatedAt=N'2026-10-01T08:00:00', @AccountID=@a7 OUTPUT, @Email=NULL, @IsAdmin=0;
    EXEC dbo.usp_CreateAccount @Username=N'demo_lan', @Phone=N'0001000008', @PasswordHash=N'DEMO-DISABLED:87af864a66efaafc6f66fd9d08235b9d004485f0673fcae62bbb787393f29094', @CreatedAt=N'2026-10-01T08:00:00', @AccountID=@a8 OUTPUT, @Email=N'lan@example.invalid', @IsAdmin=0;
    EXEC dbo.usp_CreateAccount @Username=N'demo_minh', @Phone=N'0001000009', @PasswordHash=N'DEMO-DISABLED:6334ccf4f63dfd8b2cb4188714e53f0f9fd562656e70d75d4484fa20f1e4bf5a', @CreatedAt=N'2026-10-01T08:00:00', @AccountID=@a9 OUTPUT, @Email=N'minh@example.invalid', @IsAdmin=0;
    EXEC dbo.usp_CreateAccount @Username=N'demo_phuc', @Phone=N'0001000010', @PasswordHash=N'DEMO-DISABLED:1a378bf38b17336e21d6af2fc9d543836f3c2e4641e05f04a9be12a9ff5771d6', @CreatedAt=N'2026-10-01T08:00:00', @AccountID=@a10 OUTPUT, @Email=N'phuc@example.invalid', @IsAdmin=0;
    EXEC dbo.usp_CreateAccount @Username=N'demo_quynh', @Phone=N'0001000011', @PasswordHash=N'DEMO-DISABLED:0e81064d5510e9479317af7ec7805e44306e351aa5947929d5a2d93d9cc7c936', @CreatedAt=N'2026-10-01T08:00:00', @AccountID=@a11 OUTPUT, @Email=N'quynh@example.invalid', @IsAdmin=0;
    EXEC dbo.usp_CreateAccount @Username=N'demo_admin', @Phone=N'0001000012', @PasswordHash=N'DEMO-DISABLED:10f1b6d853573154a1647e044a69d5cedad278502c86dec461377d3774b9c01d', @CreatedAt=N'2026-10-01T08:00:00', @AccountID=@a12 OUTPUT, @Email=NULL, @IsAdmin=1;
    EXEC dbo.usp_CreateBuyerWithCart @AccountID=@a1, @NotifyPreference=N'IN_APP', @ActivatedAt=N'2026-10-02T08:00:00', @CartID=@cart1 OUTPUT;
    EXEC dbo.usp_CreateBuyerWithCart @AccountID=@a2, @NotifyPreference=N'IN_APP_AND_EMAIL', @ActivatedAt=N'2026-10-02T08:00:00', @CartID=@cart2 OUTPUT;
    EXEC dbo.usp_CreateBuyerWithCart @AccountID=@a3, @NotifyPreference=N'IN_APP', @ActivatedAt=N'2026-10-02T08:00:00', @CartID=@cart3 OUTPUT;
    EXEC dbo.usp_CreateBuyerWithCart @AccountID=@a4, @NotifyPreference=N'IN_APP_AND_EMAIL', @ActivatedAt=N'2026-10-02T08:00:00', @CartID=@cart4 OUTPUT;
    EXEC dbo.usp_CreateBuyerWithCart @AccountID=@a5, @NotifyPreference=N'IN_APP', @ActivatedAt=N'2026-10-02T08:00:00', @CartID=@cart5 OUTPUT;
    EXEC dbo.usp_CreateBuyerWithCart @AccountID=@a6, @NotifyPreference=N'IN_APP_AND_EMAIL', @ActivatedAt=N'2026-10-02T08:00:00', @CartID=@cart6 OUTPUT;
    EXEC dbo.usp_CreateBuyerWithCart @AccountID=@a7, @NotifyPreference=N'IN_APP', @ActivatedAt=N'2026-10-02T08:00:00', @CartID=@cart7 OUTPUT;
    EXEC dbo.usp_CreateSellerProfile @AccountID=@a6, @SellerType=N'BUSINESS', @ActivatedAt=N'2026-10-02T08:00:00', @BusinessRegNo=N'DEMO-BIZ-6', @VerificationStatus=N'VERIFIED';
    EXEC dbo.usp_CreateSellerProfile @AccountID=@a7, @SellerType=N'INDIVIDUAL', @ActivatedAt=N'2026-10-02T08:00:00', @BusinessRegNo=NULL, @VerificationStatus=N'VERIFIED';
    EXEC dbo.usp_CreateSellerProfile @AccountID=@a8, @SellerType=N'BUSINESS', @ActivatedAt=N'2026-10-02T08:00:00', @BusinessRegNo=N'DEMO-BIZ-8', @VerificationStatus=N'VERIFIED';
    EXEC dbo.usp_CreateSellerProfile @AccountID=@a9, @SellerType=N'INDIVIDUAL', @ActivatedAt=N'2026-10-02T08:00:00', @BusinessRegNo=NULL, @VerificationStatus=N'VERIFIED';
    EXEC dbo.usp_CreateSellerProfile @AccountID=@a10, @SellerType=N'BUSINESS', @ActivatedAt=N'2026-10-02T08:00:00', @BusinessRegNo=N'DEMO-BIZ-10', @VerificationStatus=N'VERIFIED';
    EXEC dbo.usp_CreateSellerProfile @AccountID=@a11, @SellerType=N'INDIVIDUAL', @ActivatedAt=N'2026-10-02T08:00:00', @BusinessRegNo=NULL, @VerificationStatus=N'PENDING';
    EXEC dbo.usp_SaveAddress @AccountID=@a1, @ReceiverName=N'Demo An', @ReceiverPhone=N'0002000001', @StreetDetail=N'1 Demo Street', @Ward=N'Demo Ward', @Province=N'Ho Chi Minh City', @IsDefault=1, @AddressID=@addr1 OUTPUT;
    EXEC dbo.usp_SaveAddress @AccountID=@a2, @ReceiverName=N'Demo Binh', @ReceiverPhone=N'0002000002', @StreetDetail=N'2 Demo Street', @Ward=N'Demo Ward', @Province=N'Dong Nai', @IsDefault=1, @AddressID=@addr2 OUTPUT;
    EXEC dbo.usp_SaveAddress @AccountID=@a3, @ReceiverName=N'Demo Chi', @ReceiverPhone=N'0002000003', @StreetDetail=N'3 Demo Street', @Ward=N'Demo Ward', @Province=N'Da Nang', @IsDefault=1, @AddressID=@addr3 OUTPUT;
    EXEC dbo.usp_SaveAddress @AccountID=@a4, @ReceiverName=N'Demo Dung', @ReceiverPhone=N'0002000004', @StreetDetail=N'4 Demo Street', @Ward=N'Demo Ward', @Province=N'Ha Noi', @IsDefault=1, @AddressID=@addr4 OUTPUT;
    EXEC dbo.usp_SaveAddress @AccountID=@a5, @ReceiverName=N'Demo Giang', @ReceiverPhone=N'0002000005', @StreetDetail=N'5 Demo Street', @Ward=N'Demo Ward', @Province=N'Ho Chi Minh City', @IsDefault=1, @AddressID=@addr5 OUTPUT;
    EXEC dbo.usp_SaveAddress @AccountID=@a6, @ReceiverName=N'Demo Hoa', @ReceiverPhone=N'0002000006', @StreetDetail=N'6 Demo Street', @Ward=N'Demo Ward', @Province=N'Dong Nai', @IsDefault=1, @AddressID=@addr6 OUTPUT;
    EXEC dbo.usp_SaveAddress @AccountID=@a7, @ReceiverName=N'Demo Khanh', @ReceiverPhone=N'0002000007', @StreetDetail=N'7 Demo Street', @Ward=N'Demo Ward', @Province=N'Da Nang', @IsDefault=1, @AddressID=@addr7 OUTPUT;
    EXEC dbo.usp_SaveAddress @AccountID=@a1, @ReceiverName=N'Demo An', @ReceiverPhone=N'0002000008', @StreetDetail=N'8 Demo Street', @Ward=N'Demo Ward', @Province=N'Ho Chi Minh City', @IsDefault=0, @AddressID=@addr8 OUTPUT;
    EXEC dbo.usp_SaveAddress @AccountID=@a2, @ReceiverName=N'Demo Binh', @ReceiverPhone=N'0002000009', @StreetDetail=N'9 Demo Street', @Ward=N'Demo Ward', @Province=N'Dong Nai', @IsDefault=0, @AddressID=@addr9 OUTPUT;
    EXEC dbo.usp_SaveAddress @AccountID=@a3, @ReceiverName=N'Demo Chi', @ReceiverPhone=N'0002000010', @StreetDetail=N'10 Demo Street', @Ward=N'Demo Ward', @Province=N'Da Nang', @IsDefault=0, @AddressID=@addr10 OUTPUT;
    EXEC dbo.usp_SaveAddress @AccountID=@a8, @ReceiverName=N'Demo Lan', @ReceiverPhone=N'0002000011', @StreetDetail=N'11 Demo Street', @Ward=N'Demo Ward', @Province=N'Ha Noi', @IsDefault=1, @AddressID=@addr11 OUTPUT;
    EXEC dbo.usp_SaveAddress @AccountID=@a9, @ReceiverName=N'Demo Minh', @ReceiverPhone=N'0002000012', @StreetDetail=N'12 Demo Street', @Ward=N'Demo Ward', @Province=N'Ho Chi Minh City', @IsDefault=1, @AddressID=@addr12 OUTPUT;
    EXEC dbo.usp_SetAccountStatus @AccountID=@a7, @AccountStatus=N'ACTIVE', @BuyingStatus=N'SUSPENDED';
    EXEC dbo.usp_SetAccountStatus @AccountID=@a11, @AccountStatus=N'SUSPENDED';
-- ===== 02_catalogue.sql =====
    DECLARE @shop1 INT, @shop2 INT, @shop3 INT, @shop4 INT, @shop5 INT, @shop6 INT;
    DECLARE @cat1 INT, @cat2 INT, @cat3 INT, @cat4 INT, @cat5 INT, @cat6 INT, @cat7 INT, @cat8 INT;
    DECLARE @p1 INT, @p2 INT, @p3 INT, @p4 INT, @p5 INT, @p6 INT, @p7 INT, @p8 INT, @p9 INT, @p10 INT, @p11 INT, @p12 INT;
    DECLARE @v1 INT, @v2 INT, @v3 INT, @v4 INT, @v5 INT, @v6 INT, @v7 INT, @v8 INT, @v9 INT, @v10 INT, @v11 INT, @v12 INT, @v13 INT, @v14 INT, @v15 INT, @v16 INT, @v17 INT, @v18 INT, @v19 INT, @v20 INT;
    EXEC dbo.usp_CreateShop @SellerAccountID=@a6, @ShopName=N'Demo Cotton Studio', @CreatedAt=N'2026-10-02T08:00:00', @ShopID=@shop1 OUTPUT, @Description=N'Synthetic marketplace storefront', @FollowerCount=120;
    EXEC dbo.usp_CreateShop @SellerAccountID=@a7, @ShopName=N'Demo Tech Corner', @CreatedAt=N'2026-10-02T08:00:00', @ShopID=@shop2 OUTPUT, @Description=N'Synthetic marketplace storefront', @FollowerCount=350;
    EXEC dbo.usp_CreateShop @SellerAccountID=@a8, @ShopName=N'Demo Home Basics', @CreatedAt=N'2026-10-02T08:00:00', @ShopID=@shop3 OUTPUT, @Description=N'Synthetic marketplace storefront', @FollowerCount=90;
    EXEC dbo.usp_CreateShop @SellerAccountID=@a9, @ShopName=N'Demo Study Station', @CreatedAt=N'2026-10-02T08:00:00', @ShopID=@shop4 OUTPUT, @Description=N'Synthetic marketplace storefront', @FollowerCount=60;
    EXEC dbo.usp_CreateShop @SellerAccountID=@a10, @ShopName=N'Demo Active Life', @CreatedAt=N'2026-10-02T08:00:00', @ShopID=@shop5 OUTPUT, @Description=N'Synthetic marketplace storefront', @FollowerCount=210;
    EXEC dbo.usp_CreateShop @SellerAccountID=@a11, @ShopName=N'Demo Launch Shop', @CreatedAt=N'2026-10-02T08:00:00', @ShopID=@shop6 OUTPUT, @Description=N'Synthetic marketplace storefront', @FollowerCount=0;
    EXEC dbo.usp_CreateCategory @CategoryName=N'Lifestyle', @CategoryID=@cat1 OUTPUT, @ParentCategoryID=NULL;
    EXEC dbo.usp_CreateCategory @CategoryName=N'Electronics and supplies', @CategoryID=@cat2 OUTPUT, @ParentCategoryID=NULL;
    EXEC dbo.usp_CreateCategory @CategoryName=N'Clothing', @CategoryID=@cat3 OUTPUT, @ParentCategoryID=@cat1;
    EXEC dbo.usp_CreateCategory @CategoryName=N'Homeware', @CategoryID=@cat4 OUTPUT, @ParentCategoryID=@cat1;
    EXEC dbo.usp_CreateCategory @CategoryName=N'Sports', @CategoryID=@cat5 OUTPUT, @ParentCategoryID=@cat1;
    EXEC dbo.usp_CreateCategory @CategoryName=N'Computer accessories', @CategoryID=@cat6 OUTPUT, @ParentCategoryID=@cat2;
    EXEC dbo.usp_CreateCategory @CategoryName=N'Stationery', @CategoryID=@cat7 OUTPUT, @ParentCategoryID=@cat2;
    EXEC dbo.usp_CreateCategory @CategoryName=N'Mobile accessories', @CategoryID=@cat8 OUTPUT, @ParentCategoryID=@cat2;
    DECLARE @images dbo.ProductImageInput;
    DELETE FROM @images;
    INSERT @images(ImageURL,IsCover) VALUES (N'https://images.example.invalid/shopee/p01-cover.png',1), (N'https://images.example.invalid/shopee/p01-detail.png',0);
    EXEC dbo.usp_CreateProductBundle @ShopID=@shop1, @CategoryID=@cat3, @Title=N'Cotton T-Shirt', @Description=N'Synthetic listing for Cotton T-Shirt.', @Condition=N'NEW', @ListingStatus=N'ACTIVE', @CreatedAt=N'2026-10-03T08:00:00', @SKU=N'DEMO-P01-A', @VariantLabel=N'Black / M', @Price=100000, @PhysicalStock=80, @Images=@images, @ProductID=@p1 OUTPUT, @VariantID=@v1 OUTPUT, @Brand=N'Demo House', @Color=N'Black', @Size=N'M';
    DELETE FROM @images;
    INSERT @images(ImageURL,IsCover) VALUES (N'https://images.example.invalid/shopee/p02-cover.png',1), (N'https://images.example.invalid/shopee/p02-detail.png',0);
    EXEC dbo.usp_CreateProductBundle @ShopID=@shop1, @CategoryID=@cat3, @Title=N'Canvas Tote Bag', @Description=N'Synthetic listing for Canvas Tote Bag.', @Condition=N'NEW', @ListingStatus=N'ACTIVE', @CreatedAt=N'2026-10-03T08:00:00', @SKU=N'DEMO-P02-A', @VariantLabel=N'Natural', @Price=85000, @PhysicalStock=60, @Images=@images, @ProductID=@p2 OUTPUT, @VariantID=@v2 OUTPUT, @Brand=N'Demo House', @Color=N'Natural', @Size=NULL;
    DELETE FROM @images;
    INSERT @images(ImageURL,IsCover) VALUES (N'https://images.example.invalid/shopee/p03-cover.png',1), (N'https://images.example.invalid/shopee/p03-detail.png',0);
    EXEC dbo.usp_CreateProductBundle @ShopID=@shop2, @CategoryID=@cat6, @Title=N'Wireless Mouse', @Description=N'Synthetic listing for Wireless Mouse.', @Condition=N'NEW', @ListingStatus=N'ACTIVE', @CreatedAt=N'2026-10-03T08:00:00', @SKU=N'DEMO-P03-A', @VariantLabel=N'Black', @Price=320000, @PhysicalStock=50, @Images=@images, @ProductID=@p3 OUTPUT, @VariantID=@v3 OUTPUT, @Brand=NULL, @Color=N'Black', @Size=NULL;
    DELETE FROM @images;
    INSERT @images(ImageURL,IsCover) VALUES (N'https://images.example.invalid/shopee/p04-cover.png',1), (N'https://images.example.invalid/shopee/p04-detail.png',0);
    EXEC dbo.usp_CreateProductBundle @ShopID=@shop2, @CategoryID=@cat8, @Title=N'USB-C Cable', @Description=N'Synthetic listing for USB-C Cable.', @Condition=N'NEW', @ListingStatus=N'ACTIVE', @CreatedAt=N'2026-10-03T08:00:00', @SKU=N'DEMO-P04-A', @VariantLabel=N'1 metre', @Price=90000, @PhysicalStock=70, @Images=@images, @ProductID=@p4 OUTPUT, @VariantID=@v4 OUTPUT, @Brand=N'Demo House', @Color=N'White', @Size=N'1 m';
    DELETE FROM @images;
    INSERT @images(ImageURL,IsCover) VALUES (N'https://images.example.invalid/shopee/p05-cover.png',1), (N'https://images.example.invalid/shopee/p05-detail.png',0);
    EXEC dbo.usp_CreateProductBundle @ShopID=@shop3, @CategoryID=@cat4, @Title=N'Ceramic Mug', @Description=N'Synthetic listing for Ceramic Mug.', @Condition=N'NEW', @ListingStatus=N'ACTIVE', @CreatedAt=N'2026-10-03T08:00:00', @SKU=N'DEMO-P05-A', @VariantLabel=N'350 ml', @Price=75000, @PhysicalStock=45, @Images=@images, @ProductID=@p5 OUTPUT, @VariantID=@v5 OUTPUT, @Brand=N'Demo House', @Color=N'Blue', @Size=N'350 ml';
    DELETE FROM @images;
    INSERT @images(ImageURL,IsCover) VALUES (N'https://images.example.invalid/shopee/p06-cover.png',1), (N'https://images.example.invalid/shopee/p06-detail.png',0);
    EXEC dbo.usp_CreateProductBundle @ShopID=@shop3, @CategoryID=@cat4, @Title=N'Desk Organizer', @Description=N'Synthetic listing for Desk Organizer.', @Condition=N'NEW', @ListingStatus=N'ACTIVE', @CreatedAt=N'2026-10-03T08:00:00', @SKU=N'DEMO-P06-A', @VariantLabel=N'Standard', @Price=145000, @PhysicalStock=35, @Images=@images, @ProductID=@p6 OUTPUT, @VariantID=@v6 OUTPUT, @Brand=NULL, @Color=NULL, @Size=NULL;
    DELETE FROM @images;
    INSERT @images(ImageURL,IsCover) VALUES (N'https://images.example.invalid/shopee/p07-cover.png',1);
    EXEC dbo.usp_CreateProductBundle @ShopID=@shop4, @CategoryID=@cat7, @Title=N'A5 Notebook', @Description=N'Synthetic listing for A5 Notebook.', @Condition=N'NEW', @ListingStatus=N'ACTIVE', @CreatedAt=N'2026-10-03T08:00:00', @SKU=N'DEMO-P07-A', @VariantLabel=N'Ruled', @Price=45000, @PhysicalStock=100, @Images=@images, @ProductID=@p7 OUTPUT, @VariantID=@v7 OUTPUT, @Brand=N'Demo House', @Color=NULL, @Size=N'A5';
    DELETE FROM @images;
    INSERT @images(ImageURL,IsCover) VALUES (N'https://images.example.invalid/shopee/p08-cover.png',1);
    EXEC dbo.usp_CreateProductBundle @ShopID=@shop4, @CategoryID=@cat7, @Title=N'Gel Pen Set', @Description=N'Synthetic listing for Gel Pen Set.', @Condition=N'NEW', @ListingStatus=N'ACTIVE', @CreatedAt=N'2026-10-03T08:00:00', @SKU=N'DEMO-P08-A', @VariantLabel=N'Pack of 6', @Price=65000, @PhysicalStock=70, @Images=@images, @ProductID=@p8 OUTPUT, @VariantID=@v8 OUTPUT, @Brand=N'Demo House', @Color=N'Mixed', @Size=NULL;
    DELETE FROM @images;
    INSERT @images(ImageURL,IsCover) VALUES (N'https://images.example.invalid/shopee/p09-cover.png',1);
    EXEC dbo.usp_CreateProductBundle @ShopID=@shop5, @CategoryID=@cat5, @Title=N'Resistance Band', @Description=N'Synthetic listing for Resistance Band.', @Condition=N'NEW', @ListingStatus=N'ACTIVE', @CreatedAt=N'2026-10-03T08:00:00', @SKU=N'DEMO-P09-A', @VariantLabel=N'Medium', @Price=120000, @PhysicalStock=40, @Images=@images, @ProductID=@p9 OUTPUT, @VariantID=@v9 OUTPUT, @Brand=NULL, @Color=N'Green', @Size=N'M';
    DELETE FROM @images;
    INSERT @images(ImageURL,IsCover) VALUES (N'https://images.example.invalid/shopee/p10-cover.png',1);
    EXEC dbo.usp_CreateProductBundle @ShopID=@shop5, @CategoryID=@cat5, @Title=N'Sports Bottle', @Description=N'Synthetic listing for Sports Bottle.', @Condition=N'NEW', @ListingStatus=N'ACTIVE', @CreatedAt=N'2026-10-03T08:00:00', @SKU=N'DEMO-P10-A', @VariantLabel=N'750 ml', @Price=95000, @PhysicalStock=55, @Images=@images, @ProductID=@p10 OUTPUT, @VariantID=@v10 OUTPUT, @Brand=N'Demo House', @Color=N'Blue', @Size=N'750 ml';
    DELETE FROM @images;
    INSERT @images(ImageURL,IsCover) VALUES (N'https://images.example.invalid/shopee/p11-cover.png',1);
    EXEC dbo.usp_CreateProductBundle @ShopID=@shop6, @CategoryID=@cat8, @Title=N'Preview Phone Stand', @Description=N'Synthetic listing for Preview Phone Stand.', @Condition=N'NEW', @ListingStatus=N'DRAFT', @CreatedAt=N'2026-10-03T08:00:00', @SKU=N'DEMO-P11-A', @VariantLabel=N'Standard', @Price=110000, @PhysicalStock=20, @Images=@images, @ProductID=@p11 OUTPUT, @VariantID=@v11 OUTPUT, @Brand=N'Demo House', @Color=NULL, @Size=NULL;
    DELETE FROM @images;
    INSERT @images(ImageURL,IsCover) VALUES (N'https://images.example.invalid/shopee/p12-cover.png',1);
    EXEC dbo.usp_CreateProductBundle @ShopID=@shop6, @CategoryID=@cat3, @Title=N'Retired Travel Pouch', @Description=N'Synthetic listing for Retired Travel Pouch.', @Condition=N'USED', @ListingStatus=N'INACTIVE', @CreatedAt=N'2026-10-03T08:00:00', @SKU=N'DEMO-P12-A', @VariantLabel=N'Grey', @Price=70000, @PhysicalStock=12, @Images=@images, @ProductID=@p12 OUTPUT, @VariantID=@v12 OUTPUT, @Brand=NULL, @Color=N'Grey', @Size=NULL;
    INSERT dbo.ProductVariant(ProductID,VariantLabel,SKU,Color,Size,Price,PhysicalStock,ReservedStock) VALUES(@p1,N'White / L',N'DEMO-P01-B',N'White',N'L',110000,30,0);
    SET @v13=CONVERT(INT,SCOPE_IDENTITY());
    INSERT dbo.ProductVariant(ProductID,VariantLabel,SKU,Color,Size,Price,PhysicalStock,ReservedStock) VALUES(@p2,N'Black',N'DEMO-P02-B',N'Black',NULL,90000,5,0);
    SET @v14=CONVERT(INT,SCOPE_IDENTITY());
    INSERT dbo.ProductVariant(ProductID,VariantLabel,SKU,Color,Size,Price,PhysicalStock,ReservedStock) VALUES(@p3,N'White',N'DEMO-P03-B',N'White',NULL,330000,25,0);
    SET @v15=CONVERT(INT,SCOPE_IDENTITY());
    INSERT dbo.ProductVariant(ProductID,VariantLabel,SKU,Color,Size,Price,PhysicalStock,ReservedStock) VALUES(@p4,N'2 metres',N'DEMO-P04-B',N'Black',N'2 m',130000,0,0);
    SET @v16=CONVERT(INT,SCOPE_IDENTITY());
    INSERT dbo.ProductVariant(ProductID,VariantLabel,SKU,Color,Size,Price,PhysicalStock,ReservedStock) VALUES(@p5,N'500 ml',N'DEMO-P05-B',N'White',N'500 ml',95000,18,0);
    SET @v17=CONVERT(INT,SCOPE_IDENTITY());
    INSERT dbo.ProductVariant(ProductID,VariantLabel,SKU,Color,Size,Price,PhysicalStock,ReservedStock) VALUES(@p7,N'Blank',N'DEMO-P07-B',NULL,N'A5',48000,40,0);
    SET @v18=CONVERT(INT,SCOPE_IDENTITY());
    INSERT dbo.ProductVariant(ProductID,VariantLabel,SKU,Color,Size,Price,PhysicalStock,ReservedStock) VALUES(@p9,N'Heavy',N'DEMO-P09-B',N'Red',N'L',150000,8,0);
    SET @v19=CONVERT(INT,SCOPE_IDENTITY());
    INSERT dbo.ProductVariant(ProductID,VariantLabel,SKU,Color,Size,Price,PhysicalStock,ReservedStock) VALUES(@p11,N'Foldable',N'DEMO-P11-B',NULL,NULL,125000,15,0);
    SET @v20=CONVERT(INT,SCOPE_IDENTITY());
-- ===== 03_carriers_vouchers.sql =====
    DECLARE @carrier1 INT, @carrier2 INT, @carrier3 INT, @carrier4 INT, @carrier5 INT;
    DECLARE @voucher1 INT, @voucher2 INT, @voucher3 INT, @voucher4 INT, @voucher5 INT, @voucher6 INT;
    EXEC dbo.usp_CreateCarrier @CarrierName=N'Demo Express', @HotlinePhone=N'0003000001', @TrackingURL=N'https://tracking.example.invalid/carrier-1', @SupportsCOD=1, @CarrierID=@carrier1 OUTPUT, @Status=N'ACTIVE';
    EXEC dbo.usp_CreateCarrier @CarrierName=N'Demo Parcel', @HotlinePhone=N'0003000002', @TrackingURL=N'https://tracking.example.invalid/carrier-2', @SupportsCOD=1, @CarrierID=@carrier2 OUTPUT, @Status=N'ACTIVE';
    EXEC dbo.usp_CreateCarrier @CarrierName=N'Demo City Courier', @HotlinePhone=N'0003000003', @TrackingURL=N'https://tracking.example.invalid/carrier-3', @SupportsCOD=1, @CarrierID=@carrier3 OUTPUT, @Status=N'ACTIVE';
    EXEC dbo.usp_CreateCarrier @CarrierName=N'Demo Economy', @HotlinePhone=N'0003000004', @TrackingURL=N'https://tracking.example.invalid/carrier-4', @SupportsCOD=0, @CarrierID=@carrier4 OUTPUT, @Status=N'ACTIVE';
    EXEC dbo.usp_CreateCarrier @CarrierName=N'Demo Retired Carrier', @HotlinePhone=N'0003000005', @TrackingURL=N'https://tracking.example.invalid/carrier-5', @SupportsCOD=0, @CarrierID=@carrier5 OUTPUT, @Status=N'INACTIVE';
    EXEC dbo.usp_SetCarrierConfig @CarrierID=@carrier1, @ChangedAt=N'2026-10-02T08:00:00', @ShopID=@shop1, @IsEnabled=1;
    EXEC dbo.usp_SetCarrierConfig @CarrierID=@carrier4, @ChangedAt=N'2026-10-02T08:00:00', @ShopID=@shop1, @IsEnabled=1;
    EXEC dbo.usp_SetCarrierConfig @CarrierID=@carrier2, @ChangedAt=N'2026-10-02T08:00:00', @ShopID=@shop2, @IsEnabled=1;
    EXEC dbo.usp_SetCarrierConfig @CarrierID=@carrier5, @ChangedAt=N'2026-10-02T08:00:00', @ShopID=@shop2, @IsEnabled=0;
    EXEC dbo.usp_SetCarrierConfig @CarrierID=@carrier3, @ChangedAt=N'2026-10-02T08:00:00', @ShopID=@shop3, @IsEnabled=1;
    EXEC dbo.usp_SetCarrierConfig @CarrierID=@carrier1, @ChangedAt=N'2026-10-02T08:00:00', @ShopID=@shop3, @IsEnabled=1;
    EXEC dbo.usp_SetCarrierConfig @CarrierID=@carrier4, @ChangedAt=N'2026-10-02T08:00:00', @ShopID=@shop4, @IsEnabled=1;
    EXEC dbo.usp_SetCarrierConfig @CarrierID=@carrier2, @ChangedAt=N'2026-10-02T08:00:00', @ShopID=@shop4, @IsEnabled=1;
    EXEC dbo.usp_SetCarrierConfig @CarrierID=@carrier1, @ChangedAt=N'2026-10-02T08:00:00', @ShopID=@shop5, @IsEnabled=1;
    EXEC dbo.usp_SetCarrierConfig @CarrierID=@carrier3, @ChangedAt=N'2026-10-02T08:00:00', @ShopID=@shop5, @IsEnabled=1;
    EXEC dbo.usp_SetShopStatus @ShopID=@shop1, @ShopStatus=N'ACTIVE';
    EXEC dbo.usp_SetShopStatus @ShopID=@shop2, @ShopStatus=N'ACTIVE';
    EXEC dbo.usp_SetShopStatus @ShopID=@shop3, @ShopStatus=N'ACTIVE';
    EXEC dbo.usp_SetShopStatus @ShopID=@shop4, @ShopStatus=N'ACTIVE';
    EXEC dbo.usp_SetShopStatus @ShopID=@shop5, @ShopStatus=N'ACTIVE';
    EXEC dbo.usp_SaveVoucher @ShopID=@shop1, @Code=N'DEMO20K', @DiscountType=N'FIXED', @DiscountValue=20000, @MinSpend=100000, @MaxDiscount=20000, @StartAt=N'2026-10-01T00:00:00', @EndAt=N'2027-01-01T00:00:00', @UsageLimit=3, @VoucherID=@voucher1 OUTPUT;
    EXEC dbo.usp_SaveVoucher @ShopID=@shop2, @Code=N'DEMO10P', @DiscountType=N'PERCENT', @DiscountValue=10, @MinSpend=100000, @MaxDiscount=35000, @StartAt=N'2026-10-01T00:00:00', @EndAt=N'2027-01-01T00:00:00', @UsageLimit=3, @VoucherID=@voucher2 OUTPUT;
    EXEC dbo.usp_SaveVoucher @ShopID=@shop3, @Code=N'DEMO15K', @DiscountType=N'FIXED', @DiscountValue=15000, @MinSpend=70000, @MaxDiscount=15000, @StartAt=N'2026-10-01T00:00:00', @EndAt=N'2027-01-01T00:00:00', @UsageLimit=4, @VoucherID=@voucher3 OUTPUT;
    EXEC dbo.usp_SaveVoucher @ShopID=@shop4, @Code=N'DEMO5P', @DiscountType=N'PERCENT', @DiscountValue=5, @MinSpend=50000, @MaxDiscount=10000, @StartAt=N'2026-10-01T00:00:00', @EndAt=N'2027-01-01T00:00:00', @UsageLimit=5, @VoucherID=@voucher4 OUTPUT;
    EXEC dbo.usp_SaveVoucher @ShopID=@shop5, @Code=N'DEMO25K', @DiscountType=N'FIXED', @DiscountValue=25000, @MinSpend=100000, @MaxDiscount=25000, @StartAt=N'2026-10-01T00:00:00', @EndAt=N'2027-01-01T00:00:00', @UsageLimit=3, @VoucherID=@voucher5 OUTPUT;
    EXEC dbo.usp_SaveVoucher @ShopID=@shop6, @Code=N'DEMO-EXPIRED', @DiscountType=N'FIXED', @DiscountValue=10000, @MinSpend=50000, @MaxDiscount=10000, @StartAt=N'2026-10-01T00:00:00', @EndAt=N'2026-10-10T00:00:00', @UsageLimit=2, @VoucherID=@voucher6 OUTPUT;
-- ===== 04_purchasing.sql =====
    DECLARE @o1 INT, @o2 INT, @o3 INT, @o4 INT, @o5 INT, @o6 INT, @o7 INT, @o8 INT, @o9 INT, @o10 INT, @o11 INT, @o12 INT;
    DECLARE @lines dbo.OrderLineInput;
    EXEC dbo.usp_SetCartItem @BuyerAccountID=@a1, @VariantID=@v1, @Quantity=3, @UpdatedAt=N'2026-10-19T09:00:00';
    EXEC dbo.usp_SetCartItem @BuyerAccountID=@a1, @VariantID=@v3, @Quantity=1, @UpdatedAt=N'2026-10-19T09:00:00';
    EXEC dbo.usp_SetCartItem @BuyerAccountID=@a1, @VariantID=@v4, @Quantity=2, @UpdatedAt=N'2026-10-19T09:00:00';
    EXEC dbo.usp_SetCartItem @BuyerAccountID=@a2, @VariantID=@v5, @Quantity=2, @UpdatedAt=N'2026-10-19T09:00:00';
    EXEC dbo.usp_SetCartItem @BuyerAccountID=@a2, @VariantID=@v6, @Quantity=1, @UpdatedAt=N'2026-10-19T09:00:00';
    EXEC dbo.usp_SetCartItem @BuyerAccountID=@a3, @VariantID=@v7, @Quantity=4, @UpdatedAt=N'2026-10-19T09:00:00';
    EXEC dbo.usp_SetCartItem @BuyerAccountID=@a3, @VariantID=@v8, @Quantity=1, @UpdatedAt=N'2026-10-19T09:00:00';
    EXEC dbo.usp_SetCartItem @BuyerAccountID=@a4, @VariantID=@v9, @Quantity=1, @UpdatedAt=N'2026-10-19T09:00:00';
    EXEC dbo.usp_SetCartItem @BuyerAccountID=@a4, @VariantID=@v10, @Quantity=2, @UpdatedAt=N'2026-10-19T09:00:00';
    EXEC dbo.usp_SetCartItem @BuyerAccountID=@a5, @VariantID=@v13, @Quantity=1, @UpdatedAt=N'2026-10-19T09:00:00';
    EXEC dbo.usp_SetCartItem @BuyerAccountID=@a5, @VariantID=@v14, @Quantity=1, @UpdatedAt=N'2026-10-19T09:00:00';
    -- @v16 (DEMO-P04-B, shop 2, out of stock): carts may hold it because a cart never reserves stock (R04).
    -- Do not use @v15 (DEMO-P03-B): it is the unreferenced SKU reserved for the safe-delete demo (O2 verify / O3 CRUD).
    EXEC dbo.usp_SetCartItem @BuyerAccountID=@a6, @VariantID=@v16, @Quantity=1, @UpdatedAt=N'2026-10-19T09:00:00';
    DELETE FROM @lines;
    INSERT @lines(VariantID,Quantity) VALUES (@v1,3), (@v2,1);
    EXEC dbo.usp_PlaceOrder @BuyerAccountID=@a1, @ShopID=@shop1, @DeliveryGroupCode=N'DEMO-CHECKOUT-01-S1', @PaymentMode=N'PREPAID_ONLINE', @CreatedAt=N'2026-10-21T09:00:00', @ShippingFee=15000, @Lines=@lines, @OrderID=@o1 OUTPUT, @VoucherID=@voucher1, @AddressID=@addr1;
    DELETE FROM @lines;
    INSERT @lines(VariantID,Quantity) VALUES (@v3,1), (@v4,2);
    EXEC dbo.usp_PlaceOrder @BuyerAccountID=@a1, @ShopID=@shop2, @DeliveryGroupCode=N'DEMO-CHECKOUT-01-S2', @PaymentMode=N'COD', @CreatedAt=N'2026-10-21T09:00:00', @ShippingFee=22000, @Lines=@lines, @OrderID=@o2 OUTPUT, @VoucherID=@voucher2, @AddressID=@addr1;
    DELETE FROM @lines;
    INSERT @lines(VariantID,Quantity) VALUES (@v5,2), (@v6,1);
    EXEC dbo.usp_PlaceOrder @BuyerAccountID=@a2, @ShopID=@shop3, @DeliveryGroupCode=N'DEMO-ORDER-03', @PaymentMode=N'PREPAID_ONLINE', @CreatedAt=N'2026-10-23T09:00:00', @ShippingFee=18000, @Lines=@lines, @OrderID=@o3 OUTPUT, @VoucherID=@voucher3, @AddressID=@addr2;
    DELETE FROM @lines;
    INSERT @lines(VariantID,Quantity) VALUES (@v7,4), (@v8,2);
    EXEC dbo.usp_PlaceOrder @BuyerAccountID=@a3, @ShopID=@shop4, @DeliveryGroupCode=N'DEMO-ORDER-04', @PaymentMode=N'PREPAID_ONLINE', @CreatedAt=N'2026-10-24T09:00:00', @ShippingFee=20000, @Lines=@lines, @OrderID=@o4 OUTPUT, @VoucherID=@voucher4, @AddressID=@addr3;
    DELETE FROM @lines;
    INSERT @lines(VariantID,Quantity) VALUES (@v9,2), (@v10,1);
    EXEC dbo.usp_PlaceOrder @BuyerAccountID=@a4, @ShopID=@shop5, @DeliveryGroupCode=N'DEMO-ORDER-05', @PaymentMode=N'COD', @CreatedAt=N'2026-10-25T09:00:00', @ShippingFee=22000, @Lines=@lines, @OrderID=@o5 OUTPUT, @VoucherID=@voucher5, @AddressID=@addr4;
    DELETE FROM @lines;
    INSERT @lines(VariantID,Quantity) VALUES (@v1,2);
    EXEC dbo.usp_PlaceOrder @BuyerAccountID=@a5, @ShopID=@shop1, @DeliveryGroupCode=N'DEMO-ORDER-06', @PaymentMode=N'PREPAID_ONLINE', @CreatedAt=N'2026-10-26T09:00:00', @ShippingFee=15000, @Lines=@lines, @OrderID=@o6 OUTPUT, @VoucherID=@voucher1, @AddressID=@addr5;
    DELETE FROM @lines;
    INSERT @lines(VariantID,Quantity) VALUES (@v3,2), (@v4,1);
    EXEC dbo.usp_PlaceOrder @BuyerAccountID=@a6, @ShopID=@shop2, @DeliveryGroupCode=N'DEMO-ORDER-07', @PaymentMode=N'COD', @CreatedAt=N'2026-10-27T09:00:00', @ShippingFee=20000, @Lines=@lines, @OrderID=@o7 OUTPUT, @VoucherID=@voucher2, @AddressID=@addr6;
    DELETE FROM @lines;
    INSERT @lines(VariantID,Quantity) VALUES (@v5,1), (@v6,2);
    EXEC dbo.usp_PlaceOrder @BuyerAccountID=@a2, @ShopID=@shop3, @DeliveryGroupCode=N'DEMO-ORDER-08', @PaymentMode=N'PREPAID_ONLINE', @CreatedAt=N'2026-10-28T09:00:00', @ShippingFee=22000, @Lines=@lines, @OrderID=@o8 OUTPUT, @VoucherID=@voucher3, @AddressID=@addr2;
    DELETE FROM @lines;
    INSERT @lines(VariantID,Quantity) VALUES (@v7,2), (@v8,1);
    EXEC dbo.usp_PlaceOrder @BuyerAccountID=@a3, @ShopID=@shop4, @DeliveryGroupCode=N'DEMO-ORDER-09', @PaymentMode=N'PREPAID_ONLINE', @CreatedAt=N'2026-10-29T09:00:00', @ShippingFee=18000, @Lines=@lines, @OrderID=@o9 OUTPUT, @VoucherID=@voucher4, @AddressID=@addr3;
    DELETE FROM @lines;
    INSERT @lines(VariantID,Quantity) VALUES (@v9,1), (@v10,2);
    EXEC dbo.usp_PlaceOrder @BuyerAccountID=@a4, @ShopID=@shop5, @DeliveryGroupCode=N'DEMO-ORDER-10', @PaymentMode=N'COD', @CreatedAt=N'2026-10-30T09:00:00', @ShippingFee=20000, @Lines=@lines, @OrderID=@o10 OUTPUT, @VoucherID=@voucher5, @AddressID=@addr4;
    DELETE FROM @lines;
    INSERT @lines(VariantID,Quantity) VALUES (@v1,1), (@v2,1);
    EXEC dbo.usp_PlaceOrder @BuyerAccountID=@a5, @ShopID=@shop1, @DeliveryGroupCode=N'DEMO-ORDER-11', @PaymentMode=N'PREPAID_ONLINE', @CreatedAt=N'2026-10-31T09:00:00', @ShippingFee=22000, @Lines=@lines, @OrderID=@o11 OUTPUT, @VoucherID=@voucher1, @AddressID=@addr5;
    DELETE FROM @lines;
    INSERT @lines(VariantID,Quantity) VALUES (@v4,1);
    EXEC dbo.usp_PlaceOrder @BuyerAccountID=@a6, @ShopID=@shop2, @DeliveryGroupCode=N'DEMO-ORDER-12', @PaymentMode=N'PREPAID_ONLINE', @CreatedAt=N'2026-11-01T09:00:00', @ShippingFee=18000, @Lines=@lines, @OrderID=@o12 OUTPUT, @VoucherID=NULL, @AddressID=@addr6;
    EXEC dbo.usp_SaveAddress @AccountID=@a1, @ReceiverName=N'Demo An', @ReceiverPhone=N'0002000001', @StreetDetail=N'99 Demo New Street', @Ward=N'Demo Ward', @Province=N'Ho Chi Minh City', @IsDefault=1, @AddressID=@addr1 OUTPUT;
    EXEC dbo.usp_UpdateProduct @ProductID=@p1, @CategoryID=@cat3, @Title=N'Cotton T-Shirt - Updated', @Description=N'Synthetic listing with updated title.', @Condition=N'NEW', @ListingStatus=N'ACTIVE', @Brand=N'Demo House';
    -- Controlled seed-only price change, after snapshot capture. O3 owns graded CRUD.
    UPDATE dbo.ProductVariant SET Price=115000 WHERE VariantID=@v1;
-- ===== 05_payment_delivery.sql =====
    DECLARE @ship1 INT, @ship2 INT, @ship3 INT, @ship4 INT, @ship5 INT, @ship6 INT, @ship7 INT;
    DECLARE @pay1 INT, @pay2 INT, @pay3 INT, @pay4 INT, @pay5 INT, @pay6 INT, @pay7 INT, @pay8 INT, @pay9 INT, @pay10 INT, @pay11 INT, @pay12 INT, @pay13 INT, @pay14 INT, @pay15 INT, @pay16 INT;
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o1, @Method=N'CARD', @CreatedAt=N'2026-10-21T09:05:00', @PaymentID=@pay1 OUTPUT, @ExpiresAt=N'2026-10-21T09:30:00', @GatewayRef=N'DEMO-PAY-01';
    EXEC dbo.usp_SetPaymentStatus @PaymentID=@pay1, @Status=N'FAILED', @FailureReason=N'Demo decline';
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o1, @Method=N'SHOPEEPAY', @CreatedAt=N'2026-10-21T09:40:00', @PaymentID=@pay2 OUTPUT, @ExpiresAt=N'2026-10-21T10:05:00', @GatewayRef=N'DEMO-PAY-02';
    EXEC dbo.usp_SetPaymentStatus @PaymentID=@pay2, @Status=N'SUCCESS', @ConfirmedAt=N'2026-10-21T09:45:00';
    EXEC dbo.usp_TransitionOrder @OrderID=@o1, @NewStatus=N'CONFIRMED';
    EXEC dbo.usp_TransitionOrder @OrderID=@o1, @NewStatus=N'PROCESSING';
    EXEC dbo.usp_CreateShipment @OrderID=@o1, @CarrierID=@carrier1, @TrackingNo=N'DEMO-TRACK-01', @CarrierFee=13000, @WeightGrams=290, @ShipByDate=N'2026-10-22', @CreatedAt=N'2026-10-21T10:30:00', @ShipmentID=@ship1 OUTPUT;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship1, @EventTime=N'2026-10-21T11:00:00', @EventStatus=N'COLLECTED', @Location=N'Seller pickup', @Note=N'Parcel collected';
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship1, @EventTime=N'2026-10-21T15:00:00', @EventStatus=N'AT_HUB', @Location=N'Demo sorting hub', @Note=NULL;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship1, @EventTime=N'2026-10-22T09:00:00', @EventStatus=N'OUT_FOR_DELIVERY', @Location=N'Demo delivery zone', @Note=NULL;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship1, @EventTime=N'2026-10-22T10:00:00', @EventStatus=N'DELIVERED', @Location=NULL, @Note=N'Delivered to recipient';
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o2, @Method=N'COD', @CreatedAt=N'2026-10-21T09:05:00', @PaymentID=@pay3 OUTPUT, @ExpiresAt=NULL, @GatewayRef=NULL;
    EXEC dbo.usp_TransitionOrder @OrderID=@o2, @NewStatus=N'CONFIRMED';
    EXEC dbo.usp_TransitionOrder @OrderID=@o2, @NewStatus=N'PROCESSING';
    EXEC dbo.usp_CreateShipment @OrderID=@o2, @CarrierID=@carrier2, @TrackingNo=N'DEMO-TRACK-02', @CarrierFee=14000, @WeightGrams=380, @ShipByDate=N'2026-10-22', @CreatedAt=N'2026-10-21T10:30:00', @ShipmentID=@ship2 OUTPUT;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship2, @EventTime=N'2026-10-21T11:00:00', @EventStatus=N'COLLECTED', @Location=N'Seller pickup', @Note=N'Parcel collected';
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship2, @EventTime=N'2026-10-21T15:00:00', @EventStatus=N'AT_HUB', @Location=N'Demo sorting hub', @Note=NULL;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship2, @EventTime=N'2026-10-22T09:00:00', @EventStatus=N'OUT_FOR_DELIVERY', @Location=N'Demo delivery zone', @Note=NULL;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship2, @EventTime=N'2026-10-22T10:00:00', @EventStatus=N'DELIVERED', @Location=NULL, @Note=N'Delivered to recipient';
    EXEC dbo.usp_SetPaymentStatus @PaymentID=@pay3, @Status=N'SUCCESS', @ConfirmedAt=N'2026-10-22T10:10:00', @CashCollected=1;
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o3, @Method=N'NAPAS', @CreatedAt=N'2026-10-23T09:05:00', @PaymentID=@pay4 OUTPUT, @ExpiresAt=N'2026-10-23T09:30:00', @GatewayRef=N'DEMO-PAY-04';
    EXEC dbo.usp_SetPaymentStatus @PaymentID=@pay4, @Status=N'EXPIRED', @FailureReason=N'Demo payment window expired';
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o3, @Method=N'BANK_TRANSFER', @CreatedAt=N'2026-10-23T09:40:00', @PaymentID=@pay5 OUTPUT, @ExpiresAt=N'2026-10-23T10:05:00', @GatewayRef=N'DEMO-PAY-05';
    EXEC dbo.usp_SetPaymentStatus @PaymentID=@pay5, @Status=N'SUCCESS', @ConfirmedAt=N'2026-10-23T09:45:00';
    EXEC dbo.usp_TransitionOrder @OrderID=@o3, @NewStatus=N'CONFIRMED';
    EXEC dbo.usp_TransitionOrder @OrderID=@o3, @NewStatus=N'PROCESSING';
    EXEC dbo.usp_CreateShipment @OrderID=@o3, @CarrierID=@carrier3, @TrackingNo=N'DEMO-TRACK-03', @CarrierFee=15000, @WeightGrams=470, @ShipByDate=N'2026-10-24', @CreatedAt=N'2026-10-23T10:30:00', @ShipmentID=@ship3 OUTPUT;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship3, @EventTime=N'2026-10-23T11:00:00', @EventStatus=N'COLLECTED', @Location=N'Seller pickup', @Note=N'Parcel collected';
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship3, @EventTime=N'2026-10-23T15:00:00', @EventStatus=N'AT_HUB', @Location=N'Demo sorting hub', @Note=NULL;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship3, @EventTime=N'2026-10-24T09:00:00', @EventStatus=N'OUT_FOR_DELIVERY', @Location=N'Demo delivery zone', @Note=NULL;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship3, @EventTime=N'2026-10-24T10:00:00', @EventStatus=N'DELIVERED', @Location=NULL, @Note=N'Delivered to recipient';
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o4, @Method=N'CARD', @CreatedAt=N'2026-10-24T09:05:00', @PaymentID=@pay6 OUTPUT, @ExpiresAt=N'2026-10-24T09:30:00', @GatewayRef=N'DEMO-PAY-06';
    EXEC dbo.usp_SetPaymentStatus @PaymentID=@pay6, @Status=N'FAILED', @FailureReason=N'Demo decline';
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o4, @Method=N'NAPAS', @CreatedAt=N'2026-10-24T09:40:00', @PaymentID=@pay7 OUTPUT, @ExpiresAt=N'2026-10-24T10:05:00', @GatewayRef=N'DEMO-PAY-07';
    EXEC dbo.usp_SetPaymentStatus @PaymentID=@pay7, @Status=N'SUCCESS', @ConfirmedAt=N'2026-10-24T09:45:00';
    EXEC dbo.usp_TransitionOrder @OrderID=@o4, @NewStatus=N'CONFIRMED';
    EXEC dbo.usp_TransitionOrder @OrderID=@o4, @NewStatus=N'PROCESSING';
    EXEC dbo.usp_CreateShipment @OrderID=@o4, @CarrierID=@carrier4, @TrackingNo=N'DEMO-TRACK-04', @CarrierFee=16000, @WeightGrams=560, @ShipByDate=N'2026-10-25', @CreatedAt=N'2026-10-24T10:30:00', @ShipmentID=@ship4 OUTPUT;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship4, @EventTime=N'2026-10-24T11:00:00', @EventStatus=N'COLLECTED', @Location=N'Seller pickup', @Note=N'Parcel collected';
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship4, @EventTime=N'2026-10-24T15:00:00', @EventStatus=N'AT_HUB', @Location=N'Demo sorting hub', @Note=NULL;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship4, @EventTime=N'2026-10-25T09:00:00', @EventStatus=N'OUT_FOR_DELIVERY', @Location=N'Demo delivery zone', @Note=NULL;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship4, @EventTime=N'2026-10-25T10:00:00', @EventStatus=N'DELIVERED', @Location=NULL, @Note=N'Delivered to recipient';
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o5, @Method=N'COD', @CreatedAt=N'2026-10-25T09:05:00', @PaymentID=@pay8 OUTPUT, @ExpiresAt=NULL, @GatewayRef=NULL;
    EXEC dbo.usp_TransitionOrder @OrderID=@o5, @NewStatus=N'CONFIRMED';
    EXEC dbo.usp_TransitionOrder @OrderID=@o5, @NewStatus=N'PROCESSING';
    EXEC dbo.usp_CreateShipment @OrderID=@o5, @CarrierID=@carrier1, @TrackingNo=N'DEMO-TRACK-05', @CarrierFee=17000, @WeightGrams=650, @ShipByDate=N'2026-10-26', @CreatedAt=N'2026-10-25T10:30:00', @ShipmentID=@ship5 OUTPUT;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship5, @EventTime=N'2026-10-25T11:00:00', @EventStatus=N'COLLECTED', @Location=N'Seller pickup', @Note=N'Parcel collected';
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship5, @EventTime=N'2026-10-25T15:00:00', @EventStatus=N'AT_HUB', @Location=N'Demo sorting hub', @Note=NULL;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship5, @EventTime=N'2026-10-26T09:00:00', @EventStatus=N'OUT_FOR_DELIVERY', @Location=N'Demo delivery zone', @Note=NULL;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship5, @EventTime=N'2026-10-26T10:00:00', @EventStatus=N'DELIVERED', @Location=NULL, @Note=N'Delivered to recipient';
    EXEC dbo.usp_SetPaymentStatus @PaymentID=@pay8, @Status=N'SUCCESS', @ConfirmedAt=N'2026-10-26T10:10:00', @CashCollected=1;
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o6, @Method=N'CARD', @CreatedAt=N'2026-10-26T09:05:00', @PaymentID=@pay9 OUTPUT, @ExpiresAt=N'2026-10-26T09:30:00', @GatewayRef=N'DEMO-PAY-09';
    EXEC dbo.usp_SetPaymentStatus @PaymentID=@pay9, @Status=N'SUCCESS', @ConfirmedAt=N'2026-10-26T09:10:00';
    EXEC dbo.usp_TransitionOrder @OrderID=@o6, @NewStatus=N'CONFIRMED';
    EXEC dbo.usp_TransitionOrder @OrderID=@o6, @NewStatus=N'PROCESSING';
    EXEC dbo.usp_CreateShipment @OrderID=@o6, @CarrierID=@carrier1, @TrackingNo=N'DEMO-TRACK-06', @CarrierFee=18000, @WeightGrams=740, @ShipByDate=N'2026-10-27', @CreatedAt=N'2026-10-26T10:30:00', @ShipmentID=@ship6 OUTPUT;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship6, @EventTime=N'2026-10-26T11:00:00', @EventStatus=N'COLLECTED', @Location=N'Seller pickup', @Note=N'Parcel collected';
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship6, @EventTime=N'2026-10-26T15:00:00', @EventStatus=N'AT_HUB', @Location=N'Demo sorting hub', @Note=NULL;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship6, @EventTime=N'2026-10-27T09:00:00', @EventStatus=N'OUT_FOR_DELIVERY', @Location=N'Demo delivery zone', @Note=NULL;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship6, @EventTime=N'2026-10-27T10:00:00', @EventStatus=N'DELIVERED', @Location=NULL, @Note=N'Delivered to recipient';
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o7, @Method=N'COD', @CreatedAt=N'2026-10-27T09:05:00', @PaymentID=@pay10 OUTPUT, @ExpiresAt=NULL, @GatewayRef=NULL;
    EXEC dbo.usp_TransitionOrder @OrderID=@o7, @NewStatus=N'CONFIRMED';
    EXEC dbo.usp_TransitionOrder @OrderID=@o7, @NewStatus=N'PROCESSING';
    EXEC dbo.usp_CreateShipment @OrderID=@o7, @CarrierID=@carrier2, @TrackingNo=N'DEMO-TRACK-07', @CarrierFee=19000, @WeightGrams=830, @ShipByDate=N'2026-10-28', @CreatedAt=N'2026-10-27T10:30:00', @ShipmentID=@ship7 OUTPUT;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship7, @EventTime=N'2026-10-27T11:00:00', @EventStatus=N'COLLECTED', @Location=N'Seller pickup', @Note=N'Parcel collected';
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship7, @EventTime=N'2026-10-27T15:00:00', @EventStatus=N'AT_HUB', @Location=N'Demo sorting hub', @Note=NULL;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship7, @EventTime=N'2026-10-28T09:00:00', @EventStatus=N'OUT_FOR_DELIVERY', @Location=N'Demo delivery zone', @Note=NULL;
    EXEC dbo.usp_AppendShipmentEvent @ShipmentID=@ship7, @EventTime=N'2026-10-28T10:00:00', @EventStatus=N'DELIVERY_FAILED', @Location=NULL, @Note=N'Recipient unavailable; retry planned';
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o8, @Method=N'SHOPEEPAY', @CreatedAt=N'2026-10-28T09:05:00', @PaymentID=@pay11 OUTPUT, @ExpiresAt=N'2026-10-28T09:30:00', @GatewayRef=N'DEMO-PAY-11';
    EXEC dbo.usp_SetPaymentStatus @PaymentID=@pay11, @Status=N'EXPIRED', @FailureReason=N'Demo payment window expired';
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o8, @Method=N'BANK_TRANSFER', @CreatedAt=N'2026-10-28T09:40:00', @PaymentID=@pay12 OUTPUT, @ExpiresAt=N'2026-11-03T00:00:00', @GatewayRef=N'DEMO-PAY-12';
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o9, @Method=N'CARD', @CreatedAt=N'2026-10-29T09:05:00', @PaymentID=@pay13 OUTPUT, @ExpiresAt=N'2026-10-29T09:30:00', @GatewayRef=N'DEMO-PAY-13';
    EXEC dbo.usp_SetPaymentStatus @PaymentID=@pay13, @Status=N'SUCCESS', @ConfirmedAt=N'2026-10-29T09:10:00';
    EXEC dbo.usp_TransitionOrder @OrderID=@o9, @NewStatus=N'CONFIRMED';
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o10, @Method=N'COD', @CreatedAt=N'2026-10-30T09:05:00', @PaymentID=@pay14 OUTPUT, @ExpiresAt=NULL, @GatewayRef=NULL;
    EXEC dbo.usp_TransitionOrder @OrderID=@o10, @NewStatus=N'CONFIRMED';
    EXEC dbo.usp_TransitionOrder @OrderID=@o10, @NewStatus=N'PROCESSING';
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o11, @Method=N'CARD', @CreatedAt=N'2026-10-31T09:05:00', @PaymentID=@pay15 OUTPUT, @ExpiresAt=N'2026-10-31T09:30:00', @GatewayRef=N'DEMO-PAY-15';
    EXEC dbo.usp_SetPaymentStatus @PaymentID=@pay15, @Status=N'FAILED', @FailureReason=N'Demo decline';
    EXEC dbo.usp_TransitionOrder @OrderID=@o11, @NewStatus=N'CANCELLED';
    EXEC dbo.usp_CreatePaymentAttempt @OrderID=@o12, @Method=N'NAPAS', @CreatedAt=N'2026-11-01T09:05:00', @PaymentID=@pay16 OUTPUT, @ExpiresAt=N'2026-11-01T09:30:00', @GatewayRef=N'DEMO-PAY-16';
    EXEC dbo.usp_SetPaymentStatus @PaymentID=@pay16, @Status=N'EXPIRED', @FailureReason=N'Demo payment window expired';
    EXEC dbo.usp_TransitionOrder @OrderID=@o12, @NewStatus=N'EXPIRED';
-- ===== 06_after_sales.sql =====
    DECLARE @review1 INT, @review2 INT, @review3 INT, @review4 INT, @review5 INT, @review6 INT, @review7 INT, @review8 INT;
    DECLARE @ret1 INT, @ret2 INT, @ret3 INT, @ret4 INT, @ret5 INT;
    DECLARE @returnLines dbo.ReturnLineInput; DECLARE @approvals dbo.ReturnApprovalInput;
    EXEC dbo.usp_CreateReview @BuyerAccountID=@a1, @OrderID=@o1, @ProductID=@p1, @Rating=5, @CreatedAt=N'2026-10-30T11:00:00', @ReviewID=@review1 OUTPUT, @Comment=N'Comfortable fabric';
    EXEC dbo.usp_CreateReview @BuyerAccountID=@a1, @OrderID=@o1, @ProductID=@p2, @Rating=4, @CreatedAt=N'2026-10-30T11:00:00', @ReviewID=@review2 OUTPUT, @Comment=N'Useful bag';
    EXEC dbo.usp_CreateReview @BuyerAccountID=@a1, @OrderID=@o2, @ProductID=@p3, @Rating=5, @CreatedAt=N'2026-10-30T11:00:00', @ReviewID=@review3 OUTPUT, @Comment=N'Works well';
    EXEC dbo.usp_CreateReview @BuyerAccountID=@a1, @OrderID=@o2, @ProductID=@p4, @Rating=3, @CreatedAt=N'2026-10-30T11:00:00', @ReviewID=@review4 OUTPUT, @Comment=N'Cable is shorter than expected';
    EXEC dbo.usp_CreateReview @BuyerAccountID=@a2, @OrderID=@o3, @ProductID=@p5, @Rating=4, @CreatedAt=N'2026-10-30T11:00:00', @ReviewID=@review5 OUTPUT, @Comment=N'Good packaging';
    EXEC dbo.usp_CreateReview @BuyerAccountID=@a3, @OrderID=@o4, @ProductID=@p7, @Rating=5, @CreatedAt=N'2026-10-30T11:00:00', @ReviewID=@review6 OUTPUT, @Comment=N'Paper quality is good';
    EXEC dbo.usp_CreateReview @BuyerAccountID=@a4, @OrderID=@o5, @ProductID=@p9, @Rating=4, @CreatedAt=N'2026-10-30T11:00:00', @ReviewID=@review7 OUTPUT, @Comment=N'Useful for home workouts';
    EXEC dbo.usp_CreateReview @BuyerAccountID=@a5, @OrderID=@o6, @ProductID=@p1, @Rating=3, @CreatedAt=N'2026-10-30T11:00:00', @ReviewID=@review8 OUTPUT, @Comment=NULL;
    DELETE FROM @returnLines; DELETE FROM @approvals;
    INSERT @returnLines([LineNo],RequestedQty) VALUES (1,1), (2,1);
    INSERT @approvals([LineNo],ApprovedQty) VALUES (1,1), (2,1);
    EXEC dbo.usp_CreateReturnRequest @BuyerAccountID=@a1, @OrderID=@o1, @Reason=N'Size exchange not available', @RequestedAt=N'2026-10-30T13:00:00', @Lines=@returnLines, @ReturnID=@ret1 OUTPUT;
    EXEC dbo.usp_ApproveReturn @ShopID=@shop1, @ReturnID=@ret1, @Status=N'APPROVED', @RefundAmount=175000, @Approvals=@approvals;
    EXEC dbo.usp_ApproveReturn @ShopID=@shop1, @ReturnID=@ret1, @Status=N'COMPLETED', @RefundAmount=175000, @Approvals=@approvals;
    DELETE FROM @returnLines; DELETE FROM @approvals;
    INSERT @returnLines([LineNo],RequestedQty) VALUES (1,2);
    INSERT @approvals([LineNo],ApprovedQty) VALUES (1,2);
    EXEC dbo.usp_CreateReturnRequest @BuyerAccountID=@a1, @OrderID=@o1, @Reason=N'Remaining shirts do not fit', @RequestedAt=N'2026-10-30T14:00:00', @Lines=@returnLines, @ReturnID=@ret2 OUTPUT;
    EXEC dbo.usp_ApproveReturn @ShopID=@shop1, @ReturnID=@ret2, @Status=N'APPROVED', @RefundAmount=190000, @Approvals=@approvals;
    DELETE FROM @returnLines; DELETE FROM @approvals;
    INSERT @returnLines([LineNo],RequestedQty) VALUES (1,1), (2,1);
    INSERT @approvals([LineNo],ApprovedQty) VALUES (1,0), (2,0);
    EXEC dbo.usp_CreateReturnRequest @BuyerAccountID=@a1, @OrderID=@o2, @Reason=N'Changed mind; request rejected', @RequestedAt=N'2026-10-31T15:00:00', @Lines=@returnLines, @ReturnID=@ret3 OUTPUT;
    EXEC dbo.usp_ApproveReturn @ShopID=@shop2, @ReturnID=@ret3, @Status=N'REJECTED', @RefundAmount=0, @Approvals=@approvals;
    DELETE FROM @returnLines; DELETE FROM @approvals;
    INSERT @returnLines([LineNo],RequestedQty) VALUES (1,1);
    INSERT @approvals([LineNo],ApprovedQty) VALUES (1,0);
    EXEC dbo.usp_CreateReturnRequest @BuyerAccountID=@a2, @OrderID=@o3, @Reason=N'Mug arrived chipped', @RequestedAt=N'2026-10-31T16:00:00', @Lines=@returnLines, @ReturnID=@ret4 OUTPUT;
    DELETE FROM @returnLines; DELETE FROM @approvals;
    INSERT @returnLines([LineNo],RequestedQty) VALUES (1,1);
    INSERT @approvals([LineNo],ApprovedQty) VALUES (1,1);
    EXEC dbo.usp_CreateReturnRequest @BuyerAccountID=@a3, @OrderID=@o4, @Reason=N'Notebook cover damaged', @RequestedAt=N'2026-10-31T17:00:00', @Lines=@returnLines, @ReturnID=@ret5 OUTPUT;
    EXEC dbo.usp_ApproveReturn @ShopID=@shop4, @ReturnID=@ret5, @Status=N'APPROVED', @RefundAmount=45000, @Approvals=@approvals;
-- ===== Acceptance checks before commit =====
DECLARE @o2Counts TABLE(TableName sysname, ExpectedRows INT, ActualRows BIGINT);
INSERT @o2Counts SELECT 'Account', 12, COUNT_BIG(*) FROM dbo.[Account];
INSERT @o2Counts SELECT 'BuyerProfile', 7, COUNT_BIG(*) FROM dbo.[BuyerProfile];
INSERT @o2Counts SELECT 'SellerProfile', 6, COUNT_BIG(*) FROM dbo.[SellerProfile];
INSERT @o2Counts SELECT 'Address', 12, COUNT_BIG(*) FROM dbo.[Address];
INSERT @o2Counts SELECT 'Shop', 6, COUNT_BIG(*) FROM dbo.[Shop];
INSERT @o2Counts SELECT 'Category', 8, COUNT_BIG(*) FROM dbo.[Category];
INSERT @o2Counts SELECT 'Product', 12, COUNT_BIG(*) FROM dbo.[Product];
INSERT @o2Counts SELECT 'ProductVariant', 20, COUNT_BIG(*) FROM dbo.[ProductVariant];
INSERT @o2Counts SELECT 'ProductImage', 18, COUNT_BIG(*) FROM dbo.[ProductImage];
INSERT @o2Counts SELECT 'Cart', 7, COUNT_BIG(*) FROM dbo.[Cart];
INSERT @o2Counts SELECT 'CartItem', 12, COUNT_BIG(*) FROM dbo.[CartItem];
INSERT @o2Counts SELECT 'SalesOrder', 12, COUNT_BIG(*) FROM dbo.[SalesOrder];
INSERT @o2Counts SELECT 'OrderItem', 22, COUNT_BIG(*) FROM dbo.[OrderItem];
INSERT @o2Counts SELECT 'PaymentAttempt', 16, COUNT_BIG(*) FROM dbo.[PaymentAttempt];
INSERT @o2Counts SELECT 'Carrier', 5, COUNT_BIG(*) FROM dbo.[Carrier];
INSERT @o2Counts SELECT 'ShopCarrier', 10, COUNT_BIG(*) FROM dbo.[ShopCarrier];
INSERT @o2Counts SELECT 'Shipment', 7, COUNT_BIG(*) FROM dbo.[Shipment];
INSERT @o2Counts SELECT 'ShipmentEvent', 35, COUNT_BIG(*) FROM dbo.[ShipmentEvent];
INSERT @o2Counts SELECT 'ShopVoucher', 6, COUNT_BIG(*) FROM dbo.[ShopVoucher];
INSERT @o2Counts SELECT 'Review', 8, COUNT_BIG(*) FROM dbo.[Review];
INSERT @o2Counts SELECT 'ReturnRequest', 5, COUNT_BIG(*) FROM dbo.[ReturnRequest];
INSERT @o2Counts SELECT 'ReturnItem', 7, COUNT_BIG(*) FROM dbo.[ReturnItem];
IF EXISTS(SELECT 1 FROM @o2Counts WHERE ExpectedRows<>ActualRows) THROW 51002, 'O2 row-count mismatch.', 1;
SELECT * FROM @o2Counts ORDER BY TableName;
SELECT SUM(ExpectedRows) AS ExpectedTotal, SUM(ActualRows) AS ActualTotal FROM @o2Counts;
DECLARE @o2Orders TABLE(GroupCode NVARCHAR(80), Status VARCHAR(16), Subtotal DECIMAL(19,0), Fee DECIMAL(19,0), Discount DECIMAL(19,0), Payable DECIMAL(19,0), Lines INT);
INSERT @o2Orders VALUES
(N'DEMO-CHECKOUT-01-S1',N'DELIVERED',385000,15000,20000,380000,2),
(N'DEMO-CHECKOUT-01-S2',N'DELIVERED',500000,22000,35000,487000,2),
(N'DEMO-ORDER-03',N'DELIVERED',295000,18000,15000,298000,2),
(N'DEMO-ORDER-04',N'DELIVERED',310000,20000,10000,320000,2),
(N'DEMO-ORDER-05',N'DELIVERED',335000,22000,25000,332000,2),
(N'DEMO-ORDER-06',N'DELIVERED',200000,15000,20000,195000,1),
(N'DEMO-ORDER-07',N'SHIPPED',730000,20000,35000,715000,2),
(N'DEMO-ORDER-08',N'CREATED',365000,22000,15000,372000,2),
(N'DEMO-ORDER-09',N'CONFIRMED',155000,18000,7750,165250,2),
(N'DEMO-ORDER-10',N'PROCESSING',310000,20000,25000,305000,2),
(N'DEMO-ORDER-11',N'CANCELLED',185000,22000,20000,187000,2),
(N'DEMO-ORDER-12',N'EXPIRED',90000,18000,0,108000,1);
IF EXISTS (SELECT * FROM @o2Orders EXCEPT SELECT o.DeliveryGroupCode,o.OrderStatus,f.ItemSubtotal,f.ShippingFeeSnapshot,f.ShopVoucherDiscountSnapshot,f.AmountPayable,(SELECT COUNT(*) FROM dbo.OrderItem i WHERE i.OrderID=o.OrderID) FROM dbo.SalesOrder o JOIN dbo.v_OrderFinancials f ON f.OrderID=o.OrderID) THROW 51002, 'O2 order financial or state mismatch.', 1;
DECLARE @o2Stock TABLE(SKU NVARCHAR(80), Price DECIMAL(19,0), Physical INT, Reserved INT, Available INT);
INSERT @o2Stock VALUES
(N'DEMO-P01-A',115000,75,0,75),
(N'DEMO-P02-A',85000,59,0,59),
(N'DEMO-P03-A',320000,47,0,47),
(N'DEMO-P04-A',90000,67,0,67),
(N'DEMO-P05-A',75000,43,1,42),
(N'DEMO-P06-A',145000,34,2,32),
(N'DEMO-P07-A',45000,96,2,94),
(N'DEMO-P08-A',65000,68,1,67),
(N'DEMO-P09-A',120000,38,1,37),
(N'DEMO-P10-A',95000,54,2,52),
(N'DEMO-P11-A',110000,20,0,20),
(N'DEMO-P12-A',70000,12,0,12),
(N'DEMO-P01-B',110000,30,0,30),
(N'DEMO-P02-B',90000,5,0,5),
(N'DEMO-P03-B',330000,25,0,25),
(N'DEMO-P04-B',130000,0,0,0),
(N'DEMO-P05-B',95000,18,0,18),
(N'DEMO-P07-B',48000,40,0,40),
(N'DEMO-P09-B',150000,8,0,8),
(N'DEMO-P11-B',125000,15,0,15);
IF EXISTS (SELECT * FROM @o2Stock EXCEPT SELECT SKU,Price,PhysicalStock,ReservedStock,AvailableStock FROM dbo.v_ProductVariantAvailability) THROW 51002, 'O2 stock ledger mismatch.', 1;
DECLARE @o2Payments TABLE(GroupCode NVARCHAR(80), Method VARCHAR(20), Status VARCHAR(16), Amount DECIMAL(19,0));
INSERT @o2Payments VALUES
(N'DEMO-CHECKOUT-01-S1',N'CARD',N'FAILED',380000),
(N'DEMO-CHECKOUT-01-S1',N'SHOPEEPAY',N'SUCCESS',380000),
(N'DEMO-CHECKOUT-01-S2',N'COD',N'SUCCESS',487000),
(N'DEMO-ORDER-03',N'NAPAS',N'EXPIRED',298000),
(N'DEMO-ORDER-03',N'BANK_TRANSFER',N'SUCCESS',298000),
(N'DEMO-ORDER-04',N'CARD',N'FAILED',320000),
(N'DEMO-ORDER-04',N'NAPAS',N'SUCCESS',320000),
(N'DEMO-ORDER-05',N'COD',N'SUCCESS',332000),
(N'DEMO-ORDER-06',N'CARD',N'SUCCESS',195000),
(N'DEMO-ORDER-07',N'COD',N'PENDING',715000),
(N'DEMO-ORDER-08',N'SHOPEEPAY',N'EXPIRED',372000),
(N'DEMO-ORDER-08',N'BANK_TRANSFER',N'PENDING',372000),
(N'DEMO-ORDER-09',N'CARD',N'SUCCESS',165250),
(N'DEMO-ORDER-10',N'COD',N'PENDING',305000),
(N'DEMO-ORDER-11',N'CARD',N'FAILED',187000),
(N'DEMO-ORDER-12',N'NAPAS',N'EXPIRED',108000);
IF EXISTS (SELECT * FROM @o2Payments EXCEPT SELECT o.DeliveryGroupCode,p.Method,p.Status,p.Amount FROM dbo.PaymentAttempt p JOIN dbo.SalesOrder o ON o.OrderID=p.OrderID) THROW 51002, 'O2 payment history mismatch.', 1;
IF (SELECT COUNT(*) FROM dbo.SalesOrder o JOIN dbo.PaymentAttempt p ON p.OrderID=o.OrderID AND p.Status='SUCCESS' WHERE o.OrderStatus='DELIVERED')<>6 THROW 51002, 'O2 six delivered and paid orders required.', 1;
IF (SELECT COUNT(*) FROM dbo.Shipment WHERE CurrentStatus='DELIVERED')<>6 OR (SELECT COUNT(*) FROM dbo.Shipment WHERE CurrentStatus='DELIVERY_FAILED')<>1 OR EXISTS(SELECT ShipmentID FROM dbo.ShipmentEvent GROUP BY ShipmentID HAVING COUNT(*)<>5) THROW 51002, 'O2 shipment history mismatch.', 1;
IF NOT EXISTS (SELECT 1 FROM dbo.SalesOrder o JOIN dbo.OrderItem i ON i.OrderID=o.OrderID JOIN dbo.ProductVariant v ON v.VariantID=i.VariantID JOIN dbo.Product p ON p.ProductID=v.ProductID JOIN dbo.Address a ON a.AccountID=o.BuyerAccountID AND a.IsDefault=1 WHERE o.DeliveryGroupCode='DEMO-CHECKOUT-01-S1' AND v.SKU='DEMO-P01-A' AND i.UnitPriceSnapshot=100000 AND v.Price=115000 AND i.ProductNameSnapshot='Cotton T-Shirt' AND p.Title='Cotton T-Shirt - Updated' AND o.StreetSnapshot='1 Demo Street' AND a.StreetDetail='99 Demo New Street') THROW 51002, 'O2 historical snapshots not retained.', 1;
IF (SELECT COUNT(*) FROM dbo.BuyerProfile b JOIN dbo.SellerProfile s ON s.AccountID=b.AccountID)<>2 OR (SELECT COUNT(*) FROM dbo.Account a WHERE IsAdmin=1 AND NOT EXISTS(SELECT 1 FROM dbo.BuyerProfile b WHERE b.AccountID=a.AccountID) AND NOT EXISTS(SELECT 1 FROM dbo.SellerProfile s WHERE s.AccountID=a.AccountID))<>1 THROW 51002, 'O2 profile specialization mismatch.', 1;
IF NOT EXISTS(SELECT 1 FROM dbo.ProductVariant v WHERE v.SKU='DEMO-P03-B' AND v.ReservedStock=0 AND NOT EXISTS(SELECT 1 FROM dbo.OrderItem i WHERE i.VariantID=v.VariantID) AND NOT EXISTS(SELECT 1 FROM dbo.CartItem c WHERE c.VariantID=v.VariantID) AND EXISTS(SELECT 1 FROM dbo.ProductVariant x WHERE x.ProductID=v.ProductID AND x.VariantID<>v.VariantID)) THROW 51002, 'O2 safe deletion fixture missing.', 1;
IF NOT EXISTS (SELECT 1 FROM dbo.SalesOrder o JOIN dbo.OrderItem i ON i.OrderID=o.OrderID WHERE o.DeliveryGroupCode='DEMO-CHECKOUT-01-S1' AND i.[LineNo]=1 AND i.Quantity=3 AND (SELECT SUM(r.ApprovedQty) FROM dbo.ReturnItem r WHERE r.OrderID=i.OrderID AND r.[LineNo]=i.[LineNo])=3 AND (SELECT COUNT(*) FROM dbo.ReturnItem r WHERE r.OrderID=i.OrderID AND r.[LineNo]=i.[LineNo] AND r.ApprovedQty>0)=2) THROW 51002, 'O2 partial return fixture missing.', 1;
IF (SELECT COUNT(*) FROM dbo.ReturnRequest WHERE Status='APPROVED')<>2 OR (SELECT COUNT(*) FROM dbo.ReturnRequest WHERE Status='COMPLETED')<>1 OR (SELECT COUNT(*) FROM dbo.ReturnRequest WHERE Status='REJECTED')<>1 OR (SELECT COUNT(*) FROM dbo.ReturnRequest WHERE Status='REQUESTED')<>1 THROW 51002, 'O2 return status mismatch.', 1;
IF NOT EXISTS(SELECT 1 FROM dbo.Product p JOIN dbo.v_ProductRating r ON r.ProductID=p.ProductID WHERE p.Title='Cotton T-Shirt - Updated' AND r.AverageRating=4.0000) OR NOT EXISTS(SELECT 1 FROM dbo.v_ProductRating WHERE AverageRating IS NULL) THROW 51002, 'O2 rating fixture mismatch.', 1;
IF (SELECT COUNT(*) FROM dbo.BuyerProfile WHERE BuyingStatus='SUSPENDED')<>1 OR (SELECT COUNT(*) FROM dbo.Account WHERE AccountStatus='SUSPENDED')<>1 THROW 51002, 'O2 suspended account/profile fixture mismatch.', 1;
IF (SELECT COUNT(*) FROM dbo.ShopVoucher WHERE EndAt<='2026-11-02T00:00:00')<>1 OR EXISTS(SELECT 1 FROM dbo.ShopVoucher v OUTER APPLY (SELECT COUNT(*) AS UsedCount FROM dbo.SalesOrder o WHERE o.VoucherID=v.VoucherID AND o.OrderStatus NOT IN ('CANCELLED','EXPIRED')) x WHERE x.UsedCount<>CASE WHEN v.Code='DEMO-EXPIRED' THEN 0 ELSE 2 END) THROW 51002, 'O2 voucher usage mismatch.', 1;
DECLARE @o2Returns TABLE(GroupCode NVARCHAR(80), Status VARCHAR(16), Refund DECIMAL(19,0), [LineNo] INT, Requested INT, Approved INT);
INSERT @o2Returns VALUES
(N'DEMO-CHECKOUT-01-S1',N'COMPLETED',175000,1,1,1),
(N'DEMO-CHECKOUT-01-S1',N'COMPLETED',175000,2,1,1),
(N'DEMO-CHECKOUT-01-S1',N'APPROVED',190000,1,2,2),
(N'DEMO-CHECKOUT-01-S2',N'REJECTED',0,1,1,0),
(N'DEMO-CHECKOUT-01-S2',N'REJECTED',0,2,1,0),
(N'DEMO-ORDER-03',N'REQUESTED',0,1,1,0),
(N'DEMO-ORDER-04',N'APPROVED',45000,1,1,1);
IF EXISTS(SELECT * FROM @o2Returns EXCEPT SELECT o.DeliveryGroupCode,r.Status,r.RefundAmount,i.[LineNo],i.RequestedQty,i.ApprovedQty FROM dbo.ReturnRequest r JOIN dbo.SalesOrder o ON o.OrderID=r.OrderID JOIN dbo.ReturnItem i ON i.ReturnID=r.ReturnID) THROW 51002, 'O2 return detail mismatch.', 1;
-- Run after O1, O2 or O3. Change USE to ShopeeDB_O1_Test to audit scratch data.
SET NOCOUNT ON;
DECLARE @issues TABLE(RuleName VARCHAR(30), EntityID INT, Details NVARCHAR(200));
INSERT @issues SELECT 'BuyerCart',b.AccountID,N'Buyer has no maintained cart' FROM dbo.BuyerProfile b WHERE NOT EXISTS(SELECT 1 FROM dbo.Cart c WHERE c.BuyerAccountID=b.AccountID);
INSERT @issues SELECT 'ProductBundle',p.ProductID,N'Missing variant, invalid image count or cover' FROM dbo.Product p WHERE NOT EXISTS(SELECT 1 FROM dbo.ProductVariant v WHERE v.ProductID=p.ProductID)
 OR (SELECT COUNT(*) FROM dbo.ProductImage i WHERE i.ProductID=p.ProductID) NOT BETWEEN 1 AND 9 OR (SELECT COUNT(*) FROM dbo.ProductImage i WHERE i.ProductID=p.ProductID AND i.IsCover=1)<>1;
 ;WITH Ancestors AS (
 SELECT CategoryID AS StartID,ParentCategoryID AS NextID,CAST('/'+CONVERT(VARCHAR(12),CategoryID)+'/' AS VARCHAR(MAX)) AS PathText,CAST(0 AS INT) AS HasCycle FROM dbo.Category
 UNION ALL
 SELECT a.StartID,c.ParentCategoryID,CAST(a.PathText+CONVERT(VARCHAR(12),c.CategoryID)+'/' AS VARCHAR(MAX)),CASE WHEN CHARINDEX('/'+CONVERT(VARCHAR(12),c.CategoryID)+'/',a.PathText)>0 THEN 1 ELSE 0 END
 FROM Ancestors a JOIN dbo.Category c ON c.CategoryID=a.NextID WHERE a.HasCycle=0
 ) INSERT @issues SELECT DISTINCT 'R03',StartID,N'Category cycle detected' FROM Ancestors WHERE HasCycle=1 OPTION(MAXRECURSION 32767);
INSERT @issues SELECT 'R04',v.VariantID,N'ReservedStock differs from total pre-handover demand' FROM dbo.ProductVariant v OUTER APPLY
 (SELECT SUM(CONVERT(BIGINT,i.Quantity)) AS Q FROM dbo.OrderItem i JOIN dbo.SalesOrder o ON o.OrderID=i.OrderID WHERE i.VariantID=v.VariantID AND o.OrderStatus IN ('CREATED','CONFIRMED','PROCESSING')) x WHERE v.ReservedStock<>COALESCE(x.Q,0);
INSERT @issues SELECT 'R05',o.OrderID,N'Order contains another shop variant' FROM dbo.SalesOrder o JOIN dbo.OrderItem i ON i.OrderID=o.OrderID JOIN dbo.ProductVariant v ON v.VariantID=i.VariantID JOIN dbo.Product p ON p.ProductID=v.ProductID WHERE o.ShopID<>p.ShopID;
INSERT @issues SELECT 'R07/R14',p.PaymentID,N'Wrong amount/mode or payment timing' FROM dbo.PaymentAttempt p JOIN dbo.SalesOrder o ON o.OrderID=p.OrderID JOIN dbo.v_OrderFinancials f ON f.OrderID=o.OrderID LEFT JOIN dbo.Shipment s ON s.OrderID=o.OrderID
 WHERE p.Amount<>f.AmountPayable OR (p.Method='COD' AND o.PaymentMode<>'COD') OR (p.Method<>'COD' AND o.PaymentMode<>'PREPAID_ONLINE') OR (p.Status='SUCCESS' AND p.Method='COD' AND (s.DeliveredAt IS NULL OR p.ConfirmedAt<s.DeliveredAt)) OR (p.Status='SUCCESS' AND p.Method<>'COD' AND s.CollectedAt IS NOT NULL AND p.ConfirmedAt>s.CollectedAt);
INSERT @issues SELECT 'R07',s.ShipmentID,N'Prepaid shipment lacks prior successful payment' FROM dbo.Shipment s JOIN dbo.SalesOrder o ON o.OrderID=s.OrderID WHERE s.CollectedAt IS NOT NULL AND o.PaymentMode='PREPAID_ONLINE' AND NOT EXISTS(SELECT 1 FROM dbo.PaymentAttempt p WHERE p.OrderID=o.OrderID AND p.Status='SUCCESS' AND p.ConfirmedAt<=s.CollectedAt);
INSERT @issues SELECT 'R08',s.ShipmentID,N'Shipment cache/milestones do not match event history' FROM dbo.Shipment s OUTER APPLY(SELECT TOP(1) e.EventStatus FROM dbo.ShipmentEvent e WHERE e.ShipmentID=s.ShipmentID ORDER BY EventNo DESC) lastEvent
 OUTER APPLY(SELECT MIN(CASE WHEN EventStatus='COLLECTED' THEN EventTime END) AS C,MIN(CASE WHEN EventStatus='DELIVERED' THEN EventTime END) AS D FROM dbo.ShipmentEvent e WHERE e.ShipmentID=s.ShipmentID) m
 WHERE lastEvent.EventStatus IS NULL OR lastEvent.EventStatus<>s.CurrentStatus OR EXISTS(SELECT s.CollectedAt,s.DeliveredAt EXCEPT SELECT m.C,m.D) OR NOT EXISTS(SELECT 1 FROM dbo.ShipmentEvent e WHERE e.ShipmentID=s.ShipmentID AND e.EventNo=1 AND e.EventStatus='CREATED' AND e.EventTime=s.CreatedAt);
INSERT @issues SELECT 'R08',x.ShipmentID,N'Event chronology decreases' FROM (SELECT ShipmentID,EventTime,LAG(EventTime) OVER(PARTITION BY ShipmentID ORDER BY EventNo) AS PrevTime FROM dbo.ShipmentEvent) x WHERE x.EventTime<x.PrevTime;
INSERT @issues SELECT 'R08',o.OrderID,N'Order status conflicts with shipment milestone' FROM dbo.SalesOrder o LEFT JOIN dbo.Shipment s ON s.OrderID=o.OrderID WHERE (o.OrderStatus='SHIPPED' AND (s.CollectedAt IS NULL OR s.DeliveredAt IS NOT NULL)) OR (o.OrderStatus='DELIVERED' AND s.DeliveredAt IS NULL) OR (o.OrderStatus NOT IN ('SHIPPED','DELIVERED') AND s.CollectedAt IS NOT NULL);
INSERT @issues SELECT 'R09',r.ReviewID,N'Review is not eligible' FROM dbo.Review r JOIN dbo.SalesOrder o ON o.OrderID=r.OrderID LEFT JOIN dbo.Shipment s ON s.OrderID=o.OrderID WHERE r.BuyerAccountID<>o.BuyerAccountID OR s.DeliveredAt IS NULL OR s.DeliveredAt>r.CreatedAt OR NOT EXISTS(SELECT 1 FROM dbo.OrderItem i JOIN dbo.ProductVariant v ON v.VariantID=i.VariantID WHERE i.OrderID=o.OrderID AND v.ProductID=r.ProductID);
INSERT @issues SELECT 'R10',oi.OrderID,N'Approved return quantity exceeds purchased quantity' FROM dbo.OrderItem oi JOIN dbo.ReturnItem r ON r.OrderID=oi.OrderID AND r.[LineNo]=oi.[LineNo] GROUP BY oi.OrderID,oi.[LineNo],oi.Quantity HAVING SUM(CONVERT(BIGINT,r.ApprovedQty))>oi.Quantity;
INSERT @issues SELECT 'R11',v.VoucherID,N'Voucher usage exceeds limit' FROM dbo.ShopVoucher v JOIN dbo.SalesOrder o ON o.VoucherID=v.VoucherID AND o.OrderStatus IN ('CREATED','CONFIRMED','PROCESSING','SHIPPED','DELIVERED') GROUP BY v.VoucherID,v.UsageLimit HAVING COUNT_BIG(*)>v.UsageLimit;
INSERT @issues SELECT 'R11',o.OrderID,N'Voucher belongs to another shop' FROM dbo.SalesOrder o JOIN dbo.ShopVoucher v ON v.VoucherID=o.VoucherID WHERE o.ShopID<>v.ShopID;
INSERT @issues SELECT 'R12',r.ReturnID,N'Return request has no lines or wrong original order' FROM dbo.ReturnRequest r WHERE NOT EXISTS(SELECT 1 FROM dbo.ReturnItem i WHERE i.ReturnID=r.ReturnID) OR EXISTS(SELECT 1 FROM dbo.ReturnItem i WHERE i.ReturnID=r.ReturnID AND i.OrderID<>r.OrderID);
INSERT @issues SELECT 'R13',s.ShopID,N'Active shop lacks enabled active carrier' FROM dbo.Shop s WHERE s.ShopStatus='ACTIVE' AND NOT EXISTS(SELECT 1 FROM dbo.ShopCarrier sc JOIN dbo.Carrier c ON c.CarrierID=sc.CarrierID WHERE sc.ShopID=s.ShopID AND sc.IsEnabled=1 AND c.Status='ACTIVE');
INSERT @issues SELECT 'R15',p.ProductID,N'Product category is not a leaf' FROM dbo.Product p WHERE EXISTS(SELECT 1 FROM dbo.Category c WHERE c.ParentCategoryID=p.CategoryID);
INSERT @issues SELECT 'SKU',MIN(v.VariantID),N'Duplicate SKU within shop' FROM dbo.ProductVariant v JOIN dbo.Product p ON p.ProductID=v.ProductID GROUP BY p.ShopID,v.SKU HAVING COUNT_BIG(*)>1;
INSERT @issues SELECT 'R16',a.AccountID,N'More than ten addresses' FROM dbo.Address a GROUP BY a.AccountID HAVING COUNT_BIG(*)>10;
INSERT @issues SELECT 'R17',o.OrderID,N'Order has no lines or discount exceeds subtotal' FROM dbo.SalesOrder o JOIN dbo.v_OrderFinancials f ON f.OrderID=o.OrderID WHERE NOT EXISTS(SELECT 1 FROM dbo.OrderItem i WHERE i.OrderID=o.OrderID) OR o.ShopVoucherDiscountSnapshot>f.ItemSubtotal;
SELECT * FROM @issues ORDER BY RuleName,EntityID;
IF EXISTS(SELECT 1 FROM @issues) THROW 50901,'Invariant audit found inconsistent data.',1;
SELECT 'PASS: checked current-state invariants (historical conditions require operation tests)' AS Result;
    COMMIT TRANSACTION;
    SELECT 'PASS: O2 committed 253 sample rows across 22 tables.' AS Result;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO
