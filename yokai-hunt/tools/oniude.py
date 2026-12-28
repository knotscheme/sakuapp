"""奥義「鬼の腕」の腕。設定画 art/raw/oniude_sheet.jpg（三面図）, oniude_parts.jpg（部品）, oniude_look.jpg（完成画）から彫る。
座標は三面図の1画素：x=絵の右（親指の側）, y=奥（手のひらが -y）, z=上（z = 800-絵の縦）。鬼の面は、完成画と同じく小指の側へ向ける
python tools/oniude.py shape|bake|motion  → $WORK/oniude.npz, art/rbx/oniude.glb・oniude_*, rbx/src/shared/Motion/oniude"""
import os, sys, cv2, numpy as np
from sculpt import Field, clean, normals, raster, RAW, ndi
from kyubi_shape import nz, ss, spline, tube, grid
A = np.array; ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); W_ = os.environ['WORK']; H_ = 1/745      # 1画素 = 高さ1 の 745分の1（高さは Config の C.size で決める）
LOFT = [(0, 0, -420, 112, 112), (0, 0, -60, 100, 98), (0, 0, 10, 92, 90), (0, 0, 80, 84, 83), (0, 0, 150, 80, 78), (0, 0, 220, 74, 68), (0, 0, 300, 68, 58), (0, 0, 380, 62, 51), (0, 0, 455, 58, 46), (2, 0, 495, 72, 43), (-2, 0, 535, 82, 38), (-8, 2, 565, 78, 31), (-8, 4, 588, 66, 23)]
def rad(z): L = A(LOFT); return np.interp(z, L[:, 2], L[:, 3]), np.interp(z, L[:, 2], L[:, 4])
J = {'Root': (0, 0, 0), 'Hips': (0, 0, 1), 'Fore': (0, 0, 95), 'Hand': (0, 0, 455),
     'Thumb1': (32, -14, 497), 'Thumb2': (70, -16, 546), 'Thumb3': (99, -18, 580), 'Index1': (37, 6, 582), 'Index2': (50, 8, 642), 'Index3': (55, 4, 672),
     'Middle1': (-2, 8, 585), 'Middle2': (-3, 10, 650), 'Middle3': (-3, 5, 685), 'Ring1': (-40, 6, 577), 'Ring2': (-49, 8, 637), 'Ring3': (-54, 4, 668), 'Pinky1': (-71, 2, 556), 'Pinky2': (-85, 3, 604), 'Pinky3': (-93, 0, 627)}
J = {k: A(v, float) for k, v in J.items()}; SH = [(.98, 424, 0), (-.98, 424, 1), (2.15, 424, 1), (-2.15, 424, 0), (1.75, 214, 1), (-2.6, 214, 0), (-1.5, 214, 0)]      # 紙垂：まわりの角度, 高さ, 折れの向き
R0 = lambda th, z, o=0.: (lambda a, b, d: d*(o+(abs(d[0]/a)**2.25+abs(d[1]/b)**2.25)**(-1/2.25)))(*rad(z), np.array([np.sin(th), np.cos(th), 0.]))+np.array([0, 0, z])
for i, (a, z, k) in enumerate(SH): J[f'Shide{i}'] = R0(a, z, 24 if abs(a) < 1.6 else 18)
NAMES = list(J); PAR = {'Hips': 'Root', 'Fore': 'Hips', 'Hand': 'Fore', **{f'Shide{i}': 'Fore' for i in range(len(SH))}, **{f+'1': 'Hand' for f in ('Thumb', 'Index', 'Middle', 'Ring', 'Pinky')}, **{f'{f}{i}': f'{f}{i-1}' for f in ('Thumb', 'Index', 'Middle', 'Ring', 'Pinky') for i in (2, 3)}}
END = dict(Thumb=(112, -21, 600), Index=(57, -2, 696), Middle=(-3, -1, 713), Ring=(-56, -2, 691), Pinky=(-98, -5, 646)); RAD = dict(Thumb=(27, 21.5, 19, 14), Index=(20, 18.5, 16.5, 13), Middle=(21, 19, 17, 13.5), Ring=(19.5, 18, 15.5, 12.5), Pinky=(17, 15.5, 13.5, 10.5)); CLAW = dict(Thumb=(44, 12.5), Index=(42, 11.5), Middle=(44, 12), Ring=(40, 11), Pinky=(34, 9.5))
FING = list(END); chain_ = lambda f: [J[f+'1'], J[f+'2'], J[f+'3'], A(END[f], float)]
TILE = cv2.imread(f'{RAW}/oniude_parts.jpg')[568:808, 808:1048].astype(np.float32); _q = {}
def quilt(w, h, seed=5, b=130, o=30):
    """設定画の「溶岩と岩の肌」の絵から、継ぎ目と繰り返しの見えない大きな一枚を織る。左右はつながる"""
    if (w, h) in _q: return _q[w, h]
    r = np.random.default_rng(seed); T = TILE; st = b-o; nx = w//st; ny = -(-h//st)+1; H = ny*st+b; im = np.zeros((H, w+b, 3), np.float32); ok = np.zeros((H, w+b), bool)
    for j in range(ny):
        for i in range(nx):
            y, x = j*st, i*st; best = None
            for _ in range(140):
                a, c = r.integers(0, 240-b, 2); P = T[a:a+b, c:c+b]; P = P[:, ::-1] if r.random() < .5 else P; m = ok[y:y+b, x:x+b]; e = ((P-im[y:y+b, x:x+b])**2).sum(2)[m].mean() if m.any() else 0
                if best is None or e < best[0]: best = (e, P)
            P = best[1]; O = im[y:y+b, x:x+b]; m = ok[y:y+b, x:x+b]; E = ((P-O)**2).sum(2); keep = np.ones((b, b), bool)
            def cut(E):      # 上から下へ、差の小さい道
                C = E.copy()
                for k in range(1, len(C)): q = np.pad(C[k-1], 1, constant_values=1e18); C[k] += np.minimum(np.minimum(q[:-2], q[1:-1]), q[2:])
                p = [int(C[-1].argmin())]
                for k in range(len(C)-2, -1, -1): a = max(0, p[-1]-1); p.append(a+int(C[k, a:p[-1]+2].argmin()))
                return p[::-1]
            if i: p = cut(E[:, :o]); keep &= np.arange(b)[None] >= A(p)[:, None]
            if j: p = cut(E[:o].T); keep &= np.arange(b)[:, None] >= A(p)[None]
            if i == nx-1: p = cut(E[:, st:st+o][:, ::-1]) if m[:, st:].any() else None; keep &= (np.arange(b)[None] < st+o-A(p)[:, None]) if p is not None else True
            k = cv2.GaussianBlur((keep | ~m).astype(np.float32), (0, 0), 1.2)[..., None]; k = np.where(m[..., None], k, 1); im[y:y+b, x:x+b] = O*(1-k)+P*k; ok[y:y+b, x:x+b] = True
            if i == 0: im[y:y+b, w:w+b] = im[y:y+b, :b]; ok[y:y+b, w:w+b] = True
            if x+b > w: im[y:y+b, :x+b-w] = im[y:y+b, w:x+b]
    _q[w, h] = im[:h, :w]; return _q[w, h]
