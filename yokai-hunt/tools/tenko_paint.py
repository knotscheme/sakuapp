"""点呼の色。黒板・鐘・電灯は設計図から写し、頁・木・墨・白墨は計算で塗る。色は BGR"""
import cv2, numpy as np
from scipy import ndimage as ndi
from scipy.spatial import cKDTree
A = np.array


def grain(p, f, s=0): v = np.random.default_rng(300+s).random((40, 40, 40), np.float32); return ndi.map_coordinates(v, (p*f+[7.3, 3.1, 5.7]).T, order=1, mode='grid-wrap')


def paint(nm, pos, nor, col, wt, S, tri, heal, noise8):
    import tenko_shape as T
    X, Y, Z = pos.T; is_ = lambda *a: np.isin(nm, a); g_ = float(S['ground'])
    im = {k: S[k].astype(np.float32) for k in ('front', 'back')}; sm = lambda k, x, z: np.stack([ndi.map_coordinates(im[k][..., i], [g_-z, x], order=1, mode='nearest') for i in range(3)], 1)
    def wood(k, axis, q=(54, 68, 88), f=1.):      # 塗りのはげた、使い込んだ机の木
        p = pos[k]; u = p[:, 0]*.9+p[:, 1]*.7; s = np.sin(u*1.3+1.6*np.sin(p[:, 2]*.02+u*.05))*.5+np.sin(u*3.1+np.sin(p[:, 2]*.04)*1.4)*.3; a, b = grain(p, .05, 1), grain(p*[1, 1, .18], .5, 2); col[k] = A(q, float)*(.66+.10*s+.42*a+.36*b)[:, None]*f; hi = np.clip((grain(p, .16, 3)-.68)*6, 0, 1)[:, None]*.45; col[k] = col[k]*(1-hi)+A([96, 120, 146])*hi
    # 頁：一枚ずつの紙。薄い罫線と、よごれた縁
    if not T.PAGES: T.pages()
    pt, uv, pn = [np.concatenate([a[i] for a in T.PAGES]) for i in range(3)]; pid = np.repeat(np.arange(len(T.PAGES)), [len(a[0]) for a in T.PAGES]); g = np.random.default_rng(3); tone = g.uniform(.88, 1.06, len(T.PAGES)); warm = g.uniform(-1, 1, len(T.PAGES)); ruled = g.random(len(T.PAGES)) < .72
    k = np.flatnonzero(is_('Page')); d, i = cKDTree(pt).query(pos[k], k=24, workers=1); off = np.abs(((pos[k][:, None]-pt[i])*pn[i]).sum(2))+.12*d+9*(d > 7); b_ = off.argmin(1); j = pid[i[np.arange(len(k)), b_]]; w = (pid[i] == j[:, None])/(d+.4)**2; q = (uv[i]*w[..., None]).sum(1)/w.sum(1, keepdims=True); u, v = q.T; p = pos[k]
    ed = np.minimum(np.minimum(u, 1-u)*46, (1-v)*66)+(grain(p, .30, 4)-.5)*3.2; st = grain(p, .045, 5)*.55+grain(p, .13, 6)*.45; fine = grain(p, .7, 7)
    c = A([140, 175, 196.])*(tone[j]*(.90+.12*st+.07*fine))[:, None]*(1+warm[j][:, None]*A([-.05, 0, .035])); c = c*(1-.18*np.clip((st-.56)*5, 0, 1)[:, None]*A([1.15, 1., .8])); c *= (1-.46*np.exp(-(np.clip(ed, 0, 99)/1.5)**2)-.20*np.exp(-(np.clip(ed, 0, 99)/7.)**2))[:, None]
    n_ = 8; v0, v1 = g.uniform(.10, .30, len(T.PAGES))[j], g.uniform(.70, .92, len(T.PAGES))[j]; ln = np.exp(-((np.abs((v*n_) % 1-.5)/.17)**2))*np.clip((v-v0)*20, 0, 1)*np.clip((v1-v)*20, 0, 1)*np.clip((u-.13)*14, 0, 1)*np.clip((.87-u)*14, 0, 1)*ruled[j]; c *= (1-.17*ln)[:, None]      # 罫線（字は書かない）
    c *= (.50+.50*np.clip((v-.05)/.42, 0, 1))[:, None]*np.interp(p[:, 2], (200, 330, 800), (.74, .94, 1.))[:, None]; rr = np.stack([p[:, 0], p[:, 1]], 1); inn = (nor[k, :2]*rr).sum(1) < -2; c[inn] *= .55; col[k] = c
    # 外套の地：日に焼けた布と紙。裾へ向けて墨に染まる
    k = is_('Coat'); p = pos[k]; st = grain(p*[1, 1, .3], .09, 9)*.6+grain(p, .22, 10)*.4; c = A([104, 134, 154.])*(.62+.62*st)[:, None]; inn = (nor[k, :2]*p[:, :2]).sum(1) < 0; dk = np.clip((190-p[:, 2]+70*(grain(p, .05, 11)-.5))/130, 0, 1)*.55; c *= (1-dk)[:, None]; c[inn] = A([34, 38, 44])*(.7+.5*st[inn])[:, None]; col[k] = c
    # 墨：黒い毛筆の流れ。青みのある照り
    k = is_('Sumi', 'Kubi', 'Kemu', 'InkL', 'InkR'); p = pos[k]; th = np.arctan2(p[:, 0], -p[:, 1]); s = .5+.5*np.sin(th*17+np.sin(p[:, 2]*.03)*4+5*grain(p, .06, 21)); col[k] = A([30, 27, 27])*(.55+.55*s+.5*grain(p, .1, 12))[:, None]; k = is_('Kemu') & (Z < 130); e = np.clip((130-Z[k])/130, 0, 1)[:, None]; col[k] = col[k]*(1-.5*e)+A([92, 88, 86])*.5*e
    # 黒板：後ろの設計図を、四隅を合わせて写す
    k = is_('Board'); R = A([[np.cos(T.ROLL), 0, -np.sin(T.ROLL)], [0, 1, 0], [np.sin(T.ROLL), 0, np.cos(T.ROLL)]]); q = (pos[k]-T.ITA)@R; H = cv2.getPerspectiveTransform(A([(196, 72), (-196, 72), (-196, -72), (196, -72)], np.float32), A([(118, 847), (493, 815), (484, 688), (105, 711)], np.float32)); r = np.c_[q[:, 0], q[:, 2], np.ones(len(q))]@H.T; r = r[:, :2]/r[:, 2:]; col[k] = sm('back', r[:, 0], r[:, 1])
    lum = col[k].mean(1); gr = A([72, 84, 55.]); dust = np.clip((grain(pos[k]*[.35, 1, 1], .05, 13)-.45)*2.2, 0, 1)[:, None]; col[k] = col[k]*.8+gr*.2*(lum/70)[:, None]; col[k] += dust*10
    wood(is_('Waku'), 0, (48, 64, 86)); wood(is_('WoodL', 'WoodR'), 2); wood(is_('Sashi'), 2, (52, 80, 118))
    k = is_('ChalkL', 'ChalkR', 'Hakuboku'); p = pos[k]; col[k] = A([196, 202, 204])*(.74+.22*grain(p, .3, 14)+.12*grain(p, .9, 15))[:, None]; f = np.clip((grain(p, .12, 16)-.6)*5, 0, 1)[:, None]*.45; col[k] = col[k]*(1-f)+A([104, 104, 104])*f
    k = is_('Hakuboku') & (np.abs(((pos-T.ITA)@R)[:, 0]+140) < 14); col[k] = A([58, 62, 70])
    # 鐘・縄・電灯・管
    k = is_('Bell'); q = pos[k]-T.BELL; col[k] = sm('front', 383+q[:, 0]*.93, np.interp(q[:, 2], (-43, -30, 50), (629, 636, 690))); inn = (nor[k, :2]*q[:, :2]).sum(1) < -.05; col[np.flatnonzero(k)[inn]] = A([22, 38, 52]); k = is_('Zetsu'); col[k] = A([52, 88, 118])*(.7+.5*grain(pos[k], .2, 17))[:, None]
    k = is_('Rope'); p = pos[k]; t = tri('tex_ito', 2.4, k).mean(1); col[k] = A([62, 84, 102])*(np.clip(t/t.mean(), .5, 1.5)**.6*(.74+.40*np.sin((np.abs(p[:, 0])*1.1+p[:, 1]*.6+p[:, 2]*1.1)*.62)))[:, None]
    k = is_('Globe'); q = pos[k]-T.GL; r = np.linalg.norm(q[:, [0, 2]], axis=1); col[k] = sm('front', 383+q[:, 0]*.93, 909+q[:, 2]*.93); 
    k = is_('Kuda'); p = pos[k]; col[k] = A([54, 62, 80])*(.55+.5*grain(p, .07, 18)+.45*grain(p, .3, 19))[:, None]; f = np.clip((grain(p, .10, 20)-.60)*5, 0, 1)[:, None]*.5; col[k] = col[k]*(1-f)+A([48, 78, 116])*f
