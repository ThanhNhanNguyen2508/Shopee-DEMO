// Real API against the unique O5 scratch database; no mocks and no main-database writes.
import test from 'node:test';import assert from 'node:assert/strict';
const base=process.env.O5_BASE_URL, expected=process.env.O5_DATABASE;
assert.match(expected||'',/^ShopeeDB_O5_[A-Za-z0-9_]+_App$/);assert.match(base||'',/^http:\/\/127\.0\.0\.1:\d+$/);
async function call(path,{method='GET',body,status=200}={}){const r=await fetch(base+'/api'+path,{method,signal:AbortSignal.timeout(25000),...(body===undefined?{}:{headers:{'Content-Type':'application/json'},body:JSON.stringify(body)})});const j=await r.json();assert.equal(r.status,status,JSON.stringify(j));return status>=400?j.error:j.data;}
test('O5 live real SQL: nine routes, CRUD, SQL errors, filters and exact aggregate',async()=>{
 const health=await call('/health');assert.equal(health.database,expected);assert.equal(health.shops,6);
 const shops=await call('/shops'), cats=await call('/categories');assert.equal(shops.length,6);assert.equal(cats.length,8);
 const shop=shops.find(x=>x.ShopName==='Demo Cotton Studio');assert.ok(shop);const shopId=shop.ShopID;
 const products=await call('/products?shopId='+shopId);const product=products.find(p=>p.Title.startsWith('Cotton T-Shirt'));assert.ok(product);
 const list=async(q='')=>call('/variants?shopId='+shopId+q);const before=await list();assert.equal(before.length,4);
 assert.equal((await list('&keyword=Cotton')).length,2);assert.equal((await list('&keyword=%25')).length,0);
 const exact=await list('&keyword=Cotton&minPrice=115000&maxPrice=115000');assert.equal(exact.length,1);assert.equal(exact[0].SKU,'DEMO-P01-A');
 const asc=await list('&sortBy=PRICE&sortDirection=ASC'),desc=await list('&sortBy=PRICE&sortDirection=DESC');assert.deepEqual(asc.map(x=>Number(x.Price)),asc.map(x=>Number(x.Price)).sort((a,b)=>a-b));assert.deepEqual(desc.map(x=>Number(x.Price)),desc.map(x=>Number(x.Price)).sort((a,b)=>b-a));
 await call('/variants?shopId='+shopId+'&minPrice=200&maxPrice=100',{status:400});
 const sku='O5-API-'+Date.now();let id;
 try{
  const body={shopId,productId:product.ProductID,sku,variantLabel:'O5 API regression',price:'123456',physicalStock:'7',color:null,size:null};
  id=(await call('/variants',{method:'POST',body,status:201})).VariantID;assert.ok(id);
  assert.equal((await call('/variants',{method:'POST',body,status:409})).code,'SQL_50120');
  let rows=await list('&keyword='+sku);assert.equal(rows.length,1);assert.equal(rows[0].Price,'123456');assert.equal(rows[0].ReservedStock,0);
  await call('/variants/'+id,{method:'PATCH',body:{shopId,price:'150000',physicalStock:9}});rows=await list('&keyword='+sku);assert.equal(rows[0].Price,'150000');assert.equal(rows[0].AvailableStock,9);assert.equal(rows[0].SKU,sku);
  const historic=before.find(x=>x.SKU==='DEMO-P01-A');assert.ok(historic);
  assert.equal((await call('/variants/'+historic.VariantID+'?shopId='+shopId,{method:'DELETE',status:409})).code,'SQL_50307');
  assert.equal((await list('&keyword=DEMO-P01-A')).length,1);
  await call('/variants/'+id+'?shopId='+shopId,{method:'DELETE'});id=null;assert.equal((await list('&keyword='+sku)).length,0);
 }finally{if(id!=null)await call('/variants/'+id+'?shopId='+shopId,{method:'DELETE'});}
 assert.deepEqual(await list(),before);
 const report=(minAmount=0,from='2026-10-01',to='2026-12-01')=>call(`/reports/sales?shopId=${shopId}&from=${from}&toExclusive=${to}&minAmount=${minAmount}`);
 const r=await report();assert.deepEqual(r.map(x=>[x.Method,x.PaidOrders,x.GrossPaidAmount]),[['SHOPEEPAY','1','380000'],['CARD','1','195000']]);
 assert.deepEqual((await report(200000)).map(x=>x.Method),['SHOPEEPAY']);assert.equal((await report(900000000000)).length,0);assert.equal((await report(0,'2025-01-01','2025-02-01')).length,0);
 await call(`/reports/sales?shopId=${shopId}&from=2026-12-01&toExclusive=2026-10-01`,{status:400});await call('/does-not-exist',{status:404});
});
