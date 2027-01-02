import os; exec(open(os.environ['S']+'/e70.py').read())
s=open('tools/npc5_shape.py').read(); a=s.index("    if n == 'banto':      # 後ろへ撫で"); b=s.index("    if n == 'tanmonoya':      # 前を膨らませて")
s=s[:a]+"""    if n == 'banto':      # 後ろへ撫でつけた白髪まじりの髪。生え際では頭の面に沈めて薄くし、奥へ行くほど厚くする
        o = s.f.copy(); s.f[:] = 30.; L([(0, 38, 876, 41, 26), (0, 30, 896, 54, 40), (0, 14, 925, 60, 57), (0, 5, 958, 61.5, 66), (0, 4, 982, 56, 61), (0, 6, 1000, 42, 46), (0, 10, 1011, 20, 24)], 4, fold=.7, nf=26, seed=8)
        X, Y, Z_ = np.meshgrid(*[(s.lo[i]+s.h*np.arange(s.n[i])).astype(np.float32) for i in range(3)], indexing='ij', sparse=True); d = hair_line(X, Y, Z_); s.f = np.minimum(o, s.f+15*np.clip((17-d)/17, 0, 1.6)**2).astype(np.float32)
        for sg in (1, -1): s.path([(sg*4, 50, 1000), (sg*6, 22, 1010), (sg*7, 0, 1016), (sg*8.5, -14, 1017.5)], (7, 7.5, 7.5, 6.5), 4)      # 前へ折った髷
        E((0, 66, 985), (15.5, 14, 15), 3, mir=False); s.path([(15*np.sin(t), 51+2*np.cos(t), 992+13*np.cos(t)) for t in np.linspace(0, 6.283, 20)], 2.6, 1.5)      # 後ろの輪と、元結
"""+s[b:]
s=s.replace("def fit(s, n, d, head=None):","""def hair_line(x, y, z):
    \"\"\"番頭の生え際。正なら髪の側（三面図から測った線）\"\"\"
    side = y-np.interp(z, (872, 893, 903, 909, 925, 939, 950, 960, 975, 986), (50, 32, 20, -2, -9, -14, -21, -26, -27, -30)); top = z-np.interp(np.abs(x), (0, 7, 20, 30, 38, 46), (985, 987, 992, 989, 978, 962)); return np.where(y > 22, side, np.maximum(side, top))


def hair_paint(p):
    \"\"\"髷の根元へ集まる、一本ずつの筋。色（BGR）と、筋ごとの長さの乱れを返す\"\"\"
    c, k = np.array([0, 4, 935.]), np.array([0, 60, 992.]); a = (k-c)/np.linalg.norm(k-c); u = np.array([1., 0, 0]); v = np.cross(a, u); q = p-c; t = np.arctan2(q@v, q@u); f = np.degrees(np.arctan2(np.hypot(q@v, q@u), q@a))
    r = np.random.default_rng(5); N = lambda m, w=0: (lambda g: np.interp((t+np.pi)/(2*np.pi)*m+w, np.arange(m*2), np.r_[g, g]))(r.random(m)); fine, mid, wide = N(900), N(260), N(46); s = .5*fine+.32*mid+.18*wide
    band = np.exp(-((f-58-10*wide)/17)**2)*.9+np.exp(-((f-104)/16)**2)*.4; gray = np.clip((s-.40)/.32, 0, 1)**1.5; l = 24+22*fine+gray*(34+88*band); front = np.clip((-p[:, 1]-6)/40, 0, 1)*np.clip((p[:, 2]-965)/20, 0, 1); l = l*(1+.45*front)
    return l[:, None]*np.array([.97, 1.0, 1.02]), .6*fine+.4*mid


def fit(s, n, d, head=None):""",1).replace("H=1.66/1024, tris=14000, rough=.86, face=(855, 1008, -72, 50, 58)","H=1.66/1024, tris=14000, rough=.86, face=(855, 1006, -72, 50, 55)")
open('tools/npc5_shape.py','w').write(s)
s=open('tools/make_mob.py').read()
a=s.index("    if n == 'banto': k2 |="); b=s.index('\n',a)+1
s=s[:a]+"    if n == 'banto': k2 |= (nmz == 'Head') & (np.abs(pos[:, 0]) > 36) & (pos[:, 1] > -66) & (pos[:, 2] > 905) & (lu < 128)\n"+s[b:]
s=s.replace("if n == 'banto':      # 羽織の襟","""if n == 'banto':      # 髪：頭の面にも同じ筋を描き、生え際を一本ずつ乱して肌へ溶かす
    from npc5_shape import hair_line, hair_paint
    k = np.flatnonzero(np.isin(nmz, ('Hair', 'Head')) & (pos[:, 2] > 868)); p = pos[k]; hc, rag = hair_paint(p); d = hair_line(p[:, 0], p[:, 1], p[:, 2]); ear = (nmz[k] == 'Head') & (np.abs(p[:, 0]) > 50) & (np.hypot((p[:, 1]-10)/15, (p[:, 2]-921)/20) < 1); a_ = np.where(nmz[k] == 'Hair', 1, np.clip((d+13*rag-6)/4.5, 0, 1)*.94*(~ear))[:, None]; col[k] = col[k]*(1-a_)+hc*a_
    tie = (nmz[k] == 'Hair') & (np.abs(p[:, 1]-51) < 3.4) & (p[:, 2] > 978) & (np.hypot(p[:, 0]/15, (p[:, 2]-992)/13) > .93) & (np.hypot(p[:, 0]/15, (p[:, 2]-992)/13) < 1.3); col[k[tie]] = np.array([150, 172, 182])
if n == 'banto':      # 羽織の襟""",1)
s=s.replace("w*.05, w)\n        else: w = np.where((nm_ == 'Body') & (pos[:, 2] > 420)","w*(.05 if n != 'banto' else np.clip((np.abs(nor[:, 0])-.55)/.2, .02, 1)*np.clip((pos[:, 1]+52)/18, .02, 1)*4), w)\n        else: w = np.where((nm_ == 'Body') & (pos[:, 2] > 420)",1)
open('tools/make_mob.py','w').write(s)
