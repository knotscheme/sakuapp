"""八章の妖怪の色。ch7_paint.py の CAM・OWN・tune・paint に足す"""
import os, cv2, numpy as np
from scipy import ndimage as ndi
from scipy.spatial import cKDTree
A = np.array; ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CAM8 = dict(akaname=(('front', 0, 388, 0, 1.), ('side', 67, 380, 0, 1.), ('side', 67, 380, 1, .8), ('back', 180, 335, 0, 1.)),
            bakedanuki=(('front', 0, 389, 0, 1.), ('side', 70, 282, 0, 1.), ('side', 70, 282, 1, .8), ('back', 180, 302, 0, 1.)), kama=(), ungaikyo=(('front', 0, 388, 0, 1.), ('side', 64, 317, 0, .9), ('side', 64, 317, 1, .7), ('back', 180, 297, 0, 1.)))
OWN8 = dict(akaname=('Eye', 'Rope', 'Brush', 'Wood', 'Barrel'), bakedanuki=('Eye', 'Rope', 'Cord', 'Fur', 'Whisk', 'ClawL', 'ClawR', 'NailL', 'NailR', 'StrapL', 'StrapR', 'Coin', 'Hoop', 'Pail'), kama=('Kama', 'WaL', 'WaR', 'Hat'), ungaikyo=('Glass', 'Hitomi', 'Lid', 'Rope', 'Nawa', 'Weed', 'Hire'))


def tune(n, k, deg, mir, nm, pos, nor, w, x, y):
    X, Y, Z = pos.T; zero = lambda c, v=0.: np.where(c, w*v, w); arm = np.isin(nm, ('ArmL', 'ArmR'))
    if n == 'akaname':
        if k == 'side':
            w = zero((nm == 'Skirt') & (Y > 60) & (Z > 260)); w = zero(nm == 'Tongue', .3); w = zero(np.isin(nm, ('Head', 'Lid')) & (np.abs(X) < 34), .02); w = zero((nm == 'Body') & (Z > 400), .25)
            w = zero((nm == 'ArmR') if not mir else (nm == 'ArmL')); w = zero(arm & (Z < 250) & (nor[:, 1] > -.2), .1)
        if k == 'front': w = zero((nm == 'Hood') & (nor[:, 1] > -.35)); w = zero(np.isin(nm, ('Head', 'Lid')), 3.)
        if k == 'back': w = zero(np.isin(nm, ('Head', 'Lid'))); w = zero((nm == 'Tongue') & (Z > 170)); w = zero((nm == 'Skirt') & (np.abs(X) > 62) & (Z > 270))
    if n == 'bakedanuki':
        hit = lambda ps: np.any([_in(p, x, y, k) for p in ps], 0)
        soft = np.isin(nm, ('Body', 'Coat', 'Tail', 'FootL', 'FootR'))
        if k == 'front': w = zero(np.isin(nm, ('Head', 'Lid', 'Nose')), 3.); w = zero(nm == 'Tail'); w = zero(soft & hit(('f_oke', 'f_zeni', 'f_nawa'))); w = zero(arm & hit(('f_oke',))); w = zero((nm == 'Body') & (Z > 640) & hit(('f_himo',))); w = zero((nm == 'Coat') & (np.abs(X) < 112) & (Y > -40))
        if k == 'side':
            w = zero(soft & hit(('s_oke', 's_zeni', 's_nawa', 's_te'))); w = zero((nm == 'ArmR') if not mir else (nm == 'ArmL')); w = zero(np.isin(nm, ('Head', 'Lid', 'Nose')) & (np.abs(X) < 30), .1); w = zero(np.isin(nm, ('GetaL', 'FootL')) & bool(mir) | np.isin(nm, ('GetaR', 'FootR')) & (not mir)); w = zero((nm == 'Body') & (Z < 300) & hit(('s_suso',))); w = zero((nm == 'Coat') & (np.abs(X) < 60))
        if k == 'back': w = zero(soft & hit(('b_oke', 'b_nawa'))); w = zero(np.isin(nm, ('Head', 'Lid', 'Nose')) & (Z > 742)); w = zero((nm == 'Body') & (Z > 268)); w = zero((nm == 'Body') & (np.abs(X) < 76)); w = zero((nm == 'Coat') & (Z < 300) & (np.abs(X) < 70))
    if n == 'ungaikyo':
        fr = np.isin(nm, ('Frame', 'Ita'))
        if k == 'side': w = zero((nm == 'SodeR') if not mir else (nm == 'SodeL')); w = zero(fr & (np.abs(nor[:, 1]) > .5), .02); w = zero(nm == 'Ita'); w = zero(np.isin(nm, ('Robe', 'Cape')) & (np.abs(nor[:, 1]) > .8), .15)
        if k == 'front': w = zero(nm == 'Cape'); w = zero((nm == 'Robe') & (Z > 448)); w = zero(np.isin(nm, ('SodeL', 'SodeR')) & (np.hypot(X, Z-688) < 228)); w = zero((nm == 'Frame') & (Z < 560) & (np.hypot(X, Z-688) > 236))
        if k == 'back': w = zero(fr & (Z < 725) & (np.abs(X) < 150)); w = zero((nm == 'Robe') & (Z > 440))
    return w, x, y


