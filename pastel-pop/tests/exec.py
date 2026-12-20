import json,sys,time,urllib.request,urllib.error
U,P=sys.argv[2] if len(sys.argv)>2 else '10791053406', sys.argv[3] if len(sys.argv)>3 else '77691526703058'
def req(m,url,body=None):
    r=urllib.request.Request(url,data=body,method=m,headers={'x-api-key':'set-by-proxy','Content-Type':'application/json'})
    try:
        with urllib.request.urlopen(r,timeout=120) as f: return json.loads(f.read() or b'{}')
    except urllib.error.HTTPError as e: raise SystemExit(f'{e.code} {e.read()[:500]!r}')
s=open(sys.argv[1],encoding='utf-8').read()
t=req('POST',f'https://apis.roblox.com/cloud/v2/universes/{U}/places/{P}/luau-execution-session-tasks',json.dumps({'script':s,'timeout':'300s'}).encode())
path=t['path']
while True:
    time.sleep(3)
    t=req('GET',f'https://apis.roblox.com/cloud/v2/{path}?view=BASIC')
    if t.get('state') in ('COMPLETE','FAILED','CANCELLED'): break
print(t.get('state'))
if t.get('error'): print('ERROR', t['error'])
for v in (t.get('output') or {}).get('results',[]): print(v if isinstance(v,str) else json.dumps(v,ensure_ascii=False))
