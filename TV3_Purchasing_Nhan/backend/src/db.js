import sql from 'mssql';
function boolean(env, name, fallback){const v=env[name];if(v===undefined)return fallback;if(!['true','false'].includes(v))throw new Error(`${name} must be true or false.`);return v==='true';}
export function createDatabase(env=process.env){
  for(const k of ['DB_SERVER','DB_DATABASE','DB_USER','DB_PASSWORD'])if(!env[k]||env[k].startsWith('REPLACE_'))throw new Error(`Configure ${k} in backend/.env.`);
  const port=env.DB_PORT?Number(env.DB_PORT):1433;
  if(env.DB_PORT&&env.DB_INSTANCE)throw new Error('Choose DB_PORT or DB_INSTANCE, not both.');
  if(!env.DB_INSTANCE&&(!Number.isInteger(port)||port<1||port>65535))throw new Error('Invalid DB_PORT.');
  const cfg={server:env.DB_SERVER,database:env.DB_DATABASE,user:env.DB_USER,password:env.DB_PASSWORD,
    ...(env.DB_INSTANCE?{}:{port}),options:{encrypt:boolean(env,'DB_ENCRYPT',true),trustServerCertificate:boolean(env,'DB_TRUST_SERVER_CERTIFICATE',false),useUTC:true,...(env.DB_INSTANCE?{instanceName:env.DB_INSTANCE}:{})},pool:{max:8,min:0,idleTimeoutMillis:30000},connectionTimeout:10000,requestTimeout:20000};
  let poolPromise=null,pool;
  async function getPool(){
    if(!poolPromise){pool=new sql.ConnectionPool(cfg);pool.on('error',e=>console.error('SQL pool error:',e.code||'UNKNOWN'));poolPromise=pool.connect().catch(async e=>{try{await pool.close();}catch{}poolPromise=null;throw e;});}
    return poolPromise;
  }
  const req=async()=> (await getPool()).request();
  const I=sql.Int,N=sql.NVarChar(sql.MAX),V=sql.VarChar(sql.MAX),D=sql.Decimal(19,0),T=sql.DateTime2(3);
  const bind=(r, params)=>{for(const [name,type,value] of params)r.input(name,type,value);return r;};
  const execute=async(name,params)=> (await bind(await req(),params).execute('dbo.'+name)).recordset;
  const query=async(text,params=[])=> (await bind(await req(),params).query(text)).recordset;
  const common=p=>[['ShopID',I,p.shopId],['SKU',N,p.sku],['VariantLabel',N,p.variantLabel],['Color',N,p.color],['Size',N,p.size],['Price',D,p.price],['PhysicalStock',I,p.physicalStock]];
  return {
    async health(){const rows=await query('SELECT DB_NAME() AS DatabaseName, COUNT(*) AS ShopCount FROM dbo.Shop');return {database:rows[0].DatabaseName,shops:rows[0].ShopCount};},
    shops:()=>query('SELECT ShopID,ShopName,ShopStatus FROM dbo.Shop ORDER BY ShopID'),
    categories:()=>query('SELECT CategoryID,CategoryName,ParentCategoryID FROM dbo.Category ORDER BY CategoryName,CategoryID'),
    products:shopId=>query('SELECT ProductID,Title,CategoryID,ListingStatus FROM dbo.Product WHERE ShopID=@ShopID ORDER BY Title,ProductID',[['ShopID',I,shopId]]),
    search:p=>execute('usp_SearchProductVariants',[['ShopID',I,p.shopId],['Keyword',N,p.keyword],['CategoryID',I,p.categoryId],['MinPrice',D,p.minPrice],['MaxPrice',D,p.maxPrice],['ListingStatus',V,p.listingStatus],['SortBy',V,p.sortBy],['SortDirection',V,p.sortDirection]]),
    create:async p=>(await execute('usp_InsertProductVariant',[...common(p),['ProductID',I,p.productId]]))[0],
    update:async p=>(await execute('usp_UpdateProductVariant',[...common(p),['VariantID',I,p.variantId]]))[0],
    remove:async p=>(await execute('usp_DeleteProductVariant',[['ShopID',I,p.shopId],['VariantID',I,p.variantId]]))[0],
    // TV3 Task 2.4.1 demo: cursor function vs set-based view, read-only, no personal snapshot columns.
    orders:p=>query(`SELECT o.OrderID,o.CreatedAt,o.OrderStatus,o.PaymentMode,f.ItemSubtotal,f.ShippingFeeSnapshot AS ShippingFee,
      f.ShopVoucherDiscountSnapshot AS Discount,f.AmountPayable,dbo.fn_CalculateOrderAmount(o.OrderID) AS CalculatedAmount
      FROM dbo.SalesOrder o JOIN dbo.v_OrderFinancials f ON f.OrderID=o.OrderID
      WHERE o.ShopID=@ShopID AND (@Status IS NULL OR o.OrderStatus=@Status) ORDER BY o.CreatedAt DESC,o.OrderID DESC`,
      [['ShopID',I,p.shopId],['Status',V,p.status]]),
    report:p=>execute('usp_GetShopSalesReport',[['ShopID',I,p.shopId],['FromDate',T,p.from],['ToDateExclusive',T,p.toExclusive],['MinSuccessfulAmount',D,p.minAmount]]),
    async close(){if(poolPromise){try{await poolPromise;}catch{}if(pool)await pool.close();poolPromise=null;}}
  };
}
