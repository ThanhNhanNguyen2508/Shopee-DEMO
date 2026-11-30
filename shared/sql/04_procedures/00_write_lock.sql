CREATE PROCEDURE dbo.usp_AcquireWriteLock

AS
BEGIN
    SET NOCOUNT ON;
IF @@TRANCOUNT=0 THROW 50200, 'A write transaction is required.', 1;
    DECLARE @rc INT;
    EXEC @rc=sys.sp_getapplock @Resource=N'ShopeeDB.Write', @LockMode='Exclusive', @LockOwner='Transaction', @LockTimeout=10000, @DbPrincipal='public';
    IF @rc<0 THROW 50200, 'Could not acquire the shared database write lock.', 1;
END;
GO