def hotness(c): return np.clip((c[..., 2]-c[..., 0]-55)/70, 0, 1)*np.clip((c[..., 2]-c[..., 1]-22)/40, 0, 1)*(c[..., 2] > 95)
QW, QH = 500, 1000      # 腕の一まわり = 500画素
def arm_uv(p): th = np.arctan2(p[:, 0], p[:, 1]); return (th/(2*np.pi)+.5)*QW, 700-p[:, 2]*.92
def pick(im, u, v, up=1.): return np.stack([ndi.map_coordinates(im[..., i], [np.clip((v+.5)*up-.5, 0, im.shape[0]-1), ((u+.5)*up-.5) % im.shape[1]], order=1, mode='nearest') for i in range(im.shape[2])], 1)
def relief():
    c = cv2.GaussianBlur(np.tile(quilt(QW, QH), (1, 3, 1)), (0, 0), 1.2); g = cv2.GaussianBlur(hotness(c), (0, 0), 2.2); l = cv2.GaussianBlur(c.max(2), (0, 0), 5)/255; return (np.clip(l*4, 0, 1.6)*2.2-np.clip(g*3.4, 0, 1)*5.2)[:, QW:2*QW, None]
def body():
    f = Field((-150, -125, -300), (150, 125, 740), 2.4); f.loft(LOFT, 6, mir=False, p=2.25)
    f.ell((-52, 24, 96), (46, 52, 62), 18, mir=False); f.ell((50, -28, 78), (44, 52, 58), 18, mir=False); f.ell((8, -56, 118), (46, 34, 60), 16, mir=False)      # 肘へ向かう、岩のような肉の盛り上がり
    f.cap((26, -10, 484), (66, -16, 540), 34, 27, 14, mir=False); f.ell((40, -26, 512), (32, 24, 46), 16, mir=False); f.ell((-44, -24, 512), (28, 22, 50), 16, mir=False)      # 親指と小指の付け根のふくらみ
    for x, z in ((-62, 550), (-32, 562), (4, 566), (36, 558)): f.ell((x, -15, z), (22, 18, 18), 12, mir=False)
    f.ell((0, -46, 540), (24, 14, 32), 16, mir=False, sub=True)
    for q in FING:
        P, r = chain_(q), RAD[q]
        for i in range(3): f.cap(P[i], P[i+1], r[i], r[i+1], 9, mir=False)
        for i in (1, 2): f.ell(P[i]+[0, r[i]*.30, 0], (r[i]*.98, r[i]*.86, r[i]*.95), 9, mir=False)      # 節
        for a, b, i in ((P[0], P[1], 0), (P[1], P[2], 1), (P[2], P[3], 2)): c = a+(b-a)*.55; f.ell(c-[0, r[i]*.26, 0], (r[i]*.90, r[i]*.84, np.linalg.norm(b-a)*.50), 10, mir=False)      # 指の腹
        if q != 'Thumb': f.ell(P[0]+[0, 15, -4], (15, 13, 20), 12, mir=False); f.cap(P[0]+[0, 19, -10], A([P[0][0]*.45, 33, 478]), 6, 5, 14, mir=False)      # 拳の山と、甲の筋
        else: f.ell(P[1]+[4, 8, 0], (18, 16, 20), 12, mir=False)
    v, t = clean(*f.mesh(1.), 800); n = normals(v, t); arm = 1-ss(v[:, 2], 425, 500); return v+n*pick(relief(), *arm_uv(v))*arm[:, None], t
def claw(q):
    P = chain_(q); d = nz(P[3]-P[2]); ln, r = CLAW[q]; p = P[3]-d*8+[0, 2, 0]; Q = [p]; bend = A([0, -.75, 0])
    for i in range(12): d = nz(d+bend/12); p = p+d*(ln+8)/12; Q.append(p)
    V, F, U, L = tube(spline(A(Q), 13)[0], np.r_[r*.86, r*np.clip(1-np.linspace(.04, 1, 12)**1.7, .03, 1)], 10); return V, F
def weights(v, F=None):
    W = np.zeros((len(v), len(NAMES))); ix = NAMES.index; h = ss(v[:, 2], 436, 476); k0 = ss(v[:, 2], 20, 165); W[:, ix('Hips')] = 1-k0; W[:, ix('Fore')] = k0*(1-h); W[:, ix('Hand')] = h; best = np.full(len(v), 1e9); who = np.full(len(v), -1); S_ = np.zeros(len(v))
    for k, q in enumerate(FING):
        P = chain_(q); P = [P[0]-(P[1]-P[0])*.45]+P; r = [RAD[q][0]*1.1]+list(RAD[q]); s0 = -np.linalg.norm(P[1]-P[0])
        for i in range(4): d = P[i+1]-P[i]; L = np.linalg.norm(d); u = np.clip((v-P[i]) @ d/L/L, 0, 1 if i < 3 else 3); e = np.linalg.norm(v-P[i]-u[:, None]*d, axis=1)/(r[i]+(r[min(i+1, 4)]-r[i])*np.clip(u, 0, 1)); m = e < best; best = np.where(m, e, best); who = np.where(m, k, who); S_ = np.where(m, s0+u*L, S_); s0 += L
    for k, q in enumerate(FING):
        P = chain_(q); a, b = np.linalg.norm(P[1]-P[0]), np.linalg.norm(P[1]-P[0])+np.linalg.norm(P[2]-P[1]); m = (who == k) & (v[:, 2] > 470); s = S_; f1 = ss(s, -12, 14); f2, f3 = ss(s, a-9, a+9), ss(s, b-8, b+8); H = W[:, ix('Hand')].copy()
        W[m, ix('Hand')] = (H*(1-f1))[m]; W[m, ix(q+'1')] = (H*f1*(1-f2))[m]; W[m, ix(q+'2')] = (H*f1*f2*(1-f3))[m]; W[m, ix(q+'3')] = (H*f1*f2*f3)[m]
    if F is not None:      # 指の間や親指の付け根で、割り当てが急に変わらないよう、面に沿ってならす
        from scipy.sparse import coo_matrix, diags
        n = len(v); e = np.r_[F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]; e = np.r_[e, e[:, ::-1]]; G = coo_matrix((np.ones(len(e)), e.T), (n, n)).tocsr(); G.data[:] = 1; G = diags(1/np.maximum(1, A(G.sum(1)).ravel()))@G; a = (ss(v[:, 2], 455, 480)*(1-.8*ss(v[:, 2], 590, 620)))[:, None]
        for _ in range(26): W = W*(1-.7*a)+(G@W)*.7*a
    i = np.argsort(-W, 1)[:, 4:]; np.put_along_axis(W, i, 0, 1); return W/W.sum(1, keepdims=True)
# ---------------------------------------------------------------- 姿勢
def rot(ax, a): ax = nz(A(ax, float)); K = A([[0, -ax[2], ax[1]], [ax[2], 0, -ax[0]], [-ax[1], ax[0], 0]]); return np.eye(3)+np.sin(a)*K+(1-np.cos(a))*K@K
THUMB = nz(A([(.10, -.72, .66), (-.62, -.70, .32), (-.96, -.10, .10)]))
def to(b, a): v = np.cross(a, b); c = a@b; K = A([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]]); return np.eye(3)+K+K@K/(1+c+1e-9)
def pose(curl=(0,)*5, spread=0., wrist=(0, 0), lean=0., yaw=0., up=0., elbow=0., bend=(1., 1.15, .8)):
    """curl: 指ごとの曲げ 0〜1（親・人・中・薬・小）, wrist: (前へ, 横へ) rad, lean: 根元から前へ倒す rad, up: 高さ"""
    R, T = {}, {}; R['Root'] = np.eye(3); T['Root'] = J['Root']; R['Hips'] = rot((0, 0, 1), yaw)@rot((1, 0, 0), lean); T['Hips'] = J['Hips']+[0, 0, up]
    for n in NAMES[2:]:
        p = PAR[n]
        if n == 'Fore': L = rot((1, 0, 0), elbow)
        elif n[:5] == 'Shide': L = np.eye(3)
        elif n == 'Hand': L = rot((1, 0, 0), wrist[0])@rot((0, 1, 0), wrist[1])
        else:
            q, i = n[:-1], int(n[-1])-1; P = chain_(q); d = nz(P[i+1]-P[i]); c = curl[FING.index(q)]
            if q == 'Thumb': D = lambda k: nz(nz(P[k+1]-P[k])*(1-c)+A(THUMB[k])*c+[spread*.18*(1-c), 0, 0]); g = D(i) if i == 0 else to(D(i-1), nz(P[i]-P[i-1])).T@D(i); L = to(g, d)      # 握ると、四本の指の前へ回りこむ
            else:
                L = rot(nz(np.cross([0, -1., 0], d))*-1, np.pi/2*bend[i]*c)
                if i == 0: L = L@rot((0, 1, 0), spread*{'Index': .22, 'Middle': .02, 'Ring': -.16, 'Pinky': -.34}[q]*(1-c))
        R[n] = R[p]@L; T[n] = T[p]+R[p]@(J[n]-J[p])
    return np.stack([R[n] for n in NAMES]), np.stack([T[n] for n in NAMES])
