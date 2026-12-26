"""着せ替え「九尾」：部品をまとめ、設定画の色と刺繍を写し、$WORK/kyubi_parts.npz と art/tex/kyubi_*.png を作る。"""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import cv2, kyubi_shape as M, nanashi_shape as NS
from sculpt import raster, normals, ndi, RAW
from scipy.spatial import cKDTree
WORK = os.environ['WORK']; A = np.array; T = 2048
def simplify(p):
    o = mesh('x', p['V'], p['F'].tolist()); md = o.modifiers.new('d', 'DECIMATE'); md.ratio = p['dec']/len(p['F']); bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.modifier_apply(modifier='d')
    me = o.data; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    if p.get('smart'): bpy.ops.uv.smart_project(angle_limit=np.radians(66), island_margin=.01)
    bpy.ops.object.mode_set(mode='OBJECT'); me.calc_loop_triangles(); co = A([v.co for v in me.vertices]); tl = A([t.loops for t in me.loop_triangles]); lv = A([l.vertex_index for l in me.loops])
    if p.get('smart'):
        uv = A([d.uv for d in me.uv_layers[0].data]); key = np.c_[lv, np.round(uv*4000)]; _, i, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); inv = inv.ravel(); p.update(V=co[lv[i]], UV=uv[i], F=inv[tl])
    else: V = co; p.update(V=V, F=lv[tl], UV=np.c_[(V[:, 0]-V[:, 0].min())/np.ptp(V[:, 0]), (V[:, 2]-V[:, 2].min())/np.ptp(V[:, 2])])
    bpy.data.objects.remove(o)


def simp_uv(p, n):
    """絵の座標を保ったまま、面を減らす"""
    V, F, U = p['V'], p['F'], p['UV']; _, i, inv = np.unique(np.round(V, 3), axis=0, return_index=True, return_inverse=True); f = inv.ravel()[F]; ok = (f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 2] != f[:, 0]); F, f = F[ok], f[ok]
    o = mesh('x', V[i], f.tolist(), [[tuple(U[a]) for a in t] for t in F]); me = o.data; md = o.modifiers.new('d', 'DECIMATE'); md.ratio = min(1, n/len(f)); bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.modifier_apply(modifier='d'); me.calc_loop_triangles(); co = A([v.co for v in me.vertices]); tl = A([t.loops for t in me.loop_triangles]); lv = A([l.vertex_index for l in me.loops]); uv = A([d.uv for d in me.uv_layers[0].data])
    _, i, inv = np.unique(np.c_[lv, np.round(uv*4000)], axis=0, return_index=True, return_inverse=True); p.update(V=co[lv[i]], UV=uv[i], F=inv.ravel()[tl]); bpy.data.objects.remove(o)


reset(); P = M.everything(); by = {}
for w_ in sorted({p['w'] for p in P if p['name'] == 'lock'}):      # 毛束は房ごとまとめて減らす
    L_ = [p for p in P if p['name'] == 'lock' and p['w'] == w_]; o = np.cumsum([0]+[len(p['V']) for p in L_]); q = dict(L_[0]); q.update(V=np.concatenate([p['V'] for p in L_]), F=np.concatenate([p['F']+o[i] for i, p in enumerate(L_)]), UV=np.concatenate([p['UV'] for p in L_])); simp_uv(q, int(len(q['F'])*.66)); P = [p for p in P if not (p['name'] == 'lock' and p['w'] == w_)]+[q]
for p in P:
    if p.get('dec'):
        q = by.get(p['name'].replace('_R', '')) if p.get('right') else None
        if q is not None: p.update(V=q['V']*[-1, 1, 1], F=q['F'][:, ::-1], UV=q['UV'].copy())
        else: simplify(p); by[p['name']] = p
# ---- 絵の割り付け。左右の同じ部品と、くり返し使う部品は、場所を共有する
def pack(ps, W):
    keys = {}
    for p in ps: k = p.get('share') or p['name'].replace('_R', ''); p['key'] = k; keys.setdefault(k, p['wh'])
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
    """継ぎ目で面の向きがそろうように、同じ位置の点の法線をならす"""
    N0 = normals(V, F.astype(np.int32)); _, iv = np.unique(np.round(V, 2), axis=0, return_inverse=True); iv = iv.ravel(); N = np.zeros((iv.max()+1, 3)); np.add.at(N, iv, N0); N = N[iv]; N /= np.linalg.norm(N, axis=1, keepdims=True)+1e-9; b = (N*N0).sum(1) < .45; N[b] = N0[b]; return N
