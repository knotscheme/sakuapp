s=open('tools/shogatsu_make.py').read()
def cut(a,b): i=s.index(a); return s[i:s.index(b,i)]
head='''"""着せ替え「裏衣」：部品をまとめて絵を描き、$WORK/uragoromo_parts.npz と art/tex/uragoromo_*.png を作る。
生成りの布の墨は設定画から写し、黒い布・障子・影の腕は描き起こす"""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import cv2, shogatsu_fold as FD, uragoromo_shape as M, nanashi_shape as NS
from sculpt import raster, normals, ndi, RAW
from scipy.spatial import cKDTree
WORK = os.environ['WORK']; A = np.array; T = 2048; K = M.K; ss = M.ss; rng = np.random.default_rng(5)
DEC = dict(hakama=3600, sleeve=2300, sleeve_R=1900, rag_R=900, torso_front=2000, torso_h=1000, torso_h_back=2200, kyahan=520, tekko=420, obi=1100, tabi=950, kumi=5200, kmusubi=1000, mae=1000, **{f'suso{k}{q}': 520 for k in 'ABCD' for q in 'LR'}, **{f'suso{k}{q}_in': 260 for k in 'ABCD' for q in 'LR'}, sleeve_in=900, sleeve_R_in=700, rag_R_in=420, suzu=700)


'''
simp=cut('def simplify(','reset(); P = ')
mid='''reset(); P = [p for p in M.everything()]; by = {}
def groups(n):      # 同じ名前の細い紐は、まとめて減らす
    global P
    L_ = [p for p in P if p['name'] == n]
    if len(L_) < 2: return
    o = np.cumsum([0]+[len(p['V']) for p in L_]); q = dict(L_[0]); q.update(V=np.concatenate([p['V'] for p in L_]), F=np.concatenate([p['F']+o[i] for i, p in enumerate(L_)]), UV=np.concatenate([np.c_[p['UV'][:, 0], p['UV'][:, 1]*max(p['rep'], .2)] for p in L_])); q['rep'] = 1.; P = [p for p in P if p['name'] != n]+[q]
groups('kumi'); groups('kmusubi')
def extra_coords(p):
    if p['name'].replace('_R', '') == 'hakama': m = 46; G = p['V'].reshape(-1, m, 3); L = np.concatenate([np.zeros((1, m)), np.cumsum(np.linalg.norm(np.diff(G, axis=0), axis=2), 0)]); i = 30; f = np.where(np.arange(len(G))[:, None] <= i, L/L[i], 1-(L-L[i])/(L[-1]-L[i])); return np.c_[f.ravel(), p['V'][:, 2], np.repeat(np.arange(len(G)) > i, m)*1.]
    return np.c_[p['UV'], np.zeros(len(p['V']))]
FOLD = dict(hakama='hakama', torso_h_back='torso_back', torso_front='torso_front')
for p in P:
    n = p['name'].replace('_R', '') if p.get('right') else p['name']; p['ex'] = extra_coords(p) if p['mat'] in ('kuro', 'suso', 'hakama', 'kinari', 'kage', 'enji', 'hai') else None
    if p['ex'] is None: p.pop('ex')
    if n in FOLD:      # 布のひだを、形にする
        N_ = normals(p['V'], p['F'].astype(np.int32)); _, iv = np.unique(np.round(p['V'], 2), axis=0, return_inverse=True); iv = iv.ravel(); S_ = np.zeros((iv.max()+1, 3)); np.add.at(S_, iv, N_); S_ /= np.linalg.norm(S_, axis=1, keepdims=True)+1e-9; h_ = FD.height(FOLD[n], p['V'], p['ex']); q_ = np.zeros(iv.max()+1); np.add.at(q_, iv, h_); h_ = (q_/np.bincount(iv))[iv]; p['V'] = p['V']+S_[iv]*(np.clip(h_, -1.2, 9)*(.8 if n != 'torso_front' else .45))[:, None]
    if p['mat'] == 'hem': p['mat'] = 'shiro' if n.startswith('hachi') else 'kinari_h' if n.startswith(('torso_f', 'eri')) else 'darkhem' if not n.startswith('cloth') else p['mat']
for p in P:
    n = p['name'].replace('_R', '') if p.get('right') else p['name']
    if n in DEC:
        q = by.get(n) if p.get('right') else None
        if q is not None: p.update(V=q['V']*[-1, 1, 1], F=q['F'][:, ::-1], UV=q['UV'].copy(), **({'ex': q['ex'].copy()} if 'ex' in q else {}))
        else: simplify(p, DEC[n]); by[n] = p
'''
lock=cut("for w_ in sorted({p['w'] for p in P if p['name'] == 'lock'})","for nm, n_, d_ in (('hakama'")
ura='''for nm, n_, d_ in (('hakama', 700, 8.5), ('torso_front', 260, 4), ('torso_h_back', 260, 4)):      # 裏地
'''+cut("    for p in [p for p in P if p['name'].replace('_R', '') == nm]:","for p in P:\n    if p['mat'] in ('hair'")
tail1='''HEM = ('inner', 'darkhem', 'kurou', 'kinari_u', 'kinari_h', 'suso_h')
for p in P:
    if p['mat'] in HEM+('hair', 'cord', 'zori', 'shiro', 'black'): p['tex'] = 'extra'
    if p['mat'] in HEM: p.update(share=p.get('share') or 'c_'+p['mat'], wh=(120, 120) if p['mat'] in ('kurou', 'kinari_u') else (48, 48))
    if p['name'].startswith('suso') and p['mat'] == 'shoji': p['share'] = 'shoji'


'''
pk=cut('def pack(ps, W):','out = {}\nfor tex')
pk2=cut('out = {}\nfor tex','# 物陰の暗さ').replace(" if p['mat'] != 'shime' else u[:, 1]","").replace("v = u[:, 1]*max(p['rep'], .2)","v = u[:, 1]*(p['rep'] if p['name'] in ('kumi', 'kmusubi') else max(p['rep'], .2))")
aopart=cut('# 物陰の暗さ','def paint(p):').replace("肩掛けは動くので、体に影を焼き付けない","裂け布は動くので、体に影を焼き付けない").replace("p['w'] == 'cape'","p['w'].startswith('suso')")
body='''def paint(p):
    x, y, w, h = out[p['tex']][1][p['key']]; ex = p.get('ex', np.zeros((len(p['V']), 3))); _, at, fid = raster((p['px']-[x, y]).astype(float), np.zeros(len(p['V'])), p['F'].astype(np.int32), np.c_[p['V'], p['N'], ex].astype(float), w, h); on = fid >= 0; n = at[..., 3:6][on]; return on, at[..., :3][on], n/(np.linalg.norm(n, axis=1, keepdims=True)+1e-9), at[..., 6:][on]
def fill(img, on): return img[tuple(ndi.distance_transform_edt(~on, return_distances=False, return_indices=True))]
def noise(h, w, a, b=None): q = cv2.GaussianBlur(rng.normal(0, 1, (h, w)).astype(np.float32), (0, 0), a, sigmaY=b or a); return (q-q.mean())/q.std()
def weave(h, w): yy, xx = np.mgrid[0:h, 0:w]; return .5*np.sin(xx*2.1)*np.sin(yy*2.1)+.35*noise(h, w, .7)+.3*noise(h, w, 5, .7)+.3*noise(h, w, .7, 5)


# ---------------------------------------------------------------- 生成りの布：設定画の正面から、墨と汚れを写す
UP = 3
def cream():
    im = cv2.imread(f'{RAW}/uragoromo_sheet.jpg'); h, w = im.shape[:2]; g = np.zeros((h, w), np.uint8)
    for q in ([(262, 173), (258, 205), (255, 237), (250, 280), (249, 304), (258, 321), (333, 321), (337, 308), (336, 247), (332, 192), (322, 176)], [(263, 368), (337, 364), (351, 439), (361, 474), (372, 495), (383, 528), (386, 541), (345, 553), (320, 531), (293, 552), (287, 507), (273, 466), (267, 442)]): cv2.fillPoly(g, [A(q, np.int32)], 255)
    cv2.fillPoly(g, [A([(272, 168), (276, 190), (294, 230), (306, 200), (320, 168)], np.int32)], 0); f = im.astype(int); red = (f[..., 2]-f[..., 0] > 30) & (f[..., 2]-f[..., 1] > 22); red = cv2.dilate(red.astype(np.uint8), np.ones((5, 5), np.uint8)) > 0
    brass = np.hypot(*(np.mgrid[0:h, 0:w]-A([381, 366])[:, None, None])) < 21; ok = (cv2.erode(g, np.ones((3, 3), np.uint8)) > 0) & ~red & ~brass; inn = cv2.inpaint(im, ((g > 0) & ~ok).astype(np.uint8), 5, cv2.INPAINT_TELEA); k = g > 0; q = inn.copy(); i = ndi.distance_transform_edt(~k, return_distances=False, return_indices=True); q = inn[tuple(i)]
    q = cv2.fastNlMeansDenoisingColored(q, None, 2, 3, 5, 15); q = cv2.resize(q, None, fx=UP, fy=UP, interpolation=cv2.INTER_CUBIC); b = cv2.bilateralFilter(q, 9, 20, 5).astype(np.float32); return np.clip(b+1.1*(b-cv2.GaussianBlur(b, (0, 0), 1.8)), 0, 255)
CR = cream()
def from_sheet(pos): px, py = 296+pos[:, 0]/K, 718-pos[:, 2]/K; return np.stack([ndi.map_coordinates(CR[..., i], [(py+.5)*UP-.5, (px+.5)*UP-.5], order=1, mode='nearest') for i in range(3)], 1).astype(float)
_cl = lambda n, a, s: sum(np.sin(n @ A(k_)*s+f_) for k_, f_ in (((.11, .07, .05), 0), ((-.06, .13, .09), 2), ((.21, -.17, .12), 4)))/3*a
RUST, ASH = A([40, 58, 82.]), A([74, 80, 84.])


def tile(k, mt, w, h, p):
    """描き起こす絵。(色, 粗さ, 金属, 凹凸)"""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); u, v = xx/w, yy/h; f = lambda c: np.ones((h, w, 1))*A(c, float); nz_ = lambda a=1: noise(h, w, a)
    if mt == 'copy': x0, y0, w0, h0 = p['src']; return cv2.resize(NEX[y0:y0+h0, x0:x0+w0], (w, h), interpolation=cv2.INTER_AREA).astype(float), .8, 0, None
    if mt == 'hair': x0, y0, w0, h0 = [int(v) for v in np.load(f'{WORK}/common.npz')['r_hair']]; return cv2.resize(NEX[y0:y0+h0, x0:x0+w0], (w, h), interpolation=cv2.INTER_CUBIC).astype(float), .5, 0, None
    if mt in ('inner', 'kinari_u', 'kinari_h'): return f((104, 118, 128) if mt != 'kinari_h' else (128, 146, 156))*(1+.03*weave(h, w)+.09*noise(h, w, 9))[..., None], .92, 0, None
    if mt in ('darkhem', 'kurou', 'suso_h'): return f({'darkhem': (30, 32, 33), 'kurou': (30, 33, 36), 'suso_h': (34, 42, 52)}[mt])*(1+.05*nz_()+.08*noise(h, w, 9))[..., None], .92, 0, None
    if mt == 'shiro': return f((172, 190, 198))*(1+.03*weave(h, w)+.06*noise(h, w, 8))[..., None], .9, 0, None
    if mt == 'shoji':      # 裂け布の裏：向こうから灯る障子紙と、桟の影
        gl = np.exp(-((v-.80)/.34)**2)*np.exp(-((u-.5)/.62)**2); c = A([30, 84, 150.])+(A([92, 186, 250.])-A([30, 84, 150.]))*np.clip(gl*1.15+.10*noise(h, w, 22)+.05*nz_(2.), 0, 1)[..., None]; bar = lambda q, n, t: np.exp(-((np.abs(((q*n+.5) % 1)-.5))/t)**4); b = np.maximum(bar(u+.012*np.sin(v*9), 4, .075), bar(v+.01*np.sin(u*5), 15, .085)); c = c*(1-.70*b)[..., None]+A([16, 34, 58.])*.70*b[..., None]
        e = np.clip((v-.93+.03*noise(h, w, 8, 5))/.06, 0, 1)[..., None]; c = c*(1-.75*e)+A([18, 28, 40.])*.75*e; return c*np.clip(.30+v/.30, 0, 1)[..., None], .8, 0, b*.6
    if mt == 'gkami':      # 肩当ての紙。五段で一枚の灯り、まん中が破れて強く光る
        i = int(k[4:]); cx = (u-.5)*1.; cy = (v+i-2.1)/2.6; gl = np.exp(-(cx/.30)**2-(cy/.72)**2); c = A([96, 138, 164.])+(A([110, 202, 255.])-A([96, 138, 164.]))*np.clip(gl*1.2+.12*noise(h, w, 16), 0, 1)[..., None]; c *= (1+.05*noise(h, w, 5)+.03*nz_())[..., None]; st = np.clip(noise(h, w, 13)-.7, 0, 1)*(1-gl); c = c*(1-.35*st)[..., None]
        x_ = u+.05*np.sin(v*5+i*2.1)+.018*noise(h, w, 5, 9); cr = np.abs(x_-(.47+.07*np.sin(i*1.9+v*2.4)))-(.030+.05*np.clip(noise(h, w, 9), 0, 1))*np.clip(1.25-abs(i-1.9)*.42, 0, 1); hole = np.clip(.5-cr/.012, 0, 1); rim = np.exp(-(np.maximum(cr, 0)/.022)**2)*(1-hole); c = c*(1-.55*rim)[..., None]+A([20, 46, 86.])*.55*rim[..., None]; hot = A([70, 186, 255.])+(A([190, 240, 255.])-A([70, 186, 255.]))*np.clip(-cr/.05, 0, 1)[..., None]; c = c*(1-hole)[..., None]+hot*hole[..., None]; return c, .8, 0, -hole*1.2
    if mt == 'gki': gr = np.sin((v*7 if h > w*1.5 else u*2+0*v)*2*np.pi*.0+noise(h, w, *((1.1, 26) if h > w else (26, 1.1)))*1.6); wear = np.clip(noise(h, w, 7)-.5, 0, 1); return (f((44, 66, 88))*(1+.20*gr+.08*nz_())[..., None])*(1-.35*wear)[..., None]+A([92, 116, 134.])*(.35*wear)[..., None], .86, 0, gr*.7
    if mt == 'kumi': g = np.abs(np.cos(3*u*np.pi)); fib = noise(h, w, .8, 6); return f((56, 46, 128))*(.34+.76*g**.7+.10*fib)[..., None], .78, 0, fib*.35+g
    if mt == 'fusa': fib = noise(h, w, .8, 30)*.6+noise(h, w, 2, 40)*.4; k_ = np.clip((v-.18)/.02, 0, 1); return f((50, 40, 118))*((1.04-.28*v+.20*fib)*k_+(.7+.35*(.5+.5*np.sin(v*h*.9)))*(1-k_))[..., None], .86, 0, fib
    if mt in ('cord', 'kuroh', 'shiroh', 'black'): fib = np.sin((u*2+v*9)*2*np.pi)*.5+.4*noise(h, w, .8, 3); return f(dict(cord=(47, 62, 76), kuroh=(40, 47, 56), shiroh=(178, 190, 196), black=(47, 62, 76))[mt])*(1+(.12 if mt == 'shiroh' else .22)*fib)[..., None], .85, 0, fib*.5
'''
def ln(a):
    i=s.index(a); j=s.index('\n',i); return s[s.rindex('\n',0,i)+1:j+1]
