p='tools/nanashi_shape.py'; s=open(p).read()
def r(a,b,c=1):
    global s
    assert s.count(a)==c,(a,s.count(a)); s=s.replace(a,b)
r("V, F, U = grid(push2(P), flip=sg > 0)","P = push2(P); V, F, U = grid(P, flip=sg > 0); U = arc(P)")
r("P = np.concatenate([Pc, Pc[:1]]); V = P.reshape(-1, 3);","P = np.concatenate([Pc, Pc[:1]]); V = P.reshape(-1, 3); U = arc(P);")
r("P = np.concatenate([P, P[:1]], 0); V, F, U = grid(P); F = out(V, F); k = V","P = np.concatenate([P, P[:1]], 0); V, F, U = grid(P); U = arc(P); F = out(V, F); k = V")
r("def push2(P, off=2.6):","""def arc(P):
    \"\"\"網の絵の座標を、実際の長さの割合で割り振る（急な面の絵が伸びないように）\"\"\"
    f = lambda ax: np.r_[0, np.cumsum(np.percentile(np.linalg.norm(np.diff(P, axis=ax), axis=-1), 75, axis=1-ax)+.05)]; a, b = f(0), f(1); return np.stack(np.meshgrid(a/a[-1], b/b[-1], indexing='ij'), -1).reshape(-1, 2)
def push2(P, off=2.6):""")
r("sink = np.clip((e-.80)/.20, 0, 1)*np.clip(D_-.4, 0, 9)","sink = np.clip(D_-2.6+2.2*np.clip((e-.75)/.25, 0, 1), 0, 14)")
r("np.linspace(-1.26, 1.26, nb)","np.linspace(-1.41, 1.41, nb)"); r("((0, 25, 6.2, 7.2, 1.03), (1, 34,","((0, 29, 6.2, 7.2, 1.03), (1, 37,")
r("[1.0, 1.03, 1.18, 1.40, 1.56, 1.62, 1.50, 1.80, 2.02, 2.20]","[1.0, 1.03, 1.18, 1.40, 1.50, 1.42, 1.42, 1.72, 2.02, 2.20]")
r("    h = np.max(h, 0); h = np.max","    h = .35*np.max(h, 0)+.65*h[1]; h = np.max"); r("across=4, thick=4.","across=4, thick=3.4")
open(p,'w').write(s)
