"""陽子の母（haha）。昭和四十年、白い割烹着の下に紺鼠の着物。女将・澪の頭と体の組み方を写し、割烹着・結び紐・帯・下駄だけを新しく作る。単位は npc8_shape.py と同じ"""
import os, numpy as np
from sculpt import *
A = np.array; N8 = lambda: __import__('npc8_shape'); st = lambda u: (lambda v: v*v*(3-2*v))(np.clip(u, 0, 1))
ID = 'haha'
P = dict(CX=512.5, SY=172, BX=349.5, H=1.58/1040, tris=17600, rough=.88, tex=int(os.environ.get("TEXN", 2048)), face=(877, 1030, -72, 60, 52), eye=(24, 948), nose=(919, -76, 7), mouth=901, eyew=16)
EAR = (49, 9, 936); HAND = ((102, 14, 800), (176, 8, 668), (236, -6, 540)); LEG = ((44, 0, 500), (44, -2, 285), (42, 10, 60), (5, -88, -58), (0, 40, -58), 130)
ARM = ([(550, 200, 12), (560, 204, 30), (574, 206, 42), (600, 193, 52), (630, 173, 56), (660, 158, 51), (690, 144, 46), (720, 134, 41), (750, 123, 36), (780, 110, 34), (808, 95, 32)], [(226, -3, 572), (238, -7, 538)], (251, -13, 508),
       [(4, 16), (4, 28), (5, 35), (9, 41), (14, 43), (17, 43), (18, 44), (19, 45), (20, 46), (20, 44), (20, 34)], 6, None, .1, .94)
KAO = dict(z=((870, 896, 921, 951, 1016), (877, 899.5, 920, 948, 1026)), w=(8, 15.5, 23, 31, 36.5, 40, 43, 45.5, 47.5, 48, 45.5, 37, 14), dy=0, ear=(49, 9, 936))
HL = ((-80, -64, -59, -54, -47, -38, -26, -14, 0, 16, 22, 27, 33, 90), (1006, 1005, 998, 985, 969, 957, 950, 948, 952, 953, 940, 918, 900, 896))
HANA = ((913, 916, 918.5, 922, 927, 933, 939, 945, 953, 964), (-69.5, -73, -75.6, -76.2, -74.4, -70.8, -67.8, -65.9, -65.7, -65))
PX = -13.      # 髪の分け目
EDGE = lambda z: np.interp(z, (280, 300, 380, 450, 520, 570, 596, 612, 630, 660, 830), (88, 86, 75, 65, 54, 46, 40, 34, 42, 47, 47))      # 後ろの開きの、半幅
NECK = lambda z: np.interp(z, (784, 790, 850, 870), (46, 48, 60, 62))      # 前の四角い襟ぐり
KAP = [(0, -11, 276, 131, 103), (0, -11, 300, 130, 102), (0, -11, 390, 126, 99), (0, -10, 480, 119, 94), (0, -9, 560, 107, 91), (0, -8, 604, 101, 88), (0, -7, 660, 99, 88), (0, -4, 720, 102, 91), (0, 0, 755, 101, 88), (0, 8, 792, 95, 77), (0, 17, 824, 77, 58), (0, 26, 848, 62, 43), (0, 34, 866, 48, 32)]
grid = lambda s: np.meshgrid(*[(s.lo[i]+s.h*np.arange(s.n[i])).astype(np.float32) for i in range(3)], indexing='ij', sparse=True)


# 顔は、娘の陽子の頭を写す（母娘なので似ている）。目の高さ・あご先・目の間が設計図に合う大きさにし、口元を少し長く、頬を少し細くして、大人の顔にする
def yoko(names, me=False):
    """陽子の部品（仕上がりの形）を、母の寸法へ → 点・三角・絵の座標・絵の組・元の番号"""
    d = np.load(os.environ.get('YOKO', os.environ['WORK']+'/yoko/w/yoko_final.npz')); ids = [list(d['names']).index(q) for q in names]; m = np.isin(d['part'], ids); k = np.flatnonzero(m); r = np.full(len(m), -1); r[k] = np.arange(len(k)); F = r[d['F'][np.isin(d['fpart'], ids)]]
    return utsusu(d['V'][k].astype(float)), F, d['uv'][k].astype(float), k


def utsusu(V):
    x, y, z = V.T; u = z-819; w = 1-.045*st((812-z)/30)*st((z-752)/10)*st((22-y)/14); Z = 946+np.where(u > 0, u*1.24, u*1.235); return np.c_[x*1.245*w, y*1.24-7.5, Z]


def head():
    """頭（首・口の中も）と、目玉。目鼻のまわりは細かいまま残して軽くする"""
    import bpy, bmesh
    out = []
    for nm, ps, n_ in (('Head', ('head', 'mouth'), 11500), ('Me', ('eye_L', 'eye_R'), 2304)):
        V, F, _, _ = yoko(ps); V = narasu(V) if nm == 'Head' else V; me = bpy.data.meshes.new('h'); me.from_pydata(V.tolist(), [], F.tolist()); o = bpy.data.objects.new('h', me); bpy.context.collection.objects.link(o); b = bmesh.new(); b.from_mesh(me); bmesh.ops.remove_doubles(b, verts=b.verts, dist=.02)
        if nm == 'Head': b.verts.ensure_lookup_table(); kd = fuchi(A([v.co for v in b.verts])); bmesh.ops.delete(b, geom=[v for v, q in zip(b.verts, kd) if q < 8], context='VERTS')      # あごの下と耳の後ろの縁は、首と一続きの肌（Kubi）が受け持つ
        b.to_mesh(me); b.free(); v = np.array([q.co for q in me.vertices]); g = o.vertex_groups.new(name='g'); w = 1-(1-st((np.hypot((np.abs(v[:, 0])-22)/25, (v[:, 2]-946)/17)-.72)/.6))*(v[:, 1] < -8)-.8*np.exp(-(v[:, 0]/24)**4-((v[:, 2]-908)/24)**4)*(v[:, 1] < -30)
        for i, q in enumerate(w.clip(0, 1)): g.add([i], float(q), 'REPLACE')
        bpy.context.view_layer.objects.active = o; m = o.modifiers.new('d', 'DECIMATE'); m.ratio = min(1., n_/len(me.polygons)); m.use_symmetry = False
        if nm == 'Head': m.vertex_group = 'g'; m.vertex_group_factor = 1.5
        bpy.ops.object.modifier_apply(modifier='d'); me = o.data; me.calc_loop_triangles(); V = np.array([q.co for q in me.vertices]); F = np.array([t.vertices for t in me.loop_triangles]); print(nm, len(F)); out.append((nm, (V, F), None)); bpy.data.objects.remove(o)
    s_ = kubi(); out.append(('Kubi', s_, .12)); return out