# 化け狸の絵で、手前の物が重なっている所（元の絵の画素）
KAKU = dict(f_oke=((250, 330), (278, 312), (312, 333), (320, 345), (326, 410), (270, 421), (253, 360)), f_zeni=((236, 325), (256, 325), (257, 426), (236, 426)), f_nawa=((106, 312), (150, 331), (176, 336), (214, 335), (245, 330), (282, 314), (284, 333), (247, 350), (224, 350), (230, 402), (208, 402), (204, 356), (186, 362), (180, 402), (150, 402), (166, 351), (108, 340)), f_himo=((186, 190), (206, 190), (210, 235), (184, 235)),
            s_oke=((528, 335), (582, 316), (600, 338), (608, 410), (545, 422), (530, 380)), s_zeni=((463, 326), (485, 326), (485, 425), (463, 425)), s_nawa=((402, 322), (420, 318), (500, 320), (602, 304), (602, 332), (500, 348), (452, 354), (458, 402), (402, 402)), s_te=((503, 296), (580, 296), (582, 320), (542, 340), (537, 387), (515, 400), (488, 388), (486, 340)), s_suso=((424, 340), (484, 340), (484, 404), (424, 420)),
            b_oke=((696, 330), (755, 306), (774, 310), (777, 352), (767, 417), (696, 407)), b_nawa=((742, 310), (916, 310), (918, 328), (742, 328)))


