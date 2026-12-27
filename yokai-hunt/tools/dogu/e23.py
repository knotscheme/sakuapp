p='tools/nanashi_shape.py'; s=open(p).read()
def r(a,b,c=1):
    global s
    assert s.count(a)==c,(a,s.count(a)); s=s.replace(a,b)
r("\n\n# ---------------------------------------------------------------- 襷\n","""
    for p in [p for p in PARTS if p['name'] in ('eri_L', 'eri_R', 'uchi_L', 'uchi_R')]:      # 襟の裏側
        N = normals(p['V'], p['F'].astype(np.int32)); put(p['name']+'_u', p['V']-N*1.8, p['F'][:, ::-1], p['UV'], (40, 100), mat='inner' if p['name'][0] == 'e' else 'darkhem', w='torso')


# ---------------------------------------------------------------- 襷
""")
r("((sg*92, -20, 616), (0, -.7, -.7)), ((sg*92, 12, 607), (0, 0, -1)), ((sg*89, 36, 611), (0, .8, -.5)), (back(sg*74, 622)","((sg*92, -22, 620), (0, -.8, -.6)), ((sg*92, 12, 617), (0, 0, -1)), ((sg*89, 36, 619), (0, .8, -.4)), (back(sg*74, 626)")
open(p,'w').write(s)
