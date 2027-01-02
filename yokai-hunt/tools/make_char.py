"""彫った形を軽くし、三面図の絵を焼き付けて glb にする。python tools/make_char.py oni|hero [--render]"""
import sys, os, time, importlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *
from kit import *
import bmesh
WHO = sys.argv[1]; WORK = os.environ['WORK']; T = 2048; t0 = time.time()
M = importlib.import_module(WHO + '_shape')
CFG = {'oni': dict(m='m_', H=3.5/870, tris=34000, bs=1.343, bx=224, bz=728,
                   head=dict(front=(298, 148, 384, 105, .511), side=(600, 148, 183, 80, .386)), hz=728, rough=.62),
       'hero': dict(m='h_', H=1.70/905, tris=27000, bs=1.338, bx=207, bz=727,
                    head=dict(front=(217, 98, 384, 65, .84), side=(432, 98, 243, 52, .62), back=(820, 98, 207, 49, .62)), hz=745, rough=.78)}[WHO]


def horns():
    out = []
    for nm, paths in (('HornL', [([(-26, -152, 836), (-30, -162, 846), (-55, -181, 879), (-68, -190, 904), (-82, -199, 930)], (15, 14, 9.5, 6.5, 2.5)), ([(-50, -178, 868), (-72, -186, 866), (-91, -190, 875)], (8, 5, 2)), ([(-59, -184, 884), (-56, -182, 898), (-50, -180, 914)], (7, 5, 2))]),
                      ('HornR', [([(28, -138, 834), (32, -143, 842), (41, -146, 862), (45, -148, 880)], (15, 14, 12, 10.5))])):
        s = Field((-105, -210, 815), (70, -120, 940), .8)
        for p, r in paths: s.path(p, r, 4)
        g = np.meshgrid(*[s.lo[i]+s.h*np.arange(s.n[i]) for i in range(3)], indexing='ij'); a = np.arctan2(g[1]+165, g[0]*1.0 + (55 if nm == 'HornL' else -40))
        s.f += 1.1*np.sin(a*9+g[2]*.10) + .7*np.sin(a*17-g[2]*.21)
        if nm == 'HornR': s.f = np.maximum(s.f, g[2]-(872+7*np.sin(g[0]*.55)+5*np.sin(g[1]*.8)))
        v, f = clean(*s.mesh(.4), 200); out.append((nm, v, f, 1300))
    return out


d = np.load(f'{WORK}/{WHO}_hi.npz'); parts = [('Body', d['v'], d['f'], CFG['tris'])] + (horns() if WHO == 'oni' else [])
reset(); objs = []
for nm, v, f, n in parts:
    o = mesh(nm, v, f.tolist()); 
    md = o.modifiers.new('d', 'DECIMATE'); md.ratio = n/len(f)
    bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.modifier_apply(modifier='d')
    if len(o.data.polygons) > n*1.05: md = o.modifiers.new('e', 'DECIMATE'); md.ratio = n/len(o.data.polygons); bpy.ops.object.modifier_apply(modifier='e')
    objs.append(o)
for o in objs: o.select_set(True)
bpy.context.view_layer.objects.active = objs[0]; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=np.radians(62), island_margin=.0016, area_weight=.2)
bpy.ops.object.mode_set(mode='OBJECT'); print('UV', round(time.time()-t0, 1))

# 全部品をまとめた配列（UVの角ごとに頂点を分ける）
P, N, UV, F = [], [], [], []; base = 0
for o in objs:
    me = o.data; me.calc_loop_triangles(); L = len(me.loops)
    co = np.empty(len(me.vertices)*3, np.float32); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3)
    li = np.empty(L, np.int32); me.loops.foreach_get('vertex_index', li); uv = np.empty(L*2, np.float32); me.uv_layers[0].data.foreach_get('uv', uv)
    tl = np.empty(len(me.loop_triangles)*3, np.int32); me.loop_triangles.foreach_get('loops', tl); tl = tl.reshape(-1, 3)
    vn = normals(co.astype(float), li[tl]); P.append(co[li]); N.append(vn[li]); UV.append(uv.reshape(-1, 2)); F.append(tl+base); base += L
P, N, UV, F = [np.concatenate(a) for a in (P, N, UV, F)]; F = F.astype(np.int32); print('三角形', len(F))
_, at, fid = raster(np.stack([UV[:, 0]*T-.5, (1-UV[:, 1])*T-.5], 1).astype(np.float64), np.zeros(len(P)), F, np.concatenate([P, N], 1).astype(np.float64), T, T)
on = fid >= 0; pos = at[..., :3][on]; nor = at[..., 3:][on]; nor /= np.linalg.norm(nor, axis=1, keepdims=True)+1e-9


def load(im, m):
    """輪郭の外側を内側の色で埋め、にじみを防ぐ"""
    m = ndi.binary_erosion(m > 128, iterations=3); idx = ndi.distance_transform_edt(~m, return_distances=False, return_indices=True)
    return im[tuple(idx)].astype(np.float32), m


