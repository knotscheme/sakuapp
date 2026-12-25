"""手。武器の柄を握った形で彫り、指の付け根・中ほど・親指の骨で開く。
手の座標は (p, f, t)：原点=柄の中心、p=手のひら側、f=拳の前、t=親指側（武器の先）。左手で作り、右は鏡写し。"""
import numpy as np
from sculpt import *
nz = lambda v: v/(np.linalg.norm(v)+1e-9); A = np.array
NEU = np.radians(61)      # 手首が真っすぐの時の、前腕と柄の角度
SPEC = {'hero': dict(rh=8.4, rf=5.0, arm=(14.0, 12.0), base=(122, 142, 184), warm=(-14, -26, 10), nail=(150, 165, 196), edge=(70, 78, 112), claw=0., tris=1700),
        'oni': dict(rh=10.8, rf=8.2, arm=(20.0, 20.0), base=(74, 82, 134), warm=(-14, -22, 6), nail=(34, 34, 40), edge=(28, 30, 56), claw=1., tris=1900)}
FWD = A([0, np.sin(NEU), np.cos(NEU)])


def dims(who):
    s = SPEC[who]; rh, rf = s['rh'], s['rf']; ro = rh+rf*.96
    pt = lambda deg, k: A([np.cos(np.radians(deg))*ro*k, np.sin(np.radians(deg))*ro*k])
    K, Q, E, T = pt(138, 1.20), pt(50, 1.26), pt(-22, 1.18), pt(-82, 1.10)      # 指の付け根・第二関節・第一関節・指先
    wr = A([-(rh+rf*1.25), 0, 0])-FWD*rf*6.6                                     # 手首の中心
    return dict(s, ro=ro, K=K, Q=Q, E=E, T=T, wrist=wr, base_=A([-(rh+rf*.7), -ro*1.35, rf*2.6]), th=[A([-(rh+rf*.7), -ro*1.35, rf*2.6]), A([rh*.15, -ro*1.45, rf*4.0]), A([ro*1.25, -ro*.75, rf*3.7]), A([ro*1.72, ro*.30, rf*2.5])])


def rest(who, B):
    """手の座標 → 体の座標（左手）。(3x3, 柄の中心)"""
    h = A(B['HandL'][1], float); a = nz(h-A(B['ForearmL'][1], float)); p = A([-1., .12, 0]); p = nz(p-a*(p@a)); q = nz(np.cross(p, a))      # a=前腕の向き, q=親指側
    if q[1] > 0: q = -q
    f = a*np.sin(NEU)-q*np.cos(NEU); t = a*np.cos(NEU)+q*np.sin(NEU); M = np.stack([p, f, t], 1); assert np.linalg.det(M) > .99
    return M, h-M @ dims(who)['wrist']


