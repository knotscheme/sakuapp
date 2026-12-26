"""ナナシ：素体と服の部品をまとめ、設定画の色を写し、$WORK/nanashi_parts.npz と art/tex/nanashi_*.png を作る。"""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import cv2, nanashi_shape as M
from sculpt import raster, normals, ndi, RAW
from scipy.spatial import cKDTree
WORK = os.environ['WORK']; A = np.array; T = 2048; UPS = 3; rng = np.random.default_rng(5)
DEC = dict(tabi=950, knot=260, knot_b=300, hakama=3300, sleeve=1600, torso_front=1500, torso_back=1300, kyahan=1000, tekko=800, skin=9800, uchisode=420, obi=1100, tasukiL=620, tasukiR=620)


def simplify(p, n):
    """面を減らす。絵の座標は保つ"""
    V, F, U = p['V'], p['F'], p['UV']; key = np.round(V, 3); _, i, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); inv = inv.ravel(); f = inv[F]; ok = (f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 2] != f[:, 0]); F, f = F[ok], f[ok]
    o = mesh('x', V[i], f.tolist(), [[tuple(U[a]) for a in t] for t in F] if not p.get('smart') else None); me = o.data; md = o.modifiers.new('d', 'DECIMATE'); md.ratio = min(1, n/len(f)); bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.modifier_apply(modifier='d')
    if p.get('smart'): bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=np.radians(66), island_margin=.01); bpy.ops.object.mode_set(mode='OBJECT')
    me.calc_loop_triangles(); co = A([v.co for v in me.vertices]); tl = A([t.loops for t in me.loop_triangles]); lv = A([l.vertex_index for l in me.loops]); uv = A([d.uv for d in me.uv_layers[0].data]); k = np.c_[lv, np.round(uv*4000)]; _, i, inv = np.unique(k, axis=0, return_index=True, return_inverse=True); p.update(V=co[lv[i]], UV=uv[i], F=inv.ravel()[tl]); bpy.data.objects.remove(o)


def skin_part():
    """見えている肌だけを取り出し、手を大きく取って絵に並べ直す"""
    b = np.load(f'{WORK}/body_rig.npz'); V, Q, uv, UV = b['V'], b['F'], b['uv'], b['UV']; tri = np.r_[Q[:, [0, 1, 2]], Q[:, [0, 2, 3]]]; tuv = np.r_[UV[:, [0, 1, 2]], UV[:, [0, 2, 3]]]; k = M.visible(True); tri, tuv = tri[k], tuv[k]
    key = np.c_[tri.ravel(), tuv.ravel()]; _, i, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); inv = inv.ravel(); vi, ui = key[i].T; F = inv.reshape(-1, 3); from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components as cc
    n = len(vi); g = coo_matrix((np.ones(len(F)*2), (np.r_[F[:, 0], F[:, 1]], np.r_[F[:, 1], F[:, 2]])), (n, n)); nc, lab = cc(g, False); u = uv[ui].copy(); P = V[vi]; bx = []; sc = np.zeros(n)
    for c in range(nc):
        q = lab == c; z = P[q][:, 2].mean(); s = (2.6 if z < 470 else 1.0 if z > 700 else .8); u[q] = (u[q]-u[q].min(0))*s; bx.append((u[q].max(0), c)); sc[q] = 1/s
    W = 1.18; x = y = h = 0; at = {}
    for (w, hh), c in sorted(bx, key=lambda t: -t[0][1]):
        if x+w > W: x, y, h = 0, y+h+.012, 0
        at[c] = (x, y); x += w+.012; h = max(h, hh)
    for c, p in at.items(): u[lab == c] += p
    H = y+h; print('肌', len(F), 'H/W', round(H/W, 2)); return dict(name='skin', V=P, F=F, UV=u/[W, H], wh=(1000, int(1000*H/W)), mat='skin', tex='extra', w='body', bi=vi, old=uv[ui], sc=sc, WH=(W, H))


reset(); P = [p for p in M.clothes()]; M.push; by = {}
for p in P:
    nm = p['name'].replace('_R', '') if p.get('right') else p['name']
    if nm in DEC:
        q = by.get(nm) if p.get('right') else None
        if q is not None: p.update(V=q['V']*[-1, 1, 1], F=q['F'][:, ::-1], UV=q['UV'].copy())
        else: simplify(p, DEC[nm]); by[nm] = p
    if p['name'].startswith('cloth'): p['tex'] = 'extra'
    if p['mat'] in ('hair', 'cord', 'inner', 'zori', 'black', 'tassel', 'rope'): p['tex'] = 'extra'
