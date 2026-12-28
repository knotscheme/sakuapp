def ed(p,L):
    s=open(p).read()
    for a,b in L: assert s.count(a)==1,(p,s.count(a),a); s=s.replace(a,b)
    open(p,'w').write(s)
s=open('tools/shogatsu_rig.py').read()
a=s.index("    # 袖：腕の線に沿って"); b=s.index("    o = np.isin(nm, ('sleeve', 'sleeve_R'))")
s=s[:a]+'''    # 袖：肩から肘までの短い袖。腕の線に沿って上腕・肘・前腕のつけ根へ渡す
    for q, sg in (('L', 1), ('R', -1)):
        a, b, c = [A(J[n+q], float) for n in ('UpperArm', 'Forearm', 'Hand')]; ax = B.nz(c-a); e = (b-a) @ ax; m = (K == 'sleeve') & (V[:, 0]*sg > 0); s = (V[m]-a) @ ax; w = np.zeros((m.sum(), len(N))); base = np.interp(s, [0, e], [0, 1]); lo = ss(s, e-45, e+55)*(.85 if sg > 0 else .5); w[:, I['UTwA'+q]] = (1-lo)*(1-base); w[:, I['UTwB'+q]] = (1-lo)*base; w[:, I['Elbow'+q]] = lo*(1-.6*ss(s, e, e+70)); w[:, I['FTwA'+q]] = lo*.6*ss(s, e, e+70); W[m] = w
'''+s[b:]
def r(a,b,n=1):
    global s; assert s.count(a)==n,(s.count(a),a); s=s.replace(a,b)
s=s.replace("DG.SHOGATSU","DG.URAGOROMO").replace("shogatsu","uragoromo").replace("初春の獅子の重み","裏衣の重み")
r("np.isin(nm, ('sleeve', 'sleeve_R')); W[o]","np.isin(nm, ('sleeve', 'sleeve_R')); W[o]")
i=s.index("    for a_ in 'FB':\n"); j=s.index("    for q, sg in (('L', 1), ('R', -1)):\n        o_ ="); s=s[:i]+'''    # 襷は胴に付き、肩の上だけ肩に付く
    Wt = WT.copy(); Wt[:, arm] *= .35; Wt /= Wt.sum(1, keepdims=True); up = ss(z, 700, 748)[:, None]; s_ = t_ | o; Vs, Ws = V[s_], W[s_]
    for u_n in ('tasuki', 'bow'): m = K == u_n; W[m] = near(V[m], T, Wt, k=24, r=16)*(1-up[m])+near(V[m], Vs, Ws, k=16, r=10)*up[m]
    m = K == 'tasuki'; W[m] = sm(m, W[m], 12); m = K == 'bow'; W[m] = W[m].mean(0)
    # 腰から下：裂け布は、腰→二本の骨。前垂れ・下げ緒・鈴も一本ずつ揺れる
    def hang(m, P, D, n, v1, v2, up_='Hips'):
        """P[横, 縦]: 布の網。縦の割合 v1 で一本目、v2 で二本目へ渡す"""
        q, l = P.shape[:2]; j = cKDTree(P.reshape(-1, 3)).query(V[m])[1] % l; v = j/(l-1); f1, f2 = ss(v, v1-.10, v1+.22), ss(v, v2-.18, v2+.20); W[m] = 0; W[m, I['Hips']] = 1-f1; W[m, I[n]] = f1*(1-f2); W[m, I[n+'2']] = f1*f2; c = P.mean(0); a, b, e = c[int(v1*(l-1))], c[int(v2*(l-1))], c[-1]; d = B.nz(D[:, l//2].mean(0)*[1, 1, 0]); piv[n] = A([a, b, d]); piv[n+'2'] = A([b, e, d])
    for q in 'LR':
        for c in 'ABCD': m = np.char.startswith(K.astype(str), f'suso{c}{q}'); hang(m, k[f'sp_{c}{q}'], k[f'sn_{c}{q}'], f'Suso{c}{q}', .06, .50)
    hang(K == 'mae', k['sp_mae'], k['sn_mae'], 'Mae', .08, .52)
    m = K == 'sage'; f = ss(z, 505, 478); W[m, I['Hips']] = (1-f)[m]; W[m, I['Sage']] = f[m]; m = K == 'wa'; f = ss(z, 500, 470)*.5; W[m, I['Hips']] = (1-f)[m]; W[m, I['Sage']] = f[m]; m = K == 'suzu'; W[m, I['Rei']] = 1
    m = K == 'kata'; W[m, I['ShL']] = .62; W[m, I['UTwAL']] = .38      # 肩当ては形を保ったまま、肩と一緒に動く
'''+s[j:]
i=s.index("    m = K == 'neckrope'"); j=s.index("    m = np.isin(K, ('head', 'hairs'))"); s=s[:i]+s[j:]
i=s.index("    m = K == 'men'"); j=s.index("    for u_n in ('ura_hakama', 'ura_torso')"); s=s[:i]+s[j:]
r("    for q, sg in (('L', 1), ('R', -1)):\n        o1 = o &","    for q, sg in (('L', 1), ('R', -1)):\n        o1 = o &")
r("W[m] = near(V[m], BV, BW, k=4, r=1.5)","W[m] = near(V[m], BV, BW, k=4, r=1.5)")
r("    if 'ShL' not in B.J: B.J['ShL'] = A(B.J['UpperArmL'], float)      # 肩掛けの親\n","")
r("part, names = k['V'].astype(float), k['F'], k['part'], k['names']; K = k['w'][part]","part, names = k['V'].astype(float), k['F'], k['part'], k['names']; K = k['w'][part]")
open('tools/uragoromo_rig.py','w').write(s)
ed('tools/dangle.py',[("HIT = ('Sode', 'Fusa', 'Cape', 'Nawa')","""# 裏衣。Suso: 腰から下の裂け布八枚（二節ずつ）、Mae: 前の長い垂れ、Sage: 組紐の先、Rei: 左腰の鈴（つけ根と先は uragoromo_rig が形から決める）
URAGOROMO = {
    **{f'Suso{c}{q}': ('Hips', None, None, 30., 6.5, .8, 66, None) for c in 'ABCD' for q in 'LR'}, **{f'Suso{c}{q}2': (f'Suso{c}{q}', None, None, 17., 5.5, .8, 40, None) for c in 'ABCD' for q in 'LR'},
    'Mae': ('Hips', None, None, 26., 6.5, .9, 70, None), 'Mae2': ('Mae', None, None, 15., 5.5, .9, 40, None),
    'Sage': ('Hips', (44, -90, 505), (63, -104, 345), 14., 5., 1., 62, (0, -1, 0)), 'Rei': ('Hips', (88, -66, 500), (93, -84, 440), 40., 5., 1., 40, (.6, -.8, 0)),
}
HIT = ('Sode', 'Fusa', 'Cape', 'Nawa', 'Suso', 'Mae', 'Mae2', 'Sage')"""),("CAPS = {'kyubi': CAP,","CAPS = {'kyubi': CAP, 'uragoromo': [('Hips', 'Chest', 88., 80.), ('ThighL', 'ShinL', 84., 74.), ('ThighR', 'ShinR', 84., 74.), ('ShinL', 'FootL', 72., 46.), ('ShinR', 'FootR', 72., 46.)],")])