def sculpt_hand(who):
    d = dims(who); rf, rh, ro = d['rf'], d['rh'], d['ro']; L = rf*9.6; s = Field((-ro*2.4-rf, -L-rf*4, -rf*8.5), (ro*2.6+rf, ro*2.2+rf, rf*7.5), rf/7.5); W = d['wrist']; ra = d['arm']; v3 = lambda q, t: A([q[0], q[1], t])
    ts = [2.95, 1.0, -.95, -2.75]; sc = [.98, 1.03, 1., .88]; dt = [0., 0., 0., 0.]
    C = lambda a, b, r1, r2, k: s.cap(a, b, r1, r2, k, mir=False)
    for t, c in zip(ts, sc):      # 手の甲：手首から付け根へ広がる骨
        k = v3(d['K'], t*rf); C(W+A([0, 0, t*rf*.42]), k*[1, 1, 1]+A([rf*.1, -rf*.5, 0]), rf*1.35, rf*1.10*c, rf*1.3)
    C(A([-(rh+rf*.75), -ro*1.1, -rf*2.3]), A([-(rh+rf*.75), -ro*.2, -rf*2.6]), rf*1.25, rf*1.05, rf*1.2)                # 小指側のふくらみ
    C(W+A([rf*.4, rf*1.0, rf*1.6]), d['th'][0], rf*1.35, rf*1.5, rf*1.4)
    C(W-FWD*rf*4.4, W+FWD*rf*.3, 1, 1, .1)
    # 手首から前腕の中へ差し込む芯
    ax = FWD; 
    def fn(x, y, z):
        q = [x-W[0], y-W[1], z-W[2]]; u = sum(q[i]*ax[i] for i in range(3)); e2 = nz(np.cross(ax, A([1., 0, 0]))); a = q[0]; b = sum(q[i]*e2[i] for i in range(3)); g = 1-.10*np.clip(-u/(rf*4), 0, 1)
        r = (np.sqrt((a/(ra[1]*.80*g))**2+(b/(ra[0]*.92*g))**2)-1)*ra[1]*.8; return np.maximum(r, np.maximum(u-rf*1.2, -u-rf*3.4))
    m = max(ra)*1.2+rf*5; s._put(fn, W-m, W+m, rf*1.2)
    parts = []; full = Field(s.lo, s.lo+s.h*(s.n-1), s.h); kk = rf*.32; mix = lambda a, b, k: np.minimum(a, b)-(np.maximum(k-np.abs(a-b), 0)/k)**2*k/4
    for t, c in zip(ts, sc):
        k, q, e, p = [v3(d[n], t*rf) for n in ('K', 'Q', 'E', 'T')]; q = q*[1, 1, 1]*A([1, 1, 1]); r = rf*c
        s2 = Field(s.lo, s.lo+s.h*(s.n-1), s.h); g = lambda a, b, r1, r2, kk: s2.cap(a, b, r1, r2, kk, mir=False)
        g(k, q, r*1.08, r*.98, 1.); s2.ell(k, (r*1.10,)*3, rf*.4, mir=False); s2.ell(q, (r*1.0,)*3, rf*.4, mir=False); s.f = mix(s.f, s2.f, kk); s2.f[:] = 30.; g(q, e, r*.97, r*.90, rf*.35); g(e, p, r*.90, r*.74, rf*.35)
        for j, rr in ((q, 1.03), (e, .93)): s2.ell(j, (r*rr,)*3, rf*.4, mir=False)
        n = nz(A([(e+p)[0], (e+p)[1], 0])); tip = p+nz(p-e)*r*.15; s2.ell(tip+n*r*.36, (r*.55,)*3, rf*.5, mir=False)
        if d['claw']: s2.cap(p+n*r*.45, p+nz(p-e)*r*1.7+n*r*.15, r*.5, r*.12, rf*.25, mir=False)
        parts.append(s2.f.copy())
    th = d['th']; s2 = Field(s.lo, s.lo+s.h*(s.n-1), s.h); g = lambda a, b, r1, r2, kk: s2.cap(a, b, r1, r2, kk, mir=False)
    g(th[0], th[1], rf*1.45, rf*1.12, 1.); g(th[1], th[2], rf*1.14, rf*1.02, rf*.5); g(th[2], th[3], rf*1.02, rf*.80, rf*.5); s2.ell(th[2], (rf*1.12,)*3, rf*.4, mir=False)
    if d['claw']: s2.cap(th[3], th[3]+nz(th[3]-th[2])*rf*1.5, rf*.55, rf*.12, rf*.25, mir=False)
    parts = [s.f]+parts+[s2.f]; out = []      # 手のひら＋付け根, 指先×4, 親指
    for f in parts:
        s2.f = f.copy(); s2.cap(A([0, 0, -rf*9]), A([0, 0, rf*9]), rh*.97, rh*.97, .6, mir=False, sub=True); out.append(clean(*s2.mesh(.7), 300)); full.f = np.minimum(full.f, s2.f)      # 柄の通り道
    return full, d, out