for p in P: p['N'] = weld(p['V'], p['F']) if 'N0' not in p or p['name'] == 'skin' else p['N0']
out = {}
for tex in ('body', 'extra'):
    ps = [p for p in P if p['tex'] == tex]; at = pack(ps, T)
    for p in ps:
        u = p['UV'].copy()
        if p.get('rep'): v = u[:, 1]*max(p['rep'], .2); u[:, 1] = 1-np.abs((v % 2)-1)
        x, y, w, h = at[p['key']]; p['px'] = np.c_[x+.5+np.clip(u[:, 0], 0, 1)*(w-1), y+.5+np.clip(u[:, 1], 0, 1)*(h-1)] if p['mat'] != 'men' else np.c_[x+.5+u[:, 0]*(w-1), y+.5+(1-u[:, 1])*(h-1)]
    out[tex] = (ps, at)
# ---------------------------------------------------------------- 設定画を大きく、線をはっきりさせる
UPS = 3
def up(im):
    q = cv2.fastNlMeansDenoisingColored(im, None, 2, 3, 5, 15); q = cv2.resize(q, None, fx=UPS, fy=UPS, interpolation=cv2.INTER_CUBIC); b = cv2.bilateralFilter(q, 7, 16, 4).astype(np.float32); return np.clip(b+1.1*(b-cv2.GaussianBlur(b, (0, 0), 1.6))+.35*(b-cv2.GaussianBlur(b, (0, 0), 4)), 0, 255)
def fg(im, th=10):
    lab = cv2.cvtColor(im, cv2.COLOR_BGR2LAB).astype(float); bg = cv2.GaussianBlur(cv2.resize(np.concatenate([lab[:, 18:30], lab[:, -30:-18]], 1).mean(1, keepdims=True), (im.shape[1], im.shape[0])), (0, 0), 20); return bg, lab
fr, sb = cv2.imread(f'{RAW}/kyubi_front.jpg'), cv2.imread(f'{RAW}/kyubi_sideback.jpg'); hd = cv2.imread(f'{RAW}/kyubi_head.jpg'); pt = cv2.imread(f'{RAW}/kyubi_parts.jpg')
K = M.K
def clear(im):
    """形の線（細い墨）を、まわりの布の色で埋める"""
    c = cv2.morphologyEx(im.astype(np.uint8), cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (15, 15))).astype(np.float32); l = im.mean(2); k = np.clip((135-l)/60, 0, 1); k = cv2.GaussianBlur(k, (0, 0), 1.)[..., None]; return im*(1-.78*k)+cv2.GaussianBlur(c, (0, 0), 2)*.78*k
SRC = dict(front=(clear(up(fr)), lambda p: (M.CX+p[:, 0]/K, M.GY-p[:, 2]/K), A([0, -1, 0])), left=(clear(up(sb)), lambda p: (M.SX+p[:, 1]/K, M.GY-p[:, 2]/K), A([1, 0, 0])), back=(clear(up(sb)), lambda p: (M.BX-p[:, 0]/K/1.105, M.GY-p[:, 2]/K), A([0, 1, 0])))
VV = np.concatenate([p['V'] for p in P]); off = np.cumsum([0]+[len(p['V']) for p in P]); FF = np.concatenate([p['F']+o for p, o in zip(P, off)]).astype(np.int32); own = np.concatenate([np.full(len(p['F']), i) for i, p in enumerate(P)])
grp = lambda p: p['key'].split('_')[0]
ZB = {}; solid = A([P[i]['name'] != 'lock' for i in own])
for v, (im, fn, ax) in SRC.items():      # 奥行きの絵：手前に別の部品があれば、そこは写さない
    x, y = fn(VV); d = -(VV @ ax); H, W = im.shape[0], im.shape[1]; zb, _, fid = raster(np.c_[x, y].astype(float)*UPS, d.astype(float), FF[solid], np.zeros((len(VV), 1)), W, H); ZB[v] = zb
