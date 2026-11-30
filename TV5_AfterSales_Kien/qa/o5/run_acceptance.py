#!/usr/bin/env python3
"""O5 orchestrator. Offline checks by default; --full explicitly runs real, isolated tests."""
import argparse, datetime as dt, hashlib, json, os, pathlib, re, secrets, shutil, socket, subprocess, sys, time, urllib.request
from concurrent.futures import ThreadPoolExecutor
from race_cases import case
ROOT=pathlib.Path(__file__).resolve().parents[3]; QA=ROOT/'TV5_AfterSales_Kien/qa/o5'
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('--full',action='store_true',help='Run real SQL Server, HTTP and Chromium suites on fresh scratch databases.')
parser.add_argument('--server',default='localhost,1433',help='sqlcmd server, e.g. localhost,1433 or .\\SQLEXPRESS')
parser.add_argument('--sql-user',help='SQL admin login; password is read by sqlcmd from SQLCMDPASSWORD. Otherwise use -E.')
parser.add_argument('--trust-cert',action='store_true',help='Pass -C to sqlcmd for a trusted local development server only.')
parser.add_argument('--evidence-dir',type=pathlib.Path,help='New directory for this run; must not exist.')
args=parser.parse_args(); tag=dt.datetime.now(dt.timezone.utc).strftime('%Y%m%d_%H%M%S')+'_'+secrets.token_hex(3)
E=(args.evidence_dir or QA/'evidence'/tag).resolve(); E.mkdir(parents=True,exist_ok=False)
GEN=E/'generated_sql';GEN.mkdir(); results=[]; dbs={k:f'ShopeeDB_O5_{tag}_{k}' for k in ('Rules','App','Race')}
node=shutil.which('node'); npm=shutil.which('npm.cmd' if os.name=='nt' else 'npm'); sqlcmd=shutil.which('sqlcmd')
BASELINE=QA/'baseline_sha256.json'

def stamp(): return dt.datetime.now(dt.timezone.utc).isoformat()
def report():
    statuses={k:sum(x['status']==k for x in results) for k in ('PASS','FAIL','BLOCKED','NOT_RUN')}
    complete=args.full and all(v==0 for k,v in statuses.items() if k!='PASS') and bool(results)
    record={'run_id':tag,'mode':'full' if args.full else 'offline','updated_utc':stamp(),'baseline_manifest_sha256':hashlib.sha256(BASELINE.read_bytes()).hexdigest(),'scratch_databases':dbs if args.full else {},'summary':statuses,'acceptance':'AUTOMATED_PASS_MANUAL_REVIEW_REQUIRED' if complete else 'NOT_FULLY_ACCEPTED','results':results}
    (E/'summary.json').write_text(json.dumps(record,indent=2)+'\n',encoding='utf-8')
    lines=['# O5 acceptance run '+tag,'','Mode: '+record['mode'],'','Status: **'+record['acceptance']+'**','','| Stage | Result | Evidence / reason |','|---|---|---|']
    for r in results: lines.append(f"| {r['name']} | {r['status']} | {r['detail'].replace('|','/').replace(chr(10),' ')} |")
    lines+=['','PASS is limited to the executed stage. Full acceptance also needs the manual checklist and review of the logs. Scratch databases are never dropped automatically.']
    (E/'summary.md').write_text('\n'.join(lines)+'\n',encoding='utf-8')
def add(name,status,detail):
    results.append({'name':name,'status':status,'detail':detail,'utc':stamp()});report(); print(f'{status}: {name} — {detail}',flush=True)
def command(cmd,log,timeout=180,env=None,cwd=ROOT):
    # npm.cmd requires cmd.exe on Windows; only constant, trusted arguments are passed.
    if os.name=='nt' and str(cmd[0]).lower().endswith('.cmd'):cmd=[os.environ.get('COMSPEC','cmd.exe'),'/d','/c',*cmd]
    path=E/(log+'.log')
    try:
        with path.open('wb') as out:
            p=subprocess.run([str(x) for x in cmd],cwd=cwd,env=env,stdout=out,stderr=subprocess.STDOUT,timeout=timeout)
    except subprocess.TimeoutExpired: raise RuntimeError(f'Timeout; see {path.name}')
    data=path.read_bytes().decode('utf-8-sig',errors='replace')
    if p.returncode: raise RuntimeError(f'exit {p.returncode}; see {path.name}')
    return data