MIMI = lambda x, y, z: (np.abs(x) > 46.5+np.clip(z-950, 0, 9)*.1) & (y > -5) & (z > 913)      # 耳


def hoho(p):
    """頬・こめかみ・口の横の重み（目・眉・鼻・口・耳は 0）。面と色を、なめらかにする所"""
    x, y, z = A(p, float).T; a = np.abs(x); e = np.hypot((a-23)/np.where(a > 23, 13, 19), (z-946)/np.where(z > 946, 11, 13)); e = e+1.5*st((y+44)/12); m = np.hypot(a/18.5, (z-901)/9.5); mi = np.hypot(np.maximum(-4-y, 0), np.maximum(913-z, 0))
    return st((a-11)/7)*st((e-1)/.28)*st((m-1)/.24)*st((z-868)/10)*st((985-z)/12)*np.where(MIMI(x, y, z), 0, np.where(a > 43, st((mi-1)/6), 1))*st((14-y)/10)


def fuchi(p):
    """頭の面の、下と後ろの縁からの近さ（耳は遠い扱い）"""
    from scipy.spatial import cKDTree
    global _FU
    if '_FU' not in globals():
        V, F, _, _ = yoko(('head',)); _, i, r = np.unique(np.round(V/.02).astype(int), axis=0, return_index=True, return_inverse=True); V = V[i]; F = r.ravel()[F]; e, c = np.unique(np.sort(np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]), 1), axis=0, return_counts=True); q = V[e[c == 1]].mean(1); q = q[(q[:, 2] < 962) & (q[:, 1] > -27)]; T_ = cKDTree(q); o = V.copy(); w = st((30-T_.query(V)[0])/14)*st((V[:, 1]+34)/14)*~MIMI(*V.T)*(V[:, 2] < 935); w2 = hoho(V); w2[np.unique(e[c == 1])] = 0; w[np.unique(e[c == 1])] = 0
        from scipy.sparse import coo_matrix; n = len(V); M = coo_matrix((np.ones(2*len(e)), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), (n, n)).tocsr(); dg = np.asarray(M.sum(1)).clip(1)
        w = w*np.maximum(st((-(V[:, 2]-np.interp(V[:, 1], (-60, -40, -23, -10, 0, 12), (872, 876, 886, 899, 912, 918))))/5), st((V[:, 1]-10)/6)); w[np.unique(e[c == 1])] = 0      # えらの角より上は、陽子の形のまま
        for k_ in range(30): V = V+(np.asarray(M @ V)/dg-V)*(.5 if k_ % 2 == 0 else -.45)*w[:, None]
        for k_ in range(24): V = V+(np.asarray(M @ V)/dg-V)*(.5 if k_ % 2 == 0 else -.52)*w2[:, None]      # 縮まないならし
        a, z_ = np.abs(V[:, 0]), V[:, 2]; w3 = st((a-35.6)/2.4)*st((47.5-a)/3)*st((z_-931)/6)*st((963-z_)/6)*(V[:, 1] < -14)*~MIMI(*V.T)
        for _ in range(110): V = V+(np.asarray(M @ V)/dg-V)*.5*w3[:, None]      # 目尻の横の凹みを、まわりの高さまで埋める
        _FU = (V, F, T_, cKDTree(o))      # えらの下のでこぼこを、ならす
    d = _FU[2].query(p)[0]; return np.where(MIMI(*A(p).T), 99., d)


o_ = lambda s, m: s.f[m]


def narasu(V):
    fuchi(np.zeros((1, 3))); d, j = _FU[3].query(V); return np.where((d < .05)[:, None], _FU[0][j], V)


