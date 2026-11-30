CREATE TABLE dbo.Account (
    AccountID INT IDENTITY(1,1) NOT NULL,
    Username NVARCHAR(80) NOT NULL,
    Email NVARCHAR(254) NULL,
    Phone VARCHAR(16) NOT NULL,
    PasswordHash NVARCHAR(255) NOT NULL,
    AccountStatus VARCHAR(16) NOT NULL,
    IsAdmin BIT NOT NULL,
    CreatedAt DATETIME2(3) NOT NULL,
    CONSTRAINT PK_Account PRIMARY KEY (AccountID),
    CONSTRAINT UQ_Account_Username UNIQUE (Username),
    CONSTRAINT UQ_Account_Phone UNIQUE (Phone),
    CONSTRAINT CK_Account_Status CHECK (AccountStatus IN ('ACTIVE','SUSPENDED')),
    CONSTRAINT CK_Account_Phone CHECK (LEN(Phone) BETWEEN 8 AND 16 AND (CASE WHEN LEFT(Phone,1)='+' THEN SUBSTRING(Phone,2,16) ELSE Phone END) COLLATE Latin1_General_100_BIN2 NOT LIKE '%[^0-9]%' AND LEN(REPLACE(Phone,'+','')) BETWEEN 8 AND 15),
    CONSTRAINT CK_Account_Email CHECK (Email IS NULL OR (Email LIKE '%_@_%._%' AND Email NOT LIKE '% %' AND LEN(Email)-LEN(REPLACE(Email,'@',''))=1)),
    CONSTRAINT CK_Account_Required CHECK (LEN(LTRIM(RTRIM(Username)))>0 AND LEN(LTRIM(RTRIM(PasswordHash)))>0)
);
GO
CREATE UNIQUE INDEX UX_Account_Email ON dbo.Account(Email) WHERE Email IS NOT NULL;
GO
CREATE TABLE dbo.BuyerProfile (
    AccountID INT NOT NULL,
    NotifyPreference VARCHAR(24) NOT NULL,
    BuyingStatus VARCHAR(16) NOT NULL,
    ActivatedAt DATETIME2(3) NOT NULL,
    CONSTRAINT PK_BuyerProfile PRIMARY KEY (AccountID),
    CONSTRAINT FK_BuyerProfile_AccountID FOREIGN KEY (AccountID) REFERENCES dbo.Account (AccountID),
    CONSTRAINT CK_BuyerProfile_Notify CHECK (NotifyPreference IN ('IN_APP','IN_APP_AND_EMAIL')),
    CONSTRAINT CK_BuyerProfile_Status CHECK (BuyingStatus IN ('ACTIVE','SUSPENDED'))
);
GO
CREATE TABLE dbo.SellerProfile (
    AccountID INT NOT NULL,
    VerificationStatus VARCHAR(16) NOT NULL,
    BusinessRegNo NVARCHAR(80) NULL,
    SellerType VARCHAR(16) NOT NULL,
    ActivatedAt DATETIME2(3) NOT NULL,
    CONSTRAINT PK_SellerProfile PRIMARY KEY (AccountID),
    CONSTRAINT FK_SellerProfile_AccountID FOREIGN KEY (AccountID) REFERENCES dbo.Account (AccountID),
    CONSTRAINT CK_SellerProfile_Verification CHECK (VerificationStatus IN ('PENDING','VERIFIED','REJECTED')),
    CONSTRAINT CK_SellerProfile_Type CHECK (SellerType IN ('INDIVIDUAL','BUSINESS'))
);
GO
CREATE TABLE dbo.Address (
    AddressID INT IDENTITY(1,1) NOT NULL,
    AccountID INT NOT NULL,
    ReceiverName NVARCHAR(120) NOT NULL,
    ReceiverPhone VARCHAR(16) NOT NULL,
    StreetDetail NVARCHAR(250) NOT NULL,
    Ward NVARCHAR(120) NOT NULL,
    Province NVARCHAR(120) NOT NULL,
    IsDefault BIT NOT NULL,
    CONSTRAINT PK_Address PRIMARY KEY (AddressID),
    CONSTRAINT FK_Address_AccountID FOREIGN KEY (AccountID) REFERENCES dbo.Account (AccountID),
    CONSTRAINT CK_Address_Phone CHECK (LEN(ReceiverPhone) BETWEEN 8 AND 16 AND (CASE WHEN LEFT(ReceiverPhone,1)='+' THEN SUBSTRING(ReceiverPhone,2,16) ELSE ReceiverPhone END) COLLATE Latin1_General_100_BIN2 NOT LIKE '%[^0-9]%' AND LEN(REPLACE(ReceiverPhone,'+','')) BETWEEN 8 AND 15),
    CONSTRAINT CK_Address_Required CHECK (LEN(LTRIM(RTRIM(ReceiverName)))>0 AND LEN(LTRIM(RTRIM(StreetDetail)))>0 AND LEN(LTRIM(RTRIM(Ward)))>0 AND LEN(LTRIM(RTRIM(Province)))>0)
);
GO
CREATE UNIQUE INDEX UX_Address_Default ON dbo.Address(AccountID) WHERE IsDefault=1;
CREATE INDEX IX_Address_Account ON dbo.Address(AccountID);
GO