def stage(name,fn):
    try: detail=fn() or 'See log files.';add(name,'PASS',detail);return True
    except Exception as e: add(name,'FAIL',str(e));return False

def sqlfile(name,text,db='master'):
    if db!='master' and db not in dbs.values(): raise RuntimeError('Refusing non-O5 database')
    f=GEN/(name+'.sql');f.write_text(':ON ERROR EXIT\nSET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON; SET ANSI_PADDING ON; SET ANSI_WARNINGS ON; SET CONCAT_NULL_YIELDS_NULL ON; SET ARITHABORT ON; SET NUMERIC_ROUNDABORT OFF;\nGO\n'+text+'\nGO\nSELECT \'O5-SQL-COMPLETE\' AS CompletionMarker;\nGO\n',encoding='utf-8-sig')
    cmd=[sqlcmd,'-S',args.server,'-d',db,'-b','-V','11','-r','1','-f','65001','-w','4096','-W','-l','15','-t','90','-i',f]
    cmd+=['-U',args.sql_user] if args.sql_user else ['-E']
    if args.trust_cert:cmd+=['-C']
    output=command(cmd,name,timeout=240)
    if 'O5-SQL-COMPLETE' not in output: raise RuntimeError(f'Completion marker absent; see {name}.log')
    return output

def substitute(text,db):
    if db not in dbs.values(): raise ValueError(db)
    # Keep shared application lock string ShopeeDB.Write unchanged; replace only DB identifiers.
    return re.sub(r'\bShopeeDB(?:_O[123]_Test)?\b(?!\.)',db,text)
def inherited(rel,db,name):
    return sqlfile(name,substitute((ROOT/rel).read_text(encoding='utf-8-sig'),db))
def fresh(db,rel,name):
    # Strong guard: even an empty database created outside this run must not be reused.
    sqlfile(name+'_guard',f"IF DB_ID(N'{db}') IS NOT NULL THROW 51440,'Scratch database already exists. Start a new run.',1;")
    return inherited(rel,db,name)
def fingerprint(db,name):
    output=sqlfile(name,(QA/'sql/fingerprint.sql').read_text(),db)
    entries=re.findall(r'O5HASH\|([A-Za-z]+)\|(\d+)\|([A-Fa-f0-9]{64})',output)
    rows={table:(int(n),h.upper()) for table,n,h in entries}
    if len(entries)!=22 or len(rows)!=22 or sum(n for n,h in rows.values())!=253: raise RuntimeError('Fingerprint does not contain 22 tables / 253 rows: '+name)
    (E/(name+'.json')).write_text(json.dumps(rows,indent=2)+'\n',encoding='utf-8');return rows

def offline():
    good=stage('Baseline and reference audit',lambda:(command([sys.executable,QA/'static_checks.py'],'static_checks'),'static_checks.log')[1])
    if not node: add('Node unit tests','BLOCKED','Node.js 22+ not installed.');return False
    good=stage('Node unit tests',lambda:(command([node,'--test','TV3_Purchasing_Nhan/backend/tests/unit.test.mjs'],'unit'),'unit.log')[1]) and good
    good=stage('Frontend client unit tests',lambda:(command([node,'--test',QA/'frontend_client.test.mjs'],'frontend_unit'),'frontend_unit.log')[1]) and good
    def syntax():
        modules=list((ROOT/'TV3_Purchasing_Nhan/backend/src').glob('*.js'))+list((ROOT/'TV3_Purchasing_Nhan/backend/tests').glob('*.mjs'))+list((ROOT/'shared/frontend/src').glob('*.js'))+[ROOT/'shared/frontend/vite.config.js',QA/'live_regression.mjs',QA/'browser/e2e.mjs',QA/'frontend_client.test.mjs']
        for i,p in enumerate(modules): command([node,'--check',p],f'syntax_{i:02}')
        for p in [ROOT/'package.json',ROOT/'shared/frontend/package.json',ROOT/'TV3_Purchasing_Nhan/backend/package.json',QA/'browser/package.json']:json.loads(p.read_text())
        return f'{len(modules)} JS/MJS syntax checks and four JSON manifests; JSX build is a separate stage.'
    return stage('Source syntax',syntax) and good