def _in(p, x, y, k):
    q = (A(KAKU[p], float)-A([dict(front=0, side=366, back=680)[k], 0]))*2; m = np.zeros((1160, 760), np.uint8); cv2.fillPoly(m, [np.round(q).astype(np.int32)], 1); m = cv2.dilate(m, np.ones((7, 7), np.uint8)); i, j = np.round(y).astype(int), np.round(x).astype(int); ok = (i >= 0) & (i < 1160) & (j >= 0) & (j < 760); o = np.zeros(len(x), bool); o[ok] = m[i[ok], j[ok]] > 0; return o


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
    if n == 'bakedanuki':
        from ch8_shape import ropes8, BK_HAT; cr = col.max(1)-col.min(1); gray = (cr < 16) & (lu > 96) & ~is_('Hat', 'Head', 'Coat', 'Body') | is_('Body') & (cr < 16) & (lu > 96) & ((Z < 320) | (np.abs(X) > 96)) | is_('Coat') & (cr < 15) & (lu > 72) & (Z > 610) & (np.abs(X) < 135) & (Y < 70) | is_('Coat') & (cr < 15) & (lu > 60) & (wt < .25) | is_('Coat') & (Z > 600) & (np.abs(X) < 126) & (Y < 45) & (lu > 66) | is_('ArmL', 'ArmR') & ((Z > 420) | (cr < 15) & (lu > 60)) | (cr < 14) & (lu > 150) | is_('Tail') & (cr < 22) & (lu > 84); blue = col[:, 0] > col[:, 2]+4
        for q in (('Body', 'FootL', 'FootR'), ('ArmL', 'ArmR'), ('Head', 'Lid', 'Nose'), ('Tail',)): k = is_(*q); bad = k & ((wt < .03) | gray | blue & (lu > 26)); heal(bad, k & ~bad, 14, True)
        k = is_('Coat'); a_ = np.abs(X); sl = (a_ > 176+np.clip(430-Z, 0, 60)*.5) & (Z < 620); cx = np.where(sl, np.sign(X)*(196+(540-Z)*.38), 0); cy = np.where(sl, 0., np.interp(Z, (222, 320, 460, 600, 700), (28, 16, 5, 27, 40))); inn = k & (nor[:, 0]*(X-cx)+nor[:, 1]*(Y-cy) < 0); bad = k & ~inn & ((wt < .03) | gray | (col[:, 2] > col[:, 0]+16) & (Z < 470) | (lu < 14)); heal(bad, k & ~bad & ~inn, 14, True); col[inn] = A([44, 34, 28])*(.8+.2*np.sin(Z[inn]*.9))[:, None]
        # 笠：絵が当たらない裏は、煤けた鉄
        k = is_('Hat'); v = nor[k]@A([0, .2, 1.]); q = pos[k]-BK_HAT[0]; und = (nor[k]*(q+A([0, 0, 60.]))).sum(1) < 0; j = np.flatnonzero(k); bad = np.zeros(len(col), bool); bad[j[~und & (wt[k] < .004)]] = 1; good = np.zeros(len(col), bool); good[j[~und & (wt[k] >= .004)]] = 1; good &= ~gray; rim = np.zeros(len(col), bool); rim[j[~und & (np.linalg.norm(q[:, :2], axis=1) > 194)]] = 1; heal(bad | rim | (k & gray), good & ~rim, 6); r = np.linalg.norm(q[:, :2], axis=1); col[j[und]] = (A([40, 44, 50])*(.55+.45*np.clip(r[und]/218, 0, 1))[:, None]*(.85+.3*tri('tex_kara', 1.7, k)[und].mean(1)/110)[:, None])
        k = is_('Hat'); col[k] *= .82
        k = is_('ArmL', 'ArmR') & (Z > 400); col[k] *= (.86+.20*np.sin(np.arctan2(Y[k], np.abs(X[k])-200)*15+np.sin(Z[k]*.06)*2.2)*np.sin(Z[k]*.10+X[k]*.2))[:, None]
        # 毛の房：いちばん近い地の色に、一房ごとの濃淡
        k = is_('Fur'); g_ = np.flatnonzero(is_('Body', 'ArmL', 'ArmR', 'Head', 'Tail'))[::4]; ii = cKDTree(pos[g_]).query(pos[k], k=5, workers=1)[1]; j = np.flatnonzero(k); c_ = np.median(col[g_][ii], 1); st_ = np.sin(X[j]*1.9+Y[j]*1.3+np.sin(Z[j]*.11)*2)*.10; col[j] = c_*(1.02+st_)[:, None]
        # 縄：芯の道筋から、撚りの溝を計算する
        k = is_('Rope'); p = pos[k]; best = np.full(len(p), 1e9); sh = np.ones(len(p))
        for P, r_ in ropes8():
            q = np.concatenate([np.linspace(a, b, 8, endpoint=False) for a, b in zip(P[:-1], P[1:])]); T = np.gradient(q, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]; d, i = cKDTree(q).query(p); a = np.cross(T, [.03, .05, 1.]); a /= np.linalg.norm(a, axis=1)[:, None]; b = np.cross(T, a); f = np.arctan2(((p-q[i])*b[i]).sum(1), ((p-q[i])*a[i]).sum(1)); s_ = L[i]+((p-q[i])*T[i]).sum(1); w = np.abs(np.sin((3*f-2*np.pi*s_/21)/2)); m = d/r_ < best; best[m] = (d/r_)[m]; sh[m] = (.34+.72*w**.55+.06*np.sin(s_*1.7+f*9))[m]
        tas = (p[:, 2] < 303); sh[tas] = (.72+.3*np.sin(p[tas, 0]*2.3+p[tas, 1]*1.7)); col[k] = A([84, 122, 152])*sh[:, None]; col[is_('Cord')] = A([66, 92, 112])*(.8+.25*np.sin((X+Z+Y)[is_('Cord')]*1.1))[:, None]
        k = is_('StrapL', 'StrapR'); col[k] = A([44, 54, 66])*(.85+.2*np.sin((X+Y)[k]*1.3))[:, None]; k = is_('ClawL', 'ClawR', 'NailL', 'NailR'); col[k] = A([92, 108, 120])*(.75+.35*np.clip(nor[k, 2]+.4, 0, 1))[:, None]; col[is_('Whisk')] = A([104, 112, 118])
        k = is_('Coin'); q = pos[k]; zc = A([328, 283, 238.])[np.abs(q[:, 2:]-A([328, 283, 238.])).argmin(1)]; ce = np.c_[np.full(len(q), 106.), -152-(330-zc)*.02, zc]; r = np.linalg.norm(q-ce, axis=1); ang = np.arctan2(q[:, 2]-zc, q[:, 0]-106); mj = (r > 10.5) & (r < 15.5) & (np.abs(np.sin(2*ang)) < .5) & (np.sin(q[:, 2]*2.2)*np.sin(q[:, 0]*2.6) > -.1); col[k] = A([58, 116, 138])*(.82+.25*noise8(q*.13))[:, None]*np.where((r > 15.8) & (r < 17.4) | mj, .55, 1.)[:, None]
        # 手桶：板ごとの木目
        k = is_('Pail'); c0 = A([212., 82, 304]); q = pos[k]-c0; ax3 = A([-.20, -.16, .96]); ax3 /= np.linalg.norm(ax3); h = q@ax3; rad = q-h[:, None]*ax3; th = np.arctan2(rad[:, 0], -rad[:, 1]); i_ = np.floor((th+np.pi)/(2*np.pi/14)); ed = np.abs(((th+np.pi)/(2*np.pi/14)) % 1-.5); inn = ((nor[k]*rad).sum(1) < 0) & (h > -45) & (np.linalg.norm(rad, axis=1) < 53.5); wood(k, (70, 96, 132), th*50+i_*7, h+i_*61, (.80+.32*np.abs(np.sin(i_*12.9)))[:, None]); j = np.flatnonzero(k); col[j] *= (1-.55*np.clip((ed-.44)/.05, 0, 1))[:, None]; col[j[inn]] *= .38; k = is_('Hoop'); col[k] = A([52, 62, 74])*(.8+.3*noise8(pos[k]*.1))[:, None]
        k = is_('GetaL', 'GetaR'); wood(k, (56, 72, 92), X[k]*.8+Z[k]*.9, Y[k]*1.2); col[k] *= (.72+.28*np.clip((Z[k]-20)/22, 0, 1))[:, None]
        k = is_('Eye'); p = pos[k]; r = np.hypot(np.abs(p[:, 0])-38.5, p[:, 2]-780); q = np.where((r < 4.6)[:, None], A([8, 10, 12.]), np.where((r < 8.2)[:, None], A([16, 30, 46.]), A([30, 36, 40.]))); gl = np.hypot(np.abs(p[:, 0])-38.5+np.sign(p[:, 0])*2.6, p[:, 2]-783.5) < 1.9; col[k] = np.where(gl[:, None], A([205, 210, 212.]), q)
        k = is_('Nose'); l_ = col[k].mean(1, keepdims=True); col[k] = l_*A([.98, 1., 1.03])*.95
    if n == 'ungaikyo':
        from ch8_shape import ug_ropes, UG_Z, UG_C, UG_S; cr = col.max(1)-col.min(1); red = col[:, 2] > col[:, 0]+15; gray = (cr < 12) & (lu > 120) | (lu > 150) | (Z < 270) & is_('Robe', 'SodeL', 'SodeR') & ((cr < 16) & (lu > 70) | (lu < 38))
        k = is_('Robe', 'Cape', 'SodeL', 'SodeR'); z_ = [q[2] for q in UG_C[::-1]]; cy = np.interp(Z, z_, [q[1] for q in UG_C[::-1]]); zs = [q[2] for q in UG_S[::-1]]; so = is_('SodeL', 'SodeR'); cx = np.where(so, np.sign(X)*np.interp(Z, zs, [q[0] for q in UG_S[::-1]]), 0); cy = np.where(so, np.interp(Z, zs, [q[1] for q in UG_S[::-1]]), np.where(is_('Cape'), 30, cy))
        inn = k & (nor[:, 0]*(X-cx)+nor[:, 1]*(Y-cy) < 0); bad = k & ~inn & ((wt < .04) | gray | red | (col[:, 1] > col[:, 0]-2) & (cr > 8) | (lu < 16)); heal(bad, k & ~bad & ~inn, 16, True); w_ = np.clip((Z-110)/170, 0, 1); col[inn] = (A([42, 27, 31])*(.75+.3*np.sin(Z[inn]*.05+X[inn]*.11)**2)[:, None])
        k = k & ~inn; l_ = col[k].mean(1, keepdims=True); t_ = tri('tex_ito', 1.6, k).mean(1); col[k] = (col[k]*.8+l_*A([1.16, .80, .94])*.2)*(np.clip(t_/t_.mean(), .6, 1.4)**.35)[:, None]
        cu = so & ~inn & (Z < 392) & (np.abs(X) > 196); col[so & inn] = A([24, 21, 23])*(.7+.5*np.clip((250-Z[so & inn])/80, 0, 1)+.25*np.sin(Z[so & inn]*.07+X[so & inn]*.12)**2)[:, None]; col[cu] = col[cu]*.55+A([74, 78, 88])*.45*(.8+.4*noise8(pos[cu]*.06))[:, None]; sh = is_('Robe') & (Y > 20) & (Z > 372); col[sh] *= (1-.42*np.clip((Z[sh]-372)/50, 0, 1))[:, None]
        # 額縁と裏板
        k = is_('Frame'); fr_ = nor[:, 1] < .3; bad = k & fr_ & ((wt < .03) | gray | (col[:, 0] > col[:, 2]+6)); heal(bad, k & fr_ & ~bad, 12, True); b = k & ~fr_; bm = ndi.binary_erosion(S['m_back'], iterations=5); bi = S['back'].astype(np.float32); bi = bi[tuple(ndi.distance_transform_edt(~bm, return_distances=False, return_indices=True))]; zf = np.where(Z[b] < 692, 1384-Z[b], Z[b]); col[b] = np.stack([ndi.map_coordinates(bi[..., i], [float(S['ground'])-zf, 297-X[b]], order=1, mode='nearest') for i in range(3)], 1)
        k = is_('Ita'); hz = k & (np.abs(X) < 158) & ((np.abs(Z-772) < 11) | (np.abs(Z-682) < 11) | (np.abs(Z-590) < 11)) & (Y > -40) & (Y < -26); wood(k, (50, 68, 86), X[k]*1.1, Z[k]); wood(hz, (54, 72, 90), Z[hz]*1.1, X[hz]); e_ = np.abs(((X[k]+17.5)/35) % 1-.5); j = np.flatnonzero(k); s_ = (Y[j] < -36) & (np.hypot(X[j], Z[j]-UG_Z) < 154); col[j[s_]] *= (1-.6*np.clip((e_[s_]-.43)/.06, 0, 1))[:, None]
        # 鏡の面：正面の絵をそのまま。瞳は下半分を上へ折り返して丸くし、白目は瞳の無い色で埋める
        im = S['front'].astype(np.float32); im = im[tuple(ndi.distance_transform_edt(~ndi.binary_fill_holes(S['m_front']), return_distances=False, return_indices=True))]; g_ = float(S['ground']); sm = lambda x, z: np.stack([ndi.map_coordinates(im[..., i], [g_-z, 388+x], order=1, mode='nearest') for i in range(3)], 1)
        from ch8_shape import ug_zu, ug_zl
        k = is_('Glass'); x, z = X[k], Z[k]; c_ = sm(x, z); zu, zl = ug_zu(x), ug_zl(x); up = (z > zu-5) & (z < 684+48*np.clip(1-((x-3)/71)**2, 0, 1)**.7) & (np.abs(x-3) < 70); ir = (np.hypot(x-2, z-695) < 30) & (z > zl+3); e_ = up | ir      # 瞳と上まぶたの跡だけ、白目で埋める。ほかは設計図のまま
        zz = np.clip(z, 678, 686); w = np.clip((x+30)/64, 0, 1)[:, None]; s_ = sm(np.full(len(x), -31.), zz)*(1-w)+sm(np.full(len(x), 34.), zz)*w; o = np.abs(x-2) > 31; s_[o] = sm(x[o], np.minimum(zz[o], zu[o]-7)); c_[e_] = (s_*(1-.45*np.clip((z-684)/14, 0, 1))[:, None])[e_]; hi = c_.mean(1); c_[hi > 176] *= ((176+(hi[hi > 176]-176)*.35)/hi[hi > 176])[:, None]; col[k] = c_
        k = is_('Hitomi'); x, z = X[k], Z[k]; r = np.hypot(x-2, z-695); dz = -np.maximum(np.abs(z-695), .55*r); dx = np.sign(x-2+1e-6)*np.sqrt(np.maximum(r*r-dz*dz, 0)); c_ = sm(2+dx*.96, 695+dz*.96); c_ *= (np.where(r < 10, .7, 1)*(1-.30*np.clip((z-688)/12, 0, 1)))[:, None]; col[k] = c_
        k = is_('Lid'); col[k] = sm(X[k], Z[k]+.5)
        # 組紐：撚りの溝
        k = is_('Rope'); p = pos[k]; best = np.full(len(p), 1e9); sh = np.ones(len(p))
        for P, r_, e_ in ug_ropes():
            q = np.concatenate([np.linspace(a, b, 8, endpoint=False) for a, b in zip(P[:-1], P[1:])]); T = np.gradient(q, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]; d, i = cKDTree(q).query(p); a = np.cross(T, [.03, .05, 1.]); a /= np.linalg.norm(a, axis=1)[:, None]; b = np.cross(T, a); f = np.arctan2(((p-q[i])*b[i]).sum(1), ((p-q[i])*a[i]).sum(1)); s_ = L[i]+((p-q[i])*T[i]).sum(1); w = np.abs(np.sin((3*f-2*np.pi*s_/17)/2)); m = d/r_ < best; best[m] = (d/r_)[m]; sh[m] = (.34+.74*w**.55+.06*np.sin(s_*1.7+f*9))[m]
        tas = best > 1.45; sh[tas] = (.70+.34*np.sin(p[tas, 0]*2.1+p[tas, 1]*1.9)); col[k] = A([50, 56, 112])*sh[:, None]*(.86+.2*noise8(p*.05))[:, None]
        k = is_('Nawa'); col[k] = A([36, 44, 58])*(.75+.4*np.sin((X+Y)[k]*.8+Z[k]*.6)**2)[:, None]; k = is_('Weed'); col[k] = A([42, 56, 60])*(.62+.5*noise8(pos[k]*.07))[:, None]; k = is_('Hire'); col[k] = A([64, 44, 54])*(.7+.4*noise8(pos[k]*.06))[:, None]
    if n == 'kama':      # 蓋は、化け狸の後ろの絵の笠から。胴の鉄も、同じ笠の肌を継いで作る
        from ch7_paint import quilt; from ch8_shape import BK_HAT, KM_Z; im = S['back'].astype(np.float32); ms = ndi.binary_erosion(S['m_back'], iterations=6); im = im[tuple(ndi.distance_transform_edt(~ms, return_distances=False, return_indices=True))]; g = float(S['ground'])
        k = is_('Hat'); q = pos[k]-A([0, 0, KM_Z]); und = (nor[k]*(q+A([0, 0, 60.]))).sum(1) < 0; r = np.linalg.norm(q[:, :2], axis=1); p = q.copy(); p[:, 1] = np.abs(p[:, 1]); m = np.minimum(1, 196/np.maximum(r, 1)); p[:, :2] *= m[:, None]; p[:, 2] = np.where(r > 196, np.maximum(p[:, 2], 18), p[:, 2]); t = np.radians(BK_HAT[1]); w = np.c_[p[:, 0], p[:, 1]*np.cos(t)+p[:, 2]*np.sin(t), p[:, 2]*np.cos(t)-p[:, 1]*np.sin(t)]+BK_HAT[0]
        c_ = np.stack([ndi.map_coordinates(im[..., i], [g-w[:, 2], 302-w[:, 0]], order=1, mode='nearest') for i in range(3)], 1)*.82; c_[und] = A([40, 44, 50])*(.55+.45*np.clip(r[und]/218, 0, 1))[:, None]; col[k] = c_
        k = is_('Kama'); q = pos[k]; zk = Z[k]; wq = q+22*np.sin(q[:, [1, 2, 0]]*.031+1.3)+9*np.sin(q[:, [2, 0, 1]]*.083); n0, n1, n2 = noise8(wq*.012), .6*noise8(wq*.019+7)+.4*noise8(wq*.047+2), noise8(wq*.10+3); c_ = A([62, 64, 68])*(.62+.42*n0+.22*n1+.16*n2)[:, None]      # 古い鋳物の黒い肌
        a = np.arctan2(q[:, 1], q[:, 0]); u = a*54/np.pi; row = (zk-248)/17.5; u2 = u+.5*(np.floor(row) % 2); dt = np.hypot((u2-np.round(u2))*2.1, (row-np.floor(row)-.5)*2.1); up = (row-np.floor(row)-.5); z_ = np.clip((zk-252)/8, 0, 1)*np.clip((352-zk)/8, 0, 1)*(np.hypot(q[:, 0], q[:, 1]) > 200); c_ *= (1+z_*(np.where(dt < 1, .30+.75*up, -.30)))[:, None]      # 霰：上が明るく、間が暗い
        rs = np.clip((n1-.50)/.28, 0, 1)*(.20+.80*np.exp(-((zk-224)/26)**2)+.55*np.clip((80-zk)/60, 0, 1)+.35*np.exp(-((zk-368)/14)**2)); rs = np.clip(rs, 0, 1)[:, None]*.62; c_ = c_*(1-rs)+c_*A([.60, .88, 1.38])*rs
        so = np.clip((150-Z[k])/110, 0, 1)[:, None]; c_ = c_*(1-.42*so); inn = (np.hypot(X[k], Y[k]) < 189) & (Z[k] > 368); c_[inn] = A([22, 24, 27]); lo = (nor[k, 2] < -.5) & (Z[k] > 200); c_[lo] *= .7; col[k] = c_
        k = is_('WaL', 'WaR'); col[k] = A([48, 56, 66])*(.75+.4*noise8(pos[k]*.09))[:, None]
    return col


def noise8(p): return .5+.5*np.sin(p[:, 0]*3+np.sin(p[:, 2]*2.1)*2)*np.sin(p[:, 1]*2.7+p[:, 2]*3.1)
