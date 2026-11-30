-- App can call only graded procedures; no table DML, no supporting write routines.
GRANT EXECUTE ON dbo.usp_InsertProductVariant TO shopee_app;
GRANT EXECUTE ON dbo.usp_UpdateProductVariant TO shopee_app;
GRANT EXECUTE ON dbo.usp_DeleteProductVariant TO shopee_app;
GRANT EXECUTE ON dbo.usp_SearchProductVariants TO shopee_app;
GRANT EXECUTE ON dbo.usp_GetShopSalesReport TO shopee_app;
GRANT EXECUTE ON dbo.usp_InsertProductVariant TO shopee_writer;
GRANT EXECUTE ON dbo.usp_UpdateProductVariant TO shopee_writer;
GRANT EXECUTE ON dbo.usp_DeleteProductVariant TO shopee_writer;
GRANT EXECUTE ON dbo.usp_SearchProductVariants TO shopee_writer;
GRANT EXECUTE ON dbo.usp_GetShopSalesReport TO shopee_writer;
GRANT EXECUTE ON OBJECT::dbo.fn_CalculateOrderAmount TO shopee_writer;
GRANT EXECUTE ON OBJECT::dbo.fn_ReturnableQuantity TO shopee_writer;
GO