RP = {}
for v, (im, fn, ax) in SRC.items():      # 首の縄と鈴が描かれている所
    H, W = im.shape[0]//UPS, im.shape[1]//UPS; m = np.zeros((H, W), np.uint8)
    for p in P:
        if p['w'] == 'neckrope': x, y = fn(p['V']); q = np.stack([x, y], 1)[p['F'][(p['V'][p['F']].mean(1) @ ax > -8) if v != 'left' else slice(None)]]; [cv2.fillConvexPoly(m, np.round(t).astype(np.int32), 255) for t in q]
    m = cv2.dilate(m, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (17, 17)) if v == 'front' else np.ones((6, 6), np.uint8)); RP[v] = cv2.GaussianBlur(cv2.resize(m, (im.shape[1], im.shape[0])).astype(np.float32)/255, (0, 0), 3)
def paint(p, w, h):
    """部品 p の絵の1画素ごとの、位置と向き"""
    x, y, w, h = out[p['tex']][1][p['key']]; _, at, fid = raster((p['px']-[x, y]).astype(float), np.zeros(len(p['V'])), p['F'].astype(np.int32), np.c_[p['V'], p['N']].astype(float), w, h); on = fid >= 0; pos, nor = at[..., :3][on], at[..., 3:][on]; return on, pos, nor/(np.linalg.norm(nor, axis=1, keepdims=True)+1e-9)
def fill(img, on):
    i = ndi.distance_transform_edt(~on, return_distances=False, return_indices=True); return img[tuple(i)]
BASE = dict(cloth=(216, 224, 229), cloth2=(196, 203, 208), sash=(200, 205, 207), skin=(118, 148, 190))
rowm = {}
def grad(z):      # 袴：高さごとの地の色（金と墨を除いた中央値）
    if not rowm:
        im = SRC['front'][0]; hsv = cv2.cvtColor(im.astype(np.uint8), cv2.COLOR_BGR2HSV); L = []
        for y in range(500, 905, 6): r = im[y*UPS, 262*UPS:505*UPS]; h = hsv[y*UPS, 262*UPS:505*UPS]; k = ~((h[:, 0] < 30) & (h[:, 1] > 45)) & (h[:, 2] > 110); L.append(np.median(r[k], 0))
        rowm['z'] = [(M.GY-y)*K for y in range(500, 905, 6)][::-1]; rowm['c'] = ndi.gaussian_filter1d(A(L)[::-1], 3, axis=0)
    return np.stack([np.interp(z, rowm['z'], rowm['c'][:, i]) for i in range(3)], 1)
