USE ShopeeDB_O1_Test;
GO
-- Run as dbo on the scratch database only. Roll back test users and role memberships.
SET NOCOUNT ON;
BEGIN TRY
 BEGIN TRANSACTION;
 CREATE USER o1_test_app WITHOUT LOGIN;
 CREATE USER o1_test_writer WITHOUT LOGIN;
 ALTER ROLE shopee_app ADD MEMBER o1_test_app;
 ALTER ROLE shopee_writer ADD MEMBER o1_test_writer;
 EXECUTE AS USER='o1_test_app';
 IF ISNULL(HAS_PERMS_BY_NAME('dbo.ProductVariant','OBJECT','UPDATE'),0)<>0 OR ISNULL(HAS_PERMS_BY_NAME('dbo.Account','OBJECT','SELECT'),0)<>0
 BEGIN REVERT; THROW 50905,'App permissions are too broad.',1; END;
 IF ISNULL(HAS_PERMS_BY_NAME('dbo.Product','OBJECT','SELECT'),0)<>1 OR ISNULL(HAS_PERMS_BY_NAME('dbo.usp_PlaceOrder','OBJECT','EXECUTE'),0)<>0
 BEGIN REVERT; THROW 50905,'App lookup or execution permissions are wrong.',1; END;
 REVERT;
 EXECUTE AS USER='o1_test_writer';
 IF ISNULL(HAS_PERMS_BY_NAME('dbo.SalesOrder','OBJECT','INSERT'),0)<>0 OR ISNULL(HAS_PERMS_BY_NAME('dbo.usp_PlaceOrder','OBJECT','EXECUTE'),0)<>1
 BEGIN REVERT; THROW 50905,'Writer permission boundary is wrong.',1; END;
 REVERT;
 ROLLBACK TRANSACTION;
 PRINT 'PASS: role permission boundaries';
END TRY BEGIN CATCH
 IF USER_NAME() IN ('o1_test_app','o1_test_writer') REVERT;
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 THROW;
END CATCH;
GO