def skin(v, W, q): R, T = q; J_ = np.stack([J[n] for n in NAMES]); return np.einsum('ij,ijk->ik', W, np.einsum('jab,ijb->ija', R, v[:, None]-J_)+T)
FIST = (1.0, .98, 1., 1., 1.); CLAWS = (.15, .42, .30, .42, .55)
def look(v, f, view, col=None, w=360, h=640, s=.72, z0=-120):      # 粘土の見え方
    a = np.radians(view); R = A([[np.cos(a), np.sin(a), 0], [-np.sin(a), np.cos(a), 0], [0, 0, 1]]); q = v@R.T; n = normals(q, f); uv = np.stack([w/2+q[:, 0]*s, h-(q[:, 2]-z0)*s], 1); _, o, fid = raster(uv, q[:, 1], f, np.c_[n, np.zeros_like(n) if col is None else col], w, h); nn = o[..., :3]/(np.linalg.norm(o[..., :3], axis=2, keepdims=True)+1e-9); l = np.clip(nn@nz(A([-.45, -.62, .6])), 0, 1); c = (.24+.76*l)[..., None]*(A([190, 200, 210]) if col is None else o[..., 3:]*1.3); c[fid < 0] = 70; return np.clip(c, 0, 255).astype(np.uint8)
# ---------------------------------------------------------------- 籠手・鬼面・縄・紙垂・割れた地面
PARTS = []      # 名, V, F, 角ごとのUV or None, 材, 骨 or 重み, 網
def put(n, V, F, U, mat, bone='Fore', mesh='extra', rep=0, m=0):
    V, F = A(V, float), A(F, int); UC = None
    if U is not None:
        UC = A(U, float)[F].copy()
        if rep: UC[..., 1] *= rep; UC[..., 1] -= np.floor(UC[..., 1].min(1)+1e-6)[:, None]
    PARTS.append(dict(n=n, V=V, F=F, U=UC, mat=mat, bone=bone, mesh=mesh))
MS, MZ, MY = .92, 200, 60      # 面の大きさ・下端・裏の位置
def to_arm(V): V = A(V, float); return np.stack([-V[:, 0]*MS, MY+4-V[:, 1]*MS*.74, MZ+V[:, 2]*MS], 1)
def from_arm(P): return np.stack([-P[:, 0]/MS, (MY+4-P[:, 1])/MS/.74, (P[:, 2]-MZ)/MS], 1)
def outward(V, F): c = V.mean(0); a, b, e = [V[F[:, i]]-c for i in range(3)]; return F if (np.cross(b, e)*a).sum() > 0 else F[:, ::-1]
def decim(V, F, n, uv=False):
    """面を減らす。uv=True なら、広げた絵の座標（角ごと）も返す"""
    import bpy
    me = bpy.data.meshes.new('x'); me.from_pydata(A(V).tolist(), [], A(F).tolist()); o = bpy.data.objects.new('x', me); bpy.context.collection.objects.link(o); bpy.context.view_layer.objects.active = o; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
    if n and n < len(F): md = o.modifiers.new('d', 'DECIMATE'); md.ratio = n/len(F); bpy.ops.object.modifier_apply(modifier='d')
    if uv: bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=np.radians(60), island_margin=.004); bpy.ops.object.mode_set(mode='OBJECT')
    me = o.data; me.calc_loop_triangles(); co = A([v.co for v in me.vertices]); f = A([t.vertices for t in me.loop_triangles]); U = None
    if uv: u = A([d.uv for d in me.uv_layers[0].data]); U = u[A([t.loops for t in me.loop_triangles])]
    bpy.data.objects.remove(o); return (co, f, U) if uv else (co, f)
