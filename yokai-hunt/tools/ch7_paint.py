"""七章の妖怪の色。make_mob.py から使う。project: 三面図を、描かれた向き（海坊主の真ん中は斜め 37 度）から写す / paint: 写らない所と小物を塗る。色は BGR。"""
import os, cv2, numpy as np
from scipy import ndimage as ndi
from scipy.spatial import cKDTree
from sculpt import raster
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); A = np.array
sw = lambda a, *p: np.any([np.char.startswith(a, q) for q in p], 0)
# 絵, 向き（度。0 前・90 本人の左・180 後ろ）, 中心, 左右を返すか, 強さ
CAM = dict(umibozu=(('front', 0, 360, 0, 1.), ('side', 37, 332, 0, .8), ('side', 37, 332, 1, .25), ('back', 180, 333, 0, 1.)),
           isonade=(('front', 0, 290, 0, 1.), ('side', 90, 400, 0, 1.), ('side', 90, 400, 1, 1.), ('back', 180, 247, 0, .3)),
           funayurei=(('front', 0, 383, 0, 1.), ('side', 90, 365, 0, 1.), ('side', 90, 365, 1, .9), ('back', 180, 307, 0, 1.)),
           bakegani=(('front', 0, 350, 0, 1.), ('side', 90, 330, 0, 1.), ('side', 90, 330, 1, 1.), ('back', 180, 335, 0, 1.)))
OWN = dict(umibozu=('Eye', 'Rope', 'Glass', 'Float', 'Net', 'Plank', 'Weed', 'Barn', 'Water'), isonade=('Eye', 'TeethU', 'TeethD', 'Tongue', 'Hooks', 'Rope', 'Barn'), funayurei=('Void', 'HatRope', 'Rope', 'Weed', 'Mino', 'Ladle', 'Obi'), bakegani=('Eye', 'Rope', 'Barn', 'Feeler'))


def project(n, pos, nor, nm, P, F, I, names, S, g):
    acc = np.zeros((len(pos), 3), np.float32); wt = np.zeros(len(pos), np.float32); own = np.isin(nm, OWN[n]); fl = ~np.isin(I.round().astype(int), [names.index(q) for q in OWN[n] if q in names]); F2 = F[fl[F[:, 0]]] if n in ('umibozu', 'isonade', 'bakegani') else F
    for k, deg, cx, mir, a in CAM[n]:
        t = np.radians(deg); c, s = np.cos(t), np.sin(t); m = A([-1, 1, 1.]) if mir else A([1, 1, 1.]); im, ms = S[k], ndi.binary_erosion(S['m_'+k], iterations=5); im = im[tuple(ndi.distance_transform_edt(~ms, return_distances=False, return_indices=True))].astype(np.float32); W_ = 1500
        def cam(p): q = p*m; return np.stack([W_/2+q[:, 0]*c+q[:, 1]*s, 1070-q[:, 2]], 1), q[:, 1]*c-q[:, 0]*s
        uv, d = cam(P.astype(float)); zb = raster(uv, d, F2[:, ::-1] if mir else F2, np.zeros((len(P), 1)), W_, 1090)[0]; q, qd = cam(pos.astype(float)); z = ndi.map_coordinates(ndi.minimum_filter(zb, 3), [q[:, 1], q[:, 0]], order=1, mode='nearest')
        N_ = nor*m; face = np.clip(-N_[:, 1]*c+N_[:, 0]*s, 0, 1); w = np.clip((face-.12)/.88, 0, 1)**2.6*np.clip(1-(qd-z-7)/7, 0, 1)*a; x, y = q[:, 0]-W_/2+cx, g-pos[:, 2]; w, x, y = tune(n, k, deg, mir, nm, pos, nor, w, x, y); w = np.where(own, 0, w)
        acc += np.stack([ndi.map_coordinates(im[..., i], [y, x], order=1, mode='nearest') for i in range(3)], 1)*w[:, None]; wt += w.astype(np.float32)
    return acc, wt


