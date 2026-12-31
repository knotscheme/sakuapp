"""陽子の身支度の姿絵。WORK=… python tools/yoko_kit.py 刀…（既定 mumei） → art/rbx/ui/hero_<刀>_yoko.png（FUKU=kitsune で着せ替え → hero_<刀>_kitsunebi.png）。向き・大きさ・構えは kit_shot.py（名無し）と同じ"""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import yoko_poze as PZ, yoko_view as VW, numpy as np, cv2, pickle
from rbx_glb import parts
A = np.array; ROOT = VW.ROOT; OFF = .066; SK = {'final': 'yoko', 'kitsune': 'kitsunebi'}[os.environ.get('FUKU', 'final')]; K = 905/1.70
n = PZ.Ningyo(); S, lp, v = pickle.load(open(os.environ['WORK']+'/yoko_ugoki.pkl', 'rb'))['guard']; _, q, (X, N) = [r for r in n.run(S, 0, 1, lp, v)][-1]; X = X-A([*q['hip'][:2], 0]); r = n.rig; Ow, Mw = r.G-A([*q['hip'][:2], 0]), np.stack([r.f, np.cross(r.d, r.f), r.d], 1); Os, Ms = r.saya(q); Os = Os-A([*q['hip'][:2], 0])
sc = n.sc; F0, fp0, ft0, uv0 = sc.F, sc.fp, sc.ft, sc.uv
for b in sys.argv[1:] or ['mumei']:
    tx = 'hero_weapon' if b == 'mumei' else 'sw_'+b; g = lambda s: cv2.resize(cv2.imread(f'{ROOT}/art/rbx/{tx}_{s}.png'), (2048, 2048)).astype(np.float32); c, m = g('color'), g('metal')/255; c = c*(1-m)+np.clip(c*1.45+34, 0, 255)*m; sc.im['kat'] = np.dstack([c, np.full(c.shape[:2], 255, np.float32)]); sc.nm['kat'] = sc.nm['body']
    P, Q, F, fp, ft, uv = X, N, F0, fp0, ft0.astype('U8'), uv0
    for nm, p, u, f in parts(f'{ROOT}/art/rbx/{"hero" if b == "mumei" else tx}.glb'):
        if b == 'mumei' and nm not in ('M_Weapon', 'M_Saya'): continue
        w = 'Saya' if nm in ('M_Saya',) or nm.startswith('Sheath') else 'Weapon'; p = A(p, float)*K; p[:, 2] += OFF*K if b != 'mumei' and w == 'Weapon' else 0; O, M = (Os, Ms) if w == 'Saya' else (Ow, Mw); f = A(f).astype(np.int64); p = p @ M.T+O
        _, i = np.unique(p.round(2), axis=0, return_inverse=True); i = i.ravel(); e = np.cross(p[f[:, 1]]-p[f[:, 0]], p[f[:, 2]]-p[f[:, 0]]); s = np.zeros((i.max()+1, 3)); [np.add.at(s, i[f[:, j]], e) for j in range(3)]; F = np.vstack([F, f+len(P)]); P = np.vstack([P, p]); Q = np.vstack([Q, VW.nz(s)[i]]); fp = np.r_[fp, np.full(len(f), fp0[0])]; ft = np.r_[ft, np.full(len(f), 'kat')]; uv = np.vstack([uv, np.clip(A(u), 0, 1)])
    sc.F, sc.fp, sc.ft, sc.uv = F, fp, ft, uv; a, z = [sc.shot(34, .71, 640, 720, 478, V=P, N=Q, bg=g_, aa=3).astype(np.float32) for g_ in (0, 255)]; al = np.clip(1-(z-a).mean(2)/255, 0, 1); c = a/np.maximum(al, 1e-3)[..., None]; c[al < .02] = (20, 24, 34)
    cv2.imwrite(f'{ROOT}/art/rbx/ui/hero_{b}_{SK}.png', np.dstack([np.clip(c, 0, 255), al*255]).astype(np.uint8)); print(b)
