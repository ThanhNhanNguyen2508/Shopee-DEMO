# O3 SQL contracts and O4 handoff

Source: English Assignment 2 Work Allocation, graded SQL contracts and application scope; O1 SQL_CONTRACTS.md; O2 manifest. Database: ShopeeDB, schema dbo. Parameters are named in T-SQL; API uses camelCase. No credentials or production authentication are included.

## Task 2.1 — ProductVariant (TV2)

| Procedure | Required inputs | Optional inputs | Single-row result |
|---|---|---|---|
| usp_InsertProductVariant | ShopID INT, ProductID INT, SKU, VariantLabel, Price, PhysicalStock | Color, Size (NULL by default) | VariantID INT |
| usp_UpdateProductVariant | ShopID INT, VariantID INT, SKU, VariantLabel, Price, PhysicalStock | Color, Size (NULL by default) | VariantID INT |
| usp_DeleteProductVariant | ShopID INT, VariantID INT | None | VariantID INT (deleted identifier) |

SKU, VariantLabel, Color and Size are accepted as NVARCHAR(MAX) to validate length before assignment into the existing columns (80, 120, 80, 80 Unicode code units). SKU and label cannot be blank. Price and PhysicalStock accept DECIMAL(38,10) at the procedure boundary to detect fractional values before writing; stored values remain DECIMAL(19,0) and INT. Reject NULL, nonpositive price, negative stock, out-of-range values and fractions. The API must validate integer identifiers and stock, whole VND, precision and string lengths before binding: values outside the SQL parameter domain may be rejected or converted by the driver before SQL validation. For exact large amounts, use decimal strings and a driver binding that preserves precision, not unsafe JavaScript Numbers. O2 values are well within the safe integer range.

CUD calls acquire O1's transaction-owned shared exclusive write lock before reading or changing data. Insert checks shop ownership and shop-wide SKU uniqueness, and sets ReservedStock=0. Update cannot change ProductID or ReservedStock. Existing purchase snapshots remain untouched. Delete is for mistaken or unused variants only; block cart and order references, reserved stock and last-variant deletion. No cascading delete. Listing status remains on Product, not ProductVariant. Successful calls return only VariantID; refresh the list afterward. Update accepts the full editable record (PATCH handler must merge/validate inputs before call; NULL color/size clear those fields). Do not accept ReservedStock or ProductID as update parameters. Do not invoke CUD with INSERT EXEC; the procedures can roll back transactions on rejection. Use ordinary EXEC or driver `.execute`.

## Task 2.3.1 — usp_SearchProductVariants (TV1)

| Parameter | SQL type | Default / interpretation |
|---|---|---|
| ShopID | INT | Required, existing shop |
| Keyword | NVARCHAR(MAX) | NULL; literal substring of Title, SKU or VariantLabel, max 200 Unicode code units |
| CategoryID | INT | NULL; exact category (no recursive expansion) |
| MinPrice / MaxPrice | DECIMAL(38,10) | NULL; inclusive nonnegative whole VND bounds |
| ListingStatus | VARCHAR(MAX) | NULL; ACTIVE, DRAFT, INACTIVE |
| SortBy | VARCHAR(MAX) | NAME; NAME, PRICE or STOCK |
| SortDirection | VARCHAR(MAX) | ASC; ASC or DESC |

Result set in order: VariantID INT, ProductID INT, ShopID INT, ShopName NVARCHAR(150), CategoryID INT, CategoryName NVARCHAR(150), Title NVARCHAR(200), ListingStatus VARCHAR(16), SKU NVARCHAR(80), VariantLabel NVARCHAR(120), Color NVARCHAR(80) nullable, Size NVARCHAR(80) nullable, Price DECIMAL(19,0), PhysicalStock INT, ReservedStock INT, AvailableStock INT. Four-table join. Stock sort means AvailableStock; VariantID ASC breaks ties. Search follows database collation (case-insensitive, accent-sensitive in supplied build). No match returns an empty result set, not an error. No dynamic SQL or data changes.

## Task 2.3.2 — usp_GetShopSalesReport (TV4)

ShopID INT, FromDate DATETIME2(3), ToDateExclusive DATETIME2(3), MinSuccessfulAmount DECIMAL(38,10)=0. Both dates are UTC under the O1 convention; require FromDate < ToDateExclusive. Filter successful payments of DELIVERED orders by payment confirmation time in the half-open interval. Group by shop and payment method; HAVING SUM(Amount) >= threshold. Sort GrossPaidAmount DESC, Method ASC. Output: ShopID INT, ShopName NVARCHAR(150), Method VARCHAR(20), PaidOrders BIGINT, GrossPaidAmount DECIMAL(38,0). No data changes. One successful payment per order is enforced by O1, so COUNT_BIG(*) counts paid orders. Gross includes accepted shipping/discount and does not deduct returns/refunds. It is not profit or net revenue. For dates, choose October 1 to December 1, 2026 for the historical seed.

## Task 2.4 — scalar functions

- `dbo.fn_CalculateOrderAmount(@OrderID INT) RETURNS DECIMAL(19,0)` (TV3). Validates order and snapshots, uses local read-only cursor and WHILE to sum line quantities × historical unit prices. Adds shipping and subtracts discount. Returns NULL for missing/invalid order, no lines, inconsistent values or numeric result outside supported range. Does not read current product prices.
- `dbo.fn_ReturnableQuantity(@OrderID INT,@LineNo INT) RETURNS INT` (TV5). Validates input and original line, uses local read-only cursor and WHILE to accumulate ApprovedQty, returns purchased minus approved. No return records means full original quantity; invalid input or inconsistent totals gives NULL. A return value of 0 is valid. This is quantity accounting, not permission to initiate a return. The write path still validates under the shared lock.

Both functions are query-based and contain IF/WHILE and CURSOR as required by the assignment. Neither modifies data. Run SQL demos in a stable dataset; these are read calculations, not a replacement for transactional validation. UDFs are available to dbo and shopee_writer; the planned O4 screens call the five procedures, not the functions directly.

## Error mapping for Express (proposed)

| SQL number | Meaning | HTTP mapping |
|---|---|---|
| 50301–50306 | Invalid identifiers / SKU / label / optional text / price / stock | 400 |
| 50309–50315 | Invalid category or filter/sort/report input | 400 |
| 50201 | Shop/product/variant missing in requested scope | 404 |
| 50104 | Stock reservation conflict | 409 |
| 50120 | Duplicate SKU in shop | 409 |
| 50121 | Last variant cannot be removed | 409 |
| 50307 / 50308 | Order/cart reference prevents deletion | 409 |
| 50200 | Shared write lock unavailable | 409 (retryable) |
| Other | Unexpected SQL/driver error; log safely, return generic response | 500 |

Never expose a connection string, raw stack trace or secrets. Handle parameter conversion errors as client input errors when appropriate. App role `shopee_app` has EXECUTE on these five procedures and existing read-only Product/Category/Shop lookups. It does not get direct DML or checkout/return procedures. Map POST/PATCH/DELETE /api/variants to the three CUD procedures, GET /api/variants to search, and GET /api/reports/sales to report. ShopID scope is checked in SQL, but choosing a shop is a demo feature, not authentication; O4 must not advertise multi-tenant authorization. Use parameterized driver calls and the least-privileged role, not dbo credentials.