def tune(n, k, deg, mir, nm, pos, nor, w, x, y):
    X, Y, Z = pos.T; zero = lambda c, v=0.: np.where(c, w*v, w)
    if n == 'umibozu':
        if k == 'side': w = zero((nm == 'Lantern') & bool(mir)); w = zero((nm == 'Head') & bool(mir), .2); w = zero(np.isin(nm, ('Body', 'Skirt')) & bool(mir) & (X > -60)); w = zero((nm == 'Body') & (np.abs(X-10) < 74) & (Y < -40) & (Z < 440), .0); w = zero(sw(nm, 'ArmL') & (Z < 260) & bool(mir))
        if k == 'front': w = zero((nm == 'Body') & (np.abs(X) < 54) & (Z < 440) & (Z > 230), .0)
        if k == 'back': w = zero(nm == 'Lantern')
        w = zero((nm == 'Skirt') & (Z < 96), .02)
    if n == 'isonade':
        if k == 'front': w = zero((nm == 'Body') & (Y > -170), .0); w = zero(sw(nm, 'Arm') & (Z > 210)); w = zero(np.isin(nm, ('Body', 'Jaw')) & (np.abs(nor[:, 0]) > .72), .1)
        if k == 'back': w = zero(~((nm == 'Body') & (Y > -60) & (Y < 160) & (Z > 230)) & ~sw(nm, 'Arm')); w = zero(sw(nm, 'Arm') & (Z > 190))
        if k == 'side':      # 体の上と腹：横の絵を、丸みに沿って巻き付ける。前足の絵は胴へ写さない
            up = np.clip((np.abs(nor[:, 2])-.45)/.3, 0, 1)*(nm == 'Body')*(Z < 335); mine = (X >= 0) != bool(mir); y = y+up*np.sign(nor[:, 2])*np.maximum(66-np.abs(X), 0)*.8; w = np.where(up > 0, np.where(mine, np.maximum(w, up*.55), w*(1-up)), w); leg = (nm == 'Body') & (np.abs(Y+60) < 92) & (Z < 212-(np.abs(Y+66) > 60)*30); w = np.where(leg, 0, w); w = np.where((nm == 'Body') & (Y > 170) & (Y < 480) & (Z < 262) & (Z > 60), w*.12, w); w = np.where((nm == 'Body') & (np.abs(Y+230) < 90) & (np.abs(nor[:, 2]) < .5) & (Y < -170), w*1.4, w)
    if n == 'funayurei':
        if k == 'side': w = zero(np.isin(nm, ('Robe', 'Skirt')) & (Y > 8) & (Y < 92) & (Z > 230), .0); w = zero((nm == 'Skirt') & (Y > 0) & (Z < 330) & (Z > 190), .0); w = zero(sw(nm, 'Sleeve') & (Z > 560)); w = zero((nm == 'Robe') & (Z > 520)); w = zero((nm == 'ArmR') | (nm == 'SleeveR') & (Y < 10)); x = np.where(nm == 'ArmL', x+30, x)
        else: w = zero((nm == 'Robe') & (np.abs(X) > 92), .02); w = zero((nm == 'Robe') & (Z > (650 if k == 'front' else 440)) & (np.abs(X) > (44 if k == 'front' else 0))); w = zero(sw(nm, 'Sleeve') & (Z > (560 if k == 'front' else 545))); w = zero(sw(nm, 'Sleeve') & (np.abs(X) < 118), .02)
    if n == 'bakegani':
        if k == 'back': w = zero(nm == 'Shell')      # 後ろの絵の甲羅は、顔に見えるので使わない
        if k == 'side':
            w = zero((nm == 'ClawR') | (nm == 'PinchR')); w = zero(np.isin(nm, ('ClawL', 'PinchL')) & bool(mir)); w = zero((nm == 'Shell') & (Z < 285)); w = zero((nm == 'Mouth') | (nm == 'Stalk'), .1)
        if k == 'front': w = zero(sw(nm, 'Leg3', 'Leg4')); w = zero((nm == 'Shell') & (Y > -60)); w = zero((nm == 'Shell') & (Z < 292))
    return w, x, y


