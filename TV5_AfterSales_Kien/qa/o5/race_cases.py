"""Generate independent two-session business races for disposable O5 SQL Server data."""
COMMON="""
DECLARE @shop int,@product int,@buyer int,@variant int,@voucher int,@order int,@payment int,@ret int;
SELECT @shop=p.ShopID,@product=p.ProductID FROM dbo.ProductVariant v JOIN dbo.Product p ON p.ProductID=v.ProductID WHERE v.SKU='DEMO-P01-A';
SELECT @buyer=BuyerAccountID FROM dbo.SalesOrder WHERE DeliveryGroupCode='DEMO-CHECKOUT-01-S1';
IF @shop IS NULL OR @product IS NULL OR @buyer IS NULL THROW 51420,'Race fixture missing.',1;
"""

def case(kind, rollback):
    tag='O5-'+kind+('-RB' if rollback else '-CM')
    sku=tag+'-SKU'; order=tag+'-ORDER'
    def insert(sku): return f"EXEC dbo.usp_InsertProductVariant @shop,@product,N'{sku}',N'QA race',10000,100;\n"
    def lookup(): return f"SELECT @variant=VariantID FROM dbo.ProductVariant WHERE ProductID=@product AND SKU='{sku}';\n"
    def place(group,qty,voucher='NULL'):
        return f"""DECLARE @lines dbo.OrderLineInput; INSERT @lines VALUES(@variant,{qty});
EXEC dbo.usp_PlaceOrder @buyer,@shop,N'{group}','PREPAID_ONLINE','2026-11-03T09:00:00',0,@lines,@order OUTPUT,@VoucherID={voucher},@RecipientName=N'QA only',@RecipientPhone='0900000001',@Street=N'Test',@Ward=N'Test',@Province=N'Test';
"""
    setup=COMMON; expected=[]
    if kind=='SKU':
        a=b=COMMON+insert(sku); expected=[50120]
        verify=f"IF (SELECT COUNT(*) FROM dbo.ProductVariant WHERE ProductID=@product AND SKU='{sku}')<>1 THROW 51421,'SKU count is not one.',1;"
    elif kind in ('STOCK','VOUCHER'):
        setup+=insert(sku)
        prefix=COMMON+lookup(); q=60 if kind=='STOCK' else 1; v='NULL'
        if kind=='VOUCHER':
            setup+=f"EXEC dbo.usp_SaveVoucher @shop,N'{tag}','FIXED',1000,0,1000,'2026-11-01','2026-12-01',1,@voucher OUTPUT;\n"
            prefix+=f"SELECT @voucher=VoucherID FROM dbo.ShopVoucher WHERE ShopID=@shop AND Code='{tag}';\n"; v='@voucher'
        a=prefix+place(tag+'-A',q,v); b=prefix+place(tag+'-B',q,v)
        expected=[50104] if kind=='STOCK' else [50111]
        winner='B' if rollback else 'A'
        verify=f"""{lookup()}IF (SELECT COUNT(*) FROM dbo.SalesOrder WHERE DeliveryGroupCode IN ('{tag}-A','{tag}-B'))<>1 OR NOT EXISTS(SELECT 1 FROM dbo.SalesOrder WHERE DeliveryGroupCode='{tag}-{winner}') THROW 51422,'Wrong order winner.',1;
IF NOT EXISTS(SELECT 1 FROM dbo.ProductVariant WHERE VariantID=@variant AND PhysicalStock=100 AND ReservedStock={q}) THROW 51423,'Wrong stock balance.',1;
"""
        if kind=='VOUCHER': verify+=f"IF (SELECT COUNT(*) FROM dbo.SalesOrder o JOIN dbo.ShopVoucher v ON v.VoucherID=o.VoucherID WHERE v.Code='{tag}' AND v.ShopID=@shop)<>1 THROW 51424,'Voucher usage is not one.',1;"
    elif kind=='PAYMENT':
        setup+=insert(sku)+lookup()+place(order,1)
        setup+=f"""EXEC dbo.usp_CreatePaymentAttempt @order,'CARD','2026-11-03T10:00:00',@payment OUTPUT,'2026-11-04',N'{tag}-A';
EXEC dbo.usp_CreatePaymentAttempt @order,'NAPAS','2026-11-03T10:00:00',@payment OUTPUT,'2026-11-04',N'{tag}-B';
"""
        def confirm(s): return COMMON+f"SELECT @payment=PaymentID FROM dbo.PaymentAttempt WHERE GatewayRef='{tag}-{s}';\nEXEC dbo.usp_SetPaymentStatus @payment,'SUCCESS','2026-11-03T11:00:00';\n"
        a,b=confirm('A'),confirm('B'); expected=[2601,2627]; winner='B' if rollback else 'A'; loser='A' if rollback else 'B'
        verify=f"""IF NOT EXISTS(SELECT 1 FROM dbo.PaymentAttempt WHERE GatewayRef='{tag}-{winner}' AND Status='SUCCESS') OR NOT EXISTS(SELECT 1 FROM dbo.PaymentAttempt WHERE GatewayRef='{tag}-{loser}' AND Status='PENDING') THROW 51425,'Wrong payment winner or loser.',1;
IF (SELECT COUNT(*) FROM dbo.PaymentAttempt WHERE GatewayRef IN ('{tag}-A','{tag}-B') AND Status='SUCCESS')<>1 THROW 51425,'Multiple or missing successful payments.',1;"""
    elif kind=='RETURN':
        group='DEMO-ORDER-05' if rollback else 'DEMO-ORDER-06'
        setup+=f"""SELECT @order=OrderID,@buyer=BuyerAccountID,@shop=ShopID FROM dbo.SalesOrder WHERE DeliveryGroupCode='{group}';
IF NOT EXISTS(SELECT 1 FROM dbo.OrderItem WHERE OrderID=@order AND [LineNo]=1 AND Quantity=2) OR EXISTS(SELECT 1 FROM dbo.ReturnItem WHERE OrderID=@order AND [LineNo]=1 AND ApprovedQty>0) THROW 51426,'Return fixture not unused.',1;
DECLARE @rLines dbo.ReturnLineInput; INSERT @rLines VALUES(1,2);
EXEC dbo.usp_CreateReturnRequest @buyer,@order,N'{tag}-A','2026-11-03',@rLines,@ret OUTPUT;
EXEC dbo.usp_CreateReturnRequest @buyer,@order,N'{tag}-B','2026-11-03',@rLines,@ret OUTPUT;
"""
        def approve(s): return COMMON+f"""SELECT @ret=r.ReturnID,@shop=o.ShopID FROM dbo.ReturnRequest r JOIN dbo.SalesOrder o ON o.OrderID=r.OrderID WHERE r.Reason='{tag}-{s}';
DECLARE @approvals dbo.ReturnApprovalInput; INSERT @approvals VALUES(1,2);
EXEC dbo.usp_ApproveReturn @shop,@ret,'APPROVED',10000,@approvals;
"""
        a,b=approve('A'),approve('B'); expected=[50110]; winner='B' if rollback else 'A'; loser='A' if rollback else 'B'
        verify=f"""IF NOT EXISTS(SELECT 1 FROM dbo.ReturnRequest r JOIN dbo.ReturnItem i ON i.ReturnID=r.ReturnID WHERE r.Reason='{tag}-{winner}' AND r.Status='APPROVED' AND i.ApprovedQty=2) OR NOT EXISTS(SELECT 1 FROM dbo.ReturnRequest r JOIN dbo.ReturnItem i ON i.ReturnID=r.ReturnID WHERE r.Reason='{tag}-{loser}' AND r.Status='REQUESTED' AND i.ApprovedQty=0) THROW 51427,'Wrong return winner or loser.',1;"""
    else: raise ValueError(kind)
    pre="SET NOCOUNT ON; SET XACT_ABORT ON; SET TRANSACTION ISOLATION LEVEL READ COMMITTED;\n"
    a=pre+"BEGIN TRANSACTION; EXEC dbo.usp_AcquireWriteLock;\n"+a+"\nWAITFOR DELAY '00:00:05';\n"+('ROLLBACK TRANSACTION;' if rollback else 'COMMIT TRANSACTION;')+"\nIF @@TRANCOUNT<>0 THROW 51428,'Session A leaked transaction.',1; SELECT 'O5-A-DONE';"
    # B proves overlap by observing an incompatible lock before trying to acquire it.
    b=pre+"""DECLARE @deadline datetime2=DATEADD(second,15,SYSUTCDATETIME());
WHILE APPLOCK_TEST('public','ShopeeDB.Write','Exclusive','Session')=1 AND SYSUTCDATETIME()<@deadline WAITFOR DELAY '00:00:00.100';
IF APPLOCK_TEST('public','ShopeeDB.Write','Exclusive','Session')<>0 THROW 51429,'No observed competing lock: repeat race.',1;
SELECT 'O5-OVERLAP';
BEGIN TRY
 BEGIN TRANSACTION; EXEC dbo.usp_AcquireWriteLock;
"""+b+"\n COMMIT TRANSACTION;\n"+(' SELECT \'O5-B-ACCEPTED\';' if rollback else " THROW 51430,'Expected business rejection after A committed.',1;")+"\nEND TRY BEGIN CATCH\n IF XACT_STATE()<>0 ROLLBACK TRANSACTION;\n"+(' THROW;' if rollback else f" IF ERROR_NUMBER() NOT IN ({','.join(map(str,expected))}) THROW;\n SELECT CONCAT('O5-B-REJECTED|',ERROR_NUMBER());")+"\nEND CATCH; IF @@TRANCOUNT<>0 THROW 51428,'Session B leaked transaction.',1;"
    return tag,pre+setup,a,b,pre+COMMON+verify+"\nSELECT 'O5-RACE-VERIFIED';"