def rule_tests():
    db=dbs['Rules']; fresh(db,'shared/sql/06_tests/00_build_scratch.sql','rules_build')
    for path,name in [('01_smoke_scratch.sql','rules_smoke'),('03_permissions_scratch.sql','rules_permissions'),('04_verify_scratch.sql','rules_verify')]: inherited('shared/sql/06_tests/'+path,db,name)
    log=(E/'rules_smoke.log').read_text(encoding='utf-8',errors='replace')
    if 'PASS: all scripted smoke assertions reached' not in log:raise RuntimeError('Smoke completion assertion missing')
    return 'rules_build/smoke/permissions/verify logs; R01–R17 operation tests.'
def graded_tests():
    db=dbs['App'];fresh(db,'shared/sql/10_graded_tests/00_build_o3_scratch.sql','app_build')
    inherited('shared/sql/10_graded_tests/06_verify_baseline.sql',db,'baseline_before')
    before=fingerprint(db,'fingerprint_before_sql')
    inherited('shared/sql/10_graded_tests/run_o3_tests.sql',db,'graded_regression')
    after=fingerprint(db,'fingerprint_after_sql')
    if before!=after:raise RuntimeError('Graded tests changed seeded row contents')
    sqlfile('catalog_health',(QA/'sql/catalog_health.sql').read_text(),db)
    return 'graded_regression.log; 6 inherited suites, 22 matching table hashes, catalogue/DBCC.'
def race_tests():
    db=dbs['Race'];fresh(db,'shared/sql/10_graded_tests/00_build_o3_scratch.sql','race_build')
    ok=True
    for kind in ('SKU','STOCK','VOUCHER','PAYMENT','RETURN'):
        for rollback in (False,True):
            name,setup,a,b,verify=case(kind,rollback)
            def one():
                sqlfile(name+'_setup',setup,db)
                with ThreadPoolExecutor(max_workers=2) as pool:
                    fa=pool.submit(sqlfile,name+'_A',a,db);fb=pool.submit(sqlfile,name+'_B',b,db);aa,bb=fa.result(),fb.result()
                if 'O5-A-DONE' not in aa or 'O5-OVERLAP' not in bb or ('O5-B-ACCEPTED' if rollback else 'O5-B-REJECTED|') not in bb:raise RuntimeError('Missing race overlap or result marker')
                if 'O5-RACE-VERIFIED' not in sqlfile(name+'_verify',verify,db):raise RuntimeError('Missing final-state verification')
                return 'Independent sqlcmd sessions; overlap confirmed; final state verified.'
            ok=stage(name,one) and ok
    inherited('shared/sql/06_tests/02_invariants.sql',db,'race_invariants')
    if not ok:raise RuntimeError('One or more races failed; see individual stages.')
    return '10 races, commit and rollback for SKU, R04, R11, R14, R10; invariant audit.'

def available_port():
    with socket.socket() as s:s.bind(('127.0.0.1',0));return s.getsockname()[1]