def extras():
    PARTS.clear(); import guren_mask as G
    for n, V, F, U, m, d in G.build():
        if n == 'oku': V = V*[1, 1, 1]
        V2 = to_arm(V); F2 = F
        if d: V2, F2 = decim(V2, F2, d if n != 'men' else 4300); U = None
        F2 = F2 if n == 'oku' else outward(V2, F2); put(n, V2, F2, U if n in ('ha', 'tsuno', 'me', 'oku') else None, dict(ha='ha', tsuno='tsuno', me='me', oku='kuchi').get(n, 'men'))
    for sg in (1, -1): V, F, U = G.horn([(31*sg, -48, 45), (43*sg, -57, 41), (55*sg, -57, 43), (64*sg, -50, 50)], [6.2, 5.8, 4, .4], 11, 9); V = to_arm(V); put('kiba', V, outward(V, F), U, 'ha')      # 口の端から外へ張り出す牙
    # 籠手：甲の側を包む鉄の板。下は尖り、縁は一段高い
    tw, nt, nz_ = 1.28, 27, 30; P = np.zeros((nt+2, nz_+2, 3))
    for i in range(nt+2):
        for j in range(nz_+2):
            a, b = np.clip((i-1)/(nt-1), 0, 1), np.clip((j-1)/(nz_-1), 0, 1); th = (a*2-1)*tw; lo = 166+30*abs(a*2-1)**1.2; hi = 452-5*(a*2-1)**2; z = lo+(hi-lo)*b; e = min(a, 1-a)*2*tw*86; e2 = min(b, 1-b)*(hi-lo); d = min(e, e2); out = i in (0, nt+1) or j in (0, nz_+1); P[i, j] = R0(th, z, -4 if out else 8.5+3.2*(d < 11)+1.2*max(0, 1-abs(th)/.10))
    V, F, U = grid(P); put('ita', V, outward(V, F), U, 'ita')
    from kyubi_shape import lathe
    for a, z in [(s*1.17, z) for s in (1, -1) for z in (232, 300, 368, 436)]+[(s*.55, 443) for s in (1, -1)]+[(s*.5, 184) for s in (1, -1)]: d = nz(R0(a, 0)); V, F, U = lathe([(4.6, -1), (4.6, .6), (3.2, 2.4), (.01, 3.2)], 8, R0(a, z, 11.5), d); put('byo', V, outward(V, F), None, 'byo')
    # しめ縄：手首に太細の二巻き、下に太い二巻き
    def rope(P, r, closed=True, m=10):
        L = spline(P, 60)[1]; n = int(L/6.2); C = spline(P, n)[0]
        if closed: C[-1] = C[0]
        V, F, U, L = tube(C, r, m, 3, round(L*.155*6/r*3/(2*np.pi))*2*np.pi/3/L if closed else .155*6/r, .30, cap=not closed); put('nawa', V, F, U, 'nawa', rep=L/(r*7)); return C
    ring = lambda z, r, amp=0, ph=0: A([R0(t, z+amp*np.sin(t+ph), (12.5 if np.cos(t) > np.cos(1.36) else 1.5)+r*.72) for t in np.linspace(-np.pi, np.pi, 49)])
    def soft(P): Q = P.copy(); [Q.__setitem__(slice(0, -1), Q[:-1]*.5+(np.roll(Q[:-1], 1, 0)+np.roll(Q[:-1], -1, 0))*.25) for _ in range(2)]; Q[-1] = Q[0]; return Q
    rope(soft(ring(430, 9.5, 2)), 9.5); rope(soft(ring(409, 6.5, 4, 1)), 6.5); rope(soft(ring(212, 11, 3)), 11); rope(soft(ring(190, 11, 4, 2)), 11)
    c = R0(0, 432, 30); rope([c+[-13, -8, 9], c+[-6, 3, 9], c+[5, 5, 2], c+[9, 2, -8], c+[0, 2, -11], c+[-9, 3, -4], c+[-5, 6, 6], c+[6, 5, 9], c+[13, -7, 7]], 6.5, False)      # 結び目
    k = R0(1.72, 201, 26); d = nz(R0(1.72, 0)); s_ = np.cross([0, 0, 1.], d); rope([k-s_*20+[0, 0, 9], k-s_*8+d*6+[0, 0, 8], k+s_*8+d*7-[0, 0, 4], k+s_*3+d*7-[0, 0, 15], k-s_*9+d*6-[0, 0, 8], k-s_*3+d*9+[0, 0, 7], k+s_*12+d*3+[0, 0, 11], k+s_*22-d*3+[0, 0, 5]], 7.5, False)
    for g, ln in ((-1, 58), (1, 72)):      # 垂れる端と房
        q = [k+s_*g*6-[0, 0, 6]+d*3, k+s_*g*17-[0, 0, 24]+d*7, k+s_*g*25-[0, 0, ln*.8]+d*5, k+s_*g*27-[0, 0, ln]+d*4]; rope(q, 6.5, False); e = q[-1]; t = nz(q[-1]-q[-2])
        V, F, U = lathe([(6, 3), (7.6, 0), (6.4, -5), (10, -16), (13, -32), (11, -34), (.01, -25)], 14, e, -t); V = V+(np.sin(np.arange(len(V))*2.4)*1.3)[:, None]*nz(np.cross(V-e, t)+1e-6); put('fusa', V, outward(V, F), U, 'fusa')
    for z, (a0, a1) in ((430, (1.2, 5.08)), (201, (1.2, 5.08))):      # 腕の内側の、木と革の帯
        th = np.linspace(a0, a1, 30); h = 21 if z > 300 else 27; P = np.stack([np.stack([R0(t, z+y, o) for y, o in ((-h, -3), (-h, 3), (-h*.25, 4), (h*.25, 4), (h, 3), (h, -3))]) for t in th]); V, F, U = grid(P); q = V[F].mean(1); n = np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]]); F = F if (n*(q*[1, 1, 0])).sum() > 0 else F[:, ::-1]; put('obi', V, F, U, 'obi')
    for i, (a, z, f) in enumerate(SH):      # 紙垂
        o = J[f'Shide{i}']; d = nz(R0(a, 0)); x = np.cross([0, 0, 1.], d)*(1 if f else -1); w, h = 17, 25
        for c in range(4):
            q = o-[0, 0, 6]+x*(c*7-7)-[0, 0, c*18]+d*(2.4 if c % 2 else 0); u_, w_ = x*np.cos(.62)+A([0, 0, 1.])*np.sin(.62), -x*np.sin(.62)+A([0, 0, 1.])*np.cos(.62); Q = [q-u_*w/2+w_*9, q+u_*w/2+w_*9, q+u_*w/2-w_*12, q-u_*w/2-w_*12]; V = A(Q+[p+d*1.1 for p in Q]); uv = [(0, 0), (1, 0), (1, 1), (0, 1)]*2; F = A([(4, 5, 6), (4, 6, 7), (0, 2, 1), (0, 3, 2)]); F = F if np.cross(V[5]-V[4], V[6]-V[4])@d > 0 else F[:, ::-1]; U = A(uv, float)*[1, .25]+[0, c*.25]; put('shide', V, F, U, 'kami', f'Shide{i}')
    # 割れて持ち上がった地面。前（-y）は、腕が倒れる道なので低くする
    r = np.random.default_rng(4)
    for k in range(11):
        t = k/11*2*np.pi+.28; front = np.cos(t-np.pi) > .80; rr, w = r.uniform(158, 196), r.uniform(46, 66); d = A([np.sin(t), np.cos(t), 0]); x = A([np.cos(t), -np.sin(t), 0]); tilt = .18 if front else r.uniform(.38, .72); n = nz(A([0, 0, 1.])*np.cos(tilt)+d*np.sin(tilt)); e = np.cross(x, n); e = e if e@d > 0 else -e; a = np.linspace(0, 2*np.pi, 8)[:-1]+r.uniform(-.34, .34, 7); q = r.uniform(.74, 1.22, 7)
        top = [d*rr+[0, 0, (-14 if front else 20)]+x*np.cos(b)*w*g*1.15+e*np.sin(b)*w*g for b, g in zip(a, q)]; c = A(top).mean(0)+n*r.uniform(1, 5); th = 30; inr = [c+(p-c)*.80+n*2.5 for p in A(top)]; bot = [p-n*th+(c-p)*.10 for p in A(top)]; V = A([c]+inr+top+bot); m = 7; F = []
        for i in range(m): j = (i+1) % m; F += [(0, 1+i, 1+j), (1+i, 1+m+i, 1+m+j), (1+i, 1+m+j, 1+j), (1+m+i, 1+2*m+i, 1+2*m+j), (1+m+i, 1+2*m+j, 1+m+j)]
        put('iwa', V, outward(V, A(F)), None, 'iwa', 'Root')
    return PARTS
# ---------------------------------------------------------------- 色
UP = 4; _s = {}
def sheet(k):
    """設定画の一枚から、背景と縁の線を除き、内側の色で埋めて広げる"""
    if k in _s: return _s[k]
    n, x0, x1 = dict(back=('sheet', 100, 372), palm=('sheet', 790, 1060), men=('parts', 430, 720), te=('parts', 750, 1115))[k]; im = cv2.imread(f'{RAW}/oniude_{n}.jpg')[:, x0:x1]; f = im.astype(int); bg = (f.max(2)-f.min(2) < 14) & (f.min(2) > (120 if n == 'sheet' else 146)); lb, _ = ndi.label(bg); e = np.unique(np.r_[lb[0], lb[-1], lb[:, 0], lb[:, -1]]); bg = ndi.binary_dilation(np.isin(lb, e[e > 0]), iterations=8 if n == 'sheet' else 5)
    if k == 'men': yy, xx = np.mgrid[0:im.shape[0], 0:im.shape[1]]; X = np.abs(xx+x0-575); bg |= (X > 50) & (yy < 356) & (X < 118) & ((yy-356)*-.9+50 < X+90) & ndi.binary_dilation((X > 52+np.clip((345-yy)*.05, 0, 9)) & (yy < 352), iterations=2) | ((X > 34) & (yy > 498) & (yy < 540) & (f[..., 2]-f[..., 0] > 18) & (f[..., 1] > 90))
    q = im[tuple(ndi.distance_transform_edt(bg, return_distances=False, return_indices=True))]; q = cv2.bilateralFilter(q, 5, 14, 3); q = cv2.resize(q, None, fx=UP, fy=UP, interpolation=cv2.INTER_CUBIC).astype(np.float32); _s[k] = np.clip(q+.7*(q-cv2.GaussianBlur(q, (0, 0), 3.)), 0, 255); return _s[k]
