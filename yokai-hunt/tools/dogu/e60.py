def ed(p,L):
    s=open(p).read()
    for a,b in L: assert s.count(a)==1,(a,s.count(a)); s=s.replace(a,b)
    open(p,'w').write(s)
ed('tools/nanashi_shape.py',[
("def visible():\n","def visible(every=False, m=0., c=None):\n"),
("    c = BV[BF].mean(1); x, y, z","    \"\"\"every: どの衣装かで見える所ぜんぶ, m: のりしろの広げ方\"\"\"\n    c = BV[BF].mean(1) if c is None else c; x, y, z"),
("return (z > 742) | ((z > 672) & (x < 46) & (y < 0)) | (arm & (z < 575) & (z > 505)) | ((x > 100) & (z < 462) & (z > 330))",
 "return (z > 742-m) | ((z > 672-m) & (x < 46+m) & (y < 0)) | (arm & (z < 575+m) & (z > 505-m)) | ((x > 100) & (z < 462+m) & (z > 330)) | (every & arm & (z < 622) & (z > 330))"),
("def build_hair():\n","def build_hair(loose=False):\n    \"\"\"loose: 結ばずに背中へ下ろした髪\"\"\"\n"),
("    for lm in np.linspace(-1.41, 1.41, 29): lock(comb(","""    if loose:
        def fall(lm, r1, start, ze, sp=1.08, wv=0., out_=0.):
            \"\"\"前の生え際から頭の上を越えて、首の後ろへまっすぐ落ちる\"\"\"
            ph = np.radians(np.arange(0, 175, 1.)); g = lambda l, f: c0+np.stack([np.sin(l)*np.ones_like(f), -np.cos(l)*np.cos(f), np.cos(l)*np.sin(f)], -1)*A([49., 57., 67.5]); k = np.flatnonzero(hair_depth(g(lm, ph)) > start); f0 = ph[k[0]] if len(k) else 1.2; t = np.linspace(0, 1, 8); f = f0+(np.radians(188)-f0)*t; l = lm*np.interp(t, [0, .3, .6, 1], [1, 1.02, .98, .92])+.11*np.sign(lm)*np.exp(-(lm/.45)**2)*np.sin(t*np.pi); r = np.interp(t, [0, .12, .3, 1], [.99, .5+.5*r1, r1, r1])
            P = c0+(np.stack([np.sin(l), -np.cos(l)*np.cos(f), np.cos(l)*np.sin(f)], -1))*A([49., 58.5, 67.5])*r[:, None]; P = P+(snap(P, .6)-P)*np.array([1, .4, .06, 0, 0, 0, 0, 0])[:, None]*(start < .06); e = P[-1]; q = np.linspace(0, 1, 6)[1:]; D = np.stack([e[0]*(1+(sp-1)*q)+wv*np.sin(q*4+lm*7)*q, e[1]+(2+out_)*q-9*q*q*(abs(lm) < .9), e[2]+(ze-e[2])*q], -1); return np.r_[P, D]
        for i, lm in enumerate(np.linspace(-1.36, 1.36, 27)): lock(fall(lm, 1.012, .09 if abs(lm) < .85 else 0., 752-14*np.cos(lm*1.3)+rg.uniform(-5, 5)), rg.uniform(6.4, 7.6), .30, None, 'loose', 15, .72, True, tip=.08, root=.12)
        for lc in np.r_[np.linspace(-1.32, -.10, 9), np.linspace(.10, 1.32, 9)]:
            wv = rg.uniform(-3, 3); ze = 742-20*np.cos(lc*1.3)+rg.uniform(-9, 9)
            for i in range(6): d = rg.uniform(-.09, .09)*(i > 0); lock(fall(lc+d, 1.032-.15*abs(d)+(.012 if i > 3 else 0), rg.uniform(-.02, .05+.05*i), ze+rg.uniform(-6, 16)*(i > 0), rg.uniform(1.04, 1.18), wv+rg.uniform(-2, 2), rg.uniform(0, 5)), (5.8, 4.6, 3.6, 2.6, 1.5, .9)[i]*rg.uniform(.85, 1.15), .34, None, 'loose', 16, .62, True, tip=.03, root=.10, wave=1.+.3*i)
        for sg in (1, -1):      # 横から後ろへ下りて、肩の上ではねる毛
            for lay, nb, w in ((0, 9, 5.6), (1, 11, 3.6), (2, 11, 1.5)):
                for i in range(nb):
                    b = 1.45+1.55*(i+rg.uniform(.1, .9))/nb; q0 = rg.uniform(.95, 1.25); r = 1.03+.02*lay; p = [shell_(sg*b, q, r) for q in (q0, 1.45, 1.75)]; e = p[-1]; ze = 768-22*(b-1.45)/1.55+rg.uniform(-10, 12); fl = rg.uniform(1.0, 1.22); kick = rg.uniform(-2, 7)*(lay > 0)
                    lock(p+[A([e[0]*(1+(fl-1)*u)+sg*kick*u**3, e[1]+3*u*np.sign(e[1]-5), e[2]+(ze-e[2])*u]) for u in (.35, .7, 1.)], w*rg.uniform(.85, 1.15), .33, None, 'loose', 12, .6, True, tip=.03, root=.15, wave=1.2)
    for lm in np.linspace(-1.41, 1.41, 0 if loose else 29): lock(comb("""),
("    cl = np.r_[np.linspace(-1.36","    cl = [] if loose else np.r_[np.linspace(-1.36"),
("    for i in range(12):      # 輪郭から浮く細い毛","    for i in range(0 if loose else 12):      # 輪郭から浮く細い毛"),
("(2, 8, 1.2, 2.2, 1.065)):      # うなじから","(2, 8, 1.2, 2.2, 1.065))*(not loose):      # うなじから"),
("    for dz in (-3.2, 0, 3.2): t = np","    for dz in (-3.2, 0, 3.2)*(not loose): t = np"),
("(2, 12, 1.4, 2.6)):      # 尻尾","(2, 12, 1.4, 2.6))*(not loose):      # 尻尾"),
])
ed('tools/nanashi_make.py',[
("k = M.visible(); tri, tuv","k = M.visible(True); tri, tuv"),
("    if p['mat'] in ('hair', 'cord'","    if p['name'].startswith('cloth'): p['tex'] = 'extra'\n    if p['mat'] in ('hair', 'cord'"),
("P.append(q)      # 肌は面を減らす","q['keep'] = M.visible(False, 6., q['V'][q['F']].mean(1)); P.append(q)      # 肌は面を減らす"),
("DEC = dict(","DEC = dict(".replace("(","(",1)),
])
s=open('tools/nanashi_make.py').read(); a="skin=9000,"; assert s.count(a)==1; s=s.replace(a,"skin=9800,")
a="np.savez(f'{WORK}/nanashi_parts.npz', "; assert s.count(a)==1
s=s.replace(a,"kf = np.concatenate([p.get('keep', np.ones(len(p['F']), bool)) for p in P])      # この服で見えない肌の面は外す\nnp.savez(f'{WORK}/common.npz', skV=P[-1]['V'], skF=P[-1]['F'], skN=P[-1]['N'], skuv=P[-1]['px']/T, bi=P[-1]['bi'], **{'r_'+k_: A(v_) for k_, v_ in out['extra'][1].items()}, **{f'c_{f_}_{p[\"name\"]}': p[g_] if g_ != 'px' else p['px']/T for p in P if p['name'].startswith('cloth') for f_, g_ in (('V', 'V'), ('F', 'F'), ('N', 'N'), ('uv', 'px'))})\nFF, own = FF[kf], own[kf]\n"+a)
open('tools/nanashi_make.py','w').write(s)
ed('tools/nanashi_rig.py',[])
