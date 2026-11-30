export async function api(path,{query,method='GET',body,signal}={}){
  const params=new URLSearchParams();for(const [k,v] of Object.entries(query||{}))if(v!==''&&v!==null&&v!==undefined)params.set(k,String(v));
  const res=await fetch(`/api${path}${params.size?'?'+params:''}`,{method,signal,...(body!==undefined?{headers:{'Content-Type':'application/json'},body:JSON.stringify(body)}:{})});
  const result=await res.json().catch(()=>null);
  if(!res.ok||!result||!Object.hasOwn(result,'data')){const err=new Error(result?.error?.message||`API request failed (${res.status}). Check that the backend is running.`);err.code=result?.error?.code;err.field=result?.error?.field;throw err;}
  return result.data;
}
export function currency(value){try{return new Intl.NumberFormat('en-US').format(BigInt(value))+' ₫';}catch{return '—';}}
export const whole=(v,min,max)=>/^\d+$/.test(String(v))&&Number.isSafeInteger(Number(v))&&Number(v)>=min&&Number(v)<=max;
