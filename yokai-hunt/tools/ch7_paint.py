"""七章の妖怪の色。make_mob.py から使う。project: 三面図を、描かれた向き（海坊主の真ん中は斜め 37 度）から写す / paint: 写らない所と小物を塗る。色は BGR。"""
import os, cv2, numpy as np
from scipy import ndimage as ndi
from scipy.spatial import cKDTree
from sculpt import raster
EXTRA7 = None      # paint が残す、凹凸と照り
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); A = np.array
sw = lambda a, *p: np.any([np.char.startswith(a, q) for q in p], 0)
# 絵, 向き（度。0 前・90 本人の左・180 後ろ）, 中心, 左右を返すか, 強さ
CAM = dict(umibozu=(('front', 0, 360, 0, 1.), ('side', 37, 332, 0, .8), ('side', 37, 332, 1, .25), ('back', 180, 333, 0, 1.)),
           isonade=(('front', 0, 290, 0, 1.), ('side', 90, 400, 0, 1.), ('side', 90, 400, 1, 1.), ('back', 180, 247, 0, .3)),
           funayurei=(('front', 0, 383, 0, 1.), ('side', 90, 365, 0, 1.), ('side', 90, 365, 1, .9), ('back', 180, 307, 0, 1.)),
           bakegani=(('front', 0, 350, 0, 1.), ('side', 90, 330, 0, 1.), ('side', 90, 330, 1, 1.), ('back', 180, 335, 0, 1.)))
OWN = dict(umibozu=('Hole', 'Eye', 'Rope', 'Glass', 'Float', 'Net', 'Chain', 'Plank', 'Weed', 'Barn', 'Water'), isonade=('Hole', 'Eye', 'TeethU', 'TeethD', 'Tongue', 'Hooks', 'Rope', 'Barn'), funayurei=('Void', 'HatRope', 'Rope', 'Weed', 'Mino', 'Ladle', 'Obi'), bakegani=('Hole', 'Eye', 'Rope', 'Barn', 'Feeler'))


def crab_sheet(S):
    """化け蟹の絵から、甲羅に掛けた縄を消す（縄は形で作るので、二重になる）。となりの甲羅を写して埋める"""
    S = {k: S[k] for k in S.files} if hasattr(S, 'files') else dict(S)
    for k, L in dict(front=(((275, 437), (262, 440), (230, 470), (215, 505), (212, 520), (222, 560), (238, 603), 30, 4), ((395, 404), (420, 420), (450, 460), (480, 500), (487, 520), (478, 555), (460, 603), -30, 4), ((262, 440), (290, 418), (340, 405), (400, 404), 4, 24)),
                     side=(((330, 401), (295, 425), (255, 460), (222, 500), (212, 515), (225, 560), (252, 608), 32, 6), ((330, 401), (360, 408), (390, 435), (402, 470), (412, 505), (417, 525), (408, 555), (375, 585), (345, 604), -34, 4))).items():
        im = S[k].astype(np.float32).copy()
        for q in L: m = np.zeros(im.shape[:2], np.float32); cv2.polylines(m, [A(q[:-2], np.int32)], False, 1., 17); m = cv2.GaussianBlur(m, (0, 0), 1.6)[..., None]; im = im*(1-m)+np.roll(im, (-q[-1], -q[-2]), (0, 1))*m
        S[k] = np.clip(im, 0, 255).astype(np.uint8)
    return S


