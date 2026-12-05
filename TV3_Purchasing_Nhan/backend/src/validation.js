export class ApiError extends Error {
  constructor(status, code, message, field) { super(message); Object.assign(this, {status, code, field}); }
}
const invalid = (field, message) => { throw new ApiError(400, 'INVALID_INPUT', message, field); };
export function keys(obj, allowed) {
  if (!obj || typeof obj !== 'object' || Array.isArray(obj)) invalid('body','Expected a JSON object.');
  for (const k of Object.keys(obj)) if (!allowed.includes(k)) invalid(k, `Unexpected field: ${k}.`);
}
export function integer(v, field, {min=1,max=2147483647,optional=false}={}) {
  if (optional && (v===undefined || v===null || v==='')) return null;
  if ((typeof v !== 'number' && typeof v !== 'string') || (typeof v==='string' && !/^\d+$/.test(v))) invalid(field, `${field} must be a whole number from ${min} to ${max}.`);
  const n=Number(v); if (!Number.isSafeInteger(n)||n<min||n>max) invalid(field, `${field} must be a whole number from ${min} to ${max}.`); return n;
}
// The SQL driver uses JS Numbers. Bind scale-zero DECIMAL, then let SQL Server widen it.
export const money = (v,field,min=0,optional=false)=>integer(v,field,{min,max:Number.MAX_SAFE_INTEGER,optional});
export function str(v, field, max, optional=false) {
  if (optional && (v===undefined||v===null||v==='')) return null;
  if(typeof v!=='string'||v.length>max||(!optional&&!v.trim())) invalid(field,`${field} ${optional?'':'is required and '}must fit within ${max} characters.`);
  return v;
}
function choice(v,field,choices,def=null) {
  if(v===undefined||v===null||v==='') return def;
  if(!choices.includes(v)) invalid(field,`${field} must be one of ${choices.join(', ')}.`); return v;
}
export function search(q) {
  keys(q,['shopId','keyword','categoryId','minPrice','maxPrice','listingStatus','sortBy','sortDirection']);
  const minPrice=money(q.minPrice,'minPrice',0,true),maxPrice=money(q.maxPrice,'maxPrice',0,true);
  if(minPrice!==null&&maxPrice!==null&&minPrice>maxPrice) invalid('maxPrice','Maximum price must not be lower than minimum price.');
  return {shopId:integer(q.shopId,'shopId'),keyword:str(q.keyword,'keyword',200,true),categoryId:integer(q.categoryId,'categoryId',{optional:true}),minPrice,maxPrice,listingStatus:choice(q.listingStatus,'listingStatus',['ACTIVE','DRAFT','INACTIVE']),sortBy:choice(q.sortBy,'sortBy',['NAME','PRICE','STOCK'],'NAME'),sortDirection:choice(q.sortDirection,'sortDirection',['ASC','DESC'],'ASC')};
}
export const editable=['sku','variantLabel','color','size','price','physicalStock'];
export function variant(body, create=true) {
  keys(body,['shopId',...(create?['productId']:[]),...editable]);
  return {shopId:integer(body.shopId,'shopId'),...(create?{productId:integer(body.productId,'productId')}:{}),sku:str(body.sku,'sku',80),variantLabel:str(body.variantLabel,'variantLabel',120),color:str(body.color,'color',80,true),size:str(body.size,'size',80,true),price:money(body.price,'price',1),physicalStock:integer(body.physicalStock,'physicalStock',{min:0})};
}
export function dateUTC(v,field) {
  if(typeof v!=='string'||!/^\d{4}-\d{2}-\d{2}$/.test(v)||v.startsWith('0000')) invalid(field,`${field} must use YYYY-MM-DD (UTC).`);
  const d=new Date(v+'T00:00:00.000Z'); if(!Number.isFinite(d.getTime())||d.toISOString().slice(0,10)!==v) invalid(field,`${field} is not a valid calendar date.`); return d;
}
export function report(q) {
  keys(q,['shopId','from','toExclusive','minAmount']);
  const from=dateUTC(q.from,'from'),toExclusive=dateUTC(q.toExclusive,'toExclusive');
  if(from>=toExclusive) invalid('toExclusive','End date (exclusive) must be after the start date.');
  return {shopId:integer(q.shopId,'shopId'),from,toExclusive,minAmount:money(q.minAmount??'0','minAmount')};
}
export function safeRows(rows, columns) {
  return rows.map(row=>{const copy={...row}; for(const key of columns){const v=copy[key]; if(typeof v==='string'&&/^\d+$/.test(v)) {copy[key]=v;continue;} if(typeof v==='bigint'&&v>=0n){copy[key]=v.toString();continue;} if(!Number.isSafeInteger(v)||v<0) throw new ApiError(422,'PRECISION_LIMIT','A database amount exceeds the safe numeric range of this demo driver. Use SSMS for the exact value.');copy[key]=String(v);}return copy;});
}
export const ORDER_STATUSES=['CREATED','CONFIRMED','PROCESSING','SHIPPED','DELIVERED','CANCELLED','EXPIRED'];
export function orders(q) {
  keys(q,['shopId','status']);
  return {shopId:integer(q.shopId,'shopId'),status:choice(q.status,'status',ORDER_STATUSES)};
}
// SQL Server error numbers -> HTTP. Business errors keep the procedure's own specific message.
//   50201 not found -> 404; 50301-50315 and 50130-50134 input validation -> 400;
//   any other user-defined business rule (THROW 50100-50999) -> 409;
//   547 CHECK/FK, 2601/2627 duplicate key -> 409 with a short safe message; 1205 deadlock / 1222 lock timeout -> 409 retry;
//   229/230 permission denied -> 403 (application role is missing a GRANT); connection failures -> 503.
export function normalizeError(e) {
  if(e instanceof ApiError)return e;
  const n=e.number??e.originalError?.info?.number;
  if((n>=50301&&n<=50306)||(n>=50309&&n<=50315)||(n>=50130&&n<=50134))return new ApiError(400,`SQL_${n}`,e.message);
  if(n===50201)return new ApiError(404,`SQL_${n}`,e.message);
  if(Number.isInteger(n)&&n>=50100&&n<=50999)return new ApiError(409,`SQL_${n}`,e.message);
  if(n===547)return new ApiError(409,'SQL_CONSTRAINT','The change violates a database constraint (check, foreign key or stock rule). No data was changed.');
  if(n===2601||n===2627)return new ApiError(409,'SQL_DUPLICATE','A record with the same unique value already exists. No data was changed.');
  if(n===1205||n===1222)return new ApiError(409,'SQL_RETRY','The database was busy with a concurrent change. Please retry.');
  if(n===229||n===230)return new ApiError(403,'SQL_PERMISSION','The application login is not permitted to run this database operation. Check the shopee_app grants.');
  if(['ESOCKET','ETIMEOUT','ELOGIN','ENOTOPEN','ECONNCLOSED','EINSTLOOKUP','ECONNREFUSED'].includes(e.code))return new ApiError(503,'DATABASE_UNAVAILABLE','SQL Server is unavailable. Check the local connection settings and database service.');
  return new ApiError(500,'INTERNAL_ERROR','An unexpected server error occurred. Check the server console.');
}
