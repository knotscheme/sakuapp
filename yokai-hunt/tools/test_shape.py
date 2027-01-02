"""腕の形の検査。腕を輪切りにして、太さ（二方向）が元の形の何倍になったかを全部の動きで測る。0.7〜1.3倍を外れたら不合格。
先に rig.py を走らせておく。WORK=作業場所 python tools/test_shape.py hero|oni"""
import sys; who = sys.argv[1]; from anim import *; from motion import ALL; WK = os.environ['WORK']
R = Rig(who); d = np.load(f'{WK}/{who}_rig.npz'); P, F, Wt = d['P'].astype(float), d['F'], d['W']; nm = R.names; assert list(d['names']) == nm; bad = 0
P, ix = np.unique(P.round(3), axis=0, return_index=True); Wt = Wt[ix]      # 同じ点は一度だけ
def rings(k):
    o=[]
    for a,b,us in (('UpperArm','Forearm',(.35,.55,.75,.92)),('Forearm','Hand',(.08,.25,.45,.65,.85))):
        p,q=R.j[a+k],R.j[b+k]; ax=nz(q-p); L=np.linalg.norm(q-p); w=Wt[:,[nm.index(n+k) for n in ('UpperArm','UTwA','UTwB','Elbow','Forearm','FTwA','FTwB','FTwist')]].sum(1)>.5; t=(P-p)@ax/L; r=np.linalg.norm(P-p-np.outer(t*L,ax),axis=1)
        for u in us:
            i=np.flatnonzero(w&(abs(t-u)<.05)&(r<70)); o.append((a[:5]+str(u),i,a,b))
    return o
def dims(X,p,q):
    ax=nz(q-p); Y=X-X.mean(0); Y=Y-np.outer(Y@ax,ax); s=np.linalg.svd(Y,compute_uv=False)/len(Y)**.5; return s[:2]
RG={k:rings(k) for k in 'LR'}

for n, (S, lp, v) in ALL[who]().items():
    w = (1., '')
    for i, q in enumerate(S):
        if i % 2: continue
        D, Q = R.solve(q)
        for k in 'LR':
            for l, ix, a, b in RG[k]:
                if len(ix) < 6: continue
                W_ = Wt[ix]; V = sum(W_[:, j, None]*((P[ix]-R.j[x]) @ D[x].T+Q[x]) for j, x in enumerate(nm) if W_[:, j].any()); r = dims(V, Q[a+k], Q[b+k])/dims(P[ix], R.j[a+k], R.j[b+k])
                for y in r:
                    if abs(np.log(y)) > abs(np.log(w[0])): w = (y, f'{l}{k} {i}コマ')
    ng = not .7 < w[0] < 1.3; bad += ng; print(f'{who:5}{n:11} 太さ {w[0]:.2f}倍 {w[1]}{" ★" if ng else ""}', flush=True)
print(who, '要修正', bad)