def kubi():
    """首・あごの下・耳の後ろ・襟足を、一枚の肌で。頭の面を縁の内側まで写し取り、首へなだらかに溶かす"""
    from scipy.spatial import cKDTree
    s = Field((-70, -62, 800), (70, 80, 990), 1.5); s.loft([(0, 17, 806, 62, 36), (0, 16, 816, 49, 33), (0, 14.5, 826, 38, 30), (0, 12.5, 838, 30, 27.5), (0, 10, 851, 26, 26), (0, 8, 864, 24.8, 25.5), (0, 6.5, 878, 25.2, 26.5), (0, 6, 892, 27.5, 29), (0, 6, 905, 30, 32)], 9, p=2.05)      # 細く長め。肩へなだらかに落ちる
    for g in (1, -1): s.path([(g*30, 14, 904), (g*20, 4, 880), (g*13.5, -6, 858), (g*7.5, -12, 838)], (7.5, 6.7, 6.2, 5.6), 10, mir=False)      # 耳の後ろから喉もとへの筋は、うっすらと
    s.ell((0, -24, 824), (6, 6, 7), 8, mir=False, sub=True)      # 喉もとのくぼみ
    s.ell((0, 10, 938), (45, 47, 41), 14, mir=False); s.f = ndi.gaussian_filter(s.f, 2.8)
    V, F = (fuchi(np.zeros((1, 3))), _FU)[1][:2]; T = V[F]; n = normals(V, F)[F]; w = np.random.default_rng(3).dirichlet((1, 1, 1), 14*len(F)).reshape(14, -1, 3); Q = np.einsum('kfi,fij->kfj', w, T).reshape(-1, 3); N_ = np.einsum('kfi,fij->kfj', w, n).reshape(-1, 3); k = ~MIMI(*Q.T); Q, N_ = Q[k], N_[k]; N_ /= np.linalg.norm(N_, axis=1, keepdims=True)
    if (N_[:, 1]*(Q[:, 1]-5)).mean() < 0: N_ = -N_
    X, Y, Z = np.meshgrid(*[s.lo[i]+s.h*np.arange(s.n[i]) for i in range(3)], indexing='ij'); m = (Z > 850) & (Z < 985); p = np.c_[X[m], Y[m], Z[m]]; d, j = cKDTree(Q).query(p, k=6, workers=2); w = 1/(d+.3)**2; w /= w.sum(1, keepdims=True); sg = ((p[:, None]-Q[j])*N_[j]).sum(2); sg = (sg*w).sum(1); u = fuchi(Q)[j[:, 0]]; t = np.sqrt(np.maximum(d[:, 0]**2-sg**2, 0)); h = np.where(np.abs(sg) < 6, sg, np.sign(sg)*d[:, 0])+5.5*(1-st(u/9))+.25; h = np.where((u < 3) & (t > 1), np.maximum(h, 0)+t*1.5, h); h = np.where((sg < 0) & (d[:, 0] > 12), np.maximum(h, o_(s, m)), h)
    o = s.f[m]; q = np.clip(.5+.5*(o-h)/9, 0, 1); e = o*(1-q)+h*q-9*q*(1-q)*np.where(u < 40, st((13-u)/6), 0); s.f[m] = e; f = ndi.gaussian_filter(s.f, 1.9); b = np.zeros_like(s.f); b[m] = st((10-u)/4); b[Z <= 850] = 1; s.f = (f*b+s.f*(1-b)).astype(np.float32)
    v, f = s.mesh(.5); g = fuchi(v); d, j = cKDTree(Q).query(v); sg = ((v-Q[j])*N_[j]).sum(1); k = ~((fuchi(Q[j]) > 13) & (sg < 1.2)); f = f[k[f].all(1)]; i, r = np.unique(f, return_inverse=True); return clean(v[i], r.reshape(-1, 3).astype(np.int32))


def awase(P, N, part):
    """顔と首の境の、面の向きをそろえる（境で陰が割れないように）。part: 点ごとの部品の名"""
    from scipy.spatial import cKDTree
    N = N.copy()      # 頬は、軽くする前の面から、なだらかな向きを引く
    fuchi(np.zeros((1, 3))); V, F = _FU[:2]; c = V[F].mean(1); cr = np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]]); g = ~MIMI(*c.T); c, cr = c[g], cr[g]; k = np.flatnonzero(part == 'Head'); q = hoho(P[k]); k = k[q > 0]; q = q[q > 0][:, None]; d, j = cKDTree(c).query(P[k].astype(float), k=260, workers=2); t = (cr[j]*np.exp(-(d/6.5)**2)[..., None]).sum(1); t /= np.linalg.norm(t, axis=1, keepdims=True)+1e-9; t *= np.sign((t*N[k]).sum(1, keepdims=True)); m = N[k]*(1-q)+t*q; N[k] = m/np.linalg.norm(m, axis=1, keepdims=True)
    k = np.flatnonzero(np.isin(part, ('Head', 'Kubi')) & (P[:, 2] < 972) & (P[:, 1] > -45) & (P[:, 2] > 840)); k = k[~MIMI(*P[k].T.astype(float))]; hd = part[k] == 'Head'; p = P[k].astype(float); u, i = np.unique(np.round(p*20).astype(int), axis=0, return_index=True)
    b = np.where(hd, cKDTree(p[~hd]).query(p)[0], cKDTree(p[hd]).query(p)[0]); w = st((13-b)/9)[:, None]; m = N[k].astype(float)
    for _ in range(3):
        t = cKDTree(p[i]); d, j = t.query(p, k=14, workers=2); g = np.exp(-(d/5.5)**2)[..., None]; q = (m[i][j]*g).sum(1); q /= np.linalg.norm(q, axis=1, keepdims=True)+1e-9; m = m*(1-w)+q*w; m /= np.linalg.norm(m, axis=1, keepdims=True)+1e-9
    N = N.copy(); N[k] = m; return N


def hoho_iro(p, q):
    """頬の色むらを取る。まわりの肌の大きな色へ寄せ、細かい質感だけ残す"""
    from scipy.spatial import cKDTree
    w = np.maximum(hoho(p)*st((fuchi(p)-9)/12), st((p[:, 2]-957)/7)*st((9-np.abs(p[:, 0]))/3)*(p[:, 1] < 0)); w = np.maximum(w, st((p[:, 2]-966)/6)*(p[:, 1] < 0)); k = np.flatnonzero(w > .02); r = np.random.default_rng(5); g = r.choice(np.flatnonzero(w > .5), 9000); G, C = p[g].astype(float), q[g]; b = r.choice(9000, 1500, replace=False); t = np.zeros_like(C)
    for i in range(0, 9000, 1500): d = ((G[i:i+1500, None]-G[b][None])**2).sum(2); e = np.exp(-d/18**2); t[i:i+1500] = e @ C[b]/e.sum(1, keepdims=True)
    T_ = cKDTree(G); d, j = T_.query(p[k], k=48, workers=2); e = np.exp(-(d/4)**2)+1e-9; e = (e/e.sum(1, keepdims=True))[..., None]; o = q.copy(); f = w[k, None]; o[k] = q[k]*(1-f)+((t[j]*e).sum(1)+(q[k]-(C[j]*e).sum(1))*.5)*f; return o


