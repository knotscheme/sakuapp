"""陽子の着せ替えの土台：$WORK/yoko_final.npz（制服の陽子）から、顔・髪・手・首だけを残し、服の部品を差し替える。
衣装ごとの形と色は yoko_fuku_<名>.py（build(F) が部品を足し、paint(p, V, N, U) が色を返す）。
WORK=… python tools/yoko_fuku.py 名 → $WORK/yoko_<名>.npz、art/tex/yoko_<名>_{color,normal,rough}.*。顔と髪の絵は、制服の陽子の物をそのまま使う"""
import os, sys, importlib; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, cv2, yoko_sk as Y; Y.shiage()
import yoko_shape as M
from sculpt import raster
from scipy import ndimage as ndi
A = np.array; ss = M.ss; nz = M.nz; WORK = os.environ['WORK']; ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); T = 2048; K = Y.K
_s = open(f'{ROOT}/tools/yoko_make.py').read(); exec(_s[_s.index('def crease('):_s.index('# ── 部品を集める')])      # 面の向き・絵の詰め方は同じ物
rng = np.random.default_rng(5)
def noise(h, w, a, b=None): q = cv2.GaussianBlur(rng.normal(0, 1, (h, w)).astype(np.float32), (0, 0), a, sigmaY=b or a); return (q-q.mean())/q.std()
J = {k: A(Y.P[k], float) for k in Y.P}; UD, UW = nz(J['Forearm']-J['UpperArm']), nz(J['Hand']-J['Forearm'])
def ude(t):
    """腕の芯。t: 0=肩, 1=手首"""
    a, b, c = J['UpperArm'], J['Forearm'], J['Hand']; l1, l2 = np.linalg.norm(b-a), np.linalg.norm(c-b); d = np.asarray(t, float)[..., None]*(l1+l2); return np.where(d < l1, a+UD*d, b+UW*(d-l1))
class Fuku:
    HOKA = ('hand_L', 'hand_R', 'mune')
    def __init__(s): s.k = np.load(WORK+'/yoko_final.npz'); s.nm = [str(x) for x in s.k['names']]; s.P = []
    def moto(s, n):      # 制服の部品を写す（点・面）
        k, i = s.k, s.nm.index(n); f = k['F'][k['fpart'] == i]; u, iv = np.unique(f, return_inverse=True); return k['V'][u].astype(float), iv.reshape(-1, 3)
    def put(s, name, G, mat, wh, face=None, keep=None, w='torso', mir=False, key=None):
        M.PARTS.clear(); p = M.put(name, A(G, float), mat, wh, face=face, keep=keep, w=w); s.P.append(p); p['key'] = key or name
        if mir: s.mirror(p)
        return p
    def raw(s, name, V, F, U, mat, wh, w='torso', mir=False):
        p = dict(name=name, V=A(V, float), F=A(F), UV=A(U, float), mat=mat, tex='body', wh=wh, w=w, key=name); s.P.append(p)
        if mir: s.mirror(p)
        return p
    def mirror(s, p): n = p['name']; assert n[-2:] == '_L'; s.P.append({**p, 'name': n[:-2]+'_R', 'V': p['V']*[-1, 1, 1], 'F': p['F'][:, ::-1], 'UV': p['UV'].copy()})
    def tube(s, name, P, r, mat, n=8, wh=(24, 120), w='torso', mir=False, ell=None, up=(0, 1., 0), sp=0, cap=True):
        P = M.spline(P, sp) if sp else A(P, float); r = np.broadcast_to(np.asarray(r, float), len(P)) if np.ndim(r) == 0 or len(r) == len(P) else np.interp(np.linspace(0, 1, len(P)), np.linspace(0, 1, len(r)), r)
        if cap: P = np.r_[P[:1], P, P[-1:]]; P[0] -= nz(P[2]-P[1])*.01; P[-1] += nz(P[-2]-P[-3])*.01; r = np.r_[.02, r, .02]
        return s.put(name, M.tube(P, r, n, ell, up), mat, wh, w=w, mir=mir)
