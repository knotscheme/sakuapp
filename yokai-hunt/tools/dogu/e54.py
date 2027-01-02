def ed(p,L):
    s=open(p).read()
    for a,b in L: assert s.count(a)==1,(a,s.count(a)); s=s.replace(a,b)
    open(p,'w').write(s)
ed('tools/nanashi_make.py',[
("DEC = dict(tabi=1300, knot=260, knot_b=300, hakama=4300, sleeve=1900,","DEC = dict(tabi=950, knot=260, knot_b=300, hakama=3300, sleeve=1600,"),
("\n\ndef pack(ps, W):","""
for w_ in sorted({p['w'] for p in P if p['name'] == 'lock'}):      # 毛束は房ごとまとめて減らす
    L_ = [p for p in P if p['name'] == 'lock' and p['w'] == w_]; o = np.cumsum([0]+[len(p['V']) for p in L_]); q = dict(L_[0]); UV_ = []
    for p in L_:
        u = p['UV'].copy()
        if p.get('rep'): v = u[:, 1]*max(p['rep'], .2); u[:, 1] = 1-np.abs((v % 2)-1)
        UV_.append(u)
    q.update(V=np.concatenate([p['V'] for p in L_]), F=np.concatenate([p['F']+o[i] for i, p in enumerate(L_)]), UV=np.concatenate(UV_), rep=None); simplify(q, int(len(q['F'])*.66)); P = [p for p in P if not (p['name'] == 'lock' and p['w'] == w_)]; P.insert(len(P)-1, q)
for nm, n_, d_ in (('hakama', 700, 2.6), ('sleeve', 420, 2.4), ('torso_front', 260, 2.4), ('torso_back', 260, 2.4), ('kyahan', 160, 1.6)):      # 裏地：口や合わせ目が開いても、向こうが透けないように
    for p in [p for p in P if p['name'].replace('_R', '') == nm or p['name'] == nm]:
        q = dict(p); q.update(rep=None, V=p['V'].copy(), UV=p['UV'].copy(), F=p['F'].copy()); simplify(q, n_); N_ = normals(q['V'], q['F'].astype(np.int32)); _, iv = np.unique(np.round(q['V'], 2), axis=0, return_inverse=True); iv = iv.ravel(); S_ = np.zeros((iv.max()+1, 3)); np.add.at(S_, iv, N_); S_ /= np.linalg.norm(S_, axis=1, keepdims=True)+1e-9
        q.update(V=q['V']-S_[iv]*d_, F=q['F'][:, ::-1], name='ura_'+p['name'], mat='inner', tex='extra', wh=(48, 48), share='ura', w='ura_'+p['w'], right=False); P.insert(len(P)-1, q)


def pack(ps, W):""")])
ed('tools/nanashi_rig.py',[("    W = limit(W); np.savez","""    for u in sorted({str(q) for q in K if str(q).startswith('ura_')}): m, o = K == u, K == u[4:]; W[m] = near(V[m], V[o], W[o], k=6, r=4)
    W = limit(W); np.savez""")])