def mayu(a, left, z):
    """母の眉：細め、ゆるい山、眉尻へ細る。下地をごく薄く敷き、毛を一本ずつ描く（濃さ 0..1）"""
    X_ = (9.5, 13, 17, 24, 31, 36, 39.5); cy = lambda q: np.interp(q, X_, (959.4, 960.6, 961.7, 962.9, 962.0, 959.9, 957.8)); hw = lambda q: np.interp(q, X_, (1.2, 1.9, 2.2, 1.85, 1.3, .8, .2)); o = st((hw(a)+1.1-np.abs(z-cy(a)))/2.2)*st((a-8.5)/6)*st((40.5-a)/3)*.40
    for sd in (0, 1):
        r = np.random.default_rng(21+sd); k = np.flatnonzero((left == bool(sd)) & (a > 6) & (a < 44) & (np.abs(z-961) < 9))
        for u in np.sort(r.random(120)):
            x0 = 9.8+28.5*u; v = r.uniform(-1, 1); an = np.radians(np.interp(u, (0, .12, .35, .7, 1), (72, 50, 26, 2, -22))-v*14*(u > .2)+r.normal(0, 5)); L = np.interp(u, (0, .2, .7, 1), (3.2, 5.0, 5.2, 3.6))*r.uniform(.8, 1.15); z0 = cy(x0)+v*hw(x0)*.85-np.sin(an)*L*.45; c, s_ = np.cos(an), np.sin(an); dx, dz = a[k]-x0, z[k]-z0; t = (dx*c+dz*s_)/L; e = np.abs(-dx*s_+dz*c+.35*(t-.5)**2); w = .34*(1-.7*np.clip(t, 0, 1)); f = st((w+.22-e)/.36)*(t > -.02)*(t < 1)*r.uniform(.42, .72); o[k] = 1-(1-o[k])*(1-f)
    return np.minimum(o, .88)


def momi(a, left, y, z):
    """耳の前の生え際。髪の下から細い毛が下り、先は肌に消える（濃さ 0..1）"""
    e = np.interp(y, (-26, -20, -12, -6, -3), (956, 948, 938, 941, 952)); o = st((z-e-2)/14)*st((y+27)/5)*st((-2-y)/2)*.55*(a > 36)
    for sd in (0, 1):
        r = np.random.default_rng(41+sd); k = np.flatnonzero((left == bool(sd)) & (a > 36) & (y > -30) & (y < 1) & (z > 925) & (z < 966))
        for _ in range(110): y0 = r.uniform(-25, -4); z1 = np.interp(y0, (-26, -20, -12, -4), (953, 944, 932, 941))+r.uniform(-2, 9); t = (962-z[k])/(962-z1); d = np.abs(y[k]-y0-(2.6+r.normal(0, 1))*t**1.6); f = st((.34*(1-.7*np.clip(t, 0, 1))+.2-d)/.3)*(t < 1)*(t > 0)*r.uniform(.35, .75)*(1-.6*np.clip(t, 0, 1)**2); o[k] = 1-(1-o[k])*(1-f)
    return np.minimum(o, .9)


def kubi_iro(sk, y, z, r): return sk*(.93+.015*r-.17*st((z-858)/26)*st((22-y)/40)-.07*st((z-896)/16))[:, None]