def main(n):
    m = importlib.import_module('yoko_fuku_'+n); f = Fuku(); m.build(f); P = f.P
    for p in P: q = p['V'][p['F']]; ok = np.linalg.norm(np.cross(q[:, 1]-q[:, 0], q[:, 2]-q[:, 0]), axis=1) > 1e-6; p['F'] = p['F'][ok]; p['N'] = p['N'] if 'N' in p else crease(p['V'], p['F'], p.get('ori', 60))
    at, sc = pack(P); C = np.full((T, T, 3), (70, 72, 74), np.float32); H = np.zeros((T, T), np.float32); R = np.full((T, T), .9, np.float32); done = set(); full = np.zeros((T, T), bool)
    for p in P:
        x, y, w, h = at[p['key']]; p['px'] = np.c_[x+.5+p['UV'][:, 0]*(w-1), y+.5+p['UV'][:, 1]*(h-1)]
        if p['key'] in done: continue
        done.add(p['key']); px = np.c_[.5+p['UV'][:, 0]*(w-1), .5+p['UV'][:, 1]*(h-1)]-.5; _, a, fi = raster(px.astype(float), np.zeros(len(px)), p['F'].astype(np.int32), np.c_[p['V'], p['N'], p['UV']].astype(float), w, h); on = fi >= 0; a = a[on]
        c, hh, r = m.paint(p, a[:, :3], nz(a[:, 3:6]), a[:, 6:8], (h, w), on, noise); q = np.zeros((h, w, 3), np.float32); q[on] = c; g = np.zeros((h, w), np.float32); g[on] = hh; ix = tuple(ndi.distance_transform_edt(~on, return_distances=False, return_indices=True)); q, g = q[ix], g[ix]
        sl = np.s_[y-3:y+h+3, x-3:x+w+3]; C[sl] = np.pad(q, ((3, 3), (3, 3), (0, 0)), mode='edge'); H[sl] = np.pad(g, 3, mode='edge'); R[sl] = r
    gx, gy = cv2.Sobel(H, cv2.CV_32F, 1, 0, ksize=3)/8, cv2.Sobel(H, cv2.CV_32F, 0, 1, ksize=3)/8; Nn = nz(np.dstack([-gx, gy, np.ones_like(gx)])); O = f'{ROOT}/art/tex/yoko_{n}_'
    cv2.imwrite(O+'color.jpg', C.clip(0, 255).astype(np.uint8), [1, 95]); cv2.imwrite(O+'normal.png', ((Nn[..., ::-1]*.5+.5)*255).astype(np.uint8)); cv2.imwrite(O+'rough.png', (R*255).astype(np.uint8))
    k = f.k; nm = f.nm; keep = [i for i, a in enumerate(nm) if str(k['tex'][i]) != 'body' and a not in m.__dict__.get('SUTERU', ())]; vm = np.isin(k['part'], keep); fm = np.isin(k['fpart'], keep); re = np.cumsum(vm)-1; rp = {i: j for j, i in enumerate(keep)}; V0 = k['V'][vm].astype(float); pt = A([rp[i] for i in k['part'][vm]])
    if hasattr(m, 'kao'): V0 = m.kao(V0, A(nm)[k['part'][vm]])
    off = np.cumsum([len(V0)]+[len(p['V']) for p in P]); cat = lambda a, z: np.concatenate([a]+z); b = len(keep)
    np.savez(f'{WORK}/yoko_{n}.npz', V=cat(V0, [p['V'] for p in P]), F=cat(re[k['F'][fm]], [p['F']+o for p, o in zip(P, off)]).astype(np.int32), N=cat(k['N'][vm], [p['N'] for p in P]), uv=cat(k['uv'][vm], [p['px']/T for p in P]), part=cat(pt, [np.full(len(p['V']), b+i) for i, p in enumerate(P)]), fpart=cat(A([rp[i] for i in k['fpart'][fm]]), [np.full(len(p['F']), b+i) for i, p in enumerate(P)]), hang=cat(k['hang'][vm], [np.full((len(p['V']), 3), -1.) for p in P]), bi=cat(k['bi'][vm], [np.zeros(len(p['V']), int) for p in P]), names=A([nm[i] for i in keep]+[p['name'] for p in P]), w=A([str(k['w'][i]) for i in keep]+[p['w'] for p in P]), tex=A([str(k['tex'][i]) for i in keep]+['body']*len(P)), mat=A([str(k['mat'][i]) for i in keep]+[p['mat'] for p in P]))
    print(n, '服の面', sum(len(p['F']) for p in P), '全部', int(fm.sum())+sum(len(p['F']) for p in P), '絵の倍率', round(sc, 2))
