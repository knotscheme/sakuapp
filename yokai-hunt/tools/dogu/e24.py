p='tools/nanashi_make.py'; s=open(p).read()
def r(a,b,c=1):
    global s
    assert s.count(a)==c,(a,s.count(a)); s=s.replace(a,b)
r("return (V > 118) & (S < 85) & ~red & ~skin","return (V > 84) & (S < 105) & ~red & ~skin")
r("return (V < 122) & ~red & ~skin","return (V < 116) & ~red & ~skin & ~((S > 62) & (V > 70) & (H < 30))")
r("    src = [(v, 1) for v in SRC]+([('left', -1)] if not p['name'].startswith(('bow', 'musubi')) else [])\n    for v, sg in src:","    pair = any(q is not p and q['key'] == p['key'] for q in P); hak = p['name'].startswith('hakama')      # 左右で同じ絵を使う部品は、隠れた所を反対側の絵で補う\n    src = [(v, 1, 1.) for v in SRC]+([('left', -1, 1.)] if not p['name'].startswith(('bow', 'musubi')) else [])+([('front', -1, .12), ('back', -1, .12)] if pair else [])\n    for v, sg, kw in src:")
r("ndi.minimum_filter(ZB[v], 7)","ndi.minimum_filter(ZB[v], 27 if hak else 9)"); r("vis*dict(front=1.2","vis*kw*dict(front=1.2")
r("w = w*like(c, mt); acc","lk = like(c, mt) if p['name'] != 'cloth' else (np.abs(pos[:, 0]) < 14) | (c.mean(1) > 118); w = w*lk*((c[:, 2]-c[:, 0] < 16) | (pos[:, 2] < 385) if hak else 1); acc")
r("return on, pos, nor, col*a+base*(1-a), a[:, 0]","""col = col*a+base*(1-a)
    if hak:      # 脇の開き：下の白い着物が見える
        hw = np.interp(pos[:, 2], [392, 410, 506], [0, 4, 19]); d = hw-np.abs(pos[:, 1]-6+.06*(500-pos[:, 2]))*1.0; k = np.clip(d/1.6, 0, 1)*(pos[:, 0] > 60); wh = A([152, 172, 184.])*(.82+.16*np.sin(pos[:, 1]*.55+pos[:, 2]*.02)+.08*np.sin(pos[:, 1]*1.3))[:, None]*np.clip(.62+d/12, 0, 1)[:, None]; col = col*(1-k[:, None])+wh*k[:, None]; col *= (1-.55*np.exp(-(d/1.7)**2)*(pos[:, 0] > 60)*(pos[:, 2] > 392))[:, None]
    return on, pos, nor, col, a[:, 0]""")
r("0, 1), .42, 1.04)","0, 1), .55, 1.03)"); r("1.15*np.clip(f(G1","0.95*np.clip(f(G1"); r("-1.0*np.clip(f(G2","-.8*np.clip(f(G2")
r("f((38, 40, 42))*(1+.35*np.sin(u*2*np.pi)","f((56, 76, 94))*(1+.25*np.sin(u*2*np.pi)+.15*np.sin(v*40+u*6)")
r("c = A([112, 144, 184.])*(c/m)**1.15","c = A([122, 148, 178.])*(c/m)")
open(p,'w').write(s)
p='tools/nanashi_shape.py'; s=open(p).read()
r("R0 = A([46.5, 61., 61.])","R0 = A([49., 63.5, 65.5])"); r("(R0[1] if np.cos(b) > 0 else 58.)","(62. if np.cos(b) > 0 else 60.5)")
r("(119, 10, 723)","(117, 10, 719)")
r("(sg*(x+dx-2+f), y-1+x*.25, z0-L*.86), (sg*(x+dx+2+f*1.6)","(sg*(x+dx+1+f), y-1+x*.25, z0-L*.86), (sg*(x+dx+7+f*2)")
r("(sg*51, y+3, z0-L*.5), (sg*(48+f*.3), y+4, z0-L*.8), (sg*(48+f), y+7, z0-L)","(sg*53, y+3, z0-L*.5), (sg*(51+f*.4), y+4, z0-L*.8), (sg*(52+f*1.2), y+7, z0-L)")
r("x = np.sin(a)*50.5","x = np.sin(a)*52.5"); r("np.where(c > 0, 66, 67)*c","np.where(c > 0, 66, 69)*c"); s=s.replace("(0, 53.5, 859)","(0, 55.5, 859)").replace("[(0, 54, 859), (-9, 58","[(0, 56, 859), (-9, 60").replace("[(0, 54, 859), (9, 58","[(0, 56, 859), (9, 60").replace("[(-1, 55, 857)","[(-1, 57, 857)").replace("[(1, 55, 857)","[(1, 57, 857)")
open(p,'w').write(s)
