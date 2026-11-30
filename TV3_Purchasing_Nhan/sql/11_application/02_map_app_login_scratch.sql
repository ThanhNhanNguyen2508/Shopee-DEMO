-- O4 optional deployment. Create a SQL-authenticated server login named
-- shopee_app_login using SSMS Security > Logins before running this file.
-- Use a strong password; never put it in source control.
USE ShopeeDB_O3_Test;
GO
IF DB_NAME() <> N'ShopeeDB_O3_Test' THROW 50401, 'Wrong database.', 1;
IF SUSER_ID(N'shopee_app_login') IS NULL THROW 50402, 'Create the shopee_app_login server login first.', 1;
IF DATABASE_PRINCIPAL_ID(N'shopee_app') IS NULL THROW 50403, 'Install O1-O3 before mapping the app login.', 1;
IF IS_SRVROLEMEMBER(N'sysadmin', N'shopee_app_login') = 1 THROW 50404, 'Do not use a sysadmin login for the app.', 1;
IF USER_ID(N'shopee_app_login') IS NULL CREATE USER [shopee_app_login] FOR LOGIN [shopee_app_login];
IF EXISTS (SELECT 1 FROM sys.database_principals WHERE name=N'shopee_app_login' AND sid<>SUSER_SID(N'shopee_app_login')) THROW 50405, 'The existing user maps to a different login.', 1;
IF IS_ROLEMEMBER(N'db_owner',N'shopee_app_login')=1 OR IS_ROLEMEMBER(N'db_datawriter',N'shopee_app_login')=1 OR IS_ROLEMEMBER(N'shopee_writer',N'shopee_app_login')=1 THROW 50406, 'Use a dedicated least-privileged app login without writer or owner roles.', 1;
IF IS_ROLEMEMBER(N'shopee_app',N'shopee_app_login')<>1 ALTER ROLE [shopee_app] ADD MEMBER [shopee_app_login];
SELECT DB_NAME() AS DatabaseName, N'shopee_app_login' AS DatabaseUser, IS_ROLEMEMBER(N'shopee_app',N'shopee_app_login') AS AppRoleMember;
GO
