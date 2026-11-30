-- Current database must be an O5 scratch database. Compare row contents, not identity counters.
SET NOCOUNT ON;
IF DB_NAME() NOT LIKE 'ShopeeDB[_]O5[_]%' THROW 51400,'O5 scratch only.',1;
DECLARE @table sysname,@object int,@keys nvarchar(max),@sql nvarchar(max),@data nvarchar(max),@count bigint;
DECLARE tables CURSOR LOCAL FAST_FORWARD FOR SELECT name,object_id FROM sys.tables WHERE schema_id=SCHEMA_ID('dbo') AND is_ms_shipped=0 ORDER BY name;
OPEN tables; FETCH NEXT FROM tables INTO @table,@object;
WHILE @@FETCH_STATUS=0
BEGIN
 SELECT @keys=STRING_AGG(CONVERT(nvarchar(max),QUOTENAME(c.name)),',') WITHIN GROUP(ORDER BY ic.key_ordinal)
 FROM sys.indexes i JOIN sys.index_columns ic ON i.object_id=ic.object_id AND i.index_id=ic.index_id JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id WHERE i.object_id=@object AND i.is_primary_key=1 AND ic.key_ordinal>0;
 IF @keys IS NULL THROW 51401,'Expected primary key missing.',1;
 SET @sql=N'SELECT @count=COUNT_BIG(*) FROM dbo.'+QUOTENAME(@table)+N'; SELECT @data=(SELECT * FROM dbo.'+QUOTENAME(@table)+N' ORDER BY '+@keys+N' FOR JSON PATH, INCLUDE_NULL_VALUES);';
 EXEC sys.sp_executesql @sql,N'@count bigint OUTPUT,@data nvarchar(max) OUTPUT',@count OUTPUT,@data OUTPUT;
 SELECT CONCAT('O5HASH|',@table,'|',@count,'|',CONVERT(varchar(64),HASHBYTES('SHA2_256',COALESCE(@data,N'[]')),2)) AS Evidence;
 FETCH NEXT FROM tables INTO @table,@object;
END;
CLOSE tables; DEALLOCATE tables;