q = skin_part(); hi = dict(q); simplify(q, DEC['skin']); k = cKDTree(np.c_[hi['UV']*300, hi['V']*.2]).query(np.c_[q['UV']*300, q['V']*.2])[1]; q.update(old=hi['old'][k]+(q['UV']-hi['UV'][k])*hi['sc'][k][:, None]*A([hi['WH']]), bi=hi['bi'][k]); q['keep'] = M.visible(False, 6., q['V'][q['F']].mean(1)); P.append(q)      # 肌は面を減らす

for w_ in sorted({p['w'] for p in P if p['name'] == 'lock'}):      # 毛束は房ごとまとめて減らす
    L_ = [p for p in P if p['name'] == 'lock' and p['w'] == w_]; o = np.cumsum([0]+[len(p['V']) for p in L_]); q = dict(L_[0]); UV_ = []
    for p in L_:
        u = p['UV'].copy()
        if p.get('rep'): v = u[:, 1]*max(p['rep'], .2); u[:, 1] = 1-np.abs((v % 2)-1)
        UV_.append(u)
    q.update(V=np.concatenate([p['V'] for p in L_]), F=np.concatenate([p['F']+o[i] for i, p in enumerate(L_)]), UV=np.concatenate(UV_), rep=None); simplify(q, int(len(q['F'])*.66)); P = [p for p in P if not (p['name'] == 'lock' and p['w'] == w_)]; P.insert(len(P)-1, q)
for nm, n_, d_ in (('hakama', 700, 8.5), ('sleeve', 420, 4), ('torso_front', 260, 4), ('torso_back', 260, 4), ('kyahan', 160, 1.6)):      # 裏地：口や合わせ目が開いても、向こうが透けないように
    for p in [p for p in P if p['name'].replace('_R', '') == nm or p['name'] == nm]:
        q = dict(p); q.update(rep=None, V=p['V'].copy(), UV=p['UV'].copy(), F=p['F'].copy()); simplify(q, n_); N_ = normals(q['V'], q['F'].astype(np.int32)); _, iv = np.unique(np.round(q['V'], 2), axis=0, return_inverse=True); iv = iv.ravel(); S_ = np.zeros((iv.max()+1, 3)); np.add.at(S_, iv, N_); S_ /= np.linalg.norm(S_, axis=1, keepdims=True)+1e-9
        q.update(src=q['V'].copy(), V=q['V']-S_[iv]*d_, F=q['F'][:, ::-1], name='ura_'+p['name'], mat='inner', tex='extra', wh=(48, 48), share='uraw' if p['w'] in ('sleeve', 'torso') else 'ura', w='ura_'+p['w'], right=False); P.insert(len(P)-1, q)

for p in P:      # 薄い部品は表裏の両方に面を張る
    if p['name'].startswith(('kyahan_e', 'tamoto', 'sleeve_cap', 'uchisode_e', 'cloth_b')) or p['name'].endswith('_u'): n_ = len(p['V']); p.update(V=np.r_[p['V'], p['V']], UV=np.r_[p['UV'], p['UV']], F=np.r_[p['F'], p['F'][:, ::-1]+n_])


def pack(ps, W):
    keys = {}
    for p in ps: k = p.get('share') or p['name'].replace('_R', '') if p.get('right') else p.get('share') or p['name']; k = 'himo_t' if p['name'].startswith('himo_t') else k; p['key'] = k; keys.setdefault(k, p['wh'])
    ks = sorted(keys, key=lambda k: -keys[k][1])
    def tr(s):
        x = y = h = 0; at = {}
        for k in ks:
            w_, h_ = [max(8, int(v*s)) for v in keys[k]]
            if w_+4 > W: return None
            if x+w_+4 > W: x, y, h = 0, y+h, 0
            at[k] = (x+2, y+2, w_, h_); x += w_+4; h = max(h, h_+4)
        return at if y+h <= W else None
    lo, hi = .1, 4
    for _ in range(24): m = (lo+hi)/2; lo, hi = (m, hi) if tr(m) else (lo, m)
    print('絵の倍率', round(lo, 2), len(ks)); return tr(lo)
def weld(V, F):
    N0 = normals(V, F.astype(np.int32)); _, iv = np.unique(np.round(V, 2), axis=0, return_inverse=True); iv = iv.ravel(); N = np.zeros((iv.max()+1, 3)); np.add.at(N, iv, N0); N = N[iv]; N /= np.linalg.norm(N, axis=1, keepdims=True)+1e-9; b = (N*N0).sum(1) < .35; N[b] = N0[b]; return N