ss_ = lambda t: (lambda t: t*t*(3-2*t))(np.clip(t, 0, 1))
def project(p):
    on, pos, nor = paint(p, 0, 0); n = p['key']; acc = np.zeros((len(pos), 3)); wt = np.zeros(len(pos)); hak = n == 'hakama'; slv = n in ('sleeve', 'sleeve2')
    for v, (im, fn, ax) in SRC.items():
        face = nor @ ax; q = pos.copy()
        if n == 'cloth': q[:, 2] = 737+4+(q[:, 2]-738)*.955; q[:, 0] = q[:, 0]*.95
        if hak:      # 絵は上から見下ろしていて裾が弓なり。模型の平らな裾へ合わせる
            lo = np.clip((300-q[:, 2])/220, 0, 1)**2; q[:, 2] = q[:, 2]+lo*(5+29*np.abs(q[:, 0]/171)**4 if v != 'left' else 8*(q[:, 1]/100)**2+14*np.clip(-q[:, 1]/95, 0, 1)**4-10)
        x, y = fn(q); xs, ys = x*UPS, y*UPS; z = ndi.map_coordinates(ndi.minimum_filter(ZB[v], 21 if hak or n in ('torso_back', 'torso_front', 'obi') else 5), [ys, xs], order=0, mode='nearest'); vis = np.clip(1-((-(pos @ ax))-z-7)/5, 0, 1) if not (hak and v != 'back') else np.clip(1-((-(pos @ ax))-z-16)/6, 0, 1)
        k = 5 if v != 'left' else 6; w = np.clip((face-(.28 if hak else .16))/.8, 0, 1)**k*vis*(1.25 if v == 'front' else 1 if v == 'back' else .8)
        c = np.stack([ndi.map_coordinates(im[..., i], [ys, xs], order=1, mode='nearest') for i in range(3)], 1)
        if hak and v == 'left': w = w*ss_((350-q[:, 2])/95)      # 手と袖が写っている所
        if n.startswith(('torso', 'eri', 'uchi')) and v != 'left': w = w*(1-ndi.map_coordinates(RP[v], [ys, xs], order=1, mode='nearest'))
        if n == 'sleeve': hs_ = cv2.cvtColor(np.clip(c, 0, 255).astype(np.uint8)[None], cv2.COLOR_BGR2HSV)[0].astype(int); w = w*(np.nonzero(on)[0]/on.shape[0] < .985)*~((np.nonzero(on)[0]/on.shape[0] > .90) & (c.mean(1) < 158) & (c.max(1)-c.min(1) < 45))*~((hs_[:, 0] < 13) & (hs_[:, 1] > 60))
        if n.startswith(('eri', 'uchi', 'torso')): hs_ = cv2.cvtColor(np.clip(c, 0, 255).astype(np.uint8)[None], cv2.COLOR_BGR2HSV)[0].astype(int); w = w*~((hs_[:, 0] < 14) & (hs_[:, 1] > 50))      # 首の肌と襟元の影を布に写さない
        if n == 'sleeve2': w = w*0      # 二枚目は無地。手や紐の写り込みを入れない
        g = c.max(1)-c.min(1); dk = (c.mean(1) < 88) & (g < 40)      # 髪などの写り込み
        if n == 'cloth': dk = (dk & (np.abs(pos[:, 0]) > 15)) | ((np.abs(pos[:, 0]) > 23) & (pos[:, 2] > 796) & (c.mean(1) < 186))
        if p['mat'] != 'skin' and not hak: w = w*~dk
        acc += c*w[:, None]; wt += w
    sh = (.80+.24*np.clip(.55+nor[:, 2]*.9, 0, 1))[:, None]; base = grad(pos[:, 2])*(.80+.2*np.clip(np.abs(nor[:, 0])*.6+.5, 0, 1))[:, None] if hak else np.tile(A(BASE.get(p['mat'], (200, 205, 210)), float), (len(pos), 1))*sh; a = np.clip(wt/.10, 0, 1)[:, None]
    col = acc/np.maximum(wt, 1e-5)[:, None]; good = wt > .10; miss = np.flatnonzero(wt <= .10)
    if len(miss) and good.sum() > 50:
        gi = np.flatnonzero(good)[::5]; dd, ii = cKDTree(pos[gi]).query(pos[miss], k=5, workers=-1); w = 1/(dd+1)**2; nb = (col[gi][ii]*w[..., None]).sum(1)/w.sum(1)[:, None]; lum = nb.mean(1); f = np.clip(1-dd[:, 0]/14, 0, 1)[:, None]*(np.ptp(nb, axis=1) < 45)[:, None]*(lum > (208 if n.startswith(('torso', 'eri', 'uchi')) else 120))[:, None]; base[miss] = base[miss]*(1-f)+nb*f
    col = col*a+base*(1-a); return on, pos, nor, col
def ink(col, base_l):      # 描き線の墨を弱める（形の線は模型が持っている）
    l = col.mean(1); k = np.clip((78-l)/50, 0, 1)[:, None]; return col*(1-.45*k)+col*0+A([92, 98, 102])*.45*k