def weights(d, v, part):
    """(手, 指の付け根, 指の中ほど, 親指, 前腕)。part: 0=手のひら＋付け根, 1〜4=指先, 5=親指"""
    rf = d['rf']; p, f, t = v.T; ss = lambda x, w: np.clip(x/w*.5+.5, 0, 1)**2*(3-2*np.clip(x/w*.5+.5, 0, 1)); W = np.zeros((len(v), 4))
    z = np.clip(t, -rf*3.2, rf*3.2); x = np.c_[p, f, z]; K, Q = [np.c_[np.tile(d[n], (len(v), 1)), z] for n in 'KQ']
    def sg(a, b): D = b-a; u = np.clip(((x-a)*D).sum(1)/(D*D).sum(1), 0, 1); return np.linalg.norm(v-a-u[:, None]*D, axis=1)
    d0 = sg(np.tile(d['wrist'], (len(v), 1))*[1, 1, 0]+np.c_[np.zeros((len(v), 2)), z*.5], K); b = ss(d0-sg(K, Q), rf*.8); W[:, 0] = 1-b; W[:, 1] = b
    W[(part > 0) & (part < 5)] = [0, 0, 1, 0]; W[part == 5] = [0, 0, 0, 1]
    u = (v-d['wrist']) @ FWD; w = ss(-u-rf*.2, rf*2.6)*(part == 0); return np.c_[W*(1-w)[:, None], w]      # 芯は前腕と一緒に動く


def paint(who, s, d, pos, nor):
    """肌の色を焼く。くぼみは暗く、関節は赤く、爪を描く。pos/nor は手の座標"""
    rf = d['rf']; tx = cv2.imread(f'{RAW}/tex_skin.jpg').astype(np.float32).mean(2); tx = tx/ndi.gaussian_filter(tx, 60 if who == 'oni' else 24, mode='wrap'); tri = np.abs(nor)**4; tri /= tri.sum(1, keepdims=True); det = 0; m = 9. if who == 'hero' else 5.5
    for a, (i, j) in enumerate(((1, 2), (0, 2), (0, 1))): det = det+tri[:, a]*ndi.map_coordinates(tx, [(-pos[:, j]*m) % 1023, (pos[:, i]*m) % 1023], order=1)
    ins = (s.f < 0).astype(np.float32); occ = 0
    for r, w in ((.55, .5), (1.1, .5)): o = ndi.gaussian_filter(ins, r*rf/s.h); g = ((pos+nor*r*rf*.5-s.lo)/s.h).T; occ = occ+w*ndi.map_coordinates(o, g, order=1, mode='nearest')
    ao = np.clip(1.28-occ*1.55, .30, 1.12); col = np.tile(A(d['base'], np.float32), (len(pos), 1)); red = np.zeros(len(pos)); nail = np.zeros(len(pos))
    for t, c in zip([2.95, 1.0, -.95, -2.75], [.98, 1.03, 1., .88]):
        for n, r in (('K', 1.2), ('Q', 1.), ('E', .8)): j = A([*d[n], t*rf]); o = nz(A([*d[n], 0])); q = pos-j; red = np.maximum(red, np.exp(-((q-o*rf)**2).sum(1)/(rf*r)**2))
        e, p = A([*d['E'], t*rf]), A([*d['T'], t*rf]); ax = nz(p-e); o = nz(A([*(d['E']+d['T']), 0])); o = nz(o-ax*(o@ax)); q = pos-(p+ax*rf*.05); u, w, h = q@ax/(rf*.62), q[:, 2]/(rf*.56), q@o/rf; nail = np.maximum(nail, np.clip((1-(np.abs(u)**2.6+np.abs(w)**2.6))*6, 0, 1)*(h > .25))
    th = d['th']; ax = nz(th[3]-th[2]); o = nz(A([.9, .2, .5])); o = nz(o-ax*(o@ax)); sd = np.cross(ax, o); q = pos-(th[3]-ax*rf*.1); nail = np.maximum(nail, np.clip((1-(np.abs(q@ax/(rf*.72))**2.6+np.abs(q@sd/(rf*.62))**2.6))*6, 0, 1)*(q@o > rf*.3))
    for a, b in ((1, 2), (2, 1)): o = nz(A([.8, -.5, .4])); red = np.maximum(red, .8*np.exp(-((pos-th[a]-o*rf)**2).sum(1)/(rf*1.1)**2))
    col += red[:, None]*A(d['warm'], np.float32)*.5; col *= (1+(det-1)*(.22 if who == 'hero' else .9))[:, None]; bk = A(d['nail'], np.float32); col = col*(1-nail[:, None])+bk*nail[:, None]*(1+.0*det[:, None])
    if d['claw']: k = np.clip((np.maximum(-(pos[:, 1]+d['ro']*1.05)*0, 0)), 0, 1)
    dark = np.clip((.75-ao)/.45, 0, 1)[:, None]; col = col*ao[:, None]*(1-dark*.45)+A(d['edge'], np.float32)*ao[:, None]*dark*.45; return np.clip(col, 0, 255)