def paint(n, nm, pos, nor, col, wt, S, c):
    X, Y, Z = pos.T; is_ = lambda *a: np.isin(nm, a); lu = col.mean(1); g = np.random.default_rng(1)
    def tri(f, s, k):
        t = cv2.imread(f'{ROOT}/art/raw/{f}.jpg').astype(np.float32); h, w = t.shape[:2]; p = pos[k]; b = np.abs(nor[k])**4; b /= b.sum(1, keepdims=True); return sum(t[(np.round(p[:, j]*s).astype(int) % h), (np.round(p[:, i]*s+37*a).astype(int) % w)]*b[:, a:a+1] for a, (i, j) in enumerate(((1, 2), (0, 2), (0, 1))))
    def tex(k, f, s, q, a=1.): t = tri(f, s, k).mean(1, keepdims=True); col[k] = np.clip(t/t.mean(), .3, 1.8)**a*A(q, float)
    def rope(k, q, f=.75): tex(k, 'tex_ito', 2.4, q, .7); col[k] *= (.80+.34*np.sin((X[k]+Y[k]*.8+Z[k]*1.1)*f))[:, None]
    def heal(k, m, w=10):
        if k.sum() == 0 or m.sum() < 50: return
        gi = np.flatnonzero(m)[::3]; _, ii = cKDTree(np.c_[pos[gi], nor[gi]*w]).query(np.c_[pos[k], nor[k]*w], k=6, workers=1); col[k] = np.median(col[gi][ii], 1); print('埋めた', int(k.sum()))
    def soft(k, cap, r=.4): l = col[k].mean(1, keepdims=True); col[k] *= np.minimum(1, (cap+(l-cap)*r)/np.maximum(l, 1))
    def noise(k, f, s=0): p = pos[k]*f; return .5+.25*(np.sin(p[:, 0]+1.7*np.sin(p[:, 1]*.8+s)+s)+np.sin(p[:, 2]*1.1+1.3*np.sin(p[:, 0]*.7+s*2)+p[:, 1]*.6))
    def barn(k, hi=(150, 172, 182)): f = np.clip(nor[k, 2]*.2+.8, .5, 1); col[k] = A(hi, float)*(f*(.72+.45*noise(k, .55)))[:, None]
    def weed(k): col[k] = (A([26, 48, 46])*(1-noise(k, .06)[:, None])+A([34, 78, 82])*noise(k, .06)[:, None])*(.8+.4*noise(k, .4, 2))[:, None]
    if n == 'umibozu':
        cr = col[:, 2]-col[:, 0]; k = is_('Body', 'ArmL', 'ArmR'); m = k & ((cr > 17) & (lu > 34) | (lu > 150)); g_ = k & ~m & (cr < 12); heal(m & (wt < 9), g_)      # 絵の縄・灯籠・貝は、形で作った物に任せて、体からは消す
        k = is_('Body', 'ArmL', 'ArmR', 'Head'); col[k] = col[k]*A([.90, .84, .82]); soft(k, 74, .42); w_ = np.clip((noise(k, .021, 3)-.52)*3, 0, 1)[:, None]*(~is_('Head')[k])[:, None]; col[k] = col[k]*(1-.25*w_)+A([26, 34, 34])*.25*w_
        for i, (px, sg) in enumerate(((0, 1), (0, -1))): k = is_('Head') & (np.hypot((np.abs(X)-41)/24, (Z-610)/17) < 1.) & (Y < -180); col[k] *= .8 if i == 0 else 1
        k = is_('Eye'); r = np.hypot(np.abs(X[k])-41, Z[k]-609); col[k] = A([168, 178, 180])*(1.05-.35*np.clip(r/12, 0, 1)**2)[:, None]*(1-.16*np.exp(-((r-5.5)/1.2)**2))[:, None]
        k = is_('Skirt'); f = np.clip((112-Z[k]+16*np.sin(X[k]*.08)+10*np.sin(Y[k]*.11))/50, 0, 1)[:, None]; st = np.clip(np.sin(np.arctan2(Y[k], X[k])*34+np.sin(Z[k]*.05)*2)*1.3-.75+(70-Z[k])/110, 0, 1)[:, None]; st = st*(.35+.9*noise(k, .23, 5))[:, None]; q = A([50, 44, 27])*(.75+.5*noise(k, .1, 1))[:, None]; q = q*(1-st*.7)+A([186, 186, 176])*st*.7; col[k] = col[k]*(1-f)+q*f
        k = is_('Water'); st = np.clip(np.sin(np.arctan2(Y[k], X[k])*26+np.hypot(X[k], Y[k])*.09)*1.2-.7, 0, 1)[:, None]; st = st*(.2+1.1*noise(k, .16, 5))[:, None]; q = A([46, 42, 25])*(.75+.5*noise(k, .07, 1))[:, None]; col[k] = q*(1-st*.7)+A([190, 190, 180])*st*.7
        rope(is_('Rope'), (62, 92, 116)); tex(is_('Net'), 'tex_ito', 2., (64, 84, 98), .5); k = is_('Net') & (X < -80) & (Y < -100) & (Z > 230); col[k] = A([40, 52, 84])*(.7+.5*noise(k, .5))[:, None]; tex(is_('Plank'), 'tex_ita', 2.6, (42, 57, 74), .6); weed(is_('Weed')); barn(is_('Barn'))
        k = is_('Float'); col[k] = A([74, 104, 68])*(.7+.5*np.clip(nor[k, 2]*.5+.5, 0, 1))[:, None]+A([70, 80, 70])*(np.clip(nor[k]@A([-.4, -.6, .7]), 0, 1)**14)[:, None]
        k = is_('Lantern'); tex(k, 'tex_kumo', 2., (36, 50, 88), .5); col[k] *= (.7+.5*noise(k, .3))[:, None]; k = is_('Glass'); col[k] = A([112, 126, 126])*(.65+.4*noise(k, .08, 2)+.12*np.sin(X[k]*.6))[:, None]
    if n == 'isonade':
        k = is_('Body', 'Jaw', 'ArmL', 'ArmR'); m = k & (Y > 120) & (Y < 480) & (col[:, 2] > col[:, 0]*1.10) & (Z > 130); heal(m, k & ~m & (Y > 60) & (Y < 480) & (col[:, 0] > col[:, 2])); soft(k, 176, .4)
        k = is_('Body') & (Y < -205) & (Y > -372) & (Z < 212) & (nor[:, 2] < -.45) | is_('Jaw') & (nor[:, 2] > .45) & (Z > 168) & (Y < -196); d = np.clip((Y[k]+372)/130, 0, 1)[:, None]; col[k] = A([62, 62, 112])*(1-.72*d)*(.8+.3*noise(k, .2))[:, None]
        col[is_('Tongue')] = A([66, 62, 118]); k = is_('TeethU', 'TeethD'); r = np.where(is_('TeethU')[k], (214-Z[k])/28, (Z[k]-182)/26).clip(0, 1)[:, None]; col[k] = A([92, 118, 142])*(1-r)+A([192, 206, 212])*r
        k = is_('Eye'); r = np.hypot(Y[k]+313, Z[k]-247); col[k] = A([150, 158, 156])*(1-.62*np.clip((r-3)/4, 0, 1))[:, None]; col[k] = np.where((r < 2.6)[:, None], A([60, 62, 62]), col[k])
        k = is_('Hooks'); t = tri('tex_kumo', 3.1, k).mean(1, keepdims=True); t = np.clip(t/t.mean()-.55, 0, 1)*.55; col[k] = A([40, 54, 92])*(1-t)+A([128, 144, 160])*t; col[k] *= (.92+.2*noise(k, .12))[:, None]      # 錆びと、擦れて光る鉄。遠くからも見える
        rope(is_('Rope'), (62, 92, 106)); barn(is_('Barn'), (112, 140, 152))
    if n == 'funayurei':
        k = is_('Hat'); ins = nor[k, 2] < -.05; i = np.flatnonzero(k); a = np.arctan2(X[i], -(Y[i]+30)); R = np.hypot(X[i], Y[i]+30); st = .8+.24*np.sin(a*95+np.sin(R*.1))+.10*np.sin(a*41); q = A([70, 104, 126])*st[:, None]; f = np.clip(wt[i]*2, 0, 1)[:, None]*.8; col[i] = col[i]*f*1.3+q*1.2*(1-f); col[i[ins]] = (A([30, 42, 52])*st[:, None]*np.clip(R/170, .25, 1)[:, None])[ins]
        k = is_('Mino'); s_ = np.sin(np.arctan2(X, -(Y-12))*150+np.sin(Z*.03)*2)[k]; b = noise(k, .11, 1); tip = np.clip((640-Z[k])/150, 0, 1); col[k] = A([70, 98, 118])*(.66+.24*s_+.5*b-.2*tip)[:, None]
        col[is_('Void')] = A([7, 7, 8]); k = is_('Hood'); f = np.clip((np.hypot(X[k]/44, (Z[k]-762)/62)), 0, 1.2); col[k] = A([44, 50, 52])*(.35+.75*np.clip((f-.75)*3, 0, 1)*noise(k, .12, 1)+.15*np.sin(np.arctan2(X[k], -(Y[k]+20))*34))[:, None]; j = np.flatnonzero(k)[(f < .95) & (Y[k] < -44)]; col[j] = A([9, 9, 10])
        rope(is_('Rope', 'Obi', 'HatRope'), (58, 80, 96)); weed(is_('Weed')); k = is_('Ladle'); q_ = np.sin(X[k]*.5+Y[k]*.35+Z[k]*.06+np.sin(Z[k]*.08+X[k]*.03)*2); col[k] = A([46, 64, 88])*(.78+.14*q_+.3*noise(k, .07, 2))[:, None]; d = np.linalg.norm(pos[k]-A([-258, -246, 140]), axis=1); inn = (d < 72) & (((pos[k]-A([-258, -246, 140]))*nor[k]).sum(1) < 0); j = np.flatnonzero(k)[inn]; col[j] *= .5; j = np.flatnonzero(k)[~inn & (d > 78) & (np.abs((pos[k]-A([-236, -196, 200]))@A([-.36, -.48, -.80])) < 24) & (np.linalg.norm(pos[k]-A([-236, -196, 200]), axis=1) < 34)]; col[j] = A([60, 84, 98])
        k = is_('Robe', 'Skirt', 'SleeveL', 'SleeveR'); cr = col[:, 2]-col[:, 0]; m = k & ((cr > 14) & (Z > 420) | (lu < 16) | (lu > 128)); heal(m, k & ~m & (cr < 4)); k2 = is_('Robe', 'SleeveL', 'SleeveR', 'Skirt') & ((wt < .05)); t = tri('tex_nuno', 2.1, k2).mean(1); col[k2] = A([72, 60, 47])*(np.clip(t/t.mean(), .6, 1.4)*(.8+.4*noise(k2, .05)))[:, None]
        k = is_('Skirt', 'SleeveL', 'SleeveR'); cx = np.where(is_('Skirt')[k], 0, np.sign(X[k])*np.interp(Z[k], (372, 440, 520), (172, 166, 150))); cy = np.where(is_('Skirt')[k], 8, np.where(X[k] < 0, -22, 6)); j = np.flatnonzero(k)[nor[k, 0]*(X[k]-cx)+nor[k, 1]*(Y[k]-cy) < 0]; j = j[Z[j] < 470]; col[j] *= .45; k = is_('Skirt'); f = np.clip((250-Z[k])/110, 0, 1)[:, None]; col[k] = col[k]*(1-.4*f)+A([44, 50, 50])*.4*f; k = is_('ArmL', 'ArmR'); m = k & ((lu < 30) | (col[:, 0] > col[:, 2]+6)); heal(m, k & ~m)
    if n == 'bakegani':
        k = is_('Shell'); t = tri('tex_kara', 1.7, k).mean(1); t = np.clip(t/t.mean(), .45, 1.7)**.5; b = noise(k, .019, 1); b2 = noise(k, .045, 4); r_ = np.clip((b2-.5)*4, 0, 1)[:, None]; q = A([42, 48, 68])*(1-b[:, None])+A([48, 66, 76])*b[:, None]; q = q*(1-.45*r_)+A([32, 34, 66])*.45*r_; q = q*(t*(.95+.3*b2))[:, None]      # 甲羅：割れた器を金で継いだ背。模様は左右そろえない
        from ch7_shape import shellz; rim = np.exp(-((Z[k]-shellz(Y[k]))/9)**2)[:, None]; q = q*(1-.5*rim)+A([38, 42, 88])*.5*rim; f = np.clip((wt[k]-.03)/.25, 0, 1)*np.clip((66-Y[k])/60, 0, 1); f = (f*.88)[:, None]; col[k] = col[k]*f+q*(1-f)
        rg = np.random.default_rng(21); p = np.c_[X[k], Y[k]]; d = np.full(len(p), 1e3); dark = np.full(len(p), 1e3)
        def crack(a, h, l, dep, gold):
            nonlocal d, dark
            pt = A(a, float); q_ = [pt.copy()]
            for _ in range(int(l/16)): h += rg.uniform(-.75, .75); pt = pt+16*A([np.cos(h), np.sin(h)]); q_.append(pt.copy()); (crack(pt, h+rg.choice([-1, 1])*rg.uniform(.7, 1.3), l*.45, dep-1, gold) if dep and rg.random() < .36 else None)
            for u, v in zip(q_[:-1], q_[1:]): e = np.linalg.norm(p-u-np.clip((p-u)@(v-u)/((v-u)@(v-u)), 0, 1)[:, None]*(v-u), axis=1); (d.__setitem__(slice(None), np.minimum(d, e)) if gold else dark.__setitem__(slice(None), np.minimum(dark, e)))
        crack((-30, 20), 1.9, 190, 2, True); crack((70, 60), .7, 130, 2, True); crack((-110, 90), 2.6, 80, 1, True); crack((36, 130), 2.0, 70, 1, True); crack((-10, 60), .2, 150, 1, False); crack((-90, 20), 1.2, 140, 1, False); top = (nor[k, 2] > .02) & (Y[k] > -20); e = np.where(top, np.exp(-(np.minimum(d, dark)/5.5)**2), 0)[:, None]; col[k] *= 1-.62*e; e = np.where(top, np.clip((1.9-d)/1., 0, 1), 0)[:, None]; col[k] = col[k]*(1-e)+A([88, 156, 186])*e
        k = is_('Shell') & (Z < 300); f = np.clip((300-Z[k])/40, 0, 1)[:, None]; col[k] = col[k]*(1-.7*f)+A([44, 58, 72])*.7*f
        k = is_('Eye'); col[k] = A([176, 178, 172])*(.55+.5*np.clip(nor[k]@A([0, -.7, .5]), 0, 1))[:, None]; rope(is_('Rope'), (62, 86, 102)); barn(is_('Barn'), (124, 146, 158)); col[is_('Feeler')] = A([38, 46, 74])
        k = ~is_('Eye', 'Rope', 'Barn', 'Shell'); m = k & (lu > 185); heal(m, k & ~m); soft(k, 150, .4)
    return np.clip(col, 0, 255)
