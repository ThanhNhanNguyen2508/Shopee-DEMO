-- TV1 | Task 2.3.1 | Literal substring search, no dynamic SQL.
CREATE OR ALTER PROCEDURE dbo.usp_SearchProductVariants
    @ShopID INT, @Keyword NVARCHAR(MAX)=NULL, @CategoryID INT=NULL,
    @MinPrice DECIMAL(38,10)=NULL, @MaxPrice DECIMAL(38,10)=NULL,
    @ListingStatus VARCHAR(MAX)=NULL, @SortBy VARCHAR(MAX)='NAME', @SortDirection VARCHAR(MAX)='ASC'
AS
BEGIN
    SET NOCOUNT ON;
    IF @ShopID IS NULL OR @ShopID<=0 THROW 50301, 'ShopID must be a positive integer.', 1;
    IF NOT EXISTS(SELECT 1 FROM dbo.Shop WHERE ShopID=@ShopID) THROW 50201, 'Shop not found.', 1;
    IF @CategoryID IS NOT NULL AND NOT EXISTS(SELECT 1 FROM dbo.Category WHERE CategoryID=@CategoryID)
        THROW 50309, 'Category not found.', 1;
    IF DATALENGTH(@Keyword)>400 THROW 50310, 'Search keyword must fit in 200 Unicode code units.', 1;
    IF (@MinPrice IS NOT NULL AND (@MinPrice<0 OR @MinPrice>9999999999999999999 OR @MinPrice<>FLOOR(@MinPrice)))
       OR (@MaxPrice IS NOT NULL AND (@MaxPrice<0 OR @MaxPrice>9999999999999999999 OR @MaxPrice<>FLOOR(@MaxPrice)))
       OR @MinPrice>@MaxPrice THROW 50311, 'Price range must contain valid whole VND bounds in ascending order.', 1;
    IF @ListingStatus IS NOT NULL AND @ListingStatus NOT IN ('ACTIVE','DRAFT','INACTIVE')
        THROW 50312, 'Listing status must be ACTIVE, DRAFT or INACTIVE.', 1;
    IF @SortBy IS NULL OR @SortBy NOT IN ('PRICE','NAME','STOCK') OR @SortDirection IS NULL OR @SortDirection NOT IN ('ASC','DESC')
        THROW 50313, 'SortBy must be PRICE, NAME or STOCK; direction must be ASC or DESC.', 1;
    SELECT v.VariantID,v.ProductID,p.ShopID,s.ShopName,p.CategoryID,c.CategoryName,
           p.Title,p.ListingStatus,v.SKU,v.VariantLabel,v.Color,v.Size,v.Price,
           v.PhysicalStock,v.ReservedStock,v.PhysicalStock-v.ReservedStock AS AvailableStock
    FROM dbo.ProductVariant v
    JOIN dbo.Product p ON p.ProductID=v.ProductID
    JOIN dbo.Shop s ON s.ShopID=p.ShopID
    JOIN dbo.Category c ON c.CategoryID=p.CategoryID
    WHERE p.ShopID=@ShopID
      AND (@CategoryID IS NULL OR p.CategoryID=@CategoryID)
      AND (@MinPrice IS NULL OR v.Price>=@MinPrice)
      AND (@MaxPrice IS NULL OR v.Price<=@MaxPrice)
      AND (@ListingStatus IS NULL OR p.ListingStatus=@ListingStatus)
      AND (@Keyword IS NULL OR LEN(LTRIM(RTRIM(@Keyword)))=0
           OR CHARINDEX(@Keyword,p.Title)>0 OR CHARINDEX(@Keyword,v.SKU)>0 OR CHARINDEX(@Keyword,v.VariantLabel)>0)
    ORDER BY CASE WHEN @SortBy='NAME' AND @SortDirection='ASC' THEN p.Title END ASC,
             CASE WHEN @SortBy='NAME' AND @SortDirection='DESC' THEN p.Title END DESC,
             CASE WHEN @SortBy='PRICE' AND @SortDirection='ASC' THEN v.Price END ASC,
             CASE WHEN @SortBy='PRICE' AND @SortDirection='DESC' THEN v.Price END DESC,
             CASE WHEN @SortBy='STOCK' AND @SortDirection='ASC' THEN v.PhysicalStock-v.ReservedStock END ASC,
             CASE WHEN @SortBy='STOCK' AND @SortDirection='DESC' THEN v.PhysicalStock-v.ReservedStock END DESC,
             v.VariantID ASC;
END;
GO