LM = A([(816, 135, 776, 150), (858, 82, 838, 75), (912, 55, 908, 40), (973, 76, 997, 60), (1040, 180, 1097, 200), (860, 212, 836, 243), (889, 208, 888, 213), (942, 205, 946, 208), (984, 248, 1008, 290), (858, 350, 848, 432), (978, 350, 1000, 425), (843, 245, 800, 290)], float)      # 三面図の手のひら → 部品の絵の手のひら（ひびのある方）
def to_te(x, z):
    from scipy.interpolate import RBFInterpolator
    q = RBFInterpolator(LM[:, :2], LM[:, 2:], smoothing=2.)(np.stack([915+x, 800-z], 1)); return q[:, 0]-750, q[:, 1]
def sm3(p, f, sd): r = np.random.default_rng(sd); o = 0; return (sum(np.sin(p@(nz(r.normal(0, 1, 3))*f*r.uniform(.6, 1.5))+r.uniform(0, 6.28)) for _ in range(9))/3)
def paint(mat, p, n, u):
    """→ 色(BGR 0〜255), 光 0〜1, ざらつき"""
    N = len(p); g = sm3(p, .5, 1)*.5+sm3(p, 1.6, 2)*.5; w1 = lambda c: A(c, float)[None]*np.ones((N, 1)); hot = np.zeros(N); rough = np.full(N, .78); up = np.clip(n[:, 2]*.5+.5, 0, 1)[:, None]
    if mat == 'hada':
        a = pick(quilt(QW, QH), *arm_uv(p)); c = a*.98
        x = p[:, 0].copy(); z = p[:, 2]; b0 = np.full(N, 1e9)      # 指は、絵の指の真ん中寄りだけを使う。縁の線を引き伸ばさない
        for f in FING:
            Q = A(chain_(f)); Q = np.r_[Q, [Q[-1]+(Q[-1]-Q[-2])]]; cx = np.interp(z, Q[:, 2], Q[:, 0]); d = np.abs(p[:, 0]-cx); m = (d < b0) & (z > (Q[0, 2] if f != 'Thumb' else 520)) & (d < 34); b0 = np.where(m, d, b0); x = np.where(m, cx+(p[:, 0]-cx)*(1-.42*ss(z, Q[0, 2]+4, Q[0, 2]+30)), x)
        b = pick(sheet('back'), 135+x, 800-z, UP); t = pick(sheet('te'), *to_te(x, z), UP); k = ss(n[:, 1], -.35, .35)[:, None]; h = b*k+t*(1-k)
        sd = 1-ss(np.abs(n[:, 1]), .12, .55); tri = pick(quilt(QW, QH), p[:, 1]*1.3+140, 800-p[:, 2]*1.1); m = tri.max(1)[:, None]; dark = h.mean(1, keepdims=True); h = h*(1-sd[:, None]*.75)+(A([[60, 58, 74.]])*(.55+.9*m/110*(1-hotness(tri))[:, None]))*(sd*.75)[:, None]
        k = ss(p[:, 2], 448, 505); c = c*(1-k)[:, None]+h*1.12*k[:, None]; hot = hotness(c); c = c*(.82+.18*up); rough = .86-.25*hot
    elif mat == 'tsume': t = u[:, 1]; c = w1([30, 27, 27])*(.8+.5*t+.10*g)[:, None]; rough[:] = .32
    elif mat == 'men':
        q = from_arm(p); X, Z = q[:, 0], q[:, 2]; c = pick(sheet('men'), 145-X*1.68, 432+(104-Z)*1.75, UP); hot = hotness(c); fr = np.clip(n[:, 1], 0, 1); k = ss(fr, .12, .45)[:, None]; c = c*k+w1([58, 56, 58])*(.75+.25*g+.35*up[:, 0])[:, None]*(1-k); hot = hot*k[:, 0]
        k = np.maximum(ss(np.abs(X), 56, 62), 1-ss(np.hypot(np.abs(X)-44, Z-157), 19, 25)); c = c*(1-k)[:, None]+w1([52, 50, 52])*(.8+.2*g+.4*up[:, 0]+.2*fr)[:, None]*k[:, None]; hot = hot*(1-k)
        i = np.clip((1-((X/36)**2+((Z-42)/17)**2))*3, 0, 1)*ss(q[:, 1], -60, -40); c = c*(1-.86*i)[:, None]; e = ((np.abs(X)-31)/18)**2+((Z-105)/11)**2; k = (e < 1)*ss(q[:, 1], -74, -62); c = c*(1-k)[:, None]+w1([8, 12, 24])*k[:, None]; hot = hot*(1-i)*(1-k); c = c*1.22+4; rough[:] = .46
    elif mat == 'tsuno': t = u[:, 1]; c = w1([52, 50, 52])*(.65+.35*np.abs(np.sin(t*30))*(t < .7)+.30*(t > .7)+.12*g)[:, None]; rough[:] = .40
    elif mat == 'ha': t = u[:, 1]; c = w1([120, 172, 204])*(.62+.38*np.clip(t*1.6, 0, 1)+.08*g)[:, None]; c[:, 2] += 10*(1-t); rough[:] = .42
    elif mat == 'me': q = from_arm(p); e = np.hypot((np.abs(q[:, 0])-31)/11, (q[:, 2]-104)/8); k = np.clip(1.15-e, 0, 1)[:, None]; c = w1([14, 40, 200])*(1-k)+w1([120, 225, 255])*k; hot = np.clip(1.5-e*.8, 0, 1); rough[:] = .3
    elif mat == 'kuchi': c = w1([8, 10, 26])
    elif mat in ('ita', 'byo'):
        sc = sm3(p, .13, 5); c = w1([66, 64, 66])*(.82+.16*g+.14*sc+.30*np.clip(n[:, 2], 0, 1))[:, None]; ru = np.clip((sm3(p, .09, 8)-.35)*1.6, 0, 1)[:, None]*.7; c = c*(1-ru)+w1([34, 48, 92])*ru; rough[:] = .48+.3*ru[:, 0]
        if mat == 'ita':
            th = np.arctan2(p[:, 0], p[:, 1]); a = np.abs(th)/1.28; lo = 166+30*a**1.2; d = np.minimum.reduce([(1.28-np.abs(th))*86, p[:, 2]-lo, 452-p[:, 2]]); c = c*(1+.35*np.exp(-((d-9)/2.2)**2)-.45*np.exp(-((d-13.5)/1.8)**2))[:, None]
            L = pick(quilt(QW, QH), th*78*1.0+210, 640-p[:, 2]*.62); h = hotness(L)*np.clip((sm3(p, .05, 12)-.30)*2.4, 0, 1)*(d > 14); k = np.clip(h*1.6, 0, 1)[:, None]; c = c*(1-k)+L*k; hot = h
        else: c = c*1.35
    elif mat == 'nawa': f = np.sin(u[:, 0]*2*np.pi*13+u[:, 1]*9)*.5+.5; c = w1([92, 138, 172])*(.60+.34*f+.10*g+.18*up[:, 0])[:, None]; rough[:] = .93
    elif mat == 'fusa': f = np.abs(np.sin(u[:, 0]*np.pi*16)); c = w1([88, 134, 170])*(.42+.55*f+.10*g)[:, None]; rough[:] = .95
    elif mat == 'obi': c = w1([42, 56, 78])*(.62+.20*g+.25*np.abs(np.sin(u[:, 1]*np.pi*3)))[:, None]; rough[:] = .85
    elif mat == 'kami': c = w1([196, 212, 222])*(.90+.06*g)[:, None]; st = np.clip((sm3(p, .16, 20)-.25)*1.5, 0, 1)*.75; e = np.minimum(np.minimum(u[:, 0], 1-u[:, 0])*17, np.abs((u[:, 1]*4+1e-4) % 1-.5)*0+9); st = np.clip(st+.35*(e < 1.6), 0, .85)[:, None]; c = c*(1-st)+w1([54, 74, 122])*st; rough[:] = .95
    elif mat == 'iwa':
        c = pick(quilt(QW, QH), p[:, 0]*1.05+250, (p[:, 1]*1.05+400) % 799); rr = np.hypot(p[:, 0], p[:, 1]); sd = 1-ss(np.abs(n[:, 2]), .3, .62); T = pick(quilt(QW, QH), np.arctan2(p[:, 0], p[:, 1])*170+250, (400-p[:, 2]*1.4) % 799); c = c*(1-sd)[:, None]+T*sd[:, None]; h = hotness(c); kp = .22+.78*np.maximum(sd, 1-ss(rr, 130, 165)); c = c*(1-(h*(1-kp))[:, None])+w1([40, 36, 38])*(h*(1-kp))[:, None]; c = c*(1.0+.35*np.clip(n[:, 2], 0, 1))[:, None]; hot = h*kp; rough[:] = .92
    return np.clip(c, 0, 255), np.clip(hot, 0, 1), rough
