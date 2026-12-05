-- TV3 | O4 order overview endpoint (GET /api/orders): least-privilege read access for shopee_app.
-- Column-level SELECT on SalesOrder exposes no recipient/address snapshot (personal data).
-- v_OrderFinancials and fn_CalculateOrderAmount reach the base tables through dbo ownership chaining.
-- Still no INSERT/UPDATE/DELETE: the schema-level DENY in shared/sql/05_permissions.sql remains in force.
-- Skipped on an O1-only database (no role or no graded function yet); rerun after O3 is installed.
IF DATABASE_PRINCIPAL_ID(N'shopee_app') IS NOT NULL AND OBJECT_ID(N'dbo.fn_CalculateOrderAmount', N'FN') IS NOT NULL
BEGIN
    GRANT SELECT ON dbo.SalesOrder (OrderID, ShopID, CreatedAt, OrderStatus, PaymentMode) TO shopee_app;
    GRANT SELECT ON dbo.v_OrderFinancials TO shopee_app;
    GRANT EXECUTE ON OBJECT::dbo.fn_CalculateOrderAmount TO shopee_app;
    PRINT 'Order overview grants applied to shopee_app.';
END
ELSE PRINT 'Order overview grants skipped: install O1-O3 first.';
GO
