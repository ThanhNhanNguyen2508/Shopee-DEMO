USE master;
GO
IF DB_ID(N'ShopeeDB') IS NULL
    EXEC(N'CREATE DATABASE ShopeeDB COLLATE Latin1_General_100_CI_AS_SC');
GO
USE ShopeeDB;
GO
-- Build into an empty database only. Never drop an existing database.
IF EXISTS (SELECT 1 FROM sys.tables WHERE is_ms_shipped=0)
    THROW 50000, 'ShopeeDB is not empty. Use a clean database for the O1 build.', 1;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;
GO
