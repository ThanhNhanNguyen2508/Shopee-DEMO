USE ShopeeDB;
GO
IF (SELECT COUNT(*) FROM sys.procedures WHERE schema_id=SCHEMA_ID('dbo') AND name IN ('usp_InsertProductVariant','usp_UpdateProductVariant','usp_DeleteProductVariant','usp_SearchProductVariants','usp_GetShopSalesReport'))<>5 THROW 51399,'Missing graded procedure.',1;
IF (SELECT COUNT(*) FROM sys.objects WHERE schema_id=SCHEMA_ID('dbo') AND type='FN' AND name IN ('fn_CalculateOrderAmount','fn_ReturnableQuantity'))<>2 THROW 51399,'Missing graded function.',1;
IF (SELECT COUNT(*) FROM sys.triggers WHERE name IN ('trg_ReturnItem_Validate','trg_ShipmentEvent_Reconcile') AND is_disabled=0)<>2 THROW 51399,'Missing enabled graded trigger.',1;
SELECT (SELECT COUNT(*) FROM sys.tables WHERE is_ms_shipped=0) AS Tables,(SELECT COUNT(*) FROM sys.procedures WHERE schema_id=SCHEMA_ID('dbo')) AS Procedures,(SELECT COUNT(*) FROM sys.objects WHERE type='FN' AND schema_id=SCHEMA_ID('dbo')) AS ScalarFunctions,(SELECT COUNT(*) FROM sys.triggers WHERE parent_class=1) AS Triggers;
SELECT 'PASS: graded object metadata' AS Result;
GO