def hada(pos, ps):
    """陽子の顔の絵から、同じ場所の色を引く（BGR）"""
    import cv2; from scipy.spatial import cKDTree
    V, F, U, _ = yoko(ps); T = V[F]; ar = np.linalg.norm(np.cross(T[:, 1]-T[:, 0], T[:, 2]-T[:, 0]), axis=1)/2; r = np.random.default_rng(1); n = np.maximum(3, (ar*9).astype(int)); i = np.repeat(np.arange(len(F)), n); a, b = r.random((2, len(i))); f = a+b > 1; a[f], b[f] = 1-a[f], 1-b[f]; w = np.stack([1-a-b, a, b], 1); Q = np.einsum('ij,ijk->ik', w, T[i])
    e, j = cKDTree(Q).query(pos, k=3); g = 1/(e+.05); g /= g.sum(1, keepdims=True); f = i[j[:, 0]]; t = T[f]; e1, e2, q = t[:, 1]-t[:, 0], t[:, 2]-t[:, 0], pos-t[:, 0]; d11, d12, d22, a1, a2 = [(x*y).sum(1) for x, y in ((e1, e1), (e1, e2), (e2, e2), (q, e1), (q, e2))]; dn = d11*d22-d12**2+1e-9; b1, b2 = ((d22*a1-d12*a2)/dn).clip(-.2, 1.2), ((d11*a2-d12*a1)/dn).clip(-.2, 1.2)
    uv = U[F[f]]; p = uv[:, 0]+b1[:, None]*(uv[:, 1]-uv[:, 0])+b2[:, None]*(uv[:, 2]-uv[:, 0]); im = cv2.imread(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/art/tex/yoko_face_color.jpg').astype(np.float32); S = im.shape[0]
    return np.stack([ndi.map_coordinates(im[..., c], [p[:, 1]*S-.5, p[:, 0]*S-.5], order=1, mode='nearest') for c in range(3)], 1)


def hair(s, hae):
    """片寄せに分けて、襟足で低い団子に"""
    from scipy.interpolate import CubicSpline
    o = s.f.copy(); s.f[:] = 30.
    from npc8_haha_kami import LO; s.loft([(*q[:3], q[3]-1.2, q[4]-1.2) for q in LO], 4, p=2.15)
    X, Y, Z = grid(s); d = globals()['hae'](X, Y, Z); s.f = s.f+7*np.clip((16-d)/16, 0, 1.4)**2*np.clip((-4-Y)/10, 0, 1)+2.6*np.exp(-((X-PX)/2.2)**2)*np.clip((10-Y)/20, 0, 1); s.f = np.minimum(o, np.maximum(s.f, -d)).astype(np.float32)
    s.ell((0, 54, 928), (34, 22, 25), 2.5, mir=False)


def hae(x, y, z):
    """生え際からの高さ。分け目から、左右へなだらかに下りて耳の上へ"""
    u = x-PX; a = np.sqrt(u*u+9)-3; f = z-(999-9*np.exp(-(u/3)**2)-np.where(u > 0, .20*a+.0115*a*a, .50*a+.027*a*a)); w = np.maximum(st((np.abs(x)-30)/18), st((y+44)/14)); return f*(1-w)+(z-np.interp(y, *HL))*w


def ho(P_, r0, r1, n=6, hx=1.7, hy=.8):
    """細い後れ毛。先へ細る筒"""
    from scipy.interpolate import CubicSpline
    t = np.arange(len(P_)); Q = CubicSpline(t, A(P_, float))(np.linspace(0, t[-1], 13)); T = np.gradient(Q, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); u = np.cross(T, [0, 1., .2]); u /= np.linalg.norm(u, axis=1, keepdims=True); v = np.cross(T, u); r_ = np.linspace(r0, r1, 13); a = np.arange(n)*2*np.pi/n
    V = np.concatenate([q+r*(np.cos(a)[:, None]*u_*hx+np.sin(a)[:, None]*v_*hy) for q, r, u_, v_ in zip(Q, r_, u, v)]); F = [f for i in range(12) for j in range(n) for f in ((i*n+j, i*n+(j+1) % n, (i+1)*n+(j+1) % n), (i*n+j, (i+1)*n+(j+1) % n, (i+1)*n+j))]; return V, A(F)


def okure():
    V, F, b = [], [], 0
    for g in (1, -1):
        for P_ in ([(52, -22, 958), (56, -16, 938), (58, -11, 918), (55, -10, 901)], [(47, 38, 918), (50, 40, 906), (49, 40, 894)]):
            v, f = ho([(g*x, y, z) for x, y, z in P_], .75, .12) if P_[0][0] != 53 else ho([(g*x, y, z) for x, y, z in P_], 4.2, .2, 8, .4, 1.5); c = v[f]; V.append(v); F.append((f if g > 0 else f)+b); b += len(v)
    return np.concatenate(V), np.concatenate(F)


def body(s, shell):
    L = s.loft
    L([(0, -5, 90, 104, 84), (0, -5, 112, 108, 86), (0, -5, 300, 108, 84), (0, -5, 430, 106, 84), (0, -5, 540, 99, 82), (0, -6, 610, 88, 78)], 4, p=2.5, fold=3, nf=6, seed=3)
    L([(0, -6, 600, 87, 78), (0, -5, 690, 90, 81), (0, -1, 740, 92, 81), (0, 7, 790, 88, 68), (0, 16, 828, 69, 50), (0, 27, 853, 43, 33), (0, 37, 868, 33, 21)], 5, p=2.45, fold=3, nf=7, seed=5)


def tabi(cx):
    s = Field((-90, -108, 14), (90, 76, 122), 1.5); s.cap((cx, 14, 118), (cx, 14, 48), 27, 25, 6); s.path([(cx, 26, 47), (cx+1, -14, 45), (cx+3, -52, 41), (cx+2, -82, 38)], (24, 25, 21, 13), 9, mir=True); X, Y, Z = grid(s); s.f = np.maximum(s.f, 27.5-Z).astype(np.float32); return s


def geta(cx):
    """低い塗りなしの下駄。前後に歯が二枚"""
    V, F = [], []
    def kaku(P_, z0, z1, e=1.6):
        P_ = A(P_, float); c = P_.mean(0); n_ = len(P_); q = c+(P_-c)*(1-e/np.abs(P_-c).max(0)); b = sum(map(len, V)); V.append(np.concatenate([np.c_[R, np.full(n_, z)] for R, z in ((q, z0), (P_, z0+e), (P_, z1-e), (q, z1))])); f = []
        for k in range(3):
            for i in range(n_): j = (i+1) % n_; f += [(b+k*n_+i, b+k*n_+j, b+(k+1)*n_+j), (b+k*n_+i, b+(k+1)*n_+j, b+(k+1)*n_+i)]
        for i in range(1, n_-1): f += [(b, b+i+1, b+i), (b+3*n_, b+3*n_+i, b+3*n_+i+1)]
        F.append(f)
    for g in (1, -1):
        rr = lambda w, y0, y1, c: [(g*cx+x, y) for x, y in ((w-c, y0), (w, y0+c), (w, y1-c), (w-c, y1), (-w+c, y1), (-w, y1-c), (-w, y0+c), (-w+c, y0))]
        kaku(rr(32, -93, 53, 10), 13, 28); kaku(rr(30, -50, -14, 2), 0, 14); kaku(rr(30, 14, 46, 2), 0, 14)
    return np.concatenate(V), A(sum(F, []))


def dogu(d):
    e8 = N8(); tape = e8.obi_tape; o = []
    s = Field((-146, -132, 262), (146, 116, 882), 1.8); X, Y, Z = grid(s)      # 割烹着。後ろは開いて、紐で結ぶ
    s.loft(KAP, 3, p=2.45, fold=3.2, nf=9, seed=8)
    s.loft([(0, -11, 274, 124, 96), (0, -11, 300, 124, 96)], 1, p=2.45, sub=True) if 0 else None
    cut = np.maximum(np.minimum(Y-6, EDGE(Z)-np.abs(X)), np.minimum(-Y-4, np.minimum(NECK(Z)-np.abs(X), Z-787)*1.)); cut = np.maximum(cut, np.minimum(62-np.abs(X), Z-838)); hem = 281+4*np.sin(X*.03)-14*np.exp(-(X/90)**2)*(Y < 0)+14*np.clip(np.abs(X)/130, 0, 1)**4; s.f = mx(s.f, cut, hem-Z).astype(np.float32)
    s._put(lambda x, y, z: np.maximum((((np.abs(x)/122)**2.45+(np.abs(y+11)/94)**2.45)**(1/2.45)-1)*94, z-300), (-126, -108, 262), (126, 86, 304), 2, True)      # 裾の口
    K = e8.Kawa([s]); q = lambda P_, e=.4: [(x, K.y(x, z)-e, z) for x, z in P_]
    s.path(q([(-116, 552), (-77, 552), (-76, 468), (-80, 460), (-118, 462)]), 1.7, 1.5, mir=False); s.path(q([(-116, 546), (-77, 546)]), 1.4, 1, mir=False)      # 右の物入れ
    from npc8_haha_kami import tsukuru; o.append(('Kami', tsukuru(), None)); o.append(('Himo', okure(), None)); o.append(('Mae', s, .20))
    B = d['Body']; s = Field((-104, -100, 548), (104, 116, 676), 1.8); s.loft([(0, -6, 566, 93.5, 83), (0, -6, 658, 92.5, 83.5)], 2.5, p=2.5, fold=1.2, nf=9, seed=2)      # 帯と、低い結び
    s._put(lambda x, y, z: np.sqrt(np.maximum(np.abs(x)-33, 0)**2+np.maximum(np.abs(y-78)-5, 0)**2+np.maximum(np.abs(z-641)-13, 0)**2)-5, (-46, 56, 614), (46, 98, 668), 3); s._put(lambda x, y, z: np.sqrt(np.maximum(np.abs(x)-24, 0)**2+np.maximum(np.abs(y-76)-4, 0)**2+np.maximum(np.abs(z-590)-20, 0)**2)-4, (-36, 58, 560), (36, 94, 622), 3)
    X, Y, Z = grid(s); s.f = np.maximum(s.f, 34-Y).astype(np.float32)      # 割烹着に隠れる前は作らない
    for g in (1, -1): s.path([(g*4, 86, 640), (g*18, 87, 646), (g*33, 84, 651)], (3, 5, 3), 2)
    o.append(('Obi', s, .08))
    M = e8.Kawa([dict((a, b) for a, b, _ in o)['Mae'], s, B]); s = Field((-122, 20, 484), (122, 124, 850), 1.4); y = lambda x, z, e=3.: M.y(x, z, True)+e
    for g in (1, -1):
        tape(s, [(g*x, y(g*x, z), z) for x, z in ((104, 632), (92, 628), (74, 622), (50, 616), (28, 613), (0, 612))], [(0, 0, 1)]*6, 8, 2.)      # 腰の紐
        tape(s, [(g*3, 101, 612), (g*16, 105, 606), (g*31, 105, 588), (g*39, 101, 566), (g*30, 99, 566), (g*14, 100, 590), (g*3, 101, 608)], [(g*.5, 0, .6)]*7, 6, 1.8); tape(s, [(g*3, 100, 608), (g*11, 101, 580), (g*18, 100, 545), (g*24, 99, 503)], [(1, 0, g*.2)]*4, 6.5, 1.8)
        tape(s, [(g*x, y(g*x, z), z) for x, z in ((56, 828), (40, 827), (20, 827), (0, 827))], [(0, 0, 1)]*4, 5, 1.8)      # 襟元の紐
        yb = y(0, 815)+3; tape(s, [(g*2, yb+1, 827), (g*13, yb+5, 819), (g*28, yb+4, 803), (g*23, yb+2, 798), (g*9, yb+3, 812), (g*2, yb+1, 824)], [(g*.6, 0, .6)]*6, 4, 1.6); tape(s, [(g*2, yb, 824), (g*8, yb, 806), (g*12, yb-1, 784), (g*15, yb-2, 762)], [(1, 0, g*.2)]*4, 4, 1.6)
    s.ell((0, 101, 611), (8, 7, 9), 2, mir=False); s.ell((0, yb+1, 826), (6, 5, 6), 2, mir=False); o.append(('Ribon', s, .09))
    for k, g in (('L', 1), ('R', -1)):      # 袖口のゴム
        a = d['Arm'+k]; t = np.linspace(0, 6.283, 22); c, u = A([g*219, -2, 562]), A([g*.52, -.08, -.85]); u = u/np.linalg.norm(u); v = np.cross(u, [0, 1., 0]); v /= np.linalg.norm(v); w = np.cross(u, v); a.path([tuple(c+v*21*np.cos(q)+w*24*np.sin(q)) for q in t], 4.6, 5, mir=False); a.path([tuple(c+u*9+v*21*np.cos(q)+w*23*np.sin(q)) for q in t], 3.4, 3, mir=False)
    q = tabi(42); o.append(('Ashi', q, .11)); s = Field((-82, -98, 22), (82, 40, 82), 1.2)      # 黒い鼻緒
    for a in (1, -1): s.path(e8.snug(q, [(43, -66, 58), (43+a*12, -48, 60), (43+a*22, -22, 50), (43+a*25, 2, 32)], 1.6), 3.8, 1, mir=True)
    s.path([(43, -66, 58), (43, -72, 44), (43, -72, 28)], 3.4, 1, mir=True); o += [('Hanao', s, .03), ('Geta', geta(42), None)]
    return o


ZERO = ('Eri', 'Juban', 'Ashi', 'Geta', 'Hanao', 'Obi', 'Ribon', 'Head', 'Me', 'Kami', 'Kubi')
def seg3(p, L):
    o = np.full(len(p), 1e9)
    for a, b in zip(A(L[:-1], float), A(L[1:], float)): d = b-a; t = np.clip((p-a) @ d/(d @ d), 0, 1); o = np.minimum(o, np.linalg.norm(p-a-t[:, None]*d, axis=1))
    return o
def seg2(x, z, a, b): a, b = A(a, float), A(b, float); d = b-a; t = np.clip(((x-a[0])*d[0]+(z-a[1])*d[1])/(d@d), 0, 1); return np.hypot(x-a[0]-t*d[0], z-a[1]-t*d[1])
def mx(*L): return __import__('functools').reduce(np.maximum, L)


def view(v, nm, pos, nor, x, y, w):
    X, Y, Z = pos.T; ax = np.abs(X); arm = np.char.startswith(nm, 'Arm'); sd = v in ('left', 'right'); w = np.where(np.isin(nm, ZERO), 0, w); mae = nm == 'Mae'
    if sd: w = np.where(mae & (Y > -58) | mae & (Z > 760) | (nm == 'Body') & (Z > 262) | arm & (ax < 116) & (Z > 690), 0, w)
    elif v == 'front': w = np.where((nm == 'Body') & (Z > 262) | mae & (Y > -4), 0, w)
    else: w = np.where(arm & (ax < 128) & (Z < 700) | mae & (Y < 4) | mae & (np.abs(Z-612) < 60) & (ax < 100), 0, w)
    return x, y, np.where((nm == 'Hair') & (v in ('front', 'back')) & (np.abs(nor[:, 1]) < .45), w*.02, w)


def paint(nm, pos, nor, col, S, g, c, fr, nz):
    from npc5_shape import hair_paint
    X, Y, Z = pos.T; ax = np.abs(X); body = nm == 'Body'; arm = np.char.startswith(nm, 'Arm'); lu, sk = col.mean(1), col[:, 2]-col[:, 0]; W_ = A([222, 229, 230.]); pic = S['back'].astype(np.float32)
    bk = np.stack([ndi.map_coordinates(pic[..., i], [g-Z, c['BX']-X], order=1, mode='nearest') for i in range(3)], 1)
    fold = lambda k: (.955+.035*np.sin(X[k]*.055+Y[k]*.045+1.3*np.sin(Z[k]*.012))+.02*np.sin(X[k]*.13+Z[k]*.03)+.035*nz[k]+.05*np.clip(nor[k, 2], -1, 1))[:, None]
    hd = np.isin(nm, ('Head', 'Kubi')); q = hada(pos[hd], ('head', 'mouth')); x, y, z = pos[hd].T; a = np.abs(x); l = q.mean(1); sk0 = np.median(q[(z > 915) & (z < 930) & (a > 26) & (a < 38) & (y < -30)], 0)
    f = np.maximum(st((z-950)/9)*st((980-z)/8)*(y < -20)*st((l < 0)+st((a-7)/3)+st((sk0.mean()*.97-l)/6)), st((l < 128)*st((z-930)/8)*(a > 32)*(a < 62)*(y > -48)*1.)*(np.hypot((y-4)/16, (z-943)/24) > 1.05)); f = np.maximum(f, st((z-972)/4)*(l < 150)); q = q*(1-f[:, None])+sk0*(1.0+.015*nz[hd])[:, None]*f[:, None]      # 陽子の眉と、こめかみに描いた髪を肌へ戻す
    l = q.mean(1); f = (st((y+52)/12)*st((np.interp(y, (-60, -40, -23, -10, -3, 3, 22), (867, 874, 889, 904, 919, 922, 924))+9-z)/6)*st((sk0.mean()*.97-l)/8)*~MIMI(x, y, z))[:, None]; q = q*(1-f)+sk0*.97*f      # あごの縁に描いた濃い線を消す
    h_ = nm[hd] == 'Head'; q[h_] = hoho_iro(pos[hd][h_], q[h_])
    b_ = mayu(a, x > 0, z)*(y < -20); q = q*(1-b_[:, None])+A([46, 52, 62])*b_[:, None]
    fo = np.exp(-(seg2(a, z, (14, 921), (22, 908))/2.6)**2)*.05*(y < -30)+np.exp(-(seg2(a, z, (15, 936), (31, 935))/2.0)**2)*.09*(y < -30); q = q*(1-fo[:, None]*A([1., .9, .7])); f = st((np.interp(y, (-60, -40, 0, 22), (867, 873, 897, 906))+3-z)/10); f = np.maximum(f, st((y-8)/9)*~MIMI(x, y, z))[:, None]; q = q*(1-f)+f*kubi_iro(sk0, y, z, nz[hd]); m_ = momi(a, x > 0, y, z); an = np.arctan2(z-925, y-54); m_ = np.maximum(m_, st((y-np.interp(z, (884, 892, 899, 905, 912, 935), (62, 40, 31, 27.5, 24, 19.5))+3+1.0*np.sin(an*230)+.8*np.sin(an*97+1)+.6*np.sin(an*41))/6)*.85*(z > 880)*np.where(y > 54, st((z-893)/8), 1)*~MIMI(x, y, z))[:, None]; q = q*(1-m_)+A([34, 35, 38])*m_; col[hd] = q*A([1., 1.005, 1.01])      # 口の脇と、目の下の、ごく薄い線
    k = hd; ks = seg3(np.c_[ax[k], Y[k], Z[k]], [(33, 12, 904), (25.5, 1, 880), (19, -13, 858), (11, -23, 838), (6, -28, 824)]); sh = .018*np.exp(-(ks/8)**2)-.022*np.exp(-((ks-13)/7)**2)*(Y[k] < 14)-.06*st((ax[k]-20)/12)*(Y[k] < 24)-.07*np.exp(-(np.hypot(X[k]/6, (Z[k]-828)/7))**2)*(Y[k] < -10); sh = sh*st((np.interp(Y[k], (-60, -40, 0, 22), (867, 873, 893, 900))-Z[k])/16); col[k] *= (1+sh[:, None]*A([1.25, 1.05, .8]))      # 筋の明るみと、わきの影
    k = nm == 'Me'; col[k] = hada(pos[k], ('eye_L', 'eye_R'))
    k = nm == 'Hair'; hc, _ = hair_paint(pos[k], (0, 52, 927.)); q = np.clip(lu[k], 28, 84); part = np.exp(-((X[k]-PX)/.8)**2)*np.clip((Z[k]-1004)/6, 0, 1)*np.clip((6-Y[k])/12, 0, 1); hc = A([10, 10, 10.])+hc*A([.98, .95, .92])*(.80+.42*(q/52-.6)).clip(.7, 1.3)[:, None]; col[k] = hc*(1-.5*part[:, None])+A([26, 30, 36])*.5*part[:, None]
    k = nm == 'Hair'; col[k] = A([24, 24, 25.])*(.8+.4*nz[k])[:, None]; k = nm == 'Kami'; from npc8_haha_kami import iro; col[k] = iro(pos[k])
    k = nm == 'Himo'; col[k] = A([44, 44, 46])*(.8+.3*nz[k])[:, None]
    cl = np.median(col[body & (Z > 120) & (Z < 250)], 0); k = body & (Z > 250); col[k] = cl*(.95+.05*np.sin(X[k]*.06+np.sin(Z[k]*.02))+.08*nz[k])[:, None]
    f = (body*st((nor[:, 1]-.35)/.3)*st((Y-20)/20)*np.maximum(st((292-Z)/10), np.maximum((ax < 40)*st((Z-672)/12)*st((750-Z)/12), (ax < EDGE(Z)-12)*st((Z-296)/10)*st((492-Z)/12))))[:, None]; col = col*(1-f)+bk*f      # 後ろの開きは、絵のとおり
    col[body & (Z < 262) & (lu > 128)] = cl; k = body & (Z < 97); col[k] = cl*.72
    mae = nm == 'Mae'; k = np.flatnonzero(mae & ((lu < 150) | (sk > 34))); col[k] = W_*fold(k)
    f = (mae*np.maximum(st((Y+70)/22), np.maximum(st((Z-770)/18)*st((Y+46)/12), (np.abs(Z-612) < 62)*(Y > 0))))[:, None]; k = np.ones(len(X), bool); col = col*(1-f)+W_*fold(k)*f
    k = np.flatnonzero(mae & (np.abs(Z-291) < 1.2) & (Y < 40)); col[k] *= .9
    k = np.flatnonzero(arm & ((lu < 128) | (sk > 36))); col[k] = W_*.80*fold(k); f = (arm*np.maximum(st((Z-770)/18)*st((nor[:, 2]-.22)/.25), np.maximum(st((625-Z)/40), .45)))[:, None]; col = col*(1-f)+W_*fold(np.ones(len(X), bool))*f
    k = np.flatnonzero(nm == 'Ribon'); col[k] = W_*(.88+.08*nz[k]+.09*np.clip(nor[k, 1], -1, 1))[:, None]
    k = np.flatnonzero(nm == 'Obi'); col[k] = A([58, 76, 98])*(.80+.12*np.sin(Z[k]*.5+2*np.sin(X[k]*.09))+.10*nz[k]+.18*np.clip(nor[k, 1], 0, 1)+.10*np.sin(X[k]*.21+Z[k]*.13)*np.sin(X[k]*.17-Z[k]*.15))[:, None]
    k = np.flatnonzero(nm == 'Ashi'); cut = np.abs(ax[k]-42-6-np.clip(-Y[k]-40, 0, 99)*.05) < 1.2; col[k] = A([212, 218, 221])*(.84+.13*np.clip(nor[k, 2], -.4, 1)+.05*nz[k])[:, None]*np.where(cut & (Y[k] < -62), .66, 1)[:, None]
    k = np.flatnonzero(nm == 'Hanao'); col[k] = A([40, 44, 50])*(.85+.3*nz[k]*.5+.15*np.clip(nor[k, 2], -1, 1))[:, None]
    k = np.flatnonzero(nm == 'Geta'); gr = .5+.5*np.sin((X[k]*.55+1.6*np.sin(Y[k]*.045+X[k]*.1))); col[k] = A([92, 128, 158])*(.84+.10*gr+.06*nz[k]+.10*np.clip(nor[k, 2], -1, 1)-.18*(Z[k] < 13))[:, None]
    k = np.flatnonzero(nm == 'Eri'); col[k] = cl*(1.02+.07*nz[k]+.05*np.sin(X[k]*.1+Z[k]*.08))[:, None]; k = np.flatnonzero(nm == 'Juban'); col[k] = A([196, 208, 214])*(.93+.07*nz[k])[:, None]
    u = (body*(Y < 14)*st((np.interp(Z, (813, 825, 842, 872), (0, 9, 27, 42))-ax)/3)*(Z > 811))[:, None]; col = col*(1-u)+kubi_iro(sk0, Y, Z, nz)*u      # 襟の間の、首もと
    f = (body*st((Z-250)/14)*st((nor[:, 1]+.2)*-3+1)*(Y < 40))[:, None]; f = body*st((286-Z)/34); return col*(1-(.22*(Z > 252)*f+.22*(Z <= 252)*st((Z-222)/30))[:, None]*body[:, None])