rng = np.random.default_rng(5)
def noise(h, w, a, b=None): q = cv2.GaussianBlur(rng.normal(0, 1, (h, w)).astype(np.float32), (0, 0), a, sigmaY=b or a); return (q-q.mean())/q.std()
def weave(h, w): yy, xx = np.mgrid[0:h, 0:w]; return .5*np.sin(xx*2.1)*np.sin(yy*2.1)+.35*noise(h, w, .7)+.3*noise(h, w, 5, .7)+.3*noise(h, w, .7, 5)
NEX = cv2.imread(f'{ROOT}/art/tex/nanashi_extra_color.jpg')
def tile(k, mt, w, h, p):
    """描き起こす絵。(色, 粗さ, 金属, 凹凸)"""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); u, v = xx/w, yy/h; f = lambda c: np.ones((h, w, 1))*A(c, float)
    if mt == 'arm': return f((97, 117, 151))*(1+.03*noise(h, w, 1)+.04*noise(h, w, 9, 16))[..., None], .72, 0, None
    if mt == 'leg': return f((104, 134, 178))*(1+.035*noise(h, w, 1)+.05*noise(h, w, 9, 16)-.10*np.clip(1-np.abs(v-.42)/.12, 0, 1)*np.clip(1-u*2, 0, 1))[..., None], .72, 0, None      # すねと膝の肌
    if mt == 'inner': return f((122, 128, 134))*(1+.03*weave(h, w))[..., None], .92, 0, None
    if mt == 'sash': fo = np.sin(v*7*np.pi+1.2*np.sin(u*9)+2*noise(h, w, 12, 3)*.25); return f((196, 206, 211))*(1+.07*fo+.02*weave(h, w))[..., None], .88, 0, fo*.5
    if mt == 'hem': return f((178, 188, 194))*(1+.03*noise(h, w, 1))[..., None], .9, 0, None
    if mt == 'black': g = 1+.35*np.sin(u*2*np.pi)+.08*noise(h, w, 1); return f((44, 43, 44))*g[..., None], .8, 0, None
    if mt == 'hair': x0, y0, w0, h0 = [int(v) for v in np.load(f'{WORK}/common.npz')['r_hair']]; return cv2.resize(NEX[y0:y0+h0, x0:x0+w0], (w, h), interpolation=cv2.INTER_CUBIC).astype(float), .5, 0, None
    if mt == 'hair0':
        q = noise(h, w, .8, 40)*.5+noise(h, w, 2.2, 60)*.5; e = (u*4) % 1; hi = np.exp(-((v-.33)/.13)**2)*.8+np.exp(-((v-.72)/.10)**2)*.35; g = 30+13*q+hi*(20+15*np.clip(q, -.5, 2))+7*np.sin(e*2*np.pi*.5); g = np.clip(g*(1-.35*np.clip(v-.75, 0, 1)*2), 10, 120); return np.stack([g*.95, g*.99, g*1.04], -1), .5, 0, q*.5
    if mt == 'copy': x0, y0, w0, h0 = p['src']; return cv2.resize(NEX[y0:y0+h0, x0:x0+w0], (w, h), interpolation=cv2.INTER_AREA).astype(float), .8, 0, None
    if mt in ('rope', 'cord', 'cordd', 'gold2', 'tassel'):
        if mt == 'rope': lob = 3 if k == 'rope' else 6; g = np.abs(np.cos(lob*u*np.pi)); fib = noise(h, w, .8, 7); b = A([84, 128, 160.]) if k == 'rope' else A([78, 118, 148.]); c = f(b)*(.36+.74*g**.7+.09*fib)[..., None]; return c, .55, .25, fib*.35+g
        if mt == 'cordd': fib = np.sin((u*2+v*9)*2*np.pi)*.5+.4*noise(h, w, .8, 3); return f((40, 46, 58))*(1+.2*fib)[..., None], .8, 0, fib*.5
        if mt == 'cord': fib = np.sin((u*2+v*9)*2*np.pi)*.5+.4*noise(h, w, .8, 3); return f((64, 92, 116))*(1+.16*fib)[..., None], .75, 0, fib*.5
        if mt == 'gold2': fib = np.sin((u*6+v*2)*2*np.pi)*.6+.4*noise(h, w, 1); return f((78, 124, 154))*(1+.16*fib)[..., None], .5, .3, fib*.6
        fib = noise(h, w, .8, 30)*.6+noise(h, w, 2, 40)*.4; return f((86, 138, 172))*(1.06-.30*v+.17*fib)[..., None], .6, .15, fib
    if mt == 'zori': st = np.sin(v*0+u*2*np.pi*46)*.4+.4*np.sin(v*30)+.3*noise(h, w, 1.2); c = f((72, 98, 122))*(1+.17*st)[..., None]; return c, .85, 0, st
    if mt == 'bell':
        el = (v-.5)*np.pi; du = np.abs(((u-.75+.5) % 1)-.5)*2*np.pi*np.cos(el); y_ = np.sin(el); g = 1+.12*noise(h, w, 9)+.05*noise(h, w, 1.5); c = f((74, 134, 166))*(g*(.72+.4*np.clip(y_*.8+.35, 0, 1)))[..., None]; c = c*(1-.18*np.clip(-y_, 0, 1))[..., None]
        belt = np.minimum(np.abs(y_-.13), np.abs(y_+.13)); c *= (1-.62*np.exp(-(belt/.030)**2))[..., None]; c *= (1+.18*(np.abs(y_) < .11))[..., None]; slot = np.minimum(np.hypot(du, y_+.36)-.17, np.maximum(du-.065, np.maximum(y_+.36, -.97-y_))); k_ = np.clip(.5-slot/.03, 0, 1); rim = np.exp(-((slot-.05)/.03)**2)*(slot > 0); c = c*(1+.35*rim)[..., None]; c = c*(1-k_)[..., None]+A([14, 20, 26])*k_[..., None]; return c, .34+.3*k_, .85*(1-k_), -belt*0-slot.clip(-.05, .1)*2
    if mt == 'men_in': return f((176, 192, 201))*(1+.08*noise(h, w, 2))[..., None], .9, 0, None
    if mt == 'men':      # 小物の絵の、正面の面をそのまま大きく
        q = 6; x0, y0, W_, H_ = 127-75, 657, 150, 222; im = up(pt[y0-6:y0+H_+6, x0-6:x0+W_+6]); im = im[6*UPS:-6*UPS, 6*UPS:-6*UPS]; bgm = cv2.imread(f'{RAW}/kyubi_parts.jpg')[y0:y0+H_, x0:x0+W_].astype(float); X, Y = np.meshgrid((np.arange(W_*UPS)+.5)/UPS+x0-127, (np.arange(H_*UPS)+.5)/UPS+y0)
        top = np.interp(np.abs(X), [0, 16.5, 22, 30, 38, 42, 45, 48, 52, 57, 62, 66, 69.5], [698, 699, 693, 681, 669, 664, 662, 664, 672, 686, 706, 730, 768]); bot = np.interp(np.abs(X), [0, 14, 24, 33, 43.5, 51.5, 57, 61.5, 65, 67.5, 69.5], [874, 871, 866, 860, 850, 840, 830, 820, 810, 798, 784]); ins = (Y > top) & (Y < bot) & (np.abs(X) < 69); ins &= ~((np.abs(X) > 58) & (Y > 758) & (Y < 786)); ins = ndi.binary_erosion(ins, iterations=int(3.6*UPS)); im = fill(im, ins); im = cv2.resize(im, (w, h), interpolation=cv2.INTER_LANCZOS4); hs = cv2.cvtColor(np.clip(im, 0, 255).astype(np.uint8), cv2.COLOR_BGR2HSV).astype(int); gd = ((hs[..., 0] > 12) & (hs[..., 0] < 30) & (hs[..., 1] > 70) & (hs[..., 2] > 110)).astype(np.float32); gd = cv2.GaussianBlur(gd, (0, 0), 1.2); return im, .42-.1*gd, .55*gd, cv2.GaussianBlur(im.mean(2), (0, 0), 1)/255*2
    raise KeyError(mt)
