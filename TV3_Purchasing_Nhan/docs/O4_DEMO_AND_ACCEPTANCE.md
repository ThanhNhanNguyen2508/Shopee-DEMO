# O4 rubric and demonstration checklist

Use the seeded scratch database for write rehearsals. Do not delete or update an original seed variant during the graded demo unless the team intends to alter the dataset. The application should never show fabricated fallback results on a failed database connection.

| Rubric | Demonstration | Expected result |
|---|---|---|
| 3.1 Insert | Choose Demo Cotton Studio, add a SKU `O4-DEMO-NEW` to Cotton T-Shirt, price 123000, stock 12 | POST calls usp_InsertProductVariant; new row appears after refresh (clear filters if needed). |
| 3.1 Validation | Try same SKU again in the same shop | SQL_50120, meaningful message; no duplicate row. |
| 3.1 Update | Edit only the newly added SKU, change price to 135000 and stock to 15 | PATCH calls usp_UpdateProductVariant; row reflects saved data; reserved stock and product cannot be edited. |
| 3.1 Delete | Delete new SKU using confirmation | DELETE calls usp_DeleteProductVariant; row disappears. |
| 3.1 Logical error | Attempt deletion of an original order-linked SKU, e.g. DEMO-P01-A in Demo Cotton Studio | SQL rejects with relevant order-reference or reserved-stock error. Original row is retained. |
| 3.2 Query | Search Cotton, choose relevant category and set price bounds; sort price ascending then descending | GET calls usp_SearchProductVariants; result order and rows change by SQL parameters. |
| 3.2 Empty & validation | Search nonexistent text; then enter min > max | Empty state; specific validation message, no invalid SQL query. |
| 3.2 Editing | Add, edit and delete from list; observe success or business error | Direct row actions call CUD procedures, not SQL table DML. |
| 3.3 Report | Choose Demo Cotton Studio; dates 2026-10-01 to 2026-12-01, min 0 | Actual result groups from usp_GetShopSalesReport; chart and total of groups agree with table. |
| 3.3 HAVING | Raise min amount to 900000000000 | No matching sales. Lower back to 0. |
| 3.3 Date validation | Set start date later than end date | Clear validation message; no query until corrected. |
| TV3 2.4.1 via app | Open `/api/orders?shopId=<Demo Cotton Studio>` (optionally `&status=DELIVERED`) | Each row shows `AmountPayable` (view) and `CalculatedAmount` (cursor function) with `Matches: true`; DEMO-ORDER-06 = 195000. |
| Integration | Stop the database or temporarily use wrong connection settings on a test environment | Error displayed, no fake records. Restore SQL Server and reconnect. |

Use browser DevTools Network to verify route parameters and HTTP status. Use SSMS to independently verify the actual rows with the graded procedures, e.g.:

```sql
DECLARE @ShopID INT=(SELECT ShopID FROM dbo.Shop WHERE ShopName=N'Demo Cotton Studio');
EXEC dbo.usp_SearchProductVariants @ShopID=@ShopID, @Keyword=N'Cotton', @SortBy='PRICE', @SortDirection='ASC';
EXEC dbo.usp_GetShopSalesReport @ShopID=@ShopID, @FromDate='2026-10-01', @ToDateExclusive='2026-12-01', @MinSuccessfulAmount=0;
```

For Tasks 2.2 and 2.4, use existing O3 SQL demos and tests; the rubric requires only one additional procedure/function in the app, already provided by Sales Analytics. See `O3_RUBRIC_AND_DEMO.md`. All group members must understand the SQL and demonstrate genuine individual contributions; the allocation below is planned ownership, not evidence of who wrote the generated source.

| Member | O4 review and ownership |
|---|---|
| TV1 Nam | App shell, shop/category lookups, filter/list behavior |
| TV2 Minh | Variant modal, CRUD actions, SQL error presentation |
| TV3 Nhân | Express, pool, validation, API contracts, SQL integration |
| TV4 Asif | Date/HAVING filters, sales table, chart and totals |
| TV5 Kiên | Acceptance, regression and demonstration evidence |

Capture screenshots and terminal results on the actual local application after acceptance. The final report, slides, formal contribution evidence and full O5/O6 acceptance report are separate deliverables, not claimed finished by this package.
