"""奥義の動く絵 wiki/mov/og_*.mp4（サイト）と wiki/img/mv_ogs_*.webp（wiki）：tools/ougi_dump.py が書き出した骨・光に、本物の模型を重ねて描く。
S=作業の置き場 FONT=明朝 python tools/ougi_mov.py 刀 刀の名 奥義の名   （TRY=1：八コマだけを S/ogt_刀.jpg に並べる。PART=k/n：コマを分けて描く）"""
import sys, os, json, struct
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont
from sculpt import raster
R = os.path.dirname(os.path.abspath(__file__))+'/../'; A = R+'art/rbx/'; S = os.environ['S']; b, ja, oj = sys.argv[1:4]; W, H = 960, 540; SS = 1.25; w_, h_ = int(W*SS), int(H*SS); M = 3.2; G_ = np.array([-1., 1, -1])
D = json.load(open(f'{S}/h/fx_og_{b}.json')); FR, SW = D['f'], D.get('sw'); nz = lambda v: v/(np.linalg.norm(v, axis=-1, keepdims=True)+1e-9); f32 = lambda a: np.ascontiguousarray(a, float)
def rd(n, big=1024):
    for e in ('.jpg', '.png'):
        if os.path.exists(A+n+e): t = cv2.imread(A+n+e); return (cv2.resize(t, (big, big), interpolation=cv2.INTER_AREA)/255.).astype(np.float32)
GL = {}
def glb(who): # 部品：点・法線・UV・面・骨の番号と重み・絵
    if who in GL: return GL[who]
    d = open(A+who+'.glb', 'rb').read(); n = struct.unpack('<I', d[12:16])[0]; g = json.loads(d[20:20+n]); q = d[28+n:]
    def acc(i):
        a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]; t = {5126: '<f4', 5125: '<u4', 5123: '<u2', 5121: 'u1'}[a['componentType']]; c = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[a['type']]; o = v.get('byteOffset', 0)+a.get('byteOffset', 0); k = np.dtype(t).itemsize*c; st = v.get('byteStride') or k
        return np.stack([np.frombuffer(q, t, a['count'], o+np.dtype(t).itemsize*j, ) if False else np.ndarray(a['count'], t, q, o+np.dtype(t).itemsize*j, st) for j in range(c)], 1)
    P = []; base = 'hero' if who == 'hero' else who; js, rest, up = [], [], {}
    if g.get('skins'):
        sk = g['skins'][0]; js = [g['nodes'][j]['name'] for j in sk['joints']]; rest = np.linalg.inv(acc(sk['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float))[:, :3, 3]*G_
        for nd in g['nodes']:
            for c in nd.get('children', []): up[g['nodes'][c].get('name')] = nd.get('name')
    for nd in g['nodes']:
        if 'mesh' not in nd: continue
        for r in g['meshes'][nd['mesh']]['primitives']:
            a = r['attributes']; nm = nd['name']; V = acc(a['POSITION']).astype(float)*G_; N = acc(a['NORMAL']).astype(float)*G_ if 'NORMAL' in a else None; F = acc(r['indices']).reshape(-1, 3).astype(np.int32)
            if N is None: N = np.zeros_like(V); t = np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]]); [np.add.at(N, F[:, j], t) for j in range(3)]; N = nz(N)
            k = next((x for x in ((f'{nm.split("__")[-1]}',) if '__' in nm else ())+((base+'_weapon',) if 'Weapon' in nm or 'Saya' in nm else ())+((base+'_extra',) if 'Extra' in nm else ())+((base+'_hand',) if 'Hand' in nm else ())+((('yoko_hair',) if 'Hair' in nm else ('yoko_face',) if 'Face' in nm else ('yoko_extra',) if 'Extra' in nm else ()) if base[:4] == 'yoko' else ())+(base,) if any(os.path.exists(A+x+'_color'+e) for e in ('.jpg', '.png'))), 'hero_weapon')
            P.append(dict(n=nm, V=V, N=N, U=acc(a['TEXCOORD_0']).astype(float)%1.0001, F=F, J=acc(a['JOINTS_0']) if 'JOINTS_0' in a else None, W=acc(a['WEIGHTS_0']).astype(float) if 'WEIGHTS_0' in a else None, t=k))
    GL[who] = P, js, np.array(rest), up; return GL[who]