for tex in ('body', 'extra'):
    ps, at = out[tex]; C, R_, Me, Hg, On = np.zeros((T, T, 3)), np.full((T, T), .85), np.zeros((T, T)), np.zeros((T, T)), np.zeros((T, T), bool); done = set()
    for p in ps:
        if p['key'] in done: continue
        done.add(p['key']); x, y, w, h = at[p['key']]; mt = p['mat']; sl = np.s_[y-2:y+h+2, x-2:x+w+2]; pad = lambda q: np.pad(q, ((2, 2), (2, 2))+((0, 0),)*(q.ndim-2), mode='edge')
        if mt in ('cloth', 'cloth2', 'skin', 'tabi'):
            if mt == 'tabi':
                on, pos, nor = paint(p, 0, 0); d_ = np.c_[np.abs(pos[:, 0]), pos[:, 1:]]-NS.FO; q_, t_ = d_ @ NS.FD, d_ @ NS.FT; col = np.tile(A([222, 229, 232.]), (len(pos), 1))*(.80+.2*np.clip(nor[:, 2]*.6+.5-nor[:, 1]*.3, 0, 1))[:, None]
                col *= (1-.55*np.exp(-((t_+7+.05*(q_-110))/1.5)**2)*(q_ > 104)-.22*np.exp(-((t_-1.5)/.7)**2)*(q_ > 62)*(q_ < 104))[:, None]*(1-.18*np.clip((22-pos[:, 2])/18, 0, 1))[:, None]
            else:
                on, pos, nor, col = project(p); col = ink(col, 0)
                if mt == 'skin':      # 髪の映り込みと影の筋を消し、肌の明暗だけ残す
                    b = A(BASE['skin'], float); hs = cv2.cvtColor(np.clip(col, 0, 255).astype(np.uint8)[None], cv2.COLOR_BGR2HSV)[0].astype(int); k = ((hs[:, 0] < 18) & (hs[:, 1] > 60) & (hs[:, 1] < 170) & (hs[:, 2] > 120))[:, None]; col = np.where(k, col*.5+b*.5, b)*(.78+.22*np.clip(nor[:, 2]*.4+.7-nor[:, 1]*.3, 0, 1))[:, None]
            im = np.zeros((h, w, 3)); im[on] = col; im = fill(im, on); hs = cv2.cvtColor(np.clip(im, 0, 255).astype(np.uint8), cv2.COLOR_BGR2HSV).astype(int)
            gd = np.zeros((h, w), np.float32)
            if mt in ('cloth',): gd = ((hs[..., 0] > 13) & (hs[..., 0] < 30) & (hs[..., 1] > 48) & (hs[..., 2] > 95)).astype(np.float32); gd = cv2.GaussianBlur(ndi.binary_opening(gd > 0, iterations=1).astype(np.float32), (0, 0), 1.); th = noise(h, w, .8, 2.2); im = im*(1+gd[..., None]*(A([-.06, .02, .05])+.10*th[..., None]))
            we = weave(h, w); im = im*(1+(.018 if mt != 'skin' else .012)*we)[..., None]; l = cv2.GaussianBlur(im.mean(2).astype(np.float32), (0, 0), 1.2)/255; hg = (l-cv2.GaussianBlur(l, (0, 0), 16))*1.6*(1-gd)+gd*.30+.035*we; c, r, me = im, np.clip(.86-.40*gd, 0, 1), gd*.55
        else: c, r, me, hg = tile(p['key'], mt, w, h, p); hg = np.zeros((h, w)) if hg is None else hg*.10
        full = lambda q: np.broadcast_to(np.asarray(q, float), (h, w)); C[sl] = pad(np.clip(c, 0, 255)); R_[sl] = pad(full(r)); Me[sl] = pad(full(me)); Hg[sl] = pad(full(hg)); On[sl] = True
    C = fill(C, On); gx, gy = cv2.Sobel(Hg.astype(np.float32), cv2.CV_32F, 1, 0)/8, cv2.Sobel(Hg.astype(np.float32), cv2.CV_32F, 0, 1)/8; e = ndi.binary_erosion(On, iterations=2); gx[~e] = gy[~e] = 0; nm = np.stack([-gx*9, gy*9, np.ones_like(gx)], 2); nm = nm/np.linalg.norm(nm, axis=2, keepdims=True)*.5+.5
    t = f'{ROOT}/art/tex/kyubi_{tex}_'; cv2.imwrite(t+'color.jpg', C.astype(np.uint8), [1, 95]); cv2.imwrite(t+'normal.png', (nm[..., ::-1]*255).astype(np.uint8)); cv2.imwrite(t+'rough.png', (np.clip(R_, 0, 1)*255).astype(np.uint8)); cv2.imwrite(t+'metal.png', (np.clip(Me, 0, 1)*255).astype(np.uint8)); print(tex, sum(len(p['F']) for p in ps))
np.savez(f'{WORK}/kyubi_parts.npz', V=VV, F=FF, N=np.concatenate([p['N'] for p in P]), uv=np.concatenate([p['px']/T for p in P]), part=np.concatenate([np.full(len(p['V']), i) for i, p in enumerate(P)]), fpart=own, names=[p['name'] for p in P], w=[p['w'] for p in P], tex=[p['tex'] for p in P], mat=[p['mat'] for p in P], right=[bool(p.get('right')) for p in P])