def bake(P, size):
    """P: V,F,U(角),mat。すべて一枚の絵へ"""
    C, G, Ro = np.zeros((size, size, 3), np.float32), np.zeros((size, size), np.float32), np.full((size, size), .8, np.float32); on = np.zeros((size, size), bool)
    for p in P:
        V, F, U = p['V'], p['F'], p['U']; n = normals(V, F); m = len(F); at = np.c_[V[F].reshape(-1, 3), n[F].reshape(-1, 3), p.get('U0', U).reshape(-1, 2)]; uv = U.reshape(-1, 2)*size-.5; _, o, fid = raster(uv, np.zeros(m*3), np.arange(m*3).reshape(-1, 3), at, size, size); q = fid >= 0
        if not q.any(): continue
        a = o[q].astype(float); c, h, r = paint(p['mat'], a[:, :3], nz(a[:, 3:6]), a[:, 6:]); C[q], G[q], Ro[q] = c, h, r; on |= q
    d, i = ndi.distance_transform_edt(~on, return_indices=True); i = tuple(i); far = d > 14; C, G, Ro = C[i], G[i], Ro[i]; C[far] = 45; G[far] = 0
    H = cv2.GaussianBlur(C.max(2)*(1-G)/255, (0, 0), 1.1)*2.2-cv2.GaussianBlur(G, (0, 0), 2.)*2.2; nx, ny = -cv2.Sobel(H, -1, 1, 0), cv2.Sobel(H, -1, 0, 1); q = np.dstack([nx*.8, ny*.8, np.ones_like(nx)]); q /= np.linalg.norm(q, axis=2, keepdims=True); hot = G[..., None]; C = C*(1+.30*hot)+hot*A([0, 14, 34.])
    return np.clip(C, 0, 255).astype(np.uint8), (q[..., ::-1]*127.5+127.5).astype(np.uint8), (Ro*255).astype(np.uint8), (np.clip(cv2.GaussianBlur(G, (0, 0), 1.2)*1.15, 0, 1)*255).astype(np.uint8)
def model():
    """網ごとに、部品・UV・重みをそろえる → {'M_Body': [...], 'M_Extra': [...]}"""
    a = np.load(f'{W_}/oniude_a.npz'); V, F, n0 = a['V'], a['F'], int(a['n0']); fb = F[(F < n0).all(1)]; v, f, u = decim(V[:n0], fb, 12600, True)
    from scipy.spatial import cKDTree
    d, i = cKDTree(V[:n0]).query(v, k=4); w = 1/(d+.05); W = (a['W'][i]*w[..., None]).sum(1)/w.sum(1)[:, None]; j = np.argsort(-W, 1)[:, 4:]; np.put_along_axis(W, j, 0, 1); W /= W.sum(1, keepdims=True)
    lo, hi = u.reshape(-1, 2).min(0), u.reshape(-1, 2).max(0); u = (u-lo)/(hi-lo)*[1, .93]; B = [dict(V=v, F=f, U=u*.996+.002, W=W, mat='hada', n='hada')]
    for k, q in enumerate(FING): c, g = claw(q); c, g = A(c), A(g, int); g = outward(c, g); w = np.zeros((len(c), len(NAMES))); w[:, NAMES.index(q+'3')] = 1; t = np.linalg.norm(c-c[:11].mean(0), axis=1); t = t/t.max(); th = np.arctan2(*(c-c.mean(0))[:, [0, 1]].T)/6.4+.5; U0 = np.stack([th, t], 1)[g]; B.append(dict(V=c, F=g, U=U0*[.17, .058]+[.02+k*.19, .938], U0=U0, W=w, mat='tsume', n='tsume'))
    P = extras(); X = []; RECT = dict(nawa=(0, 0, .10, .22), fusa=(.11, 0, .10, .22), kami=(.22, 0, .10, .22), ha=(.33, 0, .06, .22), tsuno=(.40, 0, .08, .22), obi=(.49, 0, .12, .22)); sm = [p for p in P if p['mat'] not in RECT]; o = np.r_[0, np.cumsum([len(p['V']) for p in sm])]; _, F2, u = decim(np.concatenate([p['V'] for p in sm]), np.concatenate([p['F']+b for p, b in zip(sm, o)]), 0, True); lo, hi = u.reshape(-1, 2).min(0), u.reshape(-1, 2).max(0); u = (u-lo)/(hi-lo)*[1, .765]*.996+[.002, .234]; k = 0
    for p in sm: n = len(p['F']); assert (F2[k:k+n] == p['F']+o[len([1 for z in X])]).all(); X.append({**p, 'U': u[k:k+n], 'U0': p['U'] if p['U'] is not None else u[k:k+n]}); k += n
    for p in P:
        if p['mat'] in RECT: r = RECT[p['mat']]; X.append({**p, 'U0': p['U'], 'U': p['U']/[1, 1.2 if p['mat'] == 'nawa' else 1]*[r[2], r[3]*.98]+[r[0], r[1]+.002]})
    for p in X: w = np.zeros((len(p['V']), len(NAMES))); w[:, NAMES.index(p['bone'])] = 1; p['W'] = w
    return {'M_Body': B, 'M_Extra': X}
def join(P): o = np.r_[0, np.cumsum([len(p['V']) for p in P])]; return np.concatenate([p['V'] for p in P]), np.concatenate([p['F']+b for p, b in zip(P, o)]), np.concatenate([p['U'] for p in P]), np.concatenate([p['W'] for p in P])
def shot(M, T, q=None, view=0, w=480, h=640, s=.72, z0=-80, cx=0):      # 質感つきの見え方
    im = np.full((h, w, 3), 62, np.float32); zb = np.full((h, w), 1e9)
    for k, P in M.items():
        V, F, U, W = join(P); V = skin(V, W, q) if q is not None else V; a = np.radians(view); R = A([[np.cos(a), np.sin(a), 0], [-np.sin(a), np.cos(a), 0], [0, 0, 1]]); V = V@R.T; n = normals(V, F)[F].reshape(-1, 3); x = V[F].reshape(-1, 3); uv = np.stack([w/2+(x[:, 0]-cx)*s, h-(x[:, 2]-z0)*s], 1); z, o, fid = raster(uv, x[:, 1].copy(), np.arange(len(F)*3).reshape(-1, 3), np.c_[n, U.reshape(-1, 2)], w, h); m = (fid >= 0) & (z < zb); zb[m] = z[m]; o = o[m].astype(float); nn = nz(o[:, :3]); C, N, _, G = T[k]; S_ = C.shape[0]; X, Y = np.clip((o[:, 3]*S_).astype(int), 0, S_-1), np.clip((o[:, 4]*S_).astype(int), 0, S_-1); g = G[Y, X, None]/255.; nm = N[Y, X, ::-1]/127.5-1; l = np.clip(nn@nz(A([-.5, -.62, .6])), 0, 1)*np.clip(1+nm[:, 0]*-.5+nm[:, 1]*.5, .4, 1.6); r = np.clip(nn@nz(A([.8, .1, .3])), 0, 1)**2; im[m] = C[Y, X]*(.40+1.05*l[:, None])*(1-g)+C[Y, X]*1.6*g+r[:, None]*A([10, 26, 60.])
    return np.clip(im, 0, 255).astype(np.uint8)