def bgmask(im, th):
    lab = cv2.cvtColor(im, cv2.COLOR_BGR2LAB).astype(float); bg = np.median(np.concatenate([lab[:, :10], lab[:, -10:]], 1), 1)[:, None]
    m = np.linalg.norm((lab-bg)*[.6, 1.6, 1.6], axis=2) > th; m = ndi.binary_opening(ndi.binary_fill_holes(m), iterations=2); return m.astype(np.uint8)*255


R = lambda n: cv2.imread(f'{RAW}/{WHO}_{n}.jpg'); K = lambda n: cv2.imread(f'{WORK}/{CFG["m"]}{n}.png', 0)
sb, hd = R('sideback'), R('head')
src = [('front', R('front'), K('front'), lambda p: (p[:, 0]+M.CX, M.FZ-p[:, 2]), 1.),
       ('left', sb[:, :512], K('side'), lambda p: (p[:, 1]/M.SS+M.SX, M.SZ-p[:, 2]/M.SS), 1.), ('right', sb[:, :512], K('side'), lambda p: (p[:, 1]/M.SS+M.SX, M.SZ-p[:, 2]/M.SS), 1.),
       ('back', sb[:, 512:], K('back'), lambda p: (CFG['bx']-p[:, 0]/CFG['bs'], CFG['bz']-p[:, 2]/CFG['bs']), 1.)]
W3 = hd.shape[1]
if WHO == 'hero':       # 結び目は左肩だけ。右側に使う絵からは赤を消す
    q = sb[:, :512].copy(); h = cv2.cvtColor(q, cv2.COLOR_BGR2HSV).astype(int); r = ((h[..., 0] < 8) | (h[..., 0] > 165)) & (h[..., 1] > 90) & (np.arange(q.shape[0])[:, None] > 150) & (np.arange(q.shape[0])[:, None] < 275)
    src[2] = ('right', cv2.inpaint(q, ndi.binary_dilation(r, iterations=4).astype(np.uint8), 5, cv2.INPAINT_TELEA)) + src[2][2:]
for k, (x0, y0, X0, Y0, s) in CFG['head'].items():
    a, b = {('oni', 'front'): (0, 520), ('oni', 'side'): (520, W3), ('hero', 'front'): (0, 415), ('hero', 'side'): (415, 635), ('hero', 'back'): (635, W3)}[WHO, k]
    im = hd[:, a:b].copy(); 
    if WHO == 'oni': im[430:] = im[430:]
    base_uv = {'front': src[0][3], 'side': src[1][3], 'back': src[3][3]}[k]
    fn = (lambda bu, x0, y0, X0, Y0, s, a: lambda p: ((bu(p)[0]-X0)/s+x0-a, (bu(p)[1]-Y0)/s+y0))(base_uv, x0, y0, X0, Y0, s, a)
    for v in {'front': ['front'], 'side': ['left', 'right'], 'back': ['back']}[k]: src.append((v, im, bgmask(im, 12 if WHO == 'oni' else 9), fn, 2.))

acc = np.zeros((len(pos), 3), np.float32); wt = np.zeros(len(pos), np.float32); DS = 1.5
for view, im, m, fn, kind in src:
    im, mk = load(im, m); ax, sx, sd = VIEWS[view]
    uv, dep = project(P.astype(float), view, DS, 760, 1480); zb, _, _ = raster(uv, dep, F, np.zeros((len(P), 1)), 760, 1480)
    quv, qd = project(pos.astype(float), view, DS, 760, 1480)
    z = ndi.map_coordinates(ndi.minimum_filter(zb, 3), [quv[:, 1], quv[:, 0]], order=1, mode='nearest'); vis = np.clip(1-(qd-z-5)/5, 0, 1)
    face = np.clip(-sd*nor[:, 1-ax], 0, 1); w = np.clip((face-.12)/.88, 0, 1)**(3 if view in ('front', 'back') else 4)*vis
    x, y = fn(pos); c = np.stack([ndi.map_coordinates(im[..., i], [y, x], order=1, mode='nearest') for i in range(3)], 1)
    if kind == 2.: w *= 14*np.clip((pos[:, 2]-CFG['hz'])/14, 0, 1)*(np.clip((pos[:, 1]*(-1)-0)/20, 0, 1) if WHO == 'oni' else 1)*ndi.map_coordinates(mk.astype(np.float32), [y, x], order=1)
    acc += c*w[:, None]; wt += w
