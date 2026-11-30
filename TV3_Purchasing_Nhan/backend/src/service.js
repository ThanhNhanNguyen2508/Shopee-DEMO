import {ApiError,keys,integer,search,variant,editable,report,safeRows} from './validation.js';
// db adapter receives names and validated values, never user-provided SQL.
export function makeService(db){
  const list=async q=>safeRows(await db.search(search(q)),['Price']);
  return {
    health:()=>db.health(),
    shops:()=>db.shops(),
    categories:()=>db.categories(),
    products: q=>{keys(q,['shopId']);return db.products(integer(q.shopId,'shopId'));},
    list,
    create:async body=>{const p=variant(body);return db.create(p);},
    update:async (id,body)=>{
      const variantId=integer(id,'variantId');keys(body,['shopId',...editable]);
      const shopId=integer(body.shopId,'shopId');
      if(!editable.some(k=>Object.hasOwn(body,k)))throw new ApiError(400,'INVALID_INPUT','Provide at least one editable field.');
      let merged=body;
      if(!editable.every(k=>Object.hasOwn(body,k))){
        const row=(await list({shopId})).find(r=>r.VariantID===variantId);
        if(!row)throw new ApiError(404,'VARIANT_NOT_FOUND','Variant not found in the selected shop.');
        merged={shopId,sku:row.SKU,variantLabel:row.VariantLabel,color:row.Color,size:row.Size,price:row.Price,physicalStock:row.PhysicalStock,...body};
      }
      return db.update({...variant(merged,false),variantId});
    },
    remove:(id,q)=>{keys(q,['shopId']);return db.remove({variantId:integer(id,'variantId'),shopId:integer(q.shopId,'shopId')});},
    report:async q=>safeRows(await db.report(report(q)),['PaidOrders','GrossPaidAmount'])
  };
}
