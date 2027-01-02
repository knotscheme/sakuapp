p='tools/nanashi_shape.py'; s=open(p).read()
def r(a,b,c=1):
    global s
    assert s.count(a)==c,(a,s.count(a)); s=s.replace(a,b)
i=s.index("def surf("); j=s.index("def build_tasuki():")
s=s[:i]+'''def surf():
    from scipy.spatial import cKDTree
    Q = []
    for p in PARTS:
        if p['name'].startswith(('torso', 'sleeve')) and not p['name'].startswith('sleeve_cap'): V, F = p['V'], p['F']; a, b, c = V[F[:, 0]], V[F[:, 1]], V[F[:, 2]]; Q += [V, (a+b+c)/3, (a+b)/2, (b+c)/2, (a+c)/2]
    return cKDTree(np.concatenate(Q))
def strap(name, C, D, wid, tr, wh, off=4.2, n=72, across=4, thick=4., w='tasuki'):
    """布のいちばん外の面に沿う帯。C: 通る点, D: その点での外向き"""
    d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(A(C, float), axis=0), axis=1))]; P, L = spline(C, n); D = nz(np.stack([pchip(d, A(D, float)[:, i])(np.linspace(0, d[-1], n)) for i in range(3)], 1)); t = np.arange(-26, 26, .8)
    T0 = nz(np.gradient(P, axis=0)); S0 = nz(np.cross(T0, D)); h = []
    for sd in (-.35, 0, .35): G = (P+S0*wid*sd)[:, None]+D[:, None]*t[None, :, None]; k = tr.query(G.reshape(-1, 3))[0].reshape(n, -1) < off; h.append(np.where(k.any(1), t[len(t)-1-k[:, ::-1].argmax(1)], 0))
    from scipy import ndimage as ndi
    h = np.max(h, 0); h = np.maximum(ndi.gaussian_filter1d(ndi.maximum_filter1d(h, 5, mode='wrap'), 1.8, mode='wrap'), h*.6+.4*ndi.gaussian_filter1d(h, 2, mode='wrap')); q = P+D*h[:, None]; q[-1] = q[0]
    T = nz(np.gradient(q, axis=0)); T[0] = T[-1] = nz(T[0]+T[-1]); N = nz(D-(D*T).sum(1, keepdims=True)*T); Sd = np.cross(T, N); u = np.linspace(-1, 1, across+1); R = q[None]+Sd[None]*(u*wid/2)[:, None, None]+N[None]*(.8-1.6*u*u+.5*np.cos(u*7))[:, None, None]
    ring = np.concatenate([R, R[::-1]-N[None]*thick, R[:1]], 0); V, F, U = grid(ring); c = V[F].mean(1)-(q-N*thick/2)[F % n].mean(1); F = F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])*c).sum() > 0 else F[:, ::-1]; put(name, V, F, np.c_[np.clip(U[:, 0]*(2*across+2)/across, 0, 1), U[:, 1]], wh, mat='red', w=w)
'''+s[j:]
i=s.index("    sd = surf(); back"); j=s.index("    c = A(fr(83, 684))")
s=s[:i]+'''    tr = surf(); back = lambda x, z: (x, float(tsurf(x, z, 1)), z); fr = lambda x, z: (x, float(tsurf(x, z, -1)), z)
    for sg in (1, -1):      # 前の肩 → 脇の下 → 背中で交わり → 反対の肩
        P = [((sg*60, -10, 752), (sg*.1, -.6, .8)), (fr(sg*71, 735), (sg*.2, -.9, .4)), (fr(sg*80, 706), (sg*.3, -1, .1)), ((sg*88, -56, 672), (sg*.35, -1, 0)), ((sg*92, -42, 640), (sg*.35, -1, 0)), ((sg*92, -20, 616), (0, -.7, -.7)), ((sg*92, 12, 607), (0, 0, -1)), ((sg*89, 36, 611), (0, .8, -.5)), (back(sg*74, 622), (sg*.2, 1, 0)), (back(sg*40, 650), (0, 1, 0)), (back(0, 686-sg*1.5), (0, 1, 0)), (back(-sg*34, 717), (0, 1, .1)), (back(-sg*56, 742), (0, .8, .5)), ((-sg*62, 12, 754), (0, .1, 1)), ((-sg*60, -10, 752), (0, -.6, .8))]
        strap('tasuki'+('L' if sg > 0 else 'R'), [q[0] for q in P], [q[1] for q in P], 14.5, tr, (70, 760), off=4.4 if sg > 0 else 6.4)
'''+s[j:]
s=s.replace("c = A(fr(83, 684))-[0, 9, 0]","c = A(fr(84, 684))-[-1, 14, 0]")
r("shell_(b, q)-c0)/R0); e =","shell_(b, q)-c0)/R0); r1 = r1-.03*(abs(b) < .15); e =")
open(p,'w').write(s)
