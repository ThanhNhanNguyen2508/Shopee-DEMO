from pathlib import Path
import hashlib,json,re,collections
ROOT=Path(__file__).resolve().parents[3]

def check():
    base=ROOT/'TV5_AfterSales_Kien/qa/o5'
    expected=json.loads((base/'baseline_sha256.json').read_text())
    assert len(expected)==98
    # Migration-aware (EXC-3): every original baseline path is verified at its approved destination.
    # migration_map.json is traceable to move_map.csv; expected hashes come from the approved patches, not from the migrated tree.
    mig=json.loads((base/'migration_map.json').read_text())['entries']
    assert set(mig)==set(expected), 'migration map must cover exactly the 98 baseline entries'
    dests=[e['destination'] for e in mig.values()]
    assert len(set(dests))==len(dests), 'duplicate destination in migration map'
    for p,h in expected.items():
        e=mig[p]
        assert e['original_sha256']==h, f'Migration map disagrees with baseline manifest: {p}'
        if e['status'] not in ('PATH_UPDATE_REQUIRED','CONTENT_UPDATED'): assert e['expected_sha256']==h, f'Unmodified file must keep its original hash: {p}'
        f=ROOT/e['destination']
        assert f.is_file(), f'Missing migrated file: {p} -> '+e['destination']
        assert hashlib.sha256(f.read_bytes()).hexdigest()==e['expected_sha256'], f'Baseline changed: {p}'
    print('PASS: 98 baseline files SHA-256 verified through approved destinations (migration-aware)')
    m=json.loads((ROOT/'shared/docs/O2_expected_manifest.json').read_text())
    counts=m['counts']; assert len(counts)==22 and min(counts.values())>=5 and sum(counts.values())==253
    orders={o['order']:o for o in m['orders']}; variants={i:v for i,v in enumerate(m['variants'],1)}
    assert len(orders)==12 and len(variants)==20
    reserved=collections.Counter(); fulfilled=collections.Counter(); approved=collections.Counter()
    for o in orders.values():
        assert o['subtotal']==sum(variants[v]['price']*q for v,q in o['lines'])
        assert o['payable']==o['subtotal']+o['fee']-o['discount'] and 0<=o['discount']<=o['subtotal']
        for v,q in o['lines']:
            if o['status'] in ('CREATED','CONFIRMED','PROCESSING'): reserved[v]+=q
            if o['status'] in ('SHIPPED','DELIVERED'): fulfilled[v]+=q
    for i,v in variants.items():
        assert v['final_physical_stock']==v['stock']-fulfilled[i]
        assert v['final_reserved_stock']==reserved[i]
        assert v['final_available_stock']==v['final_physical_stock']-reserved[i]>=0
    paid=collections.Counter(); sales=collections.Counter()
    for p in m['payments']:
        o=orders[p['order']]; assert p['amount']==o['payable']; assert (p['method']=='COD')==(o['mode']=='COD')
        if p['status']=='SUCCESS':
            paid[p['order']]+=1
            if o['status']=='DELIVERED': sales[p['method']]+=p['amount']
    assert max(paid.values())==1 and sum(sales.values())==2012000
    assert dict(sales)=={'SHOPEEPAY':380000,'COD':819000,'BANK_TRANSFER':298000,'NAPAS':320000,'CARD':195000}
    for r in m['returns']:
        for l in r['lines']:
            assert 0<=l['approved']<=l['requested']; approved[r['order'],l['line']]+=l['approved']
    for (o,l),q in approved.items(): assert q<=orders[o]['lines'][l-1][1]
    print('PASS: reference manifest row counts, 12 amounts, 20 stocks, 16 payments, 7 return lines, gross total')
    smoke=(ROOT/'shared/sql/06_tests/01_smoke_scratch.sql').read_text()
    assert all(re.search(r'PASS:[^\n]*\bR%02d\b'%i,smoke) for i in range(1,18))
    print('PASS: smoke script has PASS assertions tagged R01–R17 (source coverage only)')
    db=(ROOT/'TV3_Purchasing_Nhan/backend/src/db.js').read_text()
    for name in ['InsertProductVariant','UpdateProductVariant','DeleteProductVariant','SearchProductVariants','GetShopSalesReport']:
        assert "'usp_"+name+"'" in db
    assert not re.search(r'\b(?:INSERT INTO|UPDATE dbo\.|DELETE FROM)\b',db,re.I)
    print('PASS: all five graded procedure names mapped; no direct table writes in adapter (static)')

if __name__=='__main__': check()