if __name__ == '__main__' and sys.argv[1] == 'bake':
    import pickle; M = model(); T = {}
    for k, z in (('M_Body', 2048), ('M_Extra', 2048)): P = M[k]; print(k, sum(len(p['F']) for p in P)); T[k] = bake(P, z)
    pickle.dump((M, T), open(f'{W_}/oniude_m.pkl', 'wb')); O = f'{ROOT}/art/rbx'
    for k, t in (('M_Body', 'oniude'), ('M_Extra', 'oniude_extra')): c, n, r, g = T[k]; z = lambda i, s: cv2.resize(i, (s, s), interpolation=cv2.INTER_AREA); cv2.imwrite(f'{O}/{t}_color.jpg', c, [1, 92]); cv2.imwrite(f'{O}/{t}_normal.png', z(n, 1024)); cv2.imwrite(f'{O}/{t}_rough.png', z(r, 512)); cv2.imwrite(f'{O}/{t}_glow.png', z(g, 1024))
if __name__ == '__main__' and sys.argv[1] in ('bake', 'look'):
    import pickle; M, T = pickle.load(open(f'{W_}/oniude_m.pkl', 'rb')); cv2.imwrite(f'{W_}/ude.jpg', np.vstack([np.hstack([shot(M, T, None, a) for a in (180, 90, 0)]), np.hstack([shot(M, T, None, 180, s=1.7, z0=140), shot(M, T, pose(CLAWS, .6, (.12, 0)), 20, s=.95, z0=60), shot(M, T, pose(FIST), 35, s=1.5, z0=350)])]))
if __name__ == '__main__' and sys.argv[1] == 'extra':
    import pickle; Q = extras(); pickle.dump(Q, open(f'{W_}/oniude_x.pkl', 'wb')); V = np.concatenate([p['V'] for p in Q]); o = np.r_[0, np.cumsum([len(p['V']) for p in Q])]; F = np.concatenate([p['F']+a for p, a in zip(Q, o)]); a = np.load(f'{W_}/oniude_a.npz'); V, F = np.r_[V, a['V']], np.r_[F, a['F']+len(V)]
    from collections import Counter; c = Counter()
    for p in Q: c[p['n']] += len(p['F'])
    print(sum(c.values()), c); cv2.imwrite(f'{W_}/ude.jpg', np.vstack([np.hstack([look(V, F, a, w=480, h=640, s=.72, z0=-80) for a in (180, 90, 0)]), np.hstack([look(V, F, a, w=480, h=640, s=1.7, z0=140) for a in (180, 125, 235)])]))
if __name__ == '__main__' and sys.argv[1] == 'shape':
    v, f = body(); n0 = len(v); V, F = [v], [f]
    for q in FING: a, b = claw(q); V.append(A(a)); F.append(A(b, int).reshape(-1, 3)+sum(map(len, V[:-1])))
    V, F = np.concatenate(V), np.concatenate(F); W = weights(V); W[:n0] = weights(v, f); np.savez(f'{W_}/oniude_a.npz', V=V, F=F, W=W, n0=n0); print(len(V), len(F), V.min(0).round(), V.max(0).round())
    r = [np.hstack([look(V, F, a) for a in (0, 60, 180, -60)]), np.hstack([look(skin(V, W, q), F, a) for q, a in ((pose(CLAWS, .6), 0), (pose(CLAWS, .6, (.25, 0)), 50), (pose(FIST), 0), (pose(FIST), 55))])]; cv2.imwrite(f'{W_}/ude.jpg', np.vstack(r))
# ---------------------------------------------------------------- 動き（1コマ = 1/30 秒）。当たりの時刻は HIT
O5, CL, FI = (0,)*5, (.18, .44, .34, .44, .56), FIST; HIT = dict(harau=.30, nigiru=.36, tsubusu=.46, ougi=1.30)
def keys(K, n):
    from scipy.interpolate import PchipInterpolator as pc
    t = np.arange(n)/30; full = dict(up=0., yaw=0., lean=0., elbow=0., wx=0., wy=0., spread=.5, **{f'c{i}': 0. for i in range(5)}); T, rows = [], []
    for k, d in K:
        d = dict(d); c = d.pop('c', None); full = {**full, **d}
        if c is not None: full.update({f'c{i}': v for i, v in enumerate(c)})
        T.append(k); rows.append(list(full.values()))
    v = pc(T, A(rows, float))(np.clip(t, T[0], T[-1])); return [dict(zip(full, r)) for r in v]
def clips():
    C = {}; t = np.arange(120)/120*2*np.pi; C['idle'] = (True, [dict(up=0, yaw=.10*np.sin(a), lean=.10+.05*np.sin(a+.6), elbow=.05*np.sin(a), wx=.10+.14*np.sin(a-.7), wy=.10*np.sin(a*1+1.4), spread=.7+.25*np.sin(a), **{f'c{i}': CL[i]+.16*np.sin(2*a-i*.75) for i in range(5)}) for a in t])
    C['deru'] = (False, keys([(0, dict(up=-820, c=(.7, .8, .8, .8, .8), wx=.35, spread=0, lean=.05)), (.17, dict(up=45, wx=.25)), (.27, dict(up=-12, c=(.5, .6, .6, .6, .6))), (.40, dict(up=0, c=(-.05, .02, 0, .02, .05), wx=-.34, spread=1.2, lean=-.08)), (.62, dict(wx=-.22, spread=1.1)), (1.1, dict(lean=.13, wx=.02, c=CL, spread=.7))], 34))
    C['shizumu'] = (False, keys([(0, dict(lean=.10, c=CL, wx=.1, spread=.7)), (.16, dict(up=26, c=(.6, .75, .75, .75, .8), wx=.3)), (.62, dict(up=-850, c=FI, wx=.5))], 20))
    C['harau'] = (False, keys([(0, dict(up=-820, yaw=1.0, lean=-.20, wx=-.10, c=CL, spread=.8)), (.13, dict(up=40, lean=-.34, wx=-.50, elbow=-.10)), (.21, dict(up=6, yaw=.95, lean=-.30, wx=-.55)), (.30, dict(up=0, yaw=.05, lean=.72, wx=.30, elbow=.12)), (.38, dict(yaw=-.62, lean=.86, wx=.52)), (.60, dict(yaw=-.86, lean=.74, wx=.42, c=(.3, .6, .6, .6, .7))), (.98, dict(up=-860, yaw=-.95, lean=.30, c=FI))], 31))
    C['nigiru'] = (False, keys([(0, dict(up=-820, lean=.18, c=(.1, .2, .2, .2, .2), wx=.1, spread=.9)), (.14, dict(up=40, wx=-.42, c=(-.05, .02, .02, .02, .05), spread=1.2)), (.24, dict(up=0, lean=.42, wx=.10)), (.36, dict(lean=.60, wx=.42, c=(.9, .92, .95, .95, .95), spread=0)), (.44, dict(c=FI, wx=.36)), (.50, dict(wy=.10)), (.56, dict(wy=-.10)), (.62, dict(wy=.06, lean=.56)), (.72, dict(wy=0)), (1.05, dict(up=-860, lean=.36))], 33))
    C['tsubusu'] = (False, keys([(0, dict(up=-820, lean=-.05, c=(.4, .6, .6, .6, .6), spread=.2)), (.15, dict(up=52, lean=-.22, wx=-.25, c=FI)), (.31, dict(up=30, lean=-.42, elbow=-.14, wx=-.36)), (.46, dict(up=0, lean=1.22, elbow=.12, wx=-.02)), (.53, dict(lean=1.12, wx=.10)), (.62, dict(lean=1.21, wx=0)), (.86, dict()), (1.26, dict(up=-560, lean=1.0, elbow=0))], 39))
    q = [(0, dict(up=-850, lean=.02, c=(.7, .8, .8, .8, .8), wx=.35, spread=0)), (.20, dict(up=60, wx=.18)), (.32, dict(up=-10)), (.48, dict(up=0, lean=-.12, wx=-.42, c=(-.08, -.02, -.02, 0, .02), spread=1.35)), (.62, dict(yaw=.05)), (.70, dict(yaw=-.04, wx=-.34, c=(-.02, .12, .08, .05, .05))), (.80, dict(yaw=0, c=(.35, .95, .85, .70, .55), spread=.1)), (.88, dict(c=FI, wx=-.10)), (.98, dict(lean=-.36, elbow=-.12, wx=-.30, up=22)), (1.10, dict(lean=-.42, elbow=-.16, wx=-.34)), (1.30, dict(up=0, lean=1.24, elbow=.12, wx=0)), (1.37, dict(lean=1.12, wx=.12)), (1.47, dict(lean=1.23, wx=0)), (1.9, dict()), (2.4, dict(up=-300, lean=1.1))]; C['ougi'] = (False, keys(q, 73)); return C