def app_tests():
    db=dbs['App']; before=fingerprint(db,'fingerprint_before_app')
    inherited('TV3_Purchasing_Nhan/sql/11_application/02_map_app_login_scratch.sql',db,'app_login')
    # The preserved backend .env can point to ShopeeDB. Explicit process env overrides it.
    env=os.environ.copy();env.update(DB_DATABASE=db,PORT=str(available_port()),O5_DATABASE=db,O5_EVIDENCE_DIR=str(E/'screenshots'))
    env['O5_BASE_URL']='http://127.0.0.1:'+env['PORT']
    log=E/'app_server.log'; server=None; ok=True
    try:
        with log.open('wb') as out:
            server=subprocess.Popen([node,'--env-file-if-exists=.env','src/server.js'],cwd=ROOT/'TV3_Purchasing_Nhan/backend',env=env,stdout=out,stderr=subprocess.STDOUT)
            deadline=time.monotonic()+35;last=''
            while time.monotonic()<deadline:
                if server.poll() is not None: raise RuntimeError('Backend exited; see app_server.log')
                try:
                    with urllib.request.urlopen(env['O5_BASE_URL']+'/api/health',timeout=4) as r: h=json.load(r)
                    if h['data']['database']!=db:raise RuntimeError('Health target mismatch; refusing all writes.')
                    if h['data']['shops']!=6:raise RuntimeError('Unexpected scratch shop count')
                    break
                except RuntimeError:raise
                except Exception as ex:last=type(ex).__name__;time.sleep(.5)
            else:raise RuntimeError('Health endpoint not ready: '+last+'; see app_server.log')
            ok=stage('Real HTTP to SQL Server',lambda:(command([node,'--test',QA/'live_regression.mjs'],'live_api',env=env),'live_api.log')[1]) and ok
            ok=stage('Real Chromium browser E2E',lambda:(command([node,QA/'browser/e2e.mjs'],'browser_e2e',timeout=240,env=env),'browser_e2e.log and screenshots/')[1]) and ok
    finally:
        if server and server.poll() is None:
            server.terminate()
            try:server.wait(timeout=15)
            except subprocess.TimeoutExpired:server.kill();server.wait()
    after=fingerprint(db,'fingerprint_after_app')
    if before!=after:raise RuntimeError('Application tests altered baseline row contents; inspect scratch database.')
    inherited('shared/sql/10_graded_tests/06_verify_baseline.sql',db,'baseline_after_app')
    if not ok:raise RuntimeError('HTTP or browser test failed; baseline comparison still executed.')
    return 'Full before/after table contents identical; exact O2 verification repeated.'

def main():
    good=offline()
    if not args.full:
        for x in ('SQL rule regression','SQL graded regression','Two-session business races','HTTP contract test','Vite production build','Real HTTP / Chromium / final fingerprint'):
            add(x,'NOT_RUN','Offline mode. Use --full on a configured local machine.')
        return 0 if good else 1
    if not good:
        add('Full runtime suite','BLOCKED','Offline stage failed. No database writes attempted.');return 1
    if not sqlcmd or not npm or (args.sql_user and not os.environ.get('SQLCMDPASSWORD')):
        add('Runtime prerequisites','BLOCKED','Need sqlcmd, npm, and SQLCMDPASSWORD when --sql-user is used.');return 1
    # No package installation or remote downloads are performed implicitly.
    if not (ROOT/'node_modules/express').exists() or not (QA/'browser/node_modules/playwright').exists():
        add('Runtime prerequisites','BLOCKED','Install root npm dependencies and qa/o5/browser dependencies; install Chromium. See START_HERE_O1_O2_O3_O4_O5.md.');return 1
    good=stage('HTTP contract test',lambda:(command([node,'--test','TV3_Purchasing_Nhan/backend/tests/http.test.mjs'],'http_contract'),'http_contract.log')[1]) and good
    good=stage('Vite production build',lambda:(command([npm,'run','build'],'vite_build'),'vite_build.log')[1]) and good
    rules=stage('SQL rule regression',rule_tests);graded=stage('SQL graded regression',graded_tests);races=stage('Two-session business races',race_tests)
    if graded and good:app=stage('Application integration and data restoration',app_tests)
    else:add('Application integration and data restoration','BLOCKED','Graded regression or build/HTTP test failed.');app=False
    return 0 if good and rules and graded and races and app else 1

if __name__=='__main__':
    try:code=main()
    except KeyboardInterrupt:add('Runner interrupted','FAIL','Interrupted; scratch DBs retained.');code=130
    except Exception as exc:add('Runner error','FAIL',str(exc));code=1
    print('Evidence:',E,flush=True);sys.exit(code)
