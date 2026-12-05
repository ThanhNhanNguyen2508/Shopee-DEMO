# O4 API contract and SQL traceability

All endpoints are same-origin, JSON under `/api`. Success: `{ "data": ... }`; error: `{ "error": { "code": "SQL_50120", "message": "SKU must be unique within its shop.", "field": "sku" } }`. Field is optional. 201 for POST, 200 for other successful calls. IDs are positive INT; required monetary amounts are whole VND. `Price`, `GrossPaidAmount`, `PaidOrders` are serialized as decimal strings; other SQL fields retain their PascalCase names. The frontend formats these values using BigInt, without rounding. Node's SQL driver may return monetary DECIMAL values as Numbers; the service rejects unsafe integer results instead of silently displaying approximate values.

| HTTP | Input | Database object / response |
|---|---|---|
| GET /api/health | none | SELECT DB_NAME(), COUNT of Shop; connection check |
| GET /api/shops | none | SELECT ShopID, ShopName, ShopStatus FROM Shop |
| GET /api/categories | none | SELECT CategoryID, CategoryName, ParentCategoryID FROM Category |
| GET /api/products | shopId | SELECT ProductID, Title, CategoryID, ListingStatus FROM Product filtered by shop |
| GET /api/variants | shopId, keyword?, categoryId?, minPrice?, maxPrice?, listingStatus?, sortBy?, sortDirection? | EXEC dbo.usp_SearchProductVariants; array of joined variant rows |
| POST /api/variants | shopId, productId, sku, variantLabel, color?, size?, price, physicalStock | EXEC dbo.usp_InsertProductVariant; `{VariantID}` |
| PATCH /api/variants/:id | shopId, editable fields only | EXEC dbo.usp_UpdateProductVariant; `{VariantID}` |
| DELETE /api/variants/:id | shopId (query) | EXEC dbo.usp_DeleteProductVariant; `{VariantID}` |
| GET /api/reports/sales | shopId, from, toExclusive, minAmount? | EXEC dbo.usp_GetShopSalesReport; grouped rows |
| GET /api/orders | shopId, status? (CREATED…EXPIRED) | Read-only TV3 demo of Task 2.4.1: SalesOrder JOIN v_OrderFinancials plus `dbo.fn_CalculateOrderAmount(OrderID)`; amounts as decimal strings, `CalculatedAmount` may be null, `Matches` = cursor result equals `AmountPayable`. Needs `sql/11_application/03_grant_order_overview.sql` (column-level SELECT, no recipient/address columns). |

The UI sends a full editable record on PATCH. Partial PATCH merges fields from the existing search result before calling the procedure; it is not an optimistic-locking API. Concurrent editors may overwrite earlier edits (last writer wins), while the database still enforces its write constraints. No direct DML is issued by backend code. No dynamic SQL is constructed from user input. All parameter names, including optional NULL fields, match `O3_SQL_CONTRACTS.md`. The application has no permission to execute supporting write routines or functions; they remain available for SQL demo by the appropriate role.

## SQL / HTTP mapping

400: invalid client data or known validation SQL numbers 50301–50306, 50309–50315 and 50130–50134. 404: 50201, missing variant on partial PATCH or unknown API. 409: every other business-rule THROW 50100–50999 (keeps the procedure's specific message, e.g. 50104, 50120, 50121, 50307, 50308, 50200, R01–R17 codes), 547 CHECK/FK violation, 2601/2627 duplicate key, 1205/1222 concurrency retry (generic safe messages). 403: 229/230 permission denied (missing GRANT for shopee_app). 422: result exceeds safe JS number precision. 503: connection failure. 500: unexpected error (generic, no credentials or stack trace). JSON parsing errors return 400; oversized requests return 413.

## Application decisions

- The API limits numeric inputs to JavaScript safe integers (up to 9,007,199,254,740,991 for whole VND), narrower than SQL's DECIMAL(19,0). This is intentional for driver precision. Bind DECIMAL(19,0) with scale zero, allowing SQL Server to widen to the procedures' DECIMAL(38,10) parameters without fractional scaling in the driver. Physical stock uses INT. All O2 values fit the range.
- Dates are strict date-only `YYYY-MM-DD` values at UTC midnight; report end is exclusive. Sorting defaults to NAME/ASC. Price bounds are inclusive. Category filter is an exact ID, not a recursive expansion.
- Lookup queries are read-only and already allowed by `shopee_app`. No SQL object changes or new database tables. Report totals shown on screen add returned groups, not groups rejected by HAVING. Database results are the source of truth; UI calculations are only display summaries.
- Production authentication, authorization, version checks and pagination are outside the agreed lab scope. Shop selector is not security. App is localhost only; use the dedicated role and local SQL Server.
