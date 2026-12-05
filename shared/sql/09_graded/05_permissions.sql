-- App can call only graded routines (plus TV3's read-only order overview); no table DML, no supporting write routines.
GRANT EXECUTE ON dbo.usp_InsertProductVariant TO shopee_app;
GRANT EXECUTE ON dbo.usp_UpdateProductVariant TO shopee_app;
GRANT EXECUTE ON dbo.usp_DeleteProductVariant TO shopee_app;
GRANT EXECUTE ON dbo.usp_SearchProductVariants TO shopee_app;
GRANT EXECUTE ON dbo.usp_GetShopSalesReport TO shopee_app;
-- TV3 order overview (GET /api/orders): read-only, column-level, no recipient/address snapshot columns.
GRANT SELECT ON dbo.SalesOrder (OrderID, ShopID, CreatedAt, OrderStatus, PaymentMode) TO shopee_app;
GRANT SELECT ON dbo.v_OrderFinancials TO shopee_app;
GRANT EXECUTE ON OBJECT::dbo.fn_CalculateOrderAmount TO shopee_app;
GRANT EXECUTE ON dbo.usp_InsertProductVariant TO shopee_writer;
GRANT EXECUTE ON dbo.usp_UpdateProductVariant TO shopee_writer;
GRANT EXECUTE ON dbo.usp_DeleteProductVariant TO shopee_writer;
GRANT EXECUTE ON dbo.usp_SearchProductVariants TO shopee_writer;
GRANT EXECUTE ON dbo.usp_GetShopSalesReport TO shopee_writer;
GRANT EXECUTE ON OBJECT::dbo.fn_CalculateOrderAmount TO shopee_writer;
GRANT EXECUTE ON OBJECT::dbo.fn_ReturnableQuantity TO shopee_writer;
GO