def scene(n):
    import yoko_view as VW; s = VW.Scene(f'{WORK}/yoko_{n}.npz'); s.im['body'] = np.dstack([cv2.imread(f'{ROOT}/art/tex/yoko_{n}_color.jpg').astype(np.float32), np.full((T, T), 255, np.float32)]); s.nm['body'] = cv2.imread(f'{ROOT}/art/tex/yoko_{n}_normal.png').astype(np.float32)[..., ::-1]/127.5-1; return s
def orosu(s, do=13., hiji=3.):
    """見比べ用に、腕を設計図と同じく下ろす（立体そのものは変えない）"""
    import body_base as B, yoko_rig as R; N = B.NAMES; nm = A(s.names)[_ten(s)]; W = R.upper(s.V); m = A([a.split('_')[0] in ('sleeve', 'sodeura', 'juban', 'sodefusa0', 'sodefusa1', 'sodewa', 'torso', 'seura', 'hand') or a[:3] in ('eri', 'han', 'ura', 'uch') and a[:4] != 'hana' for a in nm]); d = A([a in ('torso', 'seura') for a in nm]); W[d] = R.upper(s.V[d], True); e = A([a[:3] in ('eri', 'han', 'ura', 'uch') and a[:4] != 'hana' for a in nm]); W[e] = R.upper(s.V[e], eri=True)
    for q, sg in (('L', 1), ('R', -1)):
        ue = [i for i, n in enumerate(N) if n[-1] == q and n[:-1] in ('UTwA', 'UTwB', 'UpperArm', 'Elbow', 'Forearm', 'FTwA', 'FTwB', 'FTwist', 'Wrist', 'Hand')]; w = W[:, ue].sum(1)+.5*W[:, N.index('Sh'+q)]; w[[a == 'hand_'+q for a in nm]] = 1; w = w*m*(s.V[:, 0]*sg > 0); a = np.radians(do)*w*sg; o = A([75.8*sg, 9, 706.6]); c, z = np.cos(a), np.sin(a); P = s.V-o; s.V = np.c_[P[:, 0]*c+P[:, 2]*z, P[:, 1], P[:, 2]*c-P[:, 0]*z]+o; M_ = s.N; s.N = np.c_[M_[:, 0]*c+M_[:, 2]*z, M_[:, 1], M_[:, 2]*c-M_[:, 0]*z]
    return s
def _ten(s): p = np.zeros(len(s.V), int); p[s.F.ravel()] = np.repeat(s.fp, 3); return p
def miru(n, out, k=.95, w=400, h=880):
    """設計図と並べる：上が設計図、下が立体（前・横・後ろ）"""
    import yoko_view as VW; s = scene(n); C = (338, 676, 1022); o = [np.vstack([VW.ref(f'yoko_wear_{n}2.jpg', K, c, 719-450/K, k, w, h), s.shot(y, k, w, h, 450)]) for y, c in zip((0, 90, 180), C)]; o.append(np.vstack([s.shot(35, k, w, h, 450), s.shot(-40, k, w, h, 450)])); cv2.imwrite(out, np.hstack(o))
if __name__ == '__main__': main(sys.argv[1]) if len(sys.argv) < 3 else miru(sys.argv[1], sys.argv[2])
