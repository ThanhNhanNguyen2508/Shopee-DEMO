import test from 'node:test';import assert from 'node:assert/strict';
import {makeService} from '../src/service.js';import {search,variant,report,normalizeError,safeRows} from '../src/validation.js';
const base={shopId:1,productId:2,sku:'TEST-1',variantLabel:'Black',color:null,size:null,price:'100000',physicalStock:'10'};
const row={VariantID:7,ProductID:2,SKU:'TEST-1',VariantLabel:'Black',Color:null,Size:'M',Price:100000,PhysicalStock:10,ReservedStock:2};
const setup=()=>{const calls=[];const db=Object.fromEntries(['health','shops','categories','products','search','create','update','remove','report'].map(k=>[k,async p=>{calls.push([k,p]);return k==='search'?[row]:k==='report'?[{PaidOrders:1,GrossPaidAmount:100000}]:{VariantID:7};}]));return {service:makeService(db),calls};};
test('valid CUD and exact parameter mapping',async()=>{const {service,calls}=setup();await service.create(base);const {productId,...body}=base;await service.update('7',body);await service.remove('7',{shopId:'1'});assert.deepEqual(calls.map(c=>c[0]),['create','update','remove']);assert.equal(calls[0][1].price,100000);assert.equal(calls[1][1].variantId,7);assert.equal(calls[2][1].shopId,1);});
test('partial PATCH merges stored editable values',async()=>{const {service,calls}=setup();await service.update('7',{shopId:1,price:'120000',size:null});assert.deepEqual(calls.map(c=>c[0]),['search','update']);assert.equal(calls[1][1].sku,'TEST-1');assert.equal(calls[1][1].size,null);assert.equal(calls[1][1].price,120000);});
test('invalid CRUD does not reach database',async()=>{const {service,calls}=setup();for(const b of [{...base,price:'1.1'},{...base,physicalStock:-1},{...base,sku:' '},{...base,price:'9007199254740992'},{...base,reservedStock:4},{...base,shopId:[1]},{...base,sku:'a'.repeat(81)}])await assert.rejects(service.create(b),e=>e.status===400);await assert.rejects(service.update('7',{shopId:1,productId:3}),e=>e.status===400);await assert.rejects(service.update('7',{shopId:1}),e=>e.status===400);assert.equal(calls.length,0);});
test('search maps all filters and preserves literal keyword',async()=>{const {service,calls}=setup();const r=await service.list({shopId:'1',keyword:"%_';--",categoryId:'2',minPrice:'0',maxPrice:'200000',listingStatus:'ACTIVE',sortBy:'PRICE',sortDirection:'DESC'});assert.equal(calls[0][1].keyword,"%_';--");assert.equal(calls[0][1].maxPrice,200000);assert.equal(r[0].Price,'100000');});
test('invalid filters',()=>{for(const q of [{shopId:1,minPrice:3,maxPrice:2},{shopId:1,sortBy:'DROP'},{shopId:1,categoryId:'0'},{shopId:1,keyword:['a','b']},{shopId:1,listingStatus:'UNKNOWN'}])assert.throws(()=>search(q),e=>e.status===400);});
test('report UTC dates and threshold',async()=>{const {service,calls}=setup();const r=await service.report({shopId:'1',from:'2026-10-01',toExclusive:'2026-12-01',minAmount:'250000'});assert.equal(calls[0][1].from.toISOString(),'2026-10-01T00:00:00.000Z');assert.equal(calls[0][1].minAmount,250000);assert.equal(r[0].GrossPaidAmount,'100000');});
test('invalid report dates and inputs',()=>{for(const q of [{from:'2026-02-30',toExclusive:'2026-12-01'},{from:'2026-12-01',toExclusive:'2026-12-01'},{from:'2026-10-01T00:00:00',toExclusive:'2026-12-01'},{from:'2026-10-01',toExclusive:'2026-12-01',minAmount:'-1'}])assert.throws(()=>report({shopId:1,...q}),e=>e.status===400);});
test('SQL errors map to safe HTTP responses',()=>{for(const [number,status] of [[50305,400],[50201,404],[50104,409],[50120,409],[50121,409],[50307,409],[50308,409],[50200,409]])assert.equal(normalizeError({number,message:'Specific SQL error'}).status,status);assert.equal(normalizeError({code:'ELOGIN'}).status,503);assert.equal(normalizeError({message:'password=secret'}).message.includes('secret'),false);});
test('money result guard avoids silently rounded driver values',()=>{assert.throws(()=>safeRows([{Price:9007199254740992}],['Price']),e=>e.code==='PRECISION_LIMIT');assert.equal(safeRows([{Price:'9999999999999999999'}],['Price'])[0].Price,'9999999999999999999');});
test('optional text clears and integer limits',()=>{assert.equal(variant({...base,color:''}).color,null);assert.equal(variant({...base,physicalStock:0}).physicalStock,0);assert.throws(()=>variant({...base,physicalStock:2147483648}),e=>e.status===400);});
test('extended SQL error mapping keeps specific messages and hides internals',()=>{
  for(const [number,status,code] of [[50101,409,'SQL_50101'],[50105,409,'SQL_50105'],[50117,409,'SQL_50117'],[50130,400,'SQL_50130'],[50134,400,'SQL_50134'],[547,409,'SQL_CONSTRAINT'],[2627,409,'SQL_DUPLICATE'],[2601,409,'SQL_DUPLICATE'],[1205,409,'SQL_RETRY'],[229,403,'SQL_PERMISSION']]){
    const e=normalizeError({number,message:'Specific SQL error'});assert.equal(e.status,status);assert.equal(e.code,code);}
  assert.equal(normalizeError({number:50104,message:'R04: Insufficient available stock.'}).message,'R04: Insufficient available stock.');
  assert.equal(normalizeError({number:547,message:'conflicted with CK_secret in table dbo.X'}).message.includes('CK_secret'),false);
  assert.equal(normalizeError({number:8134,message:'Divide by zero'}).status,500);
});
test('order overview validates filters and compares cursor function with view',async()=>{
  const calls=[];const db={orders:async p=>{calls.push(p);return [
    {OrderID:1,CreatedAt:'2026-10-21',OrderStatus:'DELIVERED',PaymentMode:'COD',ItemSubtotal:200000,ShippingFee:15000,Discount:20000,AmountPayable:195000,CalculatedAmount:195000},
    {OrderID:2,CreatedAt:'2026-10-22',OrderStatus:'CREATED',PaymentMode:'COD',ItemSubtotal:0,ShippingFee:0,Discount:0,AmountPayable:0,CalculatedAmount:null}];}};
  const service=makeService(db);const rows=await service.orders({shopId:'3',status:'DELIVERED'});
  assert.deepEqual(calls[0],{shopId:3,status:'DELIVERED'});assert.equal(rows[0].AmountPayable,'195000');assert.equal(rows[0].CalculatedAmount,'195000');assert.equal(rows[0].Matches,true);
  assert.equal(rows[1].CalculatedAmount,null);assert.equal(rows[1].Matches,false);
  assert.equal((await service.orders({shopId:'3'})).length,2);assert.equal(calls[1].status,null);
  for(const q of [{},{shopId:'0'},{shopId:'1',status:'PAID'},{shopId:'1',extra:'x'}])await assert.rejects(service.orders(q),e=>e.status===400);
  assert.equal(calls.length,2);
});
test('generated TV3 SQL upgrade script is in sync with the module fragments',async()=>{
  const {render,OUTPUT}=await import('../../sql/12_upgrade/build_upgrade.mjs');const {readFileSync}=await import('node:fs');
  assert.equal(readFileSync(OUTPUT,'utf8'),render(),'Run: node TV3_Purchasing_Nhan/sql/12_upgrade/build_upgrade.mjs');
});