print('投影', round(time.time()-t0, 1))
col = acc/np.maximum(wt, 1e-4)[:, None]; good = wt > .04
# 見えない所は、近くの見えている面の色を借りる
from scipy.spatial import cKDTree
gi = np.flatnonzero(good)[::7]; bad = np.flatnonzero(~good); dd, ii = cKDTree(np.c_[pos[gi], nor[gi]*12]).query(np.c_[pos[bad], nor[bad]*12], k=6, workers=-1)
w = 1/(dd+1.5)**2; col[bad] = (col[gi][ii]*w[..., None]).sum(1)/w.sum(1)[:, None]
if WHO == 'oni':        # 肌には Gemini の肌質感を重ねる
    tx = cv2.imread(f'{RAW}/tex_skin.jpg').astype(np.float32); lum = tx.mean(2); lum = lum/ndi.gaussian_filter(lum, 60, mode='wrap')
    hsv = cv2.cvtColor(np.clip(col, 0, 255).astype(np.uint8)[None], cv2.COLOR_BGR2HSV)[0].astype(int); skin = (((hsv[:, 0] < 12) | (hsv[:, 0] > 168)) & (hsv[:, 1] > 75)).astype(np.float32)
    tri = np.abs(nor)**4; tri /= tri.sum(1, keepdims=True); det = 0
    for a, (i, j) in enumerate(((1, 2), (0, 2), (0, 1))): det = det + tri[:, a]*ndi.map_coordinates(lum, [(-pos[:, j]*4.2) % 1023, (pos[:, i]*4.2) % 1023], order=1)
    col *= (1+(det-1)*.75*skin)[:, None]
else:
    lm = col.mean(1); z = pos[:, 2]; k = (z < 66) & (lm > 78); col[k] *= (46/lm[k])[:, None]      # 背景の写り込み
    k = (z > 745) & (z < 850) & (pos[:, 1] > 8) & (lm > 60) & (np.hypot(pos[:, 0], pos[:, 1]) > 30); col[k] = [34, 31, 30]      # 毛先
    tx = cv2.imread(f'{RAW}/tex_cloth.jpg').astype(np.float32).mean(2); tx = tx/ndi.gaussian_filter(tx, 30, mode='wrap')
    tri = np.abs(nor)**4; tri /= tri.sum(1, keepdims=True); det = 0
    for a, (i, j) in enumerate(((1, 2), (0, 2), (0, 1))): det = det + tri[:, a]*ndi.map_coordinates(tx, [(-pos[:, j]*7) % 1023, (pos[:, i]*7) % 1023], order=1)
    col *= (1+(det-1)*.45*(pos[:, 2] < 735))[:, None]
img = np.zeros((T, T, 3), np.float32); img[on] = np.clip(col, 0, 255)
idx = ndi.distance_transform_edt(~on, return_distances=False, return_indices=True); img = img[tuple(idx)]
# 絵の明暗から凹凸を作る
g = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)/255; hgt = (g-ndi.gaussian_filter(g, 14)) + .6*(ndi.gaussian_filter(g, 1)-ndi.gaussian_filter(g, 4)); hgt = np.clip(hgt, -.16, .16)
gx, gy = cv2.Sobel(hgt, cv2.CV_32F, 1, 0)/8, cv2.Sobel(hgt, cv2.CV_32F, 0, 1)/8; e = ndi.binary_erosion(on, iterations=2); gx[~e] = gy[~e] = 0
nm = np.stack([-gx*9, gy*9, np.ones_like(gx)], 2); nm = nm/np.linalg.norm(nm, axis=2, keepdims=True)*.5+.5
ro = np.clip(CFG['rough']+(g-.35)*.35, .3, .95)
os.makedirs(f'{ROOT}/art/tex', exist_ok=True)
cv2.imwrite(f'{ROOT}/art/tex/{WHO}_color.jpg', np.clip(img, 0, 255).astype(np.uint8), [1, 93]); cv2.imwrite(f'{ROOT}/art/tex/{WHO}_normal.png', (nm[..., ::-1]*255).astype(np.uint8)); cv2.imwrite(f'{ROOT}/art/tex/{WHO}_rough.jpg', (ro*255).astype(np.uint8), [1, 90])

mat = bpy.data.materials.new(WHO); mat.use_nodes = True; nt = mat.node_tree; b = nt.nodes['Principled BSDF']
for fn, slot, nc in ((f'{WHO}_color.jpg', 'Base Color', 0), (f'{WHO}_rough.jpg', 'Roughness', 1), (f'{WHO}_normal.png', 'Normal', 1)):
    t = nt.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(f'{ROOT}/art/tex/{fn}')
    if nc: t.image.colorspace_settings.name = 'Non-Color'
    if slot == 'Normal': q = nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(t.outputs[0], q.inputs['Color']); nt.links.new(q.outputs[0], b.inputs[slot])
    else: nt.links.new(t.outputs[0], b.inputs[slot])
for o in objs:
    o.data.materials.clear(); o.data.materials.append(mat); o.vertex_groups.clear()
    o.scale = (CFG['H'],)*3; bpy.context.view_layer.objects.active = o
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.transform_apply(scale=True)
bpy.ops.wm.save_as_mainfile(filepath=f'{WORK}/{WHO}.blend'); print('完了', round(time.time()-t0, 1))