TX = {}
def tex(k):
    if k not in TX: c = rd(k+'_color'); g = rd(k+'_glow'); TX[k] = c**2.2, (g**2.2 if g is not None else None), (rd(k+'_metal') if 'sw_' in k or 'weapon' in k else None)
    return TX[k]
def CF(c): return np.array(c[:3]), np.array(c[3:]).reshape(3, 3)
def scene(o, cp, cR, f): # 部品を世界に置く → [(V, N, U, F, 絵, 透け, 縁の色)]
    out = []
    for q in o['bones']:
        if q['see'] < .03 or q['who'] not in ('hero',) and list(q['l'].values())[0][1] < -60: continue
        P, js, rest, up = glb(q.get('skin') or q['who']); L = q['l']; z = q['z']; T, Q = [], []
        for n in js: # 書き出しに無い骨は、親に付いて動く
            k = n
            while k not in L and k in up: k = up[k]
            r = rest[js.index(k)]*z if k in js else rest[0]*z; t, m = CF(L.get(k) or L[next(iter(L))]); Q.append(m); T.append(t-m@r)
        T, Q = np.array(T), np.array(Q); al = q['see']*(1. if q['who'] == 'hero' and abs(z-M) < .1 else .93); e = lambda u: np.clip(u, 0, 1)**2*(3-2*np.clip(u, 0, 1)); al *= .12+.88*e((min([np.linalg.norm(np.array(L[k][:3])-cp) for k in ('Hips', 'Spine', 'Chest', 'ThighL', 'ThighR', 'ShinL', 'ShinR', 'Head') if k in L] or [1e9])/z-.45)/.40) if q['who'] != 'hero' else 1.
        if q['who'] == 'shishi' and z < 12: al *= .15+.85*e((np.linalg.norm(np.array(L['Hips'][:3])-cp)-z)/z) # 横に控える大獅子が、手前で画面をふさがないように
        hl = q.get('hl') if q['who'] != 'hero' or abs(z-M) > .1 or al < 1 else None; sword = q['who'] == 'hero' and (q.get('blade') or 'mumei') != 'mumei' and abs(z-M) < .1
        for p in P:
            if sword and ('Weapon' in p['n'] or 'Saya' in p['n']): continue
            v = p['V']*z; X = np.zeros_like(v); N = np.zeros_like(v)
            for j in range(4): i, wt = p['J'][:, j], p['W'][:, j:j+1]; X += wt*(np.einsum('nab,nb->na', Q[i], v)+T[i]); N += wt*np.einsum('nab,nb->na', Q[i], p['N'])
            out.append((X, nz(N), p['U'], p['F'], p['t'], al, hl))
        if sword:
            for p in glb('sw_'+q['blade'])[0]:
                n = p['n'].split('.')[0]
                if n not in SW or (n == 'Hilt') != bool(q.get('tucked')) and n != 'Sheath': continue
                c = np.array([-SW[n][0], SW[n][2]+(.066 if n != 'Sheath' and q['blade'] != 'pc' else 0), SW[n][1]]); t, m = CF(L['Saya' if n == 'Sheath' else 'Weapon']); v = (p['V']-(p['V'].min(0)+p['V'].max(0))/2+c)*z; out.append((v@m.T+t, p['N']@m.T, p['U'], p['F'], 'sw_'+q['blade'], 1., None))
    for p in o['parts']: # 火狐の面
        if p['name'] == 'Hikitsune' and (p.get('t') or 0) < .9:
            t, m = CF(p['cf'])
            for q in glb('kz_kitsunemen')[0]: v = q['V']; lo, hi = v.min(0), v.max(0); out.append(((v-(lo+hi)/2)/(hi-lo)*np.array(p['size'])@m.T+t, q['N']@m.T, q['U'], q['F'], 'kz_kitsunemen', 1., None))
    for p in o['parts']: # 光る板と、浮かぶ段
        if p['name'] in ('Hikari', 'DanIta'):
            t, m = CF(p['cf']); k = 'box_%s_%d_%d_%d' % (p['name'], *(int(c*255) for c in p['col'])); c = np.array(p['col'][::-1], np.float32)[None, None]**2.2*np.ones((1024, 1024, 1), np.float32); TX.setdefault(k, (c, c*1.1 if p['name'] == 'Hikari' else None, None))
            I = np.eye(3); V, N, F = [], [], []
            for ax in range(3):
                for sg in (1., -1.): u, w = I[(ax+1) % 3], I[(ax+2) % 3]; j = len(V); V += [(I[ax]*sg+u*a+w*e_)/2 for a, e_ in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; N += [I[ax]*sg]*4; F += [(j, j+1, j+2), (j, j+2, j+3)]
            out.append((np.array(V)*np.array(p['size'])@m.T+t, np.array(N)@m.T, np.zeros((len(V), 2))+.1, np.array(F), k, 1-(p.get('t') or 0), None))
    B = next((np.array(p['cf'][:3])+[2.7*M, 0, 1.5*M] for p in o['parts'] if p['name'] == 'LampPlank'), None)
    if B is not None:
        B[1] = 0
        for p in glb('dummy')[0]: out.append((p['V']*G_*M+B, p['N']*G_, p['U'], p['F'], p['t'], 1., None))
    return out, B
GT = rd('ground_color')**2.2
def draw(ls, B, cp, cR, f):
    im = np.zeros((h_, w_, 3), np.float32); zb = np.full((h_, w_), 1e9, np.float32); y, x = np.mgrid[0:h_, 0:w_]; ray = np.stack([(x-w_/2)/f, -(y-h_/2)/f, -np.ones_like(x, float)], -1)@cR.T; ce = B if B is not None else cp-cR[:, 2]*15
    t = np.where(ray[..., 1] < -1e-3, -cp[1]/np.minimum(ray[..., 1], -1e-3), 1e9); g = t < 400; P = cp+ray*np.minimum(t, 400)[..., None]; c = cv2.remap(GT, ((P[..., 0]/9 % 1)*1023).astype(np.float32), ((P[..., 2]/9 % 1)*1023).astype(np.float32), cv2.INTER_LINEAR); d = np.linalg.norm(P-ce, axis=-1); FOG = np.array([.030, .024, .021]) # 霧の夜（BGR）
    li = .14+1.5*np.exp(-(d/15)**2); sky = FOG*(.45+1.1*np.exp(-np.clip(ray[..., 1:2], 0, 9)*3.5)); hz = np.clip(d/55, 0, 1)[..., None]**.7; im[:] = np.where(g[..., None], c*li[..., None]*(1-hz)+FOG*1.55*hz, sky); zb[g] = t[g]
    for V, N, U, F, tn, al, hl in sorted(ls, key=lambda q: -q[5]):
        q = (V-cp)@cR; z = -q[:, 2]; F = F[(z[F] > .35).all(1)]
        if not len(F): continue
        xy = np.c_[w_/2+q[:, 0]*f/np.maximum(z, .2), h_/2-q[:, 1]*f/np.maximum(z, .2)]; a_, b_, c_ = xy[F[:, 0]], xy[F[:, 1]], xy[F[:, 2]]; lo = np.minimum(np.minimum(a_, b_), c_); hi = np.maximum(np.maximum(a_, b_), c_); F = F[(hi[:, 0] > 0) & (hi[:, 1] > 0) & (lo[:, 0] < w_) & (lo[:, 1] < h_)]
        if not len(F): continue
        d, at, fid = raster(f32(xy), f32(z), np.ascontiguousarray(F), f32(np.c_[N, U, V]), w_, h_); on = (fid >= 0) & (d < zb)
        if not on.any(): continue
        n = nz(at[..., :3][on].astype(float)); vd = nz(cp-at[..., 5:8][on]); n = np.where((n*vd).sum(1, keepdims=True) < -.15, -n, n); u, v = at[..., 3][on]*1023, at[..., 4][on]*1023; col, glow, met = tex(tn); wd = lambda q: np.pad(q, (0, -len(q) % 1024)).reshape(-1, 1024).astype(np.float32); s = lambda t: cv2.remap(t, wd(u), wd(v), cv2.INTER_LINEAR).reshape(-1, 3)[:len(u)]
        c = s(col); L1, L2 = nz(cR[:, 0]*-.5+cR[:, 1]*.8+cR[:, 2]*.6), nz(cR[:, 0]*.8+cR[:, 1]*.3-cR[:, 2]*.7); hv = nz(L1+vd); k = np.clip(n@L1, 0, 1)[:, None]*np.array([.95, 1.0, 1.08])*2.3+np.clip(n@L2, 0, 1)[:, None]*np.array([1.1, .75, .55])*1.0+(.40+.16*n[:, 1:2]); sp = np.clip((n*hv).sum(1), 0, 1)[:, None]
        r = c*k+.10*sp**24*(1 if met is None else 6)
        if glow is not None: r = r+s(glow)*2.2
        rim = (1-np.clip((n*vd).sum(1), 0, 1))[:, None]
        if hl: h = np.array(hl); r = r*h[3]+(h[:3][::-1]**2.2)*(1-h[3]); r = r+rim**3*(h[4:7][::-1]**2.2)*.9
        im[on] = im[on]*(1-al)+r*al; zb[on] = d[on]
    return np.clip(im, 0, 1)**(1/2.2), zb
UT = {}; ID = {n: k for k, n in __import__('re').findall(r'\["(\w+)"\] = (\d+)', open(R+'rbx/src/shared/Assets.luau').read())} # 上げた絵の番号 → 名
def ui(q):
    k = q.split('@')[-1].split('/')[-1]; k = ID.get(k, k)
    if k not in UT: t = cv2.imread(A+'ui/'+k+'.png', -1); UT[k] = None if t is None else (cv2.cvtColor(t, cv2.COLOR_BGR2BGRA) if t.shape[2] == 3 else t).astype(np.float32)/255
    return UT[k]
def pic(i, z=256): # 光の絵一枚（切り抜き・反転・グラデーション）
    t = ui(i['n'])
    if t is None or i['t'] >= .99: return None
    (ox, oy), (w, h) = i['off'], i['rs']; w = w or t.shape[1]; h = h or t.shape[0]; x0, x1 = sorted((ox, ox+w)); y0, y1 = sorted((oy, oy+h)); c = t[int(y0):int(y1), int(x0):int(x1)]
    if c.size == 0: return None
    c = cv2.resize(c, (z, max(2, int(z*abs(h/w)))), interpolation=cv2.INTER_AREA); c = c[:, ::-1] if w < 0 else c; c = c[::-1] if h < 0 else c; c = c.copy(); m = np.full(c.shape[:2], 1-(i['t'] or 0), np.float32); g = i.get('gr')
    if g: r = np.radians(g['r']); y, x = np.mgrid[0:c.shape[0], 0:c.shape[1]]; u = ((x/(c.shape[1]-1)-.5)*np.cos(r)+(y/(c.shape[0]-1)-.5)*np.sin(r))+.5; K = np.array(g['k']); m = m*(1-np.interp(u, K[:, 0], K[:, 1]))
    c[..., 3] *= m; c[..., :3] *= np.array(i['col'])[::-1]; return c
def frame(o):
    cp, cR = CF(o['cam']); f = h_/2/np.tan(np.radians(o['fov'])/2); ls, B = scene(o, cp, cR, f); im, zb = draw(ls, B, cp, cR, f); im = im.astype(np.float32); glow = np.zeros_like(im)
    def pj(P): q = (np.atleast_2d(P)-cp)@cR; z = -q[:, 2]; return np.c_[w_/2+q[:, 0]*f/np.maximum(z, .1), h_/2-q[:, 1]*f/np.maximum(z, .1)], z
    L = []; rot = lambda r: np.array([[np.cos(r), np.sin(r)], [-np.sin(r), np.cos(r)]])
    for q in o['bb']:
        if 'a' in q:
            E_ = np.array([q['a'], q['b']], float); zz = -((E_-cp)@cR)[:, 2]
            if q.get('tk') and zz.min() < .6 < zz.max(): j = int(zz.argmin()); E_[j] = E_[1-j]+(E_[j]-E_[1-j])*(zz[1-j]-.6)/(zz[1-j]-zz[j]) # 手前へ抜ける光は、目の前で切る
            P, z = pj(E_)
            if (z > .5).all(): L.append((z.mean(), 'b', P, z, q))
        else:
            t, m = CF(q['cf'])
            if q['gui']:
                P, z = pj((t+np.array(q['sw'])+cR@np.array(q['so']))[None])
                if z[0] > .5: L.append((z[0], 'g', P[0], z, q))
            elif q.get('face') and q['face'].split('.')[-1] in ('Front', 'Back'): # 立てた板（障子）。こちらを向いた面だけ
                sg = -1 if q['face'].endswith('Front') else 1
                if ((cp-t)@m)[2]*sg <= 0: continue
                for i in sorted(q['im'], key=lambda x: x['z']):
                    cw, ch = q.get('cv') or (1, 1); sx, sy, _ = q['s3']; iw, ih = i['size'][0]+i['so'][0]/cw, i['size'][1]+i['so'][1]/ch; c = np.array([i['pos'][0]+i['po'][0]/cw+(.5-i['an'][0])*iw, i['pos'][1]+i['po'][1]/ch+(.5-i['an'][1])*ih]); k = (np.array([[-iw/2, -ih/2], [iw/2, -ih/2], [iw/2, ih/2], [-iw/2, ih/2]])*(cw, ch))@rot(np.radians(i['rot']))/(cw, ch)+c
                    P, z = pj(np.c_[(k[:, 0]-.5)*sx*sg, (.5-k[:, 1])*sy, np.zeros(4)]@m.T+t)
                    if (z > .5).all(): L.append((z.mean()-.001*i['z'], 's', P, z, {**q, 'im': [i]}))
            else:
                w, h = q['size'][0]/2, q['size'][1]/2; P, z = pj(np.array([[-w, 0, -h], [w, 0, -h], [w, 0, h], [-w, 0, h]])@m.T+t)
                if (z > .5).all(): L.append((z.mean()+.5, 's', P, z, q))
    def put(G, C, z):
        h, w = G.shape[:2]; X = cv2.getPerspectiveTransform(np.float32([[0, 0], [w, 0], [w, h], [0, h]]), np.float32(C)); x0, y0 = np.floor(np.clip(C.min(0), 0, (w_, h_))).astype(int); x1, y1 = np.ceil(np.clip(C.max(0), 0, (w_, h_))).astype(int)
        if x1-x0 < 1 or y1-y0 < 1: return
        X = np.array([[1, 0, -x0], [0, 1, -y0], [0, 0, 1.]])@X; G = cv2.warpPerspective(G, X, (int(x1-x0), int(y1-y0)))
        zz = z if np.ndim(z) == 0 else None
        if zz is None: # 板の傾きに沿った奥行き
            q = np.c_[C, np.ones(4)]; e = np.linalg.lstsq(q, 1/z, rcond=None)[0]; yy, xx = np.mgrid[y0:y1, x0:x1]; zz = 1/np.maximum(e[0]*xx+e[1]*yy+e[2], 1e-4)
        see = np.clip((zb[y0:y1, x0:x1]-zz+.6)/.8, 0, 1)[..., None]; a = np.clip(G[..., 3:], 0, 1)*see; s = im[y0:y1, x0:x1]; s[:] = s*(1-a)+G[..., :3]*a; glow[y0:y1, x0:x1] += G[..., :3]**2*a
    for z0, k, P, z, q in sorted(L, key=lambda x: -x[0]):
        if k == 'b':
            d = P[1]-P[0]; l = np.linalg.norm(d)
            if l < 1e-3 or q['t'] >= .99: continue
            s = np.array([-d[1], d[0]])/l; wd = [min(200 if not q.get('tk') else 900, (q['w'][j] or .05)*f/z[j]/2) for j in (0, 1)]; G = np.ones((8, 64, 4), np.float32); G[..., :3] = np.clip(np.array(q['c'])[::-1], 0, 1); G[..., 3] = (1-q['t'])*np.array([.15, .5, .9, 1, 1, .9, .5, .15])[:, None]
            if q.get('tk'): K = np.array(q['tk']); G[..., 3] = np.array([.05, .3, .7, 1, 1, .7, .3, .05])[:, None]*(1-np.interp(np.linspace(0, 1, 64), K[:, 0], K[:, 1]))[None]
            put(G, np.array([P[0]+s*wd[0], P[1]+s*wd[1], P[1]-s*wd[1], P[0]-s*wd[0]]), z0)
        elif k == 'g':
            s = f/z[0]; bw, bh = q['size'][0]*s, q['size'][1]*s
            for i in sorted(q['im'], key=lambda x: x['z']):
                G = pic(i)
                if G is None: continue
                sw, sh = i['size'][0]*bw, i['size'][1]*bh; c = [i['pos'][0]*bw-i['an'][0]*sw-bw/2+sw/2, i['pos'][1]*bh-i['an'][1]*sh-bh/2+sh/2]
                if min(sw, sh) < .5: continue
                put(G, (np.array([[-sw/2, -sh/2], [sw/2, -sh/2], [sw/2, sh/2], [-sw/2, sh/2]])@rot(np.radians(i['rot']))+c)@rot(np.radians(i['hold']))+P, z[0])
        else:
            for i in sorted(q['im'], key=lambda x: x['z']):
                G = pic(i)
                if G is not None: put(G, P, z)
    g = cv2.resize(cv2.GaussianBlur(cv2.resize(np.clip(glow, 0, 1.5), (w_//4, h_//4), interpolation=cv2.INTER_AREA), (0, 0), 7), (w_, h_)); im = 1-(1-np.clip(im, 0, 1))*(1-np.clip(g*.75, 0, 1)); return cv2.resize((im*255).astype(np.uint8), (W, H), interpolation=cv2.INTER_AREA)
if __name__ == '__main__':
    import subprocess, wiki_mov
    f1, f2 = [ImageFont.truetype(os.environ['FONT'], s) for s in (48, 33)]; n = len(FR)
    def tag(i):
        im = Image.fromarray(frame(FR[i])[..., ::-1]); d = ImageDraw.Draw(im); d.text((30, 21), ja, 'white', f1, stroke_width=3, stroke_fill=(20, 20, 20)); d.text((30, H-60), '奥義　'+oj, (240, 215, 160), f2, stroke_width=3, stroke_fill=(20, 20, 20)); return im
    if os.environ.get('TRY'):
        o = Image.new('RGB', (1280, 540)); [o.paste(tag(i).resize((320, 180)), (k % 4*320, k//4*180)) for k, i in enumerate(np.linspace(3, n-3, 12).astype(int))]; o.save(f'{S}/ogt_{b}.jpg', quality=90)
    elif os.environ.get('PART'):
        k, m = map(int, os.environ['PART'].split('/')); os.makedirs(f'{S}/og2/{b}', exist_ok=True); [tag(i).save(f'{S}/og2/{b}/{i:03d}.png', compress_level=1) for i in range(k, n, m)]
    else: # 六割の速さで見せる。サイトは mp4（18コマ/秒）、wiki は 512KB までの webp（一コマおき、9コマ/秒）
        os.makedirs(R+'wiki/mov', exist_ok=True); subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-framerate', '18', '-i', f'{S}/og2/{b}/%03d.png', '-frames:v', str(n), '-c:v', 'libx264', '-preset', 'slow', '-crf', '25', '-pix_fmt', 'yuv420p', '-movflags', '+faststart', '-an', f'{R}wiki/mov/og_{b}.mp4'], check=True)
        wiki_mov.FPS = 9; wiki_mov.small([Image.open(f'{S}/og2/{b}/{i:03d}.png').convert('RGB').resize((480, 270), 3) for i in range(0, n, 2)], f'{R}wiki/img/mv_ogs_{b}.webp')