for p in P: p['N'] = weld(p['V'], p['F'])
out = {}
for tex in ('body', 'extra'):
    ps = [p for p in P if p['tex'] == tex]; at = pack(ps, T)
    for p in ps:
        u = p['UV'].copy()
        if p.get('rep'): v = u[:, 1]*max(p['rep'], .2); u[:, 1] = 1-np.abs((v % 2)-1)
        x, y, w, h = at[p['key']]; p['px'] = np.c_[x+.5+np.clip(u[:, 0], 0, 1)*(w-1), y+.5+np.clip(u[:, 1], 0, 1)*(h-1)]
    out[tex] = (ps, at)


def up(im):
    q = cv2.fastNlMeansDenoisingColored(im, None, 2, 3, 5, 15); q = cv2.resize(q, None, fx=UPS, fy=UPS, interpolation=cv2.INTER_CUBIC); b = cv2.bilateralFilter(q, 7, 16, 4).astype(np.float32); return np.clip(b+1.0*(b-cv2.GaussianBlur(b, (0, 0), 1.6))+.35*(b-cv2.GaussianBlur(b, (0, 0), 4)), 0, 255)
fr, sb = cv2.imread(f'{RAW}/hero_front.jpg'), cv2.imread(f'{RAW}/hero_sideback.jpg'); az = np.radians(67); ca, sa = np.cos(az), np.sin(az)
def mask(im, th=7):
    """外の背景だけを抜く。白い布は背景と色が近いので、縁の線の外からつながる所だけを背景とみなす"""
    lab = cv2.cvtColor(im, cv2.COLOR_BGR2LAB).astype(float); bg = np.median(np.concatenate([lab[:, :10], lab[:, -10:]], 1), 1)[:, None]; near = np.linalg.norm((lab-bg)*[.6, 1.6, 1.6], axis=2) < th; core = ndi.binary_erosion(near, iterations=2, border_value=1); l, n = ndi.label(core); e = np.unique(np.r_[l[0], l[:, 0], l[:, -1]]); out_ = ndi.binary_dilation(np.isin(l, e[e > 0]), iterations=2); return ndi.binary_erosion(~out_, iterations=2)
def solid(im):      # 輪郭の外を、内側の色で埋める
    m = mask(im); i = ndi.distance_transform_edt(~m, return_distances=False, return_indices=True); return im[tuple(i)]
S_ = {k: up(solid(v)) for k, v in dict(front=fr, left=sb[:, :512].copy(), back=sb[:, 512:].copy()).items()}
SRC = dict(front=(S_['front'], lambda p: (p[:, 0]+384, 975-p[:, 2]), A([0, -1, 0])), left=(S_['left'], lambda p: ((p[:, 1]*sa+p[:, 0]*ca)/1.332+308, 737-p[:, 2]/1.332), A([sa, -ca, 0])), back=(S_['back'], lambda p: (207-p[:, 0]/1.338, 727-p[:, 2]/1.338), A([0, 1, 0])))
VV = np.concatenate([p['V'] for p in P]); off = np.cumsum([0]+[len(p['V']) for p in P]); FF = np.concatenate([p['F']+o for p, o in zip(P, off)]).astype(np.int32); own = np.concatenate([np.full(len(p['F']), i) for i, p in enumerate(P)]); hairp = A([p['mat'] == 'hair' for p in P])
ZB = {}
for v, (im, fn, ax) in SRC.items():
    x, y = fn(VV); d = -(VV @ ax); H, W = im.shape[:2]; zb, _, _ = raster(np.c_[x, y].astype(float)*UPS, d.astype(float), FF, np.zeros((len(VV), 1)), W, H); ZB[v] = zb
