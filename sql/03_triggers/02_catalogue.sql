CREATE TRIGGER dbo.trg_CategoryIntegrity ON dbo.Category
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
DECLARE @cycle INT=0;
    ;WITH Ancestors AS (
        SELECT i.CategoryID AS StartID,i.ParentCategoryID AS NextID,
               CAST('/'+CONVERT(VARCHAR(12),i.CategoryID)+'/' AS VARCHAR(MAX)) AS PathText,
               CAST(0 AS INT) AS HasCycle
        FROM inserted i
        UNION ALL
        SELECT a.StartID,c.ParentCategoryID,
               CAST(a.PathText+CONVERT(VARCHAR(12),c.CategoryID)+'/' AS VARCHAR(MAX)),
               CASE WHEN CHARINDEX('/'+CONVERT(VARCHAR(12),c.CategoryID)+'/',a.PathText)>0 THEN 1 ELSE 0 END
        FROM Ancestors a JOIN dbo.Category c ON c.CategoryID=a.NextID
        WHERE a.HasCycle=0
    ) SELECT @cycle=COALESCE(MAX(HasCycle),0) FROM Ancestors OPTION(MAXRECURSION 32767);
    IF @cycle=1 THROW 50103, 'R03: Category hierarchy cannot contain a cycle.', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.Product p ON p.CategoryID=i.ParentCategoryID)
        THROW 50115, 'R15: Move products before adding a child to their category.', 1;
END;
GO

CREATE TRIGGER dbo.trg_ProductCategoryLeaf ON dbo.Product
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.Category c ON c.ParentCategoryID=i.CategoryID)
        THROW 50115, 'R15: Product category must be a leaf.', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.ProductID=i.ProductID WHERE d.ShopID<>i.ShopID)
        THROW 50105, 'R05: Product shop cannot be reassigned.', 1;
END;
GO

CREATE TRIGGER dbo.trg_VariantSKUIntegrity ON dbo.ProductVariant
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.VariantID=i.VariantID WHERE i.ProductID<>d.ProductID)
        THROW 50105, 'R05: Variant product cannot be reassigned.', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.Product p ON p.ProductID=i.ProductID
               JOIN dbo.Product p2 ON p2.ShopID=p.ShopID JOIN dbo.ProductVariant v ON v.ProductID=p2.ProductID AND v.SKU=i.SKU AND v.VariantID<>i.VariantID)
        THROW 50120, 'SKU must be unique within its shop.', 1;
    IF EXISTS (SELECT 1 FROM deleted d WHERE NOT EXISTS (SELECT 1 FROM dbo.ProductVariant v WHERE v.ProductID=d.ProductID))
        THROW 50121, 'A product must retain at least one variant.', 1;
    IF EXISTS (SELECT 1 FROM deleted d WHERE d.ReservedStock>0 AND NOT EXISTS (SELECT 1 FROM inserted i WHERE i.VariantID=d.VariantID))
        THROW 50104, 'R04: Cannot delete a variant with reserved stock.', 1;
END;
GO

CREATE TRIGGER dbo.trg_ProductImageLimit ON dbo.ProductImage
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
IF EXISTS (SELECT 1 FROM dbo.ProductImage pi JOIN (SELECT DISTINCT ProductID FROM inserted) i ON i.ProductID=pi.ProductID GROUP BY pi.ProductID HAVING COUNT_BIG(*)>9)
        THROW 50122, 'A product may have at most nine images.', 1;
END;
GO
