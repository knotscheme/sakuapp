"""八章の妖怪の色。ch7_paint.py の CAM・OWN・tune・paint に足す"""
import os, cv2, numpy as np
from scipy import ndimage as ndi
from scipy.spatial import cKDTree
A = np.array; ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CAM8 = dict(akaname=(('front', 0, 388, 0, 1.), ('side', 67, 380, 0, 1.), ('side', 67, 380, 1, .8), ('back', 180, 335, 0, 1.)))
OWN8 = dict(akaname=('Eye', 'Rope', 'Brush', 'Wood', 'Barrel'))


def tune(n, k, deg, mir, nm, pos, nor, w, x, y):
    X, Y, Z = pos.T; zero = lambda c, v=0.: np.where(c, w*v, w); arm = np.isin(nm, ('ArmL', 'ArmR'))
    if n == 'akaname':
        if k == 'side':
            w = zero((nm == 'Skirt') & (Y > 60) & (Z > 260)); w = zero(nm == 'Tongue', .3); w = zero(np.isin(nm, ('Head', 'Lid')) & (np.abs(X) < 34), .02); w = zero((nm == 'Body') & (Z > 400), .25)
            w = zero((nm == 'ArmR') if not mir else (nm == 'ArmL')); w = zero(arm & (Z < 250) & (nor[:, 1] > -.2), .1)
        if k == 'front': w = zero((nm == 'Hood') & (nor[:, 1] > -.35)); w = zero(np.isin(nm, ('Head', 'Lid')), 3.)
        if k == 'back': w = zero(np.isin(nm, ('Head', 'Lid'))); w = zero((nm == 'Tongue') & (Z > 170)); w = zero((nm == 'Skirt') & (np.abs(X) > 62) & (Z > 270))
    return w, x, y


def paint(n, nm, pos, nor, col, wt, S, c):
    X, Y, Z = pos.T; is_ = lambda *a: np.isin(nm, a); lu = col.mean(1)
    def tri(f, s, k): t = cv2.imread(f'{ROOT}/art/raw/{f}.jpg').astype(np.float32); h, w = t.shape[:2]; p = pos[k]; b = np.abs(nor[k])**4; b /= b.sum(1, keepdims=True); return sum(t[(np.round(p[:, j]*s).astype(int) % h), (np.round(p[:, i]*s+37*a).astype(int) % w)]*b[:, a:a+1] for a, (i, j) in enumerate(((1, 2), (0, 2), (0, 1))))
    def heal(k, m, w=10, sym=False):
        if not k.sum() or m.sum() < 50: return
        gi = np.flatnonzero(m)[::3]; sc = A([1, 1, 1.]); f = (lambda p: np.c_[np.abs(p[:, 0]), p[:, 1:]]) if sym else (lambda p: p); _, ii = cKDTree(np.c_[f(pos[gi]), f(nor[gi])*w]).query(np.c_[f(pos[k]), f(nor[k])*w], k=6, workers=1); col[k] = np.median(col[gi][ii], 1); print('埋めた', int(k.sum()))
    def wood(k, q, u, v, f=1.):      # 木目：v に沿って走る筋
        s = np.sin(u*.9+1.6*np.sin(v*.018+u*.05)+np.sin(v*.05)*.5)*.5+np.sin(u*2.3+np.sin(v*.03)*1.2)*.3; d = .5+.5*np.sin(v*.021+np.floor(u/18)*2.3); st = np.clip(np.sin(u*.41+np.sin(v*.012)*2)-.86, 0, 1)*3; col[k] = A(q, float)*(.86+.17*s+.22*d-.45*st)[:, None]*f
    if n == 'akaname':
        cr = col.max(1)-col.min(1); gray = (cr < 10) & (lu > 150) | (cr < 15) & (lu > 88) & (Z < 130)      # 地の色を拾った所
        sk = is_('Body', 'ArmL', 'ArmR', 'Head', 'Lid'); warm = (col[:, 2] > col[:, 1]+14) & is_('Body') & ((Z > 330) | (Z > 262) & (Y > 0))      # 胴に写った板と縄
        bad = sk & ((wt < .05) | gray | warm | (is_('Body') & (Z > 300) & (lu < 34)) | (is_('Body') & (Z < 110) & (lu < 62))); heal(bad, sk & ~bad, 14, True)
        l_ = col.mean(1); q = sk & (l_ > 118); col[q] *= ((118+(l_[q]-118)*.25)/l_[q])[:, None]      # 白く光った所を、肌の色へ戻す
        h = is_('Hood'); inn = h & (((nor*(pos-A([0, -140, 760])))[:, :2].sum(1)) < 0) & ~((Z > 840) & (nor[:, 2] > .3)); bad = h & ((wt < .06) | (lu < 70) | (col[:, 1] > col[:, 2]+3)) & ~inn; heal(bad, h & ~bad & ~inn, 18); col[inn] = A([92, 108, 118])*(.45+.35*np.clip((Z[inn]-600)/300, 0, 1))[:, None]
        k = is_('Skirt'); inn = k & ((nor[:, 0]*X+nor[:, 1]*(Y-56)) < 0); b = k & ((wt < .06) | gray | (col[:, 1] > col[:, 2]+5) | (lu > 96) | (col[:, 2] > col[:, 0]+26)); heal(b, k & ~b, 10, True); col[inn] *= .5
        k = is_('Tongue'); b = k & ((wt < .06) | gray); heal(b, k & ~b); m = k & (Z > 100); col[m] = col[m]*.75+A([84, 84, 112])*.25
        k = is_('Barrel'); th = np.arctan2(X[k], -(Y[k]-2)); i_ = np.round(th/(2*np.pi/23)); wood(k, (68, 91, 113), X[k]*.75+Y[k]*.6+i_*7, Z[k]+i_*61, (.80+.30*np.abs(np.sin(i_*12.9)))[:, None]); j = np.flatnonzero(k); e = np.clip((Z[k]-400)/60, .7, 1); col[j] *= e[:, None]; r = (nor[k, 0]*X[k]+nor[k, 1]*(Y[k]-2)) < 0; col[j[r]] *= .5
        k = is_('Rope'); t = tri('tex_ito', 2.4, k).mean(1); col[k] = A([76, 99, 118])*(np.clip(t/t.mean(), .5, 1.5)**.6*(.78+.34*np.sin((X[k]+Y[k]*.8+Z[k]*1.2)*.75)))[:, None]
        k = is_('Tag') & ((wt < .12) | gray); wood(k, (92, 134, 168), X[k]+Y[k], Z[k]); k = is_('Wood'); wood(k, (58, 82, 106), X[k]*.6+Y[k]*1.2, Z[k]); k = is_('Brush'); col[k] = A([62, 94, 118])*(.72+.5*np.clip((X[k]-172)/40, 0, 1)+.18*np.sin(Y[k]*2.1+Z[k]*1.7))[:, None]
        k = is_('Eye'); p = pos[k]; r = np.hypot(np.abs(p[:, 0])-42, p[:, 2]-781); q = np.where((r < 7.5)[:, None], A([16, 22, 30.]), A([118, 142, 150.])); col[k] = np.where(((r >= 7.5) & (r < 10))[:, None], A([34, 58, 74.]), q)*(1-.3*np.clip((p[:, 2]-784)/8, 0, 1))[:, None]
    return col
