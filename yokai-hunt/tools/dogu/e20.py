p='tools/nanashi_shape.py'; s=open(p).read()
def r(a,b,c=1):
    global s
    assert s.count(a)==c,(a,s.count(a)); s=s.replace(a,b)
r("R = np.stack([C-S*ww[:, None], C+N*(ww*th)[:, None], C+S*ww[:, None], C-N*(ww*th*.5)[:, None], C-S*ww[:, None]])","O = nz((C-c0)/R0**2) if surf else N*0; dp = O*(ww**2/80)[:, None]; R = np.stack([C-S*ww[:, None]-dp, C+(O if surf else N)*(ww*th*(.6 if surf else 1))[:, None], C+S*ww[:, None]-dp, C-(O if surf else N)*(ww*th*.5)[:, None], C-S*ww[:, None]-dp])")
r("[.98, .99, 1.08, 1.20, 1.36, 1.45, 1.95, 2.16]","[.98, 1.0, 1.14, 1.36, 1.48, 1.54, 1.95, 2.16]")
r("((0, 25, 9.5, 11.5, 1.035), (1, 31, 5, 8, 1.065), (2, 21, 2, 3.6, 1.085))","((0, 31, 8.5, 10, 1.03), (1, 37, 4.5, 7, 1.055), (2, 27, 1.6, 3.2, 1.075))")
r("((-26, 70, 2.8, 8), (-20, 98, 3.2, 12), (-6, 88, 2.4, 16), (6, 104, 3.4, 11), (16, 76, 2.6, 18), (24, 92, 3., 10))","((-30, 84, 2.2, 7), (-22, 106, 2.8, 12), (10, 112, 2.6, 13), (22, 92, 2.2, 18))"); r("z0 = 846 if y < 0 else 834; P = [(sg*45, y, z0), (sg*51, y+1, z0-L*.2)","z0 = 866 if y < 0 else 852; P = [(sg*40, y-2, z0), (sg*50.5, y+1, z0-L*.2)")
r("y = -15-np.where(c > 0, 72.5, 67)*c;","y = -15-np.where(c > 0, 66, 67)*c; cy = -83+13*np.abs(np.clip(x/38.5, -1, 1))**2.6-2.6; y = np.where((c > 0) & (np.abs(x) < 40), np.minimum(y, cy), y); y[1:-1] = np.where(np.abs(np.abs(x[1:-1])-42) < 6, (y[:-2]+y[2:])/2, y[1:-1]);")
r("+1.5*np.sin(X*.21)+1.2*np.sin(X*.5))","+1.3*np.sin(X*.13+1)+.7*np.sin(X*.37)-3.2*np.exp(-((X-24)/1.8)**2))")
r("F = F[~((q[:, 2] > 684) & (np.abs(q[:, 0]) < np.interp(q[:, 2], [684, 764], [2, 36])))]","F = F[~((q[:, 2] > 668) & (np.abs(q[:, 0]) < np.interp(q[:, 2], [668, 684, 764], [2, 17, 47])))]")
r("lambda t, j: 5.5+1.5*np.sin(t*5+j*.9)*(j > 5)+1.3*(j > 8)-(j == 11)*1.5","lambda t, j: 5.*min(1, .35+j/8)+1.5*np.sin(t*5+j*.9)*(j > 5)+1.3*(j > 8)-(j == 11)*1.5"); r("a, b = A([128, 30, 612.]), A([139, 34, 538.])","a, b = A([130, 31, 598.]), A([139, 34, 538.])")
r("(((-18, 59, 505), (4, 62, 526)), ((-8, 60, 503), (14, 62, 524)), ((-2, 58, 528), (20, 57, 520)))","(((-22, 56, 503), (-3, 59, 528)), ((-11, 58, 501), (9, 60, 527)), ((1, 58, 501), (20, 57, 525)), ((-24, 54, 517), (24, 54, 512)))")
r("""    V = V.copy()
    for _ in range(it): d = _sd.at(V); k = d < off; V[k] += _sd.grad(V[k], 4.)*np.minimum(off-d[k], 8)[:, None]
    return V
""","""    V = V.copy()
    for _ in range(it): d = _sd.at(V); k = d < off; V[k] += _sd.grad(V[k], 4.)*np.minimum(off-d[k], 8)[:, None]
    return V
def push2(P, off=2.6):
    \"\"\"網（横 i, 縦 j）ごと外へ出し、出した量をなだらかにつなぐ\"\"\"
    from scipy import ndimage as ndi
    sh = P.shape; D = push(P.reshape(-1, 3), off).reshape(sh)-P; m = np.linalg.norm(D, axis=-1); D2 = np.stack([ndi.gaussian_filter(D[..., i], 1.6, mode='nearest') for i in range(3)], -1); k = ndi.gaussian_filter(ndi.maximum_filter(m, 5), 1.5); l = np.linalg.norm(D2, axis=-1); D2 = D2*(k/np.maximum(l, 1e-6)).clip(0, 2.2)[..., None]; return push((P+D2).reshape(-1, 3), off*.6, 2).reshape(sh)
""")
r("V, F, U = grid(P, flip=sg > 0); V = push(V)\n","V, F, U = grid(push2(P), flip=sg > 0)\n"); r("V, F, U = grid(P); F = out(V, F); V = push(V); put('sleeve', V","P = push2(P); P[-1] = P[0]; V, F, U = grid(P); F = out(V, F); put('sleeve', V")
open(p,'w').write(s)