i=s.index("    if mt == 'zori'"); body+=s[i:s.index('\n',i)+1]
i=s.index("    if mt == 'gold2'"); body+=s[i:s.index("    if mt.startswith('m_')",i)].replace("f((72, 128, 158))","f((60, 104, 128))")
body=body.replace("def tile(k,","NEX = cv2.imread(f'{ROOT}/art/tex/nanashi_extra_color.jpg')\ndef tile(k,",1)
body+='''    raise KeyError(mt)
_v = np.random.default_rng(17); _s = np.c_[_v.uniform(-215, -90, 420), _v.uniform(-25, 80, 420), _v.uniform(300, 660, 420)]
def veins(p):
    """影の腕を走る、熾火の色のひび。細長い升目の境。手先へ行くほど消える"""
    k = A([1, 1, .42]); q = p+np.stack([5*np.sin(p[:, 2]*.11+p[:, 1]*.1), 5*np.sin(p[:, 2]*.09+2), 6*np.sin(p[:, 0]*.12+p[:, 1]*.13)], 1); d, i = cKDTree(_s*k).query(q*k, k=3); e = (d[:, 1]-d[:, 0]); wd = .75+.5*np.sin(p[:, 2]*.045+i[:, 0]*1.7); on_ = ((i[:, 0]*7+i[:, 1]*7) % 5 < 3); z = p[:, 2]; f = ss(z, 398, 452)*(.55+.45*ss(z, 440, 500))
    return np.exp(-(e/np.maximum(wd, .35))**2)*on_*f, np.exp(-(e/5.5)**2)*on_*f
def solid(p):
    """場所ごとに塗る絵。(on, 色, 粗さ, 灯りの濃さ)"""
    mt = p['mat']; on, pos, nor, ex = paint(p); X, Y, Z = pos.T; r = np.full(len(pos), .90); g = np.zeros(len(pos)); sh = ao(pos, nor); up_ = np.clip(.5+.5*nor[:, 2], 0, 1); n = p['key']; one = lambda c: np.tile(A(c, float), (len(pos), 1)); cl = _cl(pos, 1., 1.); cl2 = _cl(pos+31, 1., 2.7)
    def rust(col, a): a = np.clip(a, 0, 1)[:, None]; return col*(1-a)+RUST*(1+.35*cl2)[:, None]*a
    if mt == 'kuro':
        col = one((41, 43, 44))*(.84+.28*up_)[:, None]*(1+.10*cl)[:, None]; lo = 0
        if n == 'sleeve': lo = ss(ex[:, 1], .55, 1.)
        if n == 'sleeve_R': lo = ss(ex[:, 1], .5, 1.)*.8
        if n == 'torso_h_back': lo = .35*np.clip(np.exp(-((np.abs(X)-60)/26)**2)*ss(Z, 690, 730), 0, 1)
        col = rust(col, lo*(.50+.75*cl+.35*cl2))
        if n == 'torso_h_back': col *= (1-.35*np.exp(-(X/.9)**2)*(Z < 715))[:, None]      # 背中の縫い目
    elif mt == 'suso':
        v = ex[:, 1]; u = ex[:, 0]; col = one((44, 46, 47))*(.86+.24*up_)[:, None]*(1+.10*cl)[:, None]; col = rust(col, ss(v, .55, 1.)*(.42+.75*cl+.4*cl2)); q = np.minimum(np.minimum(u, 1-u)*70, (1-v)*330); col = col*(1+.30*np.exp(-((q-2.2)/1.2)**2))[:, None]; em = np.exp(-(((u-.36-.25*np.sin(ord(n[4])*1.3+(n[5] == 'L')))/.045)**2+((v-.84+.05*np.sin(ord(n[4])*2.1))/.040)**2))*np.clip(.55+1.1*cl2, 0, 1.3); ed = np.exp(-((q-.6)/1.1)**2)*ss(v, .86, 1.)*np.clip(cl2*2.2-.25, 0, 1); em = np.clip(em+ed, 0, 1); col = col*(1-em[:, None])+(A([24, 74, 190.])+(A([90, 186, 255.])-A([24, 74, 190.]))*np.clip(em*1.5-.4, 0, 1)[:, None])*em[:, None]; g = em; sh = np.maximum(sh, em)      # 焼け穴の熾火
    elif mt == 'hakama': col = one((46, 48, 49))*(.86+.24*up_)[:, None]*(1+.10*cl)[:, None]; col = rust(col, ss(Z, 330, 225)*(.40+.7*cl+.4*cl2))
    elif mt == 'kinari':
        if n in ('torso_front', 'mae', 'eri_L', 'eri_R'):
            q = pos.copy()
            if n == 'mae': col = from_sheet(q)
            else: q[:, 2] = np.minimum(q[:, 2], 733); q[:, 0] = np.where(n != 'mae', np.clip(q[:, 0], -66, 56), q[:, 0]); col = from_sheet(q)
            col = col*np.where(col.mean(1) > 110, 1.0, .92)[:, None]; sh = np.clip(sh, .62, 1.03)
            if n[:3] == 'eri': u = ex[:, 0]; col = col*(1-.22*np.exp(-(np.minimum(u, 1-u)/.05)**2))[:, None]
        else: v = ex[:, 1]; col = one((168, 186, 196))*(.86+.18*up_)[:, None]*(1+.07*cl)[:, None]; a = np.clip(ss(v, .25, 1.)*(.30+.55*cl+.35*cl2), 0, .8)[:, None]; col = col*(1-a)+A([92, 118, 140.])*a; ink = np.clip((_cl(pos*[1.6, 1.6, .6]+7, 1., 1.5)-.52)*7, 0, 1)*.8; col = col*(1-ink[:, None])+A([40, 42, 44.])*ink[:, None]
    elif mt == 'hai': col = one((66, 69, 71))*(.85+.3*up_)[:, None]
    elif mt == 'enji': col = one((50, 42, 108))*(.82+.3*up_)[:, None]*(1+.10*cl2)[:, None]; u = ex[:, 0]; col = col*(1-.25*np.exp(-(np.minimum(u, 1-u)/.05)**2))[:, None]
    elif mt == 'kage':
        c_, h_ = veins(pos); li = np.clip(nor @ M.nz(A([-.5, -.6, .6])), 0, 1)**3; col = one((25, 25, 27))*(.85+.35*up_)[:, None]*(1+.16*cl2)[:, None]+A([26, 27, 30.])*li[:, None]; col = col+A([8, 40, 96.])*h_[:, None]*.75; col = col*(1-c_[:, None])+(A([40, 128, 246.])+(A([150, 224, 255.])-A([40, 128, 246.]))*np.clip(c_*1.6-.6, 0, 1)[:, None])*c_[:, None]; g = np.clip(c_+.35*h_, 0, 1); r = .58-.1*li; sh = np.maximum(np.clip(sh, .75, 1), g)
    elif mt == 'dark': col = one((35, 38, 41))*(.85+.3*up_)[:, None]*(1+.10*cl2)[:, None]; col = rust(col, .22+.4*cl)
    elif mt == 'tabi': col = one((36, 38, 41)); d_ = np.c_[np.abs(X), pos[:, 1:]]-NS.FO; q_ = d_ @ NS.FD; t_ = d_ @ NS.FT; du = np.clip((40-Z)/40, 0, 1); mud = np.clip(du*.22+.12*np.clip((q_-95)/40, 0, 1)+.2*cl, 0, .5); col = col+(A([58, 74, 88])-col)*mud[:, None]*.7; col *= (1-.6*np.exp(-((t_+7+.05*(q_-110))/1.5)**2)*(q_ > 104)-.28*np.exp(-((t_-1.5)/.7)**2)*(q_ > 62)*(q_ < 104))[:, None]
    else: raise KeyError(mt)
    return on, col*sh[:, None], r, g
CLOTH = dict(torso_front=2., torso_h_back=2., hakama=2.)
def ridges(h, w, L):
    """縦に走るひだ。L: (横の位置, 太さ, 高さ, はじまり, おわり)"""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); u, v = xx/w+.012*noise(h, w, 50, 110), yy/h; H = np.zeros((h, w), np.float32)
    for u0, wd, a, v0, v1 in L: d = u-u0-.035*np.sin(v*3.3+u0*21)*v; W_ = wd*(.6+.6*v); H += a*np.clip((v-v0)/.12, 0, 1)*np.clip((v1-v)/.15, 0, 1)*(np.exp(-(d/np.where(d > 0, W_*1.25, W_*.5))**2)-.6*np.exp(-((d+W_)/(W_*.5))**2))
    return H
def folds(p, h, w):
    n = p['key']; r_ = np.random.default_rng(sum(map(ord, n)))
    if n.startswith('suso'): return ridges(h, w, [(x+r_.uniform(-.03, .03), r_.uniform(.05, .08), r_.uniform(3, 5.5), -.2, 1.3) for x in (.12, .30, .50, .70, .88)])
    if n == 'mae': return ridges(h, w, [(x, .035, 3., -.2, 1.3) for x in (.16, .38, .57, .79)])*.8
    if n.startswith(('sleeve', 'rag')):
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); u, v = xx/w, yy/h; H = ridges(h, w, [(x+r_.uniform(-.03, .03), r_.uniform(.022, .04), r_.uniform(3, 5.5), r_.uniform(.0, .4), 1.3) for x in np.linspace(.05, .95, 9)]); return H+3.6*np.sin((v*4.2+.55*np.sin(u*2*np.pi+1))*2*np.pi)*np.exp(-((v-.42)/.24)**2)*np.clip(noise(h, w, 34, 30)*.5+.6, 0, 1)
    if n == 'obi': return 3.2*np.sin((np.mgrid[0:h, 0:w][0]/h*4+.3*noise(h, w, 90, 40))*2*np.pi)
    if n == 'torso_h': return ridges(h, w, [(.3, .10, 4, .3, 1.2), (.62, .12, 4.5, -.2, .9), (.86, .08, 3.5, .1, 1.2)])
    if n.startswith('kyahan') or n.startswith('tekko'): return 3.0*(((np.mgrid[0:h, 0:w][0]/h*(8.4 if n[0] == 'k' else 6.2)+np.mgrid[0:h, 0:w][1]/w) % 1)-.5)
    return None
'''
fab=cut('def crease(h, w, a)','SOLID = (').replace("if k in CLOTH: _, pos, _, ex = paint(p); H[on] = FD.height(k, pos, ex); H = fill(H, on)","if k in FOLD: _, pos, _, ex = paint(p); H[on] = FD.height(FOLD[k], pos, ex)*(1 if k != 'torso_front' else .5); H = fill(H, on)")
fab=fab.replace("q += A([-2, 1, 6.])*(old*.8)[..., None]*(1-g)","q += A([-2, 1, 5.])*(old*.7)[..., None]*(1-g)")
loop='''SOLID = ('kuro', 'suso', 'hakama', 'kinari', 'hai', 'enji', 'kage', 'dark', 'tabi'); EM = {}
for tex in ('body', 'extra'):
    ps, at = out[tex]; C, R_, Hg, On, E_ = np.zeros((T, T, 3)), np.full((T, T), .85), np.zeros((T, T)), np.zeros((T, T), bool), np.zeros((T, T)); done = set()
    for p in ps:
        if p['key'] in done: continue
        done.add(p['key']); x, y, w, h = at[p['key']]; mt = p['mat']; sl = np.s_[y-2:y+h+2, x-2:x+w+2]; pad = lambda q: np.pad(q, ((2, 2), (2, 2))+((0, 0),)*(q.ndim-2), mode='edge'); em = np.zeros((h, w))
        if mt in SOLID:
            on, col, ro, gd = solid(p); im = np.zeros((h, w, 5)); im[on] = np.c_[col, ro, gd]; im = fill(im, on); r = im[..., 3]; em = im[..., 4]
            if mt == 'kage': c = im[..., :3]*(1+.05*noise(h, w, 1.)*(1-em))[..., None]; hg = .10*noise(h, w, 2.)-em*.8
            elif mt == 'kinari': H = folds(p, h, w); c, hf = fabric(p, on, im, H); k_ = .55 if p['key'] in ('torso_front', 'mae', 'eri_L', 'eri_R') else .85; c = im[..., :3]*(1-k_)+np.minimum(c, im[..., :3]*1.16+4)*k_; c *= (1+.03*weave(h, w))[..., None]; hg = hf
            else: c, hg = fabric(p, on, im, folds(p, h, w)); c = c*(1-em[..., None])+im[..., :3]*em[..., None]
        else: c, r, _, hg = tile(p['key'], mt, w, h, p); hg = np.zeros((h, w)) if hg is None else hg*.10; em = np.clip((np.asarray(c)[..., 2]-150)/90, 0, 1)*(np.asarray(c)[..., 2]-np.asarray(c)[..., 0] > 60) if mt in ('shoji', 'gkami') else em
        full = lambda q: np.broadcast_to(np.asarray(q, float), (h, w)); C[sl] = pad(np.clip(c, 0, 255)); R_[sl] = pad(full(r)); Hg[sl] = pad(full(hg)); On[sl] = True; E_[sl] = pad(full(em))
'''
end=cut("    C = fill(C, On); gx, gy","np.savez(f'{WORK}/shogatsu_parts.npz'").replace('shogatsu','uragoromo').replace("print(tex,","cv2.imwrite(t+'glow.png', (np.clip(E_, 0, 1)*255).astype(np.uint8)); print(tex,")
sv=s[s.index("np.savez(f'{WORK}/shogatsu_parts.npz'"):].replace('shogatsu','uragoromo').replace("cape_p=M.CAPE[0], cape_n=M.CAPE[1], ","**{f'sp_{n}': q[0] for n, q in M.SPN.items()}, **{f'sn_{n}': q[1] for n, q in M.SPN.items()}, ")
open('tools/uragoromo_make.py','w').write(head+simp+mid+lock+ura+tail1+pk+pk2+aopart+body+fab+loop+end+sv)