def project(n, pos, nor, nm, P, F, I, names, S, g):
    if n == 'bakegani': S = crab_sheet(S)
    acc = np.zeros((len(pos), 3), np.float32); wt = np.zeros(len(pos), np.float32); own = np.isin(nm, OWN[n]); fl = ~np.isin(I.round().astype(int), [names.index(q) for q in OWN[n] if q in names]); F2 = F[fl[F[:, 0]]] if n in ('umibozu', 'isonade', 'bakegani') else F
    for k, deg, cx, mir, a in CAM[n]:
        t = np.radians(deg); c, s = np.cos(t), np.sin(t); m = A([-1, 1, 1.]) if mir else A([1, 1, 1.]); im, ms = S[k], ndi.binary_erosion(S['m_'+k], iterations=5); im = im[tuple(ndi.distance_transform_edt(~ms, return_distances=False, return_indices=True))].astype(np.float32); W_ = 1500
        def cam(p): q = p*m; return np.stack([W_/2+q[:, 0]*c+q[:, 1]*s, 1070-q[:, 2]], 1), q[:, 1]*c-q[:, 0]*s
        uv, d = cam(P.astype(float)); zb = raster(uv, d, F2[:, ::-1] if mir else F2, np.zeros((len(P), 1)), W_, 1090)[0]; q, qd = cam(pos.astype(float)); z = ndi.map_coordinates(ndi.minimum_filter(zb, 3), [q[:, 1], q[:, 0]], order=1, mode='nearest')
        N_ = nor*m; face = np.clip(-N_[:, 1]*c+N_[:, 0]*s, 0, 1); w = np.clip((face-.12)/.88, 0, 1)**2.6*np.clip(1-(qd-z-7)/7, 0, 1)*a; x, y = q[:, 0]-W_/2+cx, g-pos[:, 2]; w, x, y = tune(n, k, deg, mir, nm, pos, nor, w, x, y); w = np.where(own, 0, w)
        acc += np.stack([ndi.map_coordinates(im[..., i], [y, x], order=1, mode='nearest') for i in range(3)], 1)*w[:, None]; wt += w.astype(np.float32)
    return acc, wt


