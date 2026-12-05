import express from 'express';
import {existsSync} from 'node:fs';
import {join} from 'node:path';
import {ApiError,normalizeError,keys} from './validation.js';
export function makeApp(service,{staticDir}={}){
  const app=express();app.disable('x-powered-by');
  app.use('/api',(req,res,next)=>{res.set('Cache-Control','no-store');res.set('X-Content-Type-Options','nosniff');next();});
  app.use('/api',express.json({limit:'32kb',strict:true}));
  const route=(fn,status=200)=>(req,res,next)=>Promise.resolve().then(()=>fn(req)).then(data=>res.status(status).json({data})).catch(next);
  app.get('/api/health',route(()=>service.health()));
  app.get('/api/shops',route(()=>service.shops()));
  app.get('/api/categories',route(()=>service.categories()));
  app.get('/api/products',route(req=>service.products(req.query)));
  app.get('/api/variants',route(req=>service.list(req.query)));
  app.post('/api/variants',route(req=>{keys(req.query,[]);if(!req.is('application/json'))throw new ApiError(415,'JSON_REQUIRED','Use application/json.');return service.create(req.body);},201));
  app.patch('/api/variants/:id',route(req=>{keys(req.query,[]);if(!req.is('application/json'))throw new ApiError(415,'JSON_REQUIRED','Use application/json.');return service.update(req.params.id,req.body);}));
  app.delete('/api/variants/:id',route(req=>service.remove(req.params.id,req.query)));
  app.get('/api/reports/sales',route(req=>service.report(req.query)));
  app.get('/api/orders',route(req=>service.orders(req.query)));
  app.use('/api',(req,res,next)=>next(new ApiError(404,'NOT_FOUND','API endpoint not found.')));
  if(staticDir&&existsSync(join(staticDir,'index.html'))){app.use(express.static(staticDir));app.get('*',(req,res)=>res.sendFile(join(staticDir,'index.html')));}
  else app.get('/',(req,res)=>res.type('text').send('Shopee API. Run npm run dev:web or npm run build for the UI.'));
  app.use((err,req,res,next)=>{
    if(res.headersSent)return next(err);
    const e=err.type==='entity.parse.failed'?new ApiError(400,'INVALID_JSON','Malformed JSON request.'):err.type==='entity.too.large'?new ApiError(413,'BODY_TOO_LARGE','Request body is too large.'):normalizeError(err);
    if(e.status>=500)console.error('API failure:',req.method,req.path,err.code||err.number||err.name);
    res.status(e.status).json({error:{code:e.code,message:e.message,...(e.field?{field:e.field}:{})}});
  });return app;
}
