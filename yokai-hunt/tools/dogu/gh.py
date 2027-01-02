import subprocess,json,hashlib,re
exec(open('/tmp/claude-0/s/610201669388/scratchpad/gl.py').read().split("T='")[0])
prev=None
for c in subprocess.run(['git','log','--format=%h %ci','-8','--','rbx/src/shared/Glyph.luau'],capture_output=True,text=True).stdout.splitlines():
    h=c.split()[0]; d=json.loads(g(h,'tools/rbx_ids.json')); t=tab(g(h,'rbx/src/shared/Glyph.luau').decode()); A=g(h,'rbx/src/shared/Assets.luau').decode()
    bad=[k for k in d if '/type_' in k and (hashlib.sha256(g(h,'art/rbx/'+k)).hexdigest()[:16]!=d[k]['h'] or str(d[k]['id']) not in A)]
    print(c,len(t),bad, {k:t[k] for k in '灯灰里重門閉狩独'})