# 物陰の暗さ：まわりにどれだけ面が詰まっているか
_lo = VV.min(0)-30; _h = 4.; _n = np.ceil((VV.max(0)+30-_lo)/_h).astype(int); _g = np.zeros(_n, np.float32); _c = VV[FF].mean(1); _a = np.linalg.norm(np.cross(VV[FF[:, 1]]-VV[FF[:, 0]], VV[FF[:, 2]]-VV[FF[:, 0]]), axis=1)/2; _i = ((_c-_lo)/_h).astype(int); np.add.at(_g, tuple(_i.T), np.minimum(_a, 60)); _g = np.minimum(_g/16, 1.6); G1, G2 = ndi.gaussian_filter(_g, 1.6), ndi.gaussian_filter(_g, 4.)
def ao(p, n): f = lambda g, d: ndi.map_coordinates(g, ((p+n*d-_lo)/_h).T, order=1); return np.clip(1.06-0.95*np.clip(f(G1, 9)-.10, 0, 1)-.8*np.clip(f(G2, 22)-.09, 0, 1), .55, 1.03)
def paint(p):
    x, y, w, h = out[p['tex']][1][p['key']]; ex = p['old'] if 'old' in p else np.zeros((len(p['V']), 2)); _, at, fid = raster((p['px']-[x, y]).astype(float), np.zeros(len(p['V'])), p['F'].astype(np.int32), np.c_[p['V'], p['N'], ex].astype(float), w, h); on = fid >= 0; n = at[..., 3:6][on]; return on, at[..., :3][on], n/(np.linalg.norm(n, axis=1, keepdims=True)+1e-9), at[..., 6:][on]
def fill(img, on): return img[tuple(ndi.distance_transform_edt(~on, return_distances=False, return_indices=True))]
BASE = dict(cloth=(178, 194, 203), dark=(58, 60, 61), darkhem=(40, 42, 43), red=(44, 38, 98), hem=(150, 166, 176), inner=(96, 106, 114), ura=(40, 42, 43), uraw=(138, 150, 157))      # 白い着物の裏は、明るい布
def noise(h, w, a, b=None): q = cv2.GaussianBlur(rng.normal(0, 1, (h, w)).astype(np.float32), (0, 0), a, sigmaY=b or a); return (q-q.mean())/q.std()
def weave(h, w): yy, xx = np.mgrid[0:h, 0:w]; return .5*np.sin(xx*2.1)*np.sin(yy*2.1)+.35*noise(h, w, .7)+.3*noise(h, w, 5, .7)+.3*noise(h, w, .7, 5)
def like(c, mt, wrap=0):
    """この布の色らしい画素か（ほかの部品の写り込みをはじく）"""
    hs = cv2.cvtColor(np.clip(c, 0, 255).astype(np.uint8)[None], cv2.COLOR_BGR2HSV)[0].astype(int); H, S, V = hs.T; red = ((H < 8) | (H > 168)) & (S > 95); skin = (H < 16) & (S > 62) & (V > 118) & ~red
    if mt == 'cloth': return (V > 84) & (S < 105) & ~red & ~skin
    if mt == 'red': return red & (V > 35)
    if wrap: return (V < 112) & ~red & ~((H < 20) & (S > 62) & (V > (52 if wrap == 2 else 130)))
    if mt == 'dark': return (V < 116) & ~red & ~skin & ~((S > 62) & (V > 70) & (H < 30))
    return np.ones(len(c), bool)
