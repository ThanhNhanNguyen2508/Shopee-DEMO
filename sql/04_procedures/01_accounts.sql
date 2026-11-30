CREATE PROCEDURE dbo.usp_CreateAccount
@Username NVARCHAR(80), @Phone VARCHAR(16), @PasswordHash NVARCHAR(255), @CreatedAt DATETIME2(3),
@AccountID INT OUTPUT, @Email NVARCHAR(254)=NULL, @IsAdmin BIT=0
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        INSERT dbo.Account(Username,Email,Phone,PasswordHash,AccountStatus,IsAdmin,CreatedAt)
        VALUES(@Username,@Email,@Phone,@PasswordHash,'ACTIVE',@IsAdmin,@CreatedAt);
        SET @AccountID=CONVERT(INT,SCOPE_IDENTITY());
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_CreateBuyerWithCart
@AccountID INT, @NotifyPreference VARCHAR(24), @ActivatedAt DATETIME2(3), @CartID INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        INSERT dbo.BuyerProfile(AccountID,NotifyPreference,BuyingStatus,ActivatedAt) VALUES(@AccountID,@NotifyPreference,'ACTIVE',@ActivatedAt);
        INSERT dbo.Cart(BuyerAccountID,CreatedAt,UpdatedAt) VALUES(@AccountID,@ActivatedAt,@ActivatedAt);
        SET @CartID=CONVERT(INT,SCOPE_IDENTITY());
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_CreateSellerProfile
@AccountID INT, @SellerType VARCHAR(16), @ActivatedAt DATETIME2(3), @BusinessRegNo NVARCHAR(80)=NULL, @VerificationStatus VARCHAR(16)='PENDING'
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        INSERT dbo.SellerProfile(AccountID,VerificationStatus,BusinessRegNo,SellerType,ActivatedAt)
        VALUES(@AccountID,@VerificationStatus,@BusinessRegNo,@SellerType,@ActivatedAt);
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_SetAccountStatus
@AccountID INT, @AccountStatus VARCHAR(16), @BuyingStatus VARCHAR(16)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        UPDATE dbo.Account SET AccountStatus=@AccountStatus WHERE AccountID=@AccountID;
        IF @@ROWCOUNT=0 THROW 50201, 'Account not found.', 1;
        IF @BuyingStatus IS NOT NULL
        BEGIN
            UPDATE dbo.BuyerProfile SET BuyingStatus=@BuyingStatus WHERE AccountID=@AccountID;
            IF @@ROWCOUNT=0 THROW 50201, 'Buyer profile not found.', 1;
        END;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_SaveAddress
@AccountID INT, @ReceiverName NVARCHAR(120), @ReceiverPhone VARCHAR(16), @StreetDetail NVARCHAR(250),
@Ward NVARCHAR(120), @Province NVARCHAR(120), @IsDefault BIT, @AddressID INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        IF @AddressID IS NOT NULL AND NOT EXISTS(SELECT 1 FROM dbo.Address WHERE AddressID=@AddressID AND AccountID=@AccountID)
            THROW 50102, 'R02: Address does not belong to the account.', 1;
        IF @IsDefault=1 UPDATE dbo.Address SET IsDefault=0 WHERE AccountID=@AccountID AND IsDefault=1;
        IF @AddressID IS NULL
        BEGIN
            INSERT dbo.Address(AccountID,ReceiverName,ReceiverPhone,StreetDetail,Ward,Province,IsDefault)
            VALUES(@AccountID,@ReceiverName,@ReceiverPhone,@StreetDetail,@Ward,@Province,@IsDefault);
            SET @AddressID=CONVERT(INT,SCOPE_IDENTITY());
        END
        ELSE UPDATE dbo.Address SET ReceiverName=@ReceiverName,ReceiverPhone=@ReceiverPhone,StreetDetail=@StreetDetail,Ward=@Ward,Province=@Province,IsDefault=@IsDefault WHERE AddressID=@AddressID;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_DeleteAddress
@AccountID INT, @AddressID INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.usp_AcquireWriteLock;
        DELETE dbo.Address WHERE AccountID=@AccountID AND AddressID=@AddressID;
        IF @@ROWCOUNT=0 THROW 50102, 'R02: Address does not belong to the account.', 1;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
