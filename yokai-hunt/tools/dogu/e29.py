p='tools/nanashi_shape.py'; s=open(p).read()
def r(a,b,c=1):
    global s
    assert s.count(a)==c,(a,s.count(a)); s=s.replace(a,b)
r("P = [((sg*60, -10, 752), (sg*.1, -.6, .8)), (fr(sg*71, 735), (sg*.2, -.9, .4)), (fr(sg*80, 706)","P = [((sg*66, -10, 750), (sg*.15, -.6, .8)), (fr(sg*73, 733), (sg*.2, -.9, .4)), (fr(sg*80, 706)")
r("(back(-sg*34, 717), (0, 1, .1)), (back(-sg*56, 742), (0, .8, .5)), ((-sg*62, 12, 754), (0, .1, 1)), ((-sg*60, -10, 752), (0, -.6, .8))]","(back(-sg*37, 716), (0, 1, .1)), (back(-sg*60, 738), (-sg*.1, .8, .5)), ((-sg*66, 14, 751), (-sg*.15, .15, 1)), ((-sg*66, -10, 750), (-sg*.15, -.6, .8))]")
# 閉じた輪ではなく、反対の肩で終わる帯。二本が肩で重なって輪に見える
r("Q = c0+v*R0*r[:, None]; Q[-1] =","Q = c0+v*R0*r[:, None]; Sk = snap(Q, .6); Q = Q+(Sk-Q)*np.array([1, .62, .25, 0, 0, 0, 0])[:, None]; Q[-1] =")
r("    def back(b, q, r0, r1, sway=0.):","""    def snap(Q, off):
        \"\"\"肌の上へ吸いつける\"\"\"
        Q = Q.copy()
        for _ in range(8): Q += _sd.grad(Q, 4.)*np.clip(off-_sd.at(Q), -5, 5)[:, None]
        return Q
    def back(b, q, r0, r1, sway=0.):""")
r("P[0] = push(P[:1], .4, 8)[0]; return P","Sk = snap(P, .6); P = P+(Sk-P)*np.array([1, .5, .15, 0, 0, 0, 0, 0, 0])[:, None]; return P")
r("(24, 124, 21, 6)","(24, 106, 22, 6)"); r("A([sg*(X+f*1.5+2), y0-2+x0*.35, z0-l])","A([sg*(X+f*1.6+5+4*(i % 3)), y0-2+x0*.35, z0-l*.97])")
open(p,'w').write(s)
p='tools/nanashi_make.py'; s=open(p).read()
r("k=12, workers=-1); w = 1/(dd+3)**1.5","k=48, workers=-1); w = 1/(dd+10)**2")
r("def like(c, mt, wrap=False):","def like(c, mt, wrap=0):"); r("if wrap: return (V < 150) & ~red & ~((H < 16) & (S > 62) & (V > 122))","if wrap: return (V < 112) & ~red & ~((H < 20) & (S > 62) & (V > (74 if wrap == 2 else 130)))")
r("p['name'].startswith(('kyahan', 'tekko'))) if","1 if p['name'].startswith('kyahan') else 2*p['name'].startswith('tekko')) if")
r("    for v, sg, kw in src:\n        im, fn, ax = SRC[v]; q, n = pos*[sg, 1, 1], nor*[sg, 1, 1]; face = n @ ax; x, y = fn(q);","    for v, sg, kw in src:\n        im, fn, ax = SRC[v]; q, n = pos*[sg, 1, 1], nor*[sg, 1, 1]; face = n @ ax; x, y = fn(q+[0, 0, 1]*(16*np.clip((575-q[:, 2:])/37, 0, 1)) if v == 'left' and p['name'].startswith('uchisode') else q); y0 = fn(q)[1];")
r("np.interp(q[:, 2], [440, 528], [-60, -44])","np.interp(q[:, 2], [440, 528, 560], [-60, -44, -32])")
r("ndi.minimum_filter(ZB[v], 27 if hak else 9), [ys, xs]","ndi.minimum_filter(ZB[v], 27 if hak else 9), [y0*UPS, fn(q)[0]*UPS]")
r("mud = np.clip(du*.55+.35","mud = np.clip(du*.38+.28")
s+="""
from collections import Counter
cn = Counter(); [cn.update({(p.get('share') or p['name'])+':'+p['name']: len(p['F'])}) for p in P]; print(len(FF), cn.most_common(24))
"""
open(p,'w').write(s)