def make(who, B):
    """ゲーム用に軽くした左手：体の座標の頂点・面・UV・重み。絵は art/tex/<who>_hand_*.jpg"""
    import bpy, bmesh
    s, d, parts = sculpt_hand(who); tot = sum(len(f) for _, f in parts); Vs, Fs, Ps, nb = [], [], [], 0
    def obj(v, f):
        me = bpy.data.meshes.new('h'); me.from_pydata(v.tolist(), [], f.tolist()); o = bpy.data.objects.new('h', me); bpy.context.collection.objects.link(o); bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o; return o
    for i, (v, f) in enumerate(parts):
        o = obj(v, f); md = o.modifiers.new('d', 'DECIMATE'); md.ratio = d['tris']/tot; bpy.ops.object.modifier_apply(modifier='d'); o.data.calc_loop_triangles(); q = np.array([w.co for w in o.data.vertices], float); Vs.append(q); Fs.append(np.array([t.vertices for t in o.data.loop_triangles])+nb); Ps.append(np.full(len(q), i)); nb += len(q); bpy.data.objects.remove(o)
    part = np.concatenate(Ps); o = obj(np.concatenate(Vs), np.concatenate(Fs))
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.uv.smart_project(angle_limit=np.radians(60), island_margin=.006, area_weight=.2); bpy.ops.object.mode_set(mode='OBJECT')
    me = o.data; me.calc_loop_triangles(); V = np.array([q.co for q in me.vertices], float); T = np.array([t.vertices for t in me.loop_triangles]); Lp = np.array([t.loops for t in me.loop_triangles]); uv = np.array([q.uv for q in me.uv_layers[0].data], float)[Lp]      # 三角形の角ごと
    S = 512; N = normals(V, T); P3, N3 = V[T].reshape(-1, 3), N[T].reshape(-1, 3); q = uv.reshape(-1, 2); _, at, fid = raster(np.stack([q[:, 0]*S-.5, (1-q[:, 1])*S-.5], 1), np.zeros(len(q)), np.arange(len(q), dtype=np.int32).reshape(-1, 3), np.c_[P3, N3], S, S); on = fid >= 0; n = at[on][:, 3:]; n = n/(np.linalg.norm(n, axis=1, keepdims=True)+1e-9)
    img = np.zeros((S, S, 3), np.float32); img[on] = paint(who, s, d, at[on][:, :3].astype(float), n.astype(float)); idx = ndi.distance_transform_edt(~on, return_distances=False, return_indices=True); img = img[tuple(idx)]; root = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); cv2.imwrite(f'{root}/art/tex/{who}_hand_color.jpg', np.clip(img, 0, 255).astype(np.uint8), [1, 94])
    bpy.data.objects.remove(o); M, c = rest(who, B); return V @ M.T+c, T, uv, weights(d, V, part)
