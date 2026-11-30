CREATE TRIGGER dbo.trg_AddressLimit ON dbo.Address
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
IF EXISTS (SELECT 1 FROM dbo.Address a JOIN (SELECT DISTINCT AccountID FROM inserted) i ON i.AccountID=a.AccountID GROUP BY a.AccountID HAVING COUNT_BIG(*)>10)
        THROW 50116, 'R16: An account may have at most ten saved addresses.', 1;
END;
GO