_CL = {}
def cloth_paint(pos):
    """顔布：設定画の布から、かかった髪と縄と輪郭線を消し、布の丸みに沿って貼る"""
    if not _CL:
        im = fr[100:245, 330:440].copy(); g = im.mean(2); yy, xx = np.mgrid[100:245, 330:440]; bot = np.interp(xx, [345, 365, 372, 385, 400, 410, 422], [228, 228, 231, 234, 232, 228, 228]); ink = (xx > 374) & (xx < 395) & (yy > 130) & (yy < 229); out_ = (xx < 347) | (xx > 420) | (yy < 113) | (yy > bot-1.5)
        dk = (g < 150) & ~ink; dk = cv2.dilate(dk.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0; dk |= (yy > 115) & (yy < 125) | out_; dk &= ~(ink & (yy > 131)); f = cv2.inpaint(im, dk.astype(np.uint8), 4, cv2.INPAINT_TELEA); k_ = cv2.GaussianBlur(dk.astype(np.float32), (0, 0), 1.5)[..., None]; f = f*(1-k_)+cv2.GaussianBlur(f, (0, 0), 2.5)*k_; _CL['im'] = up(np.clip(f, 0, 255).astype(np.uint8)).astype(np.float32)
        x = np.linspace(0, 42, 400); y = 37*np.minimum(x/39, 1.05)**3.4; _CL['s'] = (x, np.r_[0, np.cumsum(np.hypot(np.diff(x), np.diff(y)))])
    x, s_ = _CL['s']; ax = np.abs(pos[:, 0]); q = np.interp(ax, x, s_); e = np.interp(39, x, s_); t = np.where(q < 14, q, 14+(37.6-14)*np.clip((q-14)/(e-14), 0, 1)); px = 383.8+np.sign(pos[:, 0])*t; bot = np.interp(px, [345, 365, 372, 385, 400, 410, 422], [226, 226, 229, 232, 230, 226, 226]); py = np.clip(975-pos[:, 2], 114, bot)
    return np.stack([ndi.map_coordinates(_CL['im'][..., i], [(py-100+.5)*UPS-.5, (px-330+.5)*UPS-.5], order=1, mode='nearest') for i in range(3)], 1)*1.02


def project(p):
    on, pos, nor, _ = paint(p); mt = p['mat']; acc = np.zeros((len(pos), 3)); wt = np.zeros(len(pos)); flat = mt in ('cloth', 'dark', 'red')
    cut = .30 if p['name'].startswith(('kyahan', 'tekko')) else .18; pair = any(q is not p and q['key'] == p['key'] for q in P); hak = p['name'].startswith('hakama')      # 左右で同じ絵を使う部品は、隠れた所を反対側の絵で補う
    src = [(v, 1, 1.) for v in SRC]+([('left', -1, 1.)] if not p['name'].startswith(('bow', 'musubi')) else [])+([('front', -1, .12), ('back', -1, .12)] if pair else [])
    for v, sg, kw in src:
        im, fn, ax = SRC[v]; q, n = pos*[sg, 1, 1], nor*[sg, 1, 1]; face = n @ ax; x, y = fn(q+[0, 0, 1]*(16*np.clip((575-q[:, 2:])/37, 0, 1)) if v == 'left' and p['name'].startswith('uchisode') else q-[0, 0, 1]*np.maximum(q[:, 2:]-849, 0)*1.7 if p['name'] == 'cloth' else q); y0 = fn(q)[1]; x = x+(np.interp(q[:, 2], [440, 528, 560], [-60, -44, -32])/1.332 if v == 'left' and p['name'].startswith(('tekko', 'uchisode')) else 0); xs, ys = x*UPS, y*UPS; z = ndi.map_coordinates(ndi.minimum_filter(ZB[v], 27 if hak else 9), [y0*UPS, fn(q)[0]*UPS], order=0, mode='nearest'); vis = np.clip(1-((-(q @ ax))-z-7)/5, 0, 1); w = np.clip((face-cut)/(1-cut), 0, 1)**(4 if v != 'left' else 5)*vis*kw*dict(front=1.2, left=.8, back=1.)[v]
        if v == 'left' and p['name'].startswith('hakama'): w = w*M.ss(pos[:, 2], 372, 330)
        c = np.stack([ndi.map_coordinates(im[..., i], [ys, xs], order=1, mode='nearest') for i in range(3)], 1); lk = like(c, mt, 1 if p['name'].startswith('kyahan') else 2*p['name'].startswith('tekko')) if p['name'] != 'cloth' else np.maximum((np.abs(pos[:, 0]) < 14)*(pos[:, 2] < 848) | (pos[:, 2] < 786), ndi.map_coordinates(ndi.gaussian_filter((ndi.minimum_filter(im.mean(2), 17) > 128).astype(np.float32), 5), [ys, xs], order=1, mode='nearest')**2); lk = lk*((ndi.map_coordinates(ndi.minimum_filter(im.mean(2), 15), [ys, xs], order=0, mode='nearest') > 118)*(pos[:, 2] < 772+pos[:, 1]*.2) | (pos[:, 2] < 735) | (pos[:, 1] < -24)) if mt == 'cloth' and p['name'] != 'cloth' else lk; lk = lk*(pos[:, 2] < 748) if p['name'].startswith('uchi_') else lk*0 if p['name'] == 'cloth' and v != 'front' else lk; w = w*lk*((c[:, 2]-c[:, 0] < 16) | (pos[:, 2] < 385) if hak else 1); acc += c*w[:, None]; wt += w
    col = acc/np.maximum(wt, 1e-6)[:, None]; good = wt > .06; base = np.tile(A(BASE.get(mt, BASE['cloth']), float), (len(pos), 1)); miss = np.flatnonzero(~good)
    if good.sum() > 80 and len(miss):      # 絵に写らない所は、近くの色をぼかして続ける
        gi = np.flatnonzero(good); gi = gi[::max(1, len(gi)//60000)]; dd, ii = cKDTree(pos[gi]).query(pos[miss], k=48, workers=-1); w = 1/(dd+10)**2; nb = (col[gi][ii]*w[..., None]).sum(1)/w.sum(1)[:, None]; f = np.exp(-dd[:, 0]/40)[:, None]; base[miss] = nb*f+base[miss]*(1-f)
    a = np.clip(wt/.14, 0, 1)[:, None]*good[:, None]; col = col*a+base*(1-a)
    if hak:      # 脇の開き：下の白い着物が見える
        hw = np.interp(pos[:, 2], [436, 450, 506], [0, 4, 17]); d = hw-np.abs(pos[:, 1]-6+.06*(500-pos[:, 2]))*1.0; k = np.clip(d/1.6, 0, 1)*(pos[:, 0] > 60); wh = A([152, 172, 184.])*(.82+.16*np.sin(pos[:, 1]*.55+pos[:, 2]*.02)+.08*np.sin(pos[:, 1]*1.3))[:, None]*np.clip(.62+d/12, 0, 1)[:, None]; col = col*(1-k[:, None])+wh*k[:, None]; col *= (1-.55*np.exp(-(d/1.7)**2)*(pos[:, 0] > 60)*(pos[:, 2] > 434))[:, None]
    if p['name'].startswith('tamoto'): col = A([168, 186, 196.])*(.93+.05*np.sin(pos[:, 2]*.11+pos[:, 0]*.3)+.03*np.sin(pos[:, 2]*.29))[:, None]; a = a*0+1      # 脇の布：腕を上げた時だけ見える所なので、白い布の色で塗る
    if p['name'] in ('cloth', 'cloth_t'): col = cloth_paint(pos); a = a*0+1
    return on, pos, nor, col, a[:, 0]
def tile(k, mt, w, h, p):
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); u, v = xx/w, yy/h; f = lambda c: np.ones((h, w, 1))*A(c, float)
    if mt in ('inner', 'hem', 'darkhem'): return f(BASE[k if k in ('ura', 'uraw') else mt])*(1+.05*weave(h, w)+.06*noise(h, w, 6))[..., None], .92, 0, None
    if mt == 'black': return f((56, 76, 94))*(1+.25*np.sin(u*2*np.pi)+.15*np.sin(v*40+u*6)+.08*noise(h, w, 1))[..., None], .85, 0, None
    if mt == 'hair': q = noise(h, w, .8, 40)*.5+noise(h, w, 2.2, 60)*.6; tone = np.array([.88, 1.0, 1.12, .95])[np.minimum((u*4).astype(int), 3)]; hi = np.exp(-((v-.30)/.13)**2)*.7+np.exp(-((v-.70)/.10)**2)*.3; g = np.clip((27+10*q+hi*(22+20*np.clip(q, -.5, 2)))*tone*(1-.35*np.clip(v-.75, 0, 1)*2), 7, 125); return np.stack([g*.98, g*.98, g*1.0], -1), .52, 0, q*.5
    if mt == 'rope': g = np.abs(np.cos(3*u*np.pi)); fib = noise(h, w, .8, 7); return f((62, 88, 108))*(.36+.74*g**.7+.09*fib)[..., None], .8, 0, fib*.35+g
    if p['name'].startswith('himo_t'): return f((40, 50, 60))*(1+.2*noise(h, w, .8, 3))[..., None], .9, 0, None
    if mt == 'cord': fib = np.sin((u*2+v*9)*2*np.pi)*.5+.4*noise(h, w, .8, 3); return f(dict(kaocord=(82, 98, 112), yuicord=(44, 48, 54)).get(k, (47, 62, 76)))*(1+.22*fib)[..., None], .85, 0, fib*.5
    if mt == 'tassel': fib = noise(h, w, .8, 30)*.6+noise(h, w, 2, 40)*.4; return f((58, 82, 102))*(1.06-.3*v+.17*fib)[..., None], .8, 0, fib
    if mt == 'zori': st = np.sin(u*2*np.pi*46)*.4+.4*np.sin(v*30)+.3*noise(h, w, 1.2); return f((52, 68, 84))*(1+.2*st)[..., None], .9, 0, st
    raise KeyError(mt)
SK = cv2.imread(f'{ROOT}/art/base/skin.png').astype(np.float32)
def skin(p):
    on, pos, nor, ou = paint(p); X, Y, Z = np.abs(pos[:, 0]), pos[:, 1], pos[:, 2]; s = cv2.bilateralFilter(cv2.resize(SK, None, fx=3, fy=3, interpolation=cv2.INTER_CUBIC), 7, 14, 4); c = np.stack([ndi.map_coordinates(s[..., i], [(1-ou[:, 1])*1536-.5, ou[:, 0]*1536-.5], order=1, mode='nearest') for i in range(3)], 1); m = A([150, 178, 214.]); c = A([126, 148, 173.])*(c/m)
    j = M._joints(); q = pos*np.sign(pos[:, :1])**A([1, 0, 0]) if False else np.c_[X, Y, Z]      # 指の関節：赤みと横じわ
    for n, (pt, ax_) in j.items():
        d = q-pt; r = np.linalg.norm(d, axis=1); t = d @ ax_; k = np.exp(-(r/7.5)**2); c *= 1+A([-.13, -.09, .02])*k[:, None]; c *= 1-(.20*np.exp(-(r/6.5)**2)*np.clip(np.cos(t*2.4), 0, 1)**6)[:, None]
    import body_base as BB      # 顎の下の影、首の筋の陰影
    jd = BB.jawline(Y)-Z; ju = np.clip((-Y-25)/5, 0, 1)*np.clip((X-4)/8, 0, 1); sh = np.clip((jd-.5)/3.5, 0, 1)*np.exp(-(np.maximum(jd-4, 0)/26)**1.5)*ju; nk = BB.neckline(Y, Z); nw = np.clip((Z-738)/10, 0, 1)*np.clip((803-Z)/14, 0, 1)*(X > 6)*(X < 46); c = c*(1-A([.26, .23, .17])*sh[:, None])*(1+.10*np.exp(-((jd+3)/2.6)**2)*ju)[:, None]*(1+(.13*np.exp(-(nk/3.6)**2)-.24*np.exp(-((nk+8)/4.5)**2)-.15*np.exp(-((nk-8)/4.)**2))*nw)[:, None]
    # 生え際：毛の根元の濃淡が、肌へ向かって消えていく
    hd = M.hair_depth(pos); st = .5+.5*np.sin(Y*2.3+X*2.9+3*np.sin(Z*.21)); st2 = .5+.5*np.sin(X*5.1-Y*4.3+Z*.35); k = np.clip((hd-.005+.045*st)/.10, 0, 1)**1.2*(.80+.20*st2)*(Z > 770)
    sb_ = np.clip((Y+59)/8, 0, 1)*np.clip((-30-Y)/4, 0, 1)*np.clip((Z-797)/26, 0, 1)*np.clip((872-Z)/4, 0, 1)*(X > 20); k = np.maximum(k, sb_*(.50+.35*st*st2)); fc = np.clip((-Y-60)/10, 0, 1)*np.clip((Z-778)/12, 0, 1)*np.clip((868-Z)/10, 0, 1); c = c*(1-.93*fc)[:, None]      # 布の奥：影だけ。顔は描かない
    k = np.maximum(k, np.clip((Z-849)/5, 0, 1)*np.clip((Y+60)/8, 0, 1)*((X < 40.5) | (Z > 856))*(X > 18))
    k = np.maximum(k, np.clip((Z-836)/4, 0, 1)*np.clip((Y+74)/5, 0, 1)*np.clip((X-35)/4, 0, 1)*(Y < -14))      # こめかみ：髪の下に肌を透かさない
    c = c*(1-.88*k[:, None])+A([31, 32, 34.])*.88*k[:, None]; return on, pos, nor, c
def tabi_col(pos, col, du):
    d_ = pos-M.FO; q_ = d_ @ M.FD; t_ = d_ @ M.FT; pt = sum(np.sin(pos @ A(k_)+f_) for k_, f_ in (((.11, .07, .05), 0), ((-.06, .13, .09), 2), ((.21, -.17, .12), 4), ((.35, .28, -.3), 1)))/4; mud = np.clip(du*.38+.28*np.clip((q_-95)/40, 0, 1)+.30*pt, 0, .8); col = col*(1+.16*pt)[:, None]; col += (A([58, 74, 88])-col)*mud[:, None]
    col *= (1-.6*np.exp(-((t_+7+.05*(q_-110))/1.5)**2)*(q_ > 104)-.28*np.exp(-((t_-1.5)/.7)**2)*(q_ > 62)*(q_ < 104))[:, None]
    return col
for tex in ('body', 'extra'):
    ps, at = out[tex]; C, R_, Me, Hg, On = np.zeros((T, T, 3)), np.full((T, T), .85), np.zeros((T, T)), np.zeros((T, T)), np.zeros((T, T), bool); done = set()
    for p in ps:
        if p['key'] in done: continue
        done.add(p['key']); x, y, w, h = at[p['key']]; mt = p['mat']; sl = np.s_[y-2:y+h+2, x-2:x+w+2]; pad = lambda q: np.pad(q, ((2, 2), (2, 2))+((0, 0),)*(q.ndim-2), mode='edge'); nm = p['name']
        if mt in ('cloth', 'dark', 'red', 'tabi', 'skin'):
            if mt == 'skin': on, pos, nor, col = skin(p); sh = ao(pos, nor); sh = np.where(pos[:, 2] > 745, np.maximum(sh, .80), sh)
            elif mt == 'tabi': on, pos, nor, _ = paint(p); col = np.tile(A([50, 53, 55.]), (len(pos), 1)); du = np.clip((40-pos[:, 2])/40, 0, 1); col = tabi_col(pos, col, du); sh = ao(pos, nor)
            else: on, pos, nor, col, a = project(p); sh = ao(pos, nor); sh = 1-(1-sh)*(1-.45*a)
            if nm.startswith('tamoto'): sh = np.maximum(sh, .9)
            if nm.startswith('cloth'): e = np.exp(-((pos[:, 0]+1+1.5*np.sin(pos[:, 2]*.2))/(6.5-3.6*np.clip((835-pos[:, 2])/55, 0, 1)))**2)*0; sh = np.maximum(sh, .8)
            col = col*sh[:, None]; im = np.zeros((h, w, 3)); im[on] = col; im = fill(im, on); we = weave(h, w); k = dict(skin=.012, cloth=.035, dark=.05, red=.05, tabi=.05)[mt]; im = im*(1+k*we)[..., None]; l = cv2.GaussianBlur(im.mean(2).astype(np.float32), (0, 0), 1.2)/255; hg = (l-cv2.GaussianBlur(l, (0, 0), 16))*(1.8 if mt != 'skin' else .8)+(.045 if mt != 'skin' else .01)*we; c, r, me = im, .62 if mt == 'skin' else .88, 0
        else: c, r, me, hg = tile(p['key'], mt, w, h, p); hg = np.zeros((h, w)) if hg is None else hg*.10
        full = lambda q: np.broadcast_to(np.asarray(q, float), (h, w)); C[sl] = pad(np.clip(c, 0, 255)); R_[sl] = pad(full(r)); Me[sl] = pad(full(me)); Hg[sl] = pad(full(hg)); On[sl] = True
    C = fill(C, On); gx, gy = cv2.Sobel(Hg.astype(np.float32), cv2.CV_32F, 1, 0)/8, cv2.Sobel(Hg.astype(np.float32), cv2.CV_32F, 0, 1)/8; e = ndi.binary_erosion(On, iterations=2); gx[~e] = gy[~e] = 0; nm = np.stack([-gx*9, gy*9, np.ones_like(gx)], 2); nm = nm/np.linalg.norm(nm, axis=2, keepdims=True)*.5+.5
    t = f'{ROOT}/art/tex/nanashi_{tex}_'; cv2.imwrite(t+'color.jpg', C.astype(np.uint8), [1, 95]); cv2.imwrite(t+'normal.png', (nm[..., ::-1]*255).astype(np.uint8)); cv2.imwrite(t+'rough.png', (np.clip(R_, 0, 1)*255).astype(np.uint8)); print(tex, sum(len(p['F']) for p in ps))
kf = np.concatenate([p.get('keep', np.ones(len(p['F']), bool)) for p in P])      # この服で見えない肌の面は外す
np.savez(f'{WORK}/common.npz', skV=P[-1]['V'], skF=P[-1]['F'], skN=P[-1]['N'], skuv=P[-1]['px']/T, bi=P[-1]['bi'], **{'r_'+k_: A(v_) for k_, v_ in out['extra'][1].items()}, **{f'c_{f_}_{p["name"]}': p[g_] if g_ != 'px' else p['px']/T for p in P if p['name'].startswith('cloth') for f_, g_ in (('V', 'V'), ('F', 'F'), ('N', 'N'), ('uv', 'px'))})
FF, own = FF[kf], own[kf]
np.savez(f'{WORK}/nanashi_parts.npz', src=np.concatenate([p.get('src', p['V']) for p in P]), V=VV, F=FF, N=np.concatenate([p['N'] for p in P]), uv=np.concatenate([p['px']/T for p in P]), part=np.concatenate([np.full(len(p['V']), i) for i, p in enumerate(P)]), fpart=own, names=[p['name'] for p in P], w=[p['w'] for p in P], tex=[p['tex'] for p in P], mat=[p['mat'] for p in P], right=[bool(p.get('right')) for p in P], bi=P[-1]['bi'])

from collections import Counter
cn = Counter(); [cn.update({(p.get('share') or p['name'])+':'+p['name']: len(p['F'])}) for p in P]; print(len(FF), cn.most_common(24))