def quilt(src, w, h, p=46, seed=4):
    """絵の切れ端を、ぼかした縁で重ねて、同じ細かさの広い面を作る"""
    src = [q.astype(np.float32) for q in src]; mu = np.mean([q.mean((0, 1)) for q in src], 0); src = [np.clip(q/np.maximum(cv2.GaussianBlur(q, (0, 0), 16), 8)*mu, 0, 255) for q in src]      # 明るさをそろえる
    g = np.random.default_rng(seed); o = np.zeros((h+p, w+p, 3), np.float32); s = np.zeros((h+p, w+p, 1), np.float32)+1e-6; r = np.minimum(np.arange(p), np.arange(p)[::-1])/9.; m = np.clip(np.minimum(r[:, None], r[None]), 0, 1)[..., None]**3+1e-4
    for y in range(0, h, 30):
        for x in range(0, w, 30): q = src[g.integers(len(src))].astype(np.float32); b, a = g.integers(q.shape[0]-p+1), g.integers(q.shape[1]-p+1); t = q[b:b+p, a:a+p]; t = t[:, ::-1] if g.random() < .5 else t; o[y:y+p, x:x+p] += t*m; s[y:y+p, x:x+p] += m
    return (o/s)[:h, :w]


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
            up = np.clip((np.abs(nor[:, 2])-.45)/.3, 0, 1)*(nm == 'Body')*(Z < 335); mine = (X >= 0) != bool(mir); y = y+up*np.sign(nor[:, 2])*np.maximum(66-np.abs(X), 0)*.8*np.clip((Y+325)/110, 0, 1); w = np.where(up > 0, np.where(mine, np.maximum(w, up*.55), w*(1-up)), w); leg = (nm == 'Body') & (np.abs(Y+60) < 92) & (Z < 212-(np.abs(Y+66) > 60)*30); w = np.where(leg, 0, w); w = np.where((nm == 'Body') & (Y > 170) & (Y < 480) & (Z < 262) & (Z > 60), w*.12, w); w = np.where((nm == 'Body') & (np.abs(Y+230) < 90) & (np.abs(nor[:, 2]) < .5) & (Y < -170), w*1.4, w)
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
    def barn(k, hi=(132, 154, 164)): col[is_('Hole')] = A([16, 20, 24]); f = np.clip(nor[k, 2]*.2+.8, .5, 1); col[k] = A(hi, float)*(f*(.72+.45*noise(k, .55)))[:, None]
    def weed(k): col[k] = (A([22, 36, 36])*(1-noise(k, .06)[:, None])+A([28, 56, 60])*noise(k, .06)[:, None])*(.8+.4*noise(k, .4, 2))[:, None]
    if n == 'umibozu':
        cr = col[:, 2]-col[:, 0]; k = is_('Body', 'ArmL', 'ArmR'); m = k & ((cr > 17) & (lu > 34) | (lu > 150)); g_ = k & ~m & (cr < 12); heal(m & (wt < 9), g_)      # 絵の縄・灯籠・貝は、形で作った物に任せて、体からは消す
        sk = is_('Body', 'ArmL', 'ArmR', 'Head', 'Skirt'); k = np.flatnonzero(is_('Body', 'ArmL', 'ArmR', 'Head')); hd = is_('Head')[k]; p = pos[k]; HGT = np.zeros(len(pos), np.float32); RO = np.full(len(pos), .82, np.float32)
        # 肌：濡れた岩。絵の照りは色から抜き、ひび・皺・しみを足す。照るのは、上から垂れる濡れた筋だけ
        l0 = col[k].mean(1, keepdims=True); col[k] = l0*A([1.03, 1.0, .95])*.75+col[k]*.25; soft(k, 38, .4); col[k] *= .50
        warp = p+3.2*np.stack([np.sin(p[:, 1]*.11+p[:, 2]*.07), np.sin(p[:, 2]*.09+p[:, 0]*.08), np.sin(p[:, 0]*.10+p[:, 1]*.06)], 1)+1.1*np.stack([np.sin(p[:, 2]*.47+p[:, 1]*.3), np.sin(p[:, 0]*.43), np.sin(p[:, 1]*.51+p[:, 0]*.2)], 1); rg = np.random.default_rng(8)
        def crack(sz, sc, wd):      # 細かく割れた網目。sc で縦横に伸ばす
            q = warp*A(sc)/sz; c_ = q[rg.choice(len(q), min(len(q), 60000), replace=False)]; key = np.unique(np.floor(c_/.92).astype(int), axis=0, return_index=True)[1]; t = cKDTree(c_[key]+rg.uniform(-.2, .2, (len(key), 3))); d, i = t.query(q, 2); return np.exp(-((d[:, 1]-d[:, 0])/wd)**2), rg.random(len(key))[i[:, 0]]
        c1, r1_ = crack(17., (1, 1, .72), .085); c2, r2_ = crack(6.6, (1, 1, .8), .13); br = noise(k, .035, 4); wr = np.clip(np.sin(p[:, 2]*.62+2.2*np.sin(p[:, 0]*.07+p[:, 1]*.05)+1.3*np.sin(p[:, 1]*.13))*1.4-.5, 0, 1)*np.clip((noise(k, .028, 7)-.45)*4, 0, 1)      # 関節や脇の皺
        soft_ = np.where(hd, .62, 1.); ck = np.clip(c1*np.clip((br-.22)*2.4, .15, 1)+c2*.55*np.clip((noise(k, .05, 9)-.3)*2.6, 0, 1), 0, 1)*soft_
        a_ = np.arctan2(p[:, 1], p[:, 0])*150+p[:, 0]*.6; fl = .5+.5*np.sin(a_*.21+1.8*np.sin(a_*.083)+.5*np.sin(p[:, 2]*.035)); f2 = .5+.5*np.sin(a_*.47+2.2*np.sin(a_*.061+1)+.7*np.sin(p[:, 2]*.05)); wet = np.maximum(np.clip((fl-.66)/.18, 0, 1), .85*np.clip((f2-.80)/.14, 0, 1))*np.clip((noise(k, .030, 2)-.22)*3.6, 0, 1)*np.clip(1.15-np.abs(nor[k, 2])*.4, 0, 1)
        sp = noise(k, .9, 3)*.5+noise(k, 2.1, 6)*.5; col[k] *= ((1-.58*ck)*(1-.24*wr)*(.86+.20*r1_)*(.92+.14*r2_)*(.86+.28*sp)*(1-.28*wet))[:, None]
        alg = np.clip((noise(k, .021, 3)-.56)*3.4, 0, 1)*(~hd)*np.clip(nor[k, 2]*.7+.55, 0, 1); col[k] = col[k]*(1-.42*alg[:, None])+A([22, 33, 32])*(.7+.6*sp[:, None])*.42*alg[:, None]      # 薄い藻
        salt = np.clip((r2_-.90)*10, 0, 1)*np.clip((br-.5)*4, 0, 1)*(~hd); col[k] += (A([26, 30, 30])*salt[:, None])*(sp[:, None])
        grit = noise(k, 1.7, 11)*.5+noise(k, .75, 12)*.5; col[k] *= (.80+.40*grit)[:, None]; HGT[k] = 1.5*(1.5*(grit-.5)+1.1*(noise(k, .19, 13)-.5)-2.5*ck-.9*wr+.8*(r1_-.5)*soft_+.3*(r2_-.5)*soft_+.35*(sp-.5)); RO[k] = .80-.08*hd-.56*wet*(1-ck*.7)+.08*ck-.04*alg
        for i, (px, sg) in enumerate(((0, 1), (0, -1))): k = is_('Head') & (np.hypot((np.abs(X)-41)/24, (Z-610)/17) < 1.) & (Y < -180); col[k] *= .8 if i == 0 else 1
        k = is_('Eye'); r = np.hypot(np.abs(X[k])-41, Z[k]-609); col[k] = A([132, 142, 146])*(1.05-.35*np.clip(r/12, 0, 1)**2)[:, None]*(1-.16*np.exp(-((r-5.5)/1.2)**2))[:, None]
        k = is_('Skirt'); col[k] = np.minimum(col[k]*.62, 58); f = np.clip((150-Z[k]+16*np.sin(X[k]*.08)+10*np.sin(Y[k]*.11))/60, 0, 1)[:, None]; a_ = np.arctan2(Y[k]/138, X[k]/170); vs = .5+.5*np.sin(a_*118+2.4*np.sin(a_*19)+.4*np.sin(Z[k]*.06)); fo = np.clip((vs-.74)/.2, 0, 1)*np.clip((noise(k, .07, 3)-.3)*2.2, 0, 1)*np.clip((noise(k, .5, 5)-.25)*2, 0, 1)*f[:, 0]; col[k] = col[k]*(1-f)+A([22, 20, 9])*(.6+.6*noise(k, .1, 1))[:, None]*f; RO[k] = .76-.14*f[:, 0]; HGT[k] = .7*(noise(k, .5, 2)-.5)+1.6*(vs-.5)*f[:, 0]; col[k] = col[k]*(.7+.6*vs*f[:, 0]+.3*(1-f[:, 0]))[:, None]*(1-fo[:, None]*.7)+A([170, 176, 164])*fo[:, None]*.7; RO[k] += .3*fo
        # 水：暗い青緑。落ちる筋の芯は暗く、縁と砕けた所だけ白い泡
        k = is_('Water'); r_ = np.hypot(X[k]/170, Y[k]/138); a_ = np.arctan2(Y[k]/138, X[k]/170); fall = np.clip((Z[k]-9)/10, 0, 1); n1, n2, n3 = noise(k, .16, 5), noise(k, .47, 2), noise(k, 1.15, 8)
        vs = .5+.5*np.sin(a_*92+2.1*np.sin(a_*17)+.5*np.sin(Z[k]*.045)); vein = np.clip((vs-.80)/.18, 0, 1)*np.clip((noise(k, .06, 3)-.34)*2.6, 0, 1); foam_f = np.clip(vein*.75*np.clip((n2-.3)*2.5, .1, 1)+np.clip((30-Z[k]+16*n1)/22, 0, 1)*np.clip((n2*.5+n3*.6-.60)*9, 0, 1), 0, 1)
        lace = np.exp(-((np.abs(np.sin(r_*15+2.4*np.sin(a_*5+r_*4)+1.5*np.sin(a_*13))))/.16)**2)*np.clip((n1*.5+n2*.5-.40)*4, 0, 1); rim = np.exp(-((r_-1.18-.05*np.sin(a_*11))/.075)**2)*np.clip((n2*.55+n3*.55-.52)*8, 0, 1); foam_p = np.clip(lace*.55*np.clip((1.62-r_)/.3, .15, 1)+rim, 0, 1)
        fo = (foam_f*fall+foam_p*(1-fall))[:, None]*(.55+.45*n3[:, None]); deep = A([25, 23, 9])*(.55+.55*n1+.22*(1-vs)*fall)[:, None]; deep = deep*(1-.25*np.clip((r_-1.2)/.4, 0, 1))[:, None]; col[k] = deep*(1-fo)+A([196, 200, 188])*fo; RO[k] = .36+.10*n2+.42*fo[:, 0]; HGT[k] = 1.1*(vs-.5)*fall+.8*fo[:, 0]+.5*(n2-.5)
        # 縄・板・網：潮で黒ずみ、下ほど湿っている
        damp = lambda k: np.clip(1.06-.34*np.clip((330-Z[k])/250, 0, 1)-.42*np.clip((noise(k, .045, 6)-.42)*2.4, 0, 1), .34, 1.05)
        k = is_('Rope'); rope(k, (36, 50, 60)); d_ = damp(k); col[k] *= d_[:, None]; col[k] = col[k]*.86+A([18, 30, 26])*.14; RO[k] = .54+.30*d_; HGT[k] = .8*np.sin((X[k]+Y[k]*.8+Z[k]*1.1)*.75)
        k = is_('Net'); tex(k, 'tex_ito', 2., (44, 58, 66), .5); col[k] *= damp(k)[:, None]; RO[k] = .76; k = is_('Chain'); col[k] = A([20, 27, 44])*(.6+.6*noise(k, .5))[:, None]; RO[k] = .82
        k = is_('Plank'); tex(k, 'tex_ita', 2.6, (25, 33, 40), .8); d_ = damp(k); col[k] *= (d_*(.8+.4*noise(k, .3, 3)))[:, None]; mo = np.clip((noise(k, .09, 4)-.58)*4, 0, 1)[:, None]; col[k] = col[k]*(1-.5*mo)+A([18, 32, 27])*.5*mo; RO[k] = .50+.32*d_; t_ = tri('tex_ita', 2.6, k).mean(1); HGT[k] = np.clip(t_/t_.mean()-1, -.5, .5)*2
        k = is_('Weed'); u_ = noise(k, .05, 1)[:, None]; b_ = noise(k, .5, 2)[:, None]; col[k] = (A([20, 38, 35])*(1-u_)+A([24, 60, 62])*u_)*(.55+.8*b_); RO[k] = .60-.12*b_[:, 0]; HGT[k] = .6*(b_[:, 0]-.5)
        k = is_('Barn'); barn(k, (138, 156, 164)); col[k] *= (.72+.40*np.clip(np.sin(np.arctan2(nor[k, 1], nor[k, 0])*5+Z[k]*2.1), 0, 1)*.6+.2*noise(k, 1.3, 4))[:, None]; gr_ = np.clip((noise(k, .16, 5)-.5)*2.6, 0, 1)[:, None]*.42; col[k] = col[k]*(1-gr_)+A([44, 58, 58])*gr_; RO[k] = .86; k = is_('Hole'); col[k] = A([56, 67, 73]); RO[k] = .9
        k = is_('Float'); col[k] = A([74, 104, 68])*(.7+.5*np.clip(nor[k, 2]*.5+.5, 0, 1))[:, None]+A([70, 80, 70])*(np.clip(nor[k]@A([-.4, -.6, .7]), 0, 1)**14)[:, None]
        k = is_('Float'); RO[k] = .34; col[k] = col[k]*.62
        k = is_('Lantern'); L_ = A([0, -150, 330.]); tex(k, 'tex_kumo', 2., (20, 27, 44), .8); b_ = noise(k, .22, 3)[:, None]; e_ = noise(k, .9, 6)[:, None]; col[k] *= .62+.72*b_; w_ = np.clip((e_*.6+b_*.4-.60)*5, 0, 1)*.5; col[k] = col[k]*(1-w_)+A([24, 46, 84])*w_; RO[k] = .82+.1*e_[:, 0]; HGT[k] = 1.2*(e_[:, 0]-.5)
        # 灯籠のガラス：曇り、煤と潮の汚れが、縁と下に溜まる
        k = is_('Glass'); zz = (Z[k]-Z[k].min())/max(np.ptp(Z[k]), 1); n1, n2, n3 = noise(k, .07, 2), noise(k, .19, 5), noise(k, .6, 1); dirt = np.clip(1.25*(1-zz)**2+.9*np.clip((zz-.78)/.22, 0, 1)+1.5*(n1*.6+n2*.4-.46)+.25*(n3-.5), 0, 1)[:, None]; an = np.arctan2(Y[k]-Y[k].mean(), X[k])/(2*np.pi)*8; pane = np.maximum(1-np.abs((an+.5) % 1-.5)*2/.34, 1-np.min([np.abs(Z[k]-q) for q in (292, 330)], 0)/8.); pane = np.clip(pane+.7*(n2-.5), 0, 1); dirt = np.clip(dirt*.8+.62*pane[:, None], 0, 1); film = np.clip((noise(k, .31, 14)*.5+noise(k, 1.3, 15)*.5-.50)*7, 0, 1)[:, None]*np.clip(1.15-zz, .2, 1)[:, None]; col[k] = A([25, 34, 32])*(1-dirt*.6)+A([112, 134, 134])*(film*.62+.16)*(1-dirt*.5); RO[k] = .14+.50*film[:, 0]+.22*dirt[:, 0]
        k = is_('Eye'); RO[k] = .30; global EXTRA7; EXTRA7 = (HGT, RO)
    if n == 'isonade':
        k = is_('Body', 'Jaw', 'ArmL', 'ArmR'); m = k & (Y > 120) & (Y < 480) & (col[:, 2] > col[:, 0]*1.10) & (Z > 130); heal(m, k & ~m & (Y > 60) & (Y < 480) & (col[:, 0] > col[:, 2])); soft(k, 176, .4)
        k = is_('Body') & (Y < -205) & (Y > -372) & (Z < 212) & (nor[:, 2] < -.45) | is_('Jaw') & (nor[:, 2] > .45) & (Z > 168) & (Y < -196); d = np.clip((Y[k]+372)/130, 0, 1)[:, None]; col[k] = A([62, 62, 112])*(1-.72*d)*(.8+.3*noise(k, .2))[:, None]
        k = is_('Tongue'); col[k] = A([34, 32, 66])*(.7+.5*noise(k, .2))[:, None]; k = is_('TeethU', 'TeethD'); r = np.where(is_('TeethU')[k], (214-Z[k])/28, (Z[k]-182)/26).clip(0, 1)[:, None]; col[k] = A([112, 132, 148])*(1-r)+A([176, 188, 194])*r
        k = is_('Eye'); r = np.hypot(Y[k]+313, Z[k]-247); col[k] = A([150, 158, 156])*(1.05-.4*np.clip((r-4)/4, 0, 1))[:, None]
        k = is_('Hooks'); t = tri('tex_kumo', 3.1, k).mean(1, keepdims=True); t = np.clip(t/t.mean()-.55, 0, 1)*.55; col[k] = A([40, 54, 92])*(1-t)+A([128, 144, 160])*t; col[k] *= (.92+.2*noise(k, .12))[:, None]      # 錆びと、擦れて光る鉄。遠くからも見える
        rope(is_('Rope'), (52, 74, 84), .6); k = is_('ArmL', 'ArmR') & (Y < -150) & (Z < 34); f = np.clip((-Y[k]-np.interp(np.abs(X[k]), (122, 128, 158, 190, 222, 244), (150, 150, 174, 178, 164, 140))-4)/6, 0, 1)[:, None]; col[k] = col[k]*(1-f)+A([34, 38, 44])*(.8+.4*noise(k, .3))[:, None]*f; barn(is_('Barn'), (112, 140, 152))
    if n == 'funayurei':
        k = is_('Hat'); ins = nor[k, 2] < -.05; i = np.flatnonzero(k); a = np.arctan2(X[i], -(Y[i]+30)); R = np.hypot(X[i], Y[i]+30); st = .8+.24*np.sin(a*95+np.sin(R*.1))+.10*np.sin(a*41); q = A([70, 104, 126])*st[:, None]; f = np.clip(wt[i]*2, 0, 1)[:, None]*.8; col[i] = col[i]*f*1.3+q*1.2*(1-f); col[i[ins]] = (A([30, 42, 52])*st[:, None]*np.clip(R/170, .25, 1)[:, None])[ins]
        k = is_('Mino'); s_ = np.sin(np.arctan2(X, -(Y-12))*150+np.sin(Z*.03)*2)[k]; b = noise(k, .11, 1); tip = np.clip((640-Z[k])/150, 0, 1); col[k] = A([62, 82, 98])*(.62+.26*s_+.6*b-.2*tip)[:, None]
        col[is_('Void')] = A([7, 7, 8]); k = is_('Hood'); f = np.clip((np.hypot(X[k]/44, (Z[k]-762)/62)), 0, 1.2); col[k] = A([44, 50, 52])*(.35+.75*np.clip((f-.75)*3, 0, 1)*noise(k, .12, 1)+.15*np.sin(np.arctan2(X[k], -(Y[k]+20))*34))[:, None]; j = np.flatnonzero(k)[(f < .95) & (Y[k] < -44)]; col[j] = A([9, 9, 10])
        rope(is_('Rope', 'Obi', 'HatRope'), (58, 80, 96)); weed(is_('Weed')); k = is_('Ladle'); q_ = np.sin(X[k]*.5+Y[k]*.35+Z[k]*.06+np.sin(Z[k]*.08+X[k]*.03)*2); col[k] = A([46, 64, 88])*(.78+.14*q_+.3*noise(k, .07, 2))[:, None]; d = np.linalg.norm(pos[k]-A([-258, -246, 140]), axis=1); inn = (d < 72) & (((pos[k]-A([-258, -246, 140]))*nor[k]).sum(1) < 0); j = np.flatnonzero(k)[inn]; col[j] *= .5; j = np.flatnonzero(k)[~inn & (d > 78) & (np.abs((pos[k]-A([-236, -196, 200]))@A([-.36, -.48, -.80])) < 24) & (np.linalg.norm(pos[k]-A([-236, -196, 200]), axis=1) < 34)]; col[j] = A([60, 84, 98])
        k = is_('Robe', 'Skirt', 'SleeveL', 'SleeveR'); cr = col[:, 2]-col[:, 0]; m = k & ((cr > 14) & (Z > 420) | (lu < 16) | (lu > 128)); heal(m, k & ~m & (cr < 4)); k2 = is_('Robe', 'SleeveL', 'SleeveR', 'Skirt') & ((wt < .05)); t = tri('tex_nuno', 2.1, k2).mean(1); col[k2] = A([68, 60, 50])*(np.clip(t/t.mean(), .6, 1.4)*(.8+.4*noise(k2, .05)))[:, None]
        k = is_('Skirt', 'SleeveL', 'SleeveR'); cx = np.where(is_('Skirt')[k], 0, np.sign(X[k])*np.interp(Z[k], (372, 440, 520), (172, 166, 150))); cy = np.where(is_('Skirt')[k], 8, np.where(X[k] < 0, -22, 6)); j = np.flatnonzero(k)[nor[k, 0]*(X[k]-cx)+nor[k, 1]*(Y[k]-cy) < 0]; j = j[Z[j] < 470]; col[j] *= .45; k = is_('Skirt'); f = np.clip((250-Z[k])/110, 0, 1)[:, None]; col[k] = col[k]*(1-.4*f)+A([44, 50, 50])*.4*f; k = is_('ArmL', 'ArmR'); m = k & ((lu < 30) | (col[:, 0] > col[:, 2]+6)); heal(m, k & ~m)
    if n == 'bakegani':
        # 甲羅の後ろ：横の絵の甲羅を、縁の高さに合わせて背へ回す（後ろの絵は顔に見えるので使わない）。ひびの金継ぎは片側だけに寄る
        from ch7_shape import shellz, KLEG
        for c_ in 'LR': k = is_('Claw'+c_, 'Pinch'+c_); m = np.flatnonzero(k & (nor[:, 1] > -.12) & ((wt < .35) | (lu < 50) | (nor[:, 1] > .2))); g_ = np.flatnonzero(k & (nor[:, 1] < -.35)); col[m] = col[g_[cKDTree(pos[g_][:, [0, 2]]).query(pos[m][:, [0, 2]], k=3)[1]]].mean(1)*A([.80, .82, .86])      # ハサミの裏：同じ所の、表の色を写す
        T_ = crab_sheet(S); im = T_['side']; im = im[tuple(ndi.distance_transform_edt(~ndi.binary_erosion(S['m_side'], iterations=3), return_distances=False, return_indices=True))].astype(np.float32); smp = lambda x, y: np.stack([ndi.map_coordinates(im[..., i], [y, x], order=1, mode='nearest') for i in range(3)], 1)
        k = is_('Shell'); f = np.clip((nor[k, 1]-.05)/.3, 0, 1)*np.clip((Y[k]-30)/50, 0, 1); ys = np.where(f > 0, X[k]*.66-8, np.clip(Y[k], -150, 128)); rz = shellz(Y[k]); r2 = shellz(ys); tx = quilt([T_['side'][528:588, 232:392], T_['side'][426:488, 332:394], T_['front'][428:486, 364:462]], 520, 660); uu, vv = X[k]+260, Y[k]*.9+(500-Z[k])*.7*np.tanh(Y[k]/40)+270; qb = np.stack([ndi.map_coordinates(tx[..., i], [np.clip(vv, 0, 658), uu], order=1, mode='nearest') for i in range(3)], 1); up = np.clip((Z[k]-rz)/(500-rz), -1, .95); dn = np.clip((rz-Z[k])/(rz-262), 0, .92); top = 468-np.clip(np.abs(ys)-70, 0, 200)*.45; zs = np.where(up > 0, r2+up*(top-r2), r2-dn*(r2-296)); q = smp(330+ys, 900-zs); bk = np.clip((Y[k]-34)/40, 0, 1)*np.clip((nor[k, 1]+.12)/.25, 0, 1); bk = np.maximum(bk, np.clip((nor[k, 2]-.62)/.2, 0, 1))*np.clip((Z[k]-rz)/8+1, 0, 1); n1, n2 = np.clip(noise(k, .024, 2)*1.6-.3, 0, 1)[:, None], np.clip(noise(k, .041, 5)*1.8-.5, 0, 1)[:, None]; qb = qb*(.62+.32*n1)*(A([.98, 1.02, 1.04])*(1-n2)+A([.86, .88, 1.10])*n2); q = q*(1-bk[:, None])+qb*bk[:, None]; bk0, kk0 = bk, k; b = 1-np.clip((wt[k]-.02)/.2, 0, 1); f = np.maximum(np.maximum(f, b), bk)[:, None]; col[k] = col[k]*(1-f)+q*f
        rg = np.random.default_rng(21); k = kk0; p = np.c_[X[k], (Y[k]+500-Z[k])*.78]; bk0 = bk0*np.clip((Y[k]-10)/20, 0, 1); d, dark = np.full(len(p), 1e3), np.full(len(p), 1e3)      # ひび。片側に寄せて、左右そろえない
        def crack(a, h, l, dep, arr):
            pt = A(a, float)
            for _ in range(int(l/12)):
                h += rg.uniform(-.6, .6); q_ = pt+12*A([np.cos(h), np.sin(h)]); v = q_-pt; np.minimum(arr, np.linalg.norm(p-pt-np.clip((p-pt)@v/144, 0, 1)[:, None]*v, axis=1), out=arr); pt = q_
                if dep and rg.random() < .16: crack(pt, h+rg.choice([-1, 1])*rg.uniform(.7, 1.2), l*.45, dep-1, arr)
        crack((58, 60), 1.35, 150, 2, d); crack((58, 60), -.5, 60, 1, d); crack((-104, 120), 1.9, 60, 1, d); crack((58, 60), 2.7, 130, 1, dark); crack((-40, 130), 1.2, 90, 1, dark); e = (np.exp(-(np.minimum(d, dark)/3.2)**2)*bk0)[:, None]; col[k] *= 1-.6*e; e = (np.clip((2.-d)/.8, 0, 1)*bk0)[:, None]; col[k] = col[k]*(1-e)+A([92, 150, 178])*e
        k = is_('Shell') & (Z < 292); f = np.clip((292-Z[k])/22, 0, 1)[:, None]; t = tri('tex_kara', 1.7, k).mean(1); col[k] = col[k]*(1-f)+A([42, 54, 68])*np.clip(t/t.mean(), .6, 1.4)[:, None]*f
        for i, L in enumerate(KLEG):      # 脚：横の絵の真ん中の脚（まっすぐ見えている一本）を、どの脚にも巻く
            k = is_(f'Leg{i+1}L', f'Leg{i+1}R'); c_, k_, j_, t_ = A(L, float); zz = A([0, t_[2], j_[2], k_[2]+1, 500]); ax_ = [np.interp(Z[k], zz, [t_[a], t_[a], j_[a], k_[a], k_[a]]) for a in (0, 1)]; dx, dy = np.abs(X[k])-ax_[0], Y[k]-ax_[1]; o = A([k_[0]-c_[0], k_[1]-c_[1]]); o /= np.linalg.norm(o); lat = -dx*o[1]+dy*o[0]; ou = dx*o[0]+dy*o[1]; an = np.arctan2(lat, ou); an = np.where(np.abs(an) > np.pi/2, np.sign(an)*(np.pi-np.abs(an)), an)/(np.pi/2); z_ = np.clip(Z[k]*288/k_[2], 6, 286); hw = np.interp(z_, (6, 40, 52, 105, 118, 200, 286), (2, 7, 12, 13, 16, 18, 21)); cx = np.interp(z_, (0, 288), (328, 343)); f = np.clip((286-Z[k])/16, 0, 1)*np.clip((ou+34)/10, 0, 1); f = f[:, None]; col[k] = col[k]*(1-f)+smp(cx+an*hw, 900-z_)*f
        k = is_('Eye'); col[k] = A([176, 178, 172])*(.55+.5*np.clip(nor[k]@A([0, -.7, .5]), 0, 1))[:, None]; rope(is_('Rope'), (62, 86, 102)); barn(is_('Barn'), (104, 122, 132)); col[is_('Feeler')] = A([38, 46, 74])
        k = ~is_('Eye', 'Rope', 'Barn', 'Shell'); m = k & (lu > 185); heal(m, k & ~m); soft(k, 130, .4); k = ~is_('Eye', 'Rope', 'Barn', 'Hole'); col[k] = col[k]*A([.85, .87, .91])
    return np.clip(col, 0, 255)