def motion():
    J_ = np.stack([J[n] for n in NAMES]); sh = [NAMES.index(f'Shide{i}') for i in range(len(SH))]; fo = NAMES.index('Fore'); out = {}
    for k, (lp, L) in clips().items():
        r = [pose([d[f'c{i}'] for i in range(5)], d['spread'], (d['wx'], d['wy']), d['lean'], d['yaw'], d['up'], elbow=d['elbow']) for d in L]; R, T = np.stack([a for a, _ in r]), np.stack([b for _, b in r]); n = len(L)
        if not lp: T[:, 0, 2] = -80*ss(-A([d['up'] for d in L]), 330, 760)      # 割れた地面も、腕と一緒に持ち上がり、沈む
        for i in sh:      # 紙垂：重さと、腕の動きの遅れで揺れる
            rest = np.einsum('nij,j->ni', R[:, fo], [0, 0, -1.]); x = T[0, i]+[0, 0, -40.]; v = np.zeros(3); idx = list(range(n))*(3 if lp else 1)
            for f in idx:
                goal = T[f, i]+nz(A([0, 0, -.72])+rest[f]*.45)*40
                for _ in range(4): v = (v+(goal-x)*330/120)*np.exp(-7.5/120); x = x+v/120
                d = nz(x-T[f, i]); d = nz(d+rest[f]*.15); R[f, i] = to(d, rest[f])@R[f, fo] if d@rest[f] > -.9 else R[f, fo]; x = T[f, i]+d*40
        out[k] = (lp, R, T)
    return out
if __name__ == '__main__' and sys.argv[1] in ('motion', 'film'):
    MO = motion()
    if sys.argv[1] == 'film':
        import pickle; M, T = pickle.load(open(f'{W_}/oniude_m.pkl', 'rb')); k = sys.argv[2]; fr = [int(x) for x in sys.argv[3].split(',')]; az = float(sys.argv[4]) if len(sys.argv) > 4 else 50; _, R, P = MO[k]; cv2.imwrite(f'{W_}/film_{k}.jpg', np.hstack([shot(M, T, (R[f], P[f]), az, w=300, h=330, s=.32, z0=-120) for f in fr])); sys.exit()
    import base64; from scipy.spatial.transform import Rotation as Ro
    H = 3/745; C = A([[-1., 0, 0], [0, 0, 1], [0, 1, 0]]); d = f'{ROOT}/rbx/src/shared/Motion/oniude'; os.makedirs(d, exist_ok=True)
    for c, (lp, R, T) in MO.items():
        P = T@C.T*H; Q = Ro.from_matrix((C@R@C.T).reshape(-1, 3, 3)).as_quat().reshape(len(R), -1, 4)
        for i in range(1, len(Q)): Q[i] *= np.where((Q[i]*Q[i-1]).sum(-1, keepdims=True) < 0, -1, 1)
        assert np.abs(P).max() < 8; b = base64.b64encode(np.concatenate([np.round(P*4000), np.round(Q*32767)], -1).astype('<i2').tobytes()).decode(); assert len(b) < 195000, len(b)
        open(f'{d}/{c}.luau', 'w').write(f'return {{ n = {len(R)}, loop = {str(lp).lower()}, speed = 0, root = {{'+','.join(['0'], ) .replace('0', ','.join(['0']*(2*len(R))))+f'}}, data = "{b}" }}\n'); print(c, len(R), len(b))
    rest = {n: ((C@J[n])*H).round(4).tolist() for n in NAMES}
    open(f'{d}/init.luau', 'w').write('-- 骨の並びと、休みの姿勢での位置（m）\nreturn { names = {'+','.join(f'"{x}"' for x in NAMES)+'}, rest = {'+','.join('{'+','.join(map(str, rest[x]))+'}' for x in NAMES)+'}, fit = {"Pinky1","Thumb1","Middle1","Hips"} }\n')
if __name__ == '__main__' and sys.argv[1] == 'glb':
    import pickle; from kit import *; M, _ = pickle.load(open(f'{W_}/oniude_m.pkl', 'rb')); H = 3/745; reset(); ar = bpy.data.armatures.new('Armature'); arm = bpy.data.objects.new('Armature', ar); bpy.context.collection.objects.link(arm); bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT')
    for n in NAMES: b = ar.edit_bones.new(n); b.head = J[n]*H; b.tail = J[n]*H+[0, 0, .05]
    for n, p in PAR.items(): ar.edit_bones[n].parent = ar.edit_bones[p]
    bpy.ops.object.mode_set(mode='OBJECT'); obs = [arm]
    for k, P in M.items():
        V, F, U, W = join(P); print(k, len(F)); assert len(F) < 19900; me = bpy.data.meshes.new(k); me.from_pydata((V*H).tolist(), [], F.tolist()); me.uv_layers.new().data.foreach_set('uv', (U*[1, -1]+[0, 1]).reshape(-1).astype(np.float32)); o = bpy.data.objects.new(k, me); bpy.context.collection.objects.link(o); me.polygons.foreach_set('use_smooth', np.ones(len(F), bool)); me.materials.append(bpy.data.materials.new('extra' if 'Extra' in k else 'body')); assert len(me.polygons) == len(F)
        for i, n in enumerate(NAMES):
            q = np.flatnonzero(W[:, i] > .004)
            if len(q):
                g = o.vertex_groups.new(name=n)
                for v in np.unique(np.round(W[q, i], 3)): g.add(q[np.round(W[q, i], 3) == v].tolist(), float(v), 'REPLACE')
        o.parent = arm; md = o.modifiers.new('a', 'ARMATURE'); md.object = arm; obs.append(o)
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in obs]; bpy.context.view_layer.objects.active = arm; bpy.ops.export_scene.gltf(filepath=f'{ROOT}/art/rbx/oniude.glb', use_selection=True, export_skins=True, export_animations=False, export_image_format='NONE')
