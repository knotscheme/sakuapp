p='tools/fox.py'; s=open(p).read()
def R(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:70]); s=s.replace(a,b)
R("    for i in range(9):\n        pass\n","    B['EarL'] = ('Head', (46., -218., 716.)); B['EarR'] = ('Head', (-46., -218., 716.)); B['Suzu'] = ('Chest', U3(376, 410))      # 耳, 胸の大鈴（体に遅れて揺れる）\n    for i in range(9):\n")
R("    if part in ('Rope', 'Bells', 'Paper', 'Straw'): h = .35+.25*st((z-470)/160); return {'Neck': h, 'Chest': 1-h}","    if part in ('Rope', 'Bells', 'Paper', 'Straw'): h = .35+.25*st((z-470)/160); g = (part != 'Rope')*st((U3(400, 0)[1]-y)/12); return {'Neck': h*(1-g), 'Chest': (1-h)*(1-g), 'Suzu': g}")
R("W['Head'] = q; return W","er = np.load(f'{os.environ[\"WORK\"]}/fox_pts.npz'); d = ndi.map_coordinates(er['ear'].astype(np.float32), ((V-er['lo'])/float(er['h'])).T, order=1, mode='nearest'); g = st((9-d)/8)*st((z-714)/46); W['Head'] = q*(1-g); W['EarL'], W['EarR'] = q*g*(x > 0), q*g*(x <= 0); return W")
i=s.index("def motion(step, sin):"); j=s.index("if __name__ == '__main__':")
s=s[:i]+'''def motion(step, sin):
    """控え（忍び寄る構え）・駆ける・伏せて尾を開き、頭上を跳び越えて噛む"""
    def fan(wave, fold, am, seg=(.62, .26, .12)):
        """九つの尾。wave(i,j): 揺れの位相, fold(i,j): 後ろへ畳む角度, 付け根から先へ遅れて伝わる"""
        q = {}
        for i, a in enumerate(ANG):
            for j, g in enumerate((.6, 1., 1.7)): f = fold(i, j)*seg[j]*1.; w = wave(i, j); q[f'Q{i}{"abc"[j]}'] = (-f*np.cos(a)+am*g*np.sin(w), am*g*.8*np.sin(w*1.+1.7), f*np.sin(a))
        return q
    pi2 = 2*np.pi; tick = lambda p, at, w=.018: np.exp(-(((p-at+.5) % 1-.5)/w)**2)      # 耳がぴくりと動く
    def idle(p):      # 頭を低く、にらんだまま、左右の肩を代わる代わる沈める
        br, sw = sin(2*p, .05), sin(p); return {'move': (9*sw, 0, -24+3.5*sin(2*p)), 'Hips': (2, 1.5*sin(p, .12), -2.5*sin(p, .1)), 'Spine': (1.5+.8*br, 0, 2*sin(p, .06)), 'Chest': (3-1.2*br, 4.5*sw, 2.5*sin(p, .04)), 'Neck': (15+1.5*br, -3*sin(p, .05), -4*sin(p, .1)), 'Head': (-3-br, -2.5*sin(p, .08), 3*sin(p, .16)), 'Jaw': (1.5+1.5*max(sin(p, .3), 0), 0, 0), 'EarL': (-9*tick(p, .22)+3*sin(p, .2), 14*tick(p, .22), 0), 'EarR': (-9*tick(p, .61)-9*tick(p, .67), -14*tick(p, .61)-12*tick(p, .67), 0), 'Suzu': (2.*sin(2*p, .2), 5*sin(p, .16), 0),
                'fL': (13, -46, 0, 0), 'fR': (-15, 26, 0, 0), 'bL': (9, 30, 0, 0), 'bR': (-10, -34, 0, 0), 'Tail1': (2*sin(p, .15), 0, 3*sin(p, .2)), **fan(lambda i, j: pi2*(p*(1+(i % 3 == 2))+i*.27-j*.13), lambda i, j: 5*sin(p, i*.11), 4.6)}
    def run(p):      # 前足二本と後ろ足二本を、少しずらして送る駆け足。背がしなり、尾は波になって後ろへ
        q = {}; fx = sin(p, .02)
        for k, o in dict(bL=0., bR=.09, fL=.50, fR=.60).items(): y, z, a = step(p+o, 560, .28, 126 if k[0] == 'f' else 100, (-10, 30, 48 if k[0] == 'f' else 24)); q[k] = ((-20 if k[1] == 'L' else 20), y-14, z, a)
        q.update({'move': (0, 0, 8+28*sin(p, .30)), 'Hips': (15*fx, 0, 0), 'Spine': (-12*fx, 0, 0), 'Chest': (-12*fx, 2*sin(p, .1), 0), 'Neck': (18+8*sin(p, .1), 0, 0), 'Head': (-15-6*sin(p, .1), 0, 0), 'Jaw': (6, 0, 0), 'EarL': (24+6*sin(p, .1), 0, 0), 'EarR': (24+6*sin(p, .05), 0, 0), 'Suzu': (-22+16*sin(p, .15), 6*sin(p, .3), 0), 'Tail1': (-6+7*sin(p, -.2), 0, 0), **fan(lambda i, j: pi2*(p+i*.05-j*.16), lambda i, j: 46+13*sin(p, -.15-j*.15), 8.)}); return q
    T, H = 2.8, 1.36      # 長さ, 噛む時刻
    def bite(p):
        t = p*T; o = t-.56; e = lambda a, b, x=None: st(((o if x is None else x)-a)/(b-a)); E = lambda a, b: st((t-a)/(b-a))
        low = E(0, .20)*(1-e(.33, .42)); sink = E(.52, .84)*(1-e(.33, .42)); co = .45*low+.55*sink; wig = E(.30, .42)*(1-E(.74, .86)); W = lambda lag=0.: wig*np.sin(pi2*(t-lag)/.24)      # 跳ぶ前に、腰を小刻みに振る
        fly = e(.36, .50)*(1-e(.84, 1.0)); u = np.clip((o-.36)/.52, 0, 1); op = e(.40, .62)*(1-e(.77, .82)); land = e(.86, .96)*(1-e(1.0, 1.30)); arc = 4*u*(1-u); hold = e(.78, .84)*(1-E(2.05, 2.35)); sh = E(1.46, 1.54)*(1-E(1.86, 2.10)); S_ = lambda lag=0.: sh*np.sin(pi2*(t-1.46-lag)/.27); back = E(2.12, 2.52)      # 首を振って引きちぎり、振り返る
        q = {'move': (7*W(), 70*co-560*st(u)*.5-560*u*.5+16*S_(.05), -96*co+235*arc-76*land-22*hold), 'Hips': (9*co-34*fly*(1-u)**.7+16*fly*u, 3*W(.02), 5*W()-6*S_(.10)), 'Spine': (6*co-9*fly*(1-u)+4*land, 0, -4*W(.03)+4*S_(.06)), 'Chest': (6*co-11*fly*(1-u)+6*hold, 7*S_(.04), 9*S_(.04)), 'Neck': (20*co-5*op+15*hold-6*back, 8*S_(.02), 16*S_(.02)+34*back), 'Head': (-16*co+5*op+8*hold+2*back, 24*S_(), 13*S_()+36*back), 'Jaw': (36*op+3*sink, 0, 0),
             'EarL': (30*sink+26*fly+20*hold*(1-back)-6*back, 6*S_(-.03), 0), 'EarR': (30*sink+26*fly+20*hold*(1-back)-6*back, 6*S_(-.03), 0), 'Suzu': (-14*co-46*fly*(1-u)+34*e(.84, .94)*(1-e(.98, 1.2))+10*S_(.10), 26*S_(.09)+8*W(.05), 0), 'Tail1': (-8*fly+10*land, 0, 5*W(.05))}
        g = 560*u*.5+560*st(u)*.5
        for k, s_ in (('fL', -1), ('fR', 1)): q[k] = (s_*18*fly-s_*12*hold, -g-250*fly*(1-.35*u)-16*land-s_*30*hold+s_*16*co, (235*arc+215*(1-u)**.8)*fly, 46*fly*(1-u))
        for k, s_ in (('bL', 1), ('bR', -1)): b = e(.44, .62)*(1-e(.90, 1.04)); g2 = 560*e(.50, 1.02); q[k] = (s_*12*b+s_*8*hold, -g+(g-g2)*(1-b)+(215*(1-u)-60*u)*b+s_*24*hold, (235*arc+70*u)*b, 60*b*(1-u))
        def fold(i, j):      # 畳んだ束から、一本ずつ、行き過ぎて戻りながら開く。跳ぶ間は後ろへ流れ、着くと前へあおられる
            x = max(t-.06-.045*i-.05*j, 0); shut = 82*(1-(1-np.exp(-7.5*x)*np.cos(10*x))); y = o-.07*(j+1)-.012*i; f = e(.36, .50, y)*(1-e(.86, 1.02, y)); k = max(y-.92, 0); return shut+58*f-46*np.exp(-5*k)*np.sin(9*k)*(k > 0)
        q.update(fan(lambda i, j: pi2*(t*1.15+i*.27-j*.15), fold, 5.5+4*fly)); return q
    n = int(round(T*30)); return {'move': (0, 0, -4)}, dict(idle=(5., idle, 0), run=(.44, run, 560/.28/.44), bite=(T, {k: [(i/30, bite(i/n)[k]) for i in range(n+1)] for k in bite(0)}))


'''+s[j:]
open(p,'w').write(s)
