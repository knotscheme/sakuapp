"""七章の妖怪の色。make_mob.py から使う。project: 三面図を、描かれた向き（海坊主の真ん中は斜め 37 度）から写す / paint: 写らない所と小物を塗る。色は BGR。"""
import os, cv2, numpy as np
from scipy import ndimage as ndi
from scipy.spatial import cKDTree
from sculpt import raster
TEX = None      # 絵の上の位置（make_mob が入れる）
EXTRA7 = None      # paint が残す、凹凸と照り
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); A = np.array
sw = lambda a, *p: np.any([np.char.startswith(a, q) for q in p], 0)
# 絵, 向き（度。0 前・90 本人の左・180 後ろ）, 中心, 左右を返すか, 強さ
CAM = dict(umibozu=(('front', 0, 360, 0, 1.), ('side', 37, 332, 0, .8), ('side', 37, 332, 1, .25), ('back', 180, 333, 0, 1.)),
           isonade=(('front', 0, 290, 0, 1.), ('side', 90, 400, 0, 1.), ('side', 90, 400, 1, 1.), ('back', 180, 247, 0, .3)),
           funayurei=(('front', 0, 383, 0, 1.), ('side', 90, 365, 0, 1.), ('side', 90, 365, 1, .9), ('back', 180, 307, 0, 1.)),
           bakegani=(('front', 0, 350, 0, 1.), ('side', 90, 330, 0, 1.), ('side', 90, 330, 1, 1.), ('back', 180, 335, 0, 1.)))
OWN = dict(umibozu=('Hole', 'Eye', 'Rope', 'Glass', 'Float', 'Net', 'Chain', 'Plank', 'Weed', 'Barn', 'Water', 'Foam', 'WebL', 'WebR'), isonade=('Hole', 'Eye', 'TeethU', 'TeethD', 'Tongue', 'Hooks', 'Rope', 'Barn'), funayurei=('Void', 'HatRope', 'Rope', 'Weed', 'Mino', 'Ladle', 'Obi'), bakegani=('Hole', 'Eye', 'Rope', 'Barn', 'Feeler'))
import ch8_paint; CAM.update(ch8_paint.CAM8); OWN.update(ch8_paint.OWN8)      # 八章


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
    acc = np.zeros((len(pos), 3), np.float32); wt = np.zeros(len(pos), np.float32); own = np.isin(nm, OWN[n]); fl = ~np.isin(I.round().astype(int), [names.index(q) for q in OWN[n] if q in names]); F2 = F[fl[F[:, 0]]] if n in ('umibozu', 'isonade', 'bakegani', 'bakedanuki', 'ungaikyo', 'nue') else F
    for k, deg, cx, mir, a in CAM[n]:
        t = np.radians(deg); c, s = np.cos(t), np.sin(t); m = A([-1, 1, 1.]) if mir else A([1, 1, 1.]); im, ms = S[k], ndi.binary_erosion(S['m_'+k], iterations=5); im = im[tuple(ndi.distance_transform_edt(~ms, return_distances=False, return_indices=True))].astype(np.float32); W_ = 1500
        def cam(p): q = p*m; d_ = q[:, 1]*c-q[:, 0]*s; return np.stack([W_/2+q[:, 0]*c+q[:, 1]*s, 1070-q[:, 2]-ch8_paint.lift(n, d_, q[:, 2])], 1), d_
        uv, d = cam(P.astype(float)); zb = raster(uv, d, F2[:, ::-1] if mir else F2, np.zeros((len(P), 1)), W_, 1090)[0]; q, qd = cam(pos.astype(float)); z = ndi.map_coordinates(ndi.minimum_filter(zb, 3), [q[:, 1], q[:, 0]], order=1, mode='nearest')
        N_ = nor*m; face = np.clip(-N_[:, 1]*c+N_[:, 0]*s, 0, 1); w = np.clip((face-.12)/.88, 0, 1)**2.6*np.clip(1-(qd-z-7)/7, 0, 1)*a; x, y = q[:, 0]-W_/2+cx, g-(1070-q[:, 1]); w, x, y = tune(n, k, deg, mir, nm, pos, nor, w, x, y); w = np.where(own, 0, w)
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
    if n in ch8_paint.CAM8: return ch8_paint.tune(n, k, deg, mir, nm, pos, nor, w, x, y)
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
    if n in ch8_paint.CAM8: return ch8_paint.paint(n, nm, pos, nor, col, wt, S, c)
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
    def grain(k, f, s=0):      # ざらざら：波の形が見えない、乱れたむら。平均 .5
        v = np.random.default_rng(100+s).random((40, 40, 40), np.float32); return ndi.map_coordinates(v, (pos[k]*f+[7.3, 3.1, 5.7]).T, order=1, mode='grid-wrap')
    def barn(k, hi=(132, 154, 164)): col[is_('Hole')] = A([16, 20, 24]); f = np.clip(nor[k, 2]*.2+.8, .5, 1); col[k] = A(hi, float)*(f*(.72+.45*noise(k, .55)))[:, None]
    def weed(k): col[k] = (A([22, 36, 36])*(1-noise(k, .06)[:, None])+A([28, 56, 60])*noise(k, .06)[:, None])*(.8+.4*noise(k, .4, 2))[:, None]
    if n == 'umibozu':
        cr = col[:, 2]-col[:, 0]; k = is_('Body', 'ArmL', 'ArmR'); m = k & ((cr > 17) & (lu > 34) | (lu > 150)); g_ = k & ~m & (cr < 12); heal(m & (wt < 9), g_)      # 絵の縄・灯籠・貝は、形で作った物に任せて、体からは消す
        sk = is_('Body', 'ArmL', 'ArmR', 'Head', 'Skirt'); k = np.flatnonzero(is_('Body', 'ArmL', 'ArmR', 'Head', 'Lid')); hd = is_('Head', 'Lid')[k]; p = pos[k]; HGT = np.zeros(len(pos), np.float32); RO = np.full(len(pos), .82, np.float32)
        # 肌：濡れた岩の黒。青黒と緑がかった暗さがまだらに混ざり、細かいざらつき・浅い傷・白い点が乗る。大きなひびは作らない
        l0 = col[k].mean(1, keepdims=True); tr = cKDTree(p[::7]); l1_ = np.median(l0[::7, 0][tr.query(p, 24, workers=1)[1]], 1)[:, None]; l0 = l1_*.6+l0*.4; ax_ = np.abs(p[:, 0]); n_ = nor[k]; arm = sw(nm[k], 'Arm')
        big, mid = grain(k, .022, 1)*.6+grain(k, .05, 2)*.4, grain(k, .11, 3)*.55+grain(k, .23, 4)*.45; fine = grain(k, .48, 5)*.45+grain(k, .95, 6)*.55; blot = np.clip((grain(k, .034, 7)*.5+grain(k, .085, 8)*.3+grain(k, .21, 9)*.2-.44)*5.5, 0, 1)
        lum = (np.minimum(l0[:, 0], 40+(l0[:, 0]-40)*.2)*.22+5.2)*(.50+1.0*mid)*(.62+.76*fine); col[k] = lum[:, None]*(A([1.42, 1.0, .76])*(1-blot[:, None])+A([.70, 1.28, 1.02])*blot[:, None])
        flow = np.where(arm, p[:, 1]*.34+ax_*.36+p[:, 2]*.13, p[:, 2]*.30-ax_*.34)+2.6*grain(k, .035, 10)+1.0*grain(k, .10, 11); line = np.exp(-((np.abs(np.sin(flow))/.16)**2))*np.clip((grain(k, .05, 12)-.46)*5, 0, 1)*(~hd)      # 筋肉の流れに沿う、細いしわ
        fl2 = np.where(arm, p[:, 1]*.62-ax_*.50+p[:, 2]*.26, p[:, 2]*.72+ax_*.22)+2.2*grain(k, .07, 13); line2 = np.exp(-((np.abs(np.sin(fl2))/.22)**2))*np.clip((grain(k, .075, 14)-.52)*5, 0, 1)*(~hd)
        # 胸板：平たい板の下の縁と、脇から胸へ走る筋
        che = (nm[k] == 'Body')*(p[:, 1] < -30); zc = 408+34*(ax_/130)**2; edge = np.exp(-((p[:, 2]-zc)/9.)**2)*che*np.clip((ax_-26)/20, 0, 1)*np.clip((142-ax_)/16, 0, 1); an_ = np.arctan2(p[:, 2]-540, ax_-168); fib = (.5+.5*np.sin(an_*31+7*grain(k, .035, 15)+3*grain(k, .10, 22)))*np.clip((grain(k, .045, 23)-.40)*4, 0, 1)*che*np.clip((p[:, 2]-zc)/14, 0, 1)*np.clip((560-p[:, 2])/30, 0, 1)
        brow = sum(np.exp(-((p[:, 2]-z0-1.6*(grain(k, .06, 16)-.5)*4+.0035*p[:, 0]**2)/1.05)**2)*np.clip((w0-ax_)/12, 0, 1)*v0 for z0, w0, v0 in ((649, 26, .7), (655, 36, 1.), (662, 40, .8), (670, 30, .5)))*hd*(p[:, 1] < -150)      # 額の細いしわ
        pl = che*np.clip((p[:, 2]-zc)/26, 0, 1)*np.clip((ax_-8)/22, 0, 1)*np.clip((150-ax_)/30, 0, 1)*np.clip((560-p[:, 2])/60, 0, 1)      # 平たい胸板の一枚ぶんの厚み（真ん中の溝と下の縁が影になる）
        wr = np.clip(line*.7+line2*.5, 0, 1); d_e = np.sqrt((ax_-39)**2+((p[:, 2]-612)*1.10)**2); fr = hd*(p[:, 1] < -160); hole = np.clip(np.exp(-(d_e/37.)**2.6)+.30*np.exp(-((p[:, 2]-616)/26.)**2)*np.exp(-(ax_/46.)**4), 0, 1)*fr; over = np.exp(-((ax_-40)/33)**2-((p[:, 2]-633)/15)**2)*fr; hole = np.clip(hole+.75*over, 0, 1)      # 目のまわりの、広く暗いくぼみ。上は、もう一段暗く
        d_f = d_e/12.+.9*(grain(k, .07, 24)-.5); fold = sum(np.exp(-((d_f-q)/s_)**2)*v*np.clip((grain(k, .05, 25+i_)-.34)*5, 0, 1) for i_, (q, v, s_) in enumerate(((1.42, 1., .05), (1.60, .7, .035), (1.92, .8, .07), (2.3, .5, .05))))*fr
        # 照り：額・肩・腕に広く。ふちは、水がはじけたように乱れる
        g_h = np.exp(-((ax_/37)**2+((p[:, 2]-690)/24)**2)**1.3)*(p[:, 1] < -110)+.8*np.exp(-(((ax_-69)/12)**2+((p[:, 2]-636)/36)**2)**1.2)*(p[:, 1] < -105); lit = np.clip(.72*n_[:, 2]+.45*np.abs(n_[:, 0])*arm+.10, 0, 1); gl = np.where(hd, g_h, np.clip((lit-.30)/.5, 0, 1)*np.where(arm | (p[:, 2] > 520), 1, .5)*(.5+.6*big))
        rag = grain(k, .06, 17)*.34+grain(k, .16, 18)*.33+grain(k, .42, 19)*.33; q_ = np.clip((gl+1.25*(rag-.5)-.24)/.42, 0, 1)*np.clip(gl*5, 0, 1); gl = q_*q_*(3-2*q_)*(1-.5*wr)*(1-.9*hole)*(.72+.5*(fine-.5)*2*.4)
        col[k] *= ((1-.34*wr)*(1-.36*brow)*(1-.93*hole)*(1-.42*np.clip(fold, 0, 1))*(1-.55*edge)*(1-.30*fib)*(1+.30*pl))[:, None]; col[k] = col[k]*(1-.40*gl[:, None])+A([112, 104, 95])*(.35+1.3*fine[:, None])*.40*gl[:, None]
        alg = np.clip((grain(k, .028, 20)*.6+grain(k, .09, 21)*.4-.54)*5, 0, 1)*(~hd)*np.clip(n_[:, 2]*.7+.6, 0, 1); col[k] = col[k]*(1-.40*alg[:, None])+A([17, 31, 29])*(.6+.8*fine[:, None])*.40*alg[:, None]      # 薄い藻
        HGT[k] = np.where(hd, 1.4, 3.8)*(fine-.5)+np.where(hd, .7, 2.0)*(mid-.5)*.6-.6*brow-1.3*wr-.8*fold-7*edge+5*pl-2.2*fib; RO[k] = np.where(hd, .54, .52)-np.where(hd, .24, .22)*gl+.12*wr+.14*(fine-.5)+.40*hole+.06*alg
        rg = np.random.default_rng(31); tp_ = cKDTree(p)      # 浅い傷と、白い点（塩・小さな貝の跡）
        for j in rg.choice(len(p), 420, replace=False):
            n1 = n_[j]; t_ = np.cross(n1, rg.normal(size=3)); t_ /= np.linalg.norm(t_)+1e-9; L_ = rg.uniform(4, 17); i_ = A(tp_.query_ball_point(p[j], L_)); q = p[i_]-p[j]; u = q@t_; d = np.linalg.norm(q-u[:, None]*t_-(.012*u**2)[:, None]*np.cross(n1, t_), axis=1); m = np.exp(-(d/.62)**2)*np.clip((L_-np.abs(u))/4, 0, 1)*rg.uniform(.25, .75)*(.55 if hd[j] else 1); col[k[i_]] += A([58, 60, 58])*m[:, None]; HGT[k[i_]] -= 1.2*m
        for j in rg.choice(len(p), 900, replace=False):
            if hd[j] and rg.random() < .5: continue
            r_ = rg.uniform(.5, 1.5)**1.4; i_ = A(tp_.query_ball_point(p[j], r_*2.2)); m = np.exp(-(np.linalg.norm(p[i_]-p[j], axis=1)/r_)**4)*rg.uniform(.35, .95); col[k[i_]] = col[k[i_]]*(1-m[:, None])+A([142, 152, 152])*m[:, None]; HGT[k[i_]] += .8*m
        k = is_('Eye'); r = np.hypot(np.abs(X[k])-39.5, Z[k]-612.5)/13.; col[k] = A([196, 203, 209])*(1.05-.34*np.clip(r, 0, 1.2)**2.4)[:, None]*(1-.09*np.exp(-((r-.46)/.12)**2))[:, None]*(1-.42*np.clip((Z[k]-616)/9, 0, 1))[:, None]+A([-14, -10, 14])*np.clip((r-.5)*2., 0, 1)[:, None]
        k = is_('Skirt'); col[k] = np.minimum(col[k]*.62, 58); f = np.clip((150-Z[k]+16*np.sin(X[k]*.08)+10*np.sin(Y[k]*.11))/60, 0, 1)[:, None]; a_ = np.arctan2(Y[k]/138, X[k]/170); vs = .5+.5*np.sin(a_*118+2.4*np.sin(a_*19)+.4*np.sin(Z[k]*.06)); fo = np.clip((vs-.74)/.2, 0, 1)*np.clip((noise(k, .07, 3)-.3)*2.2, 0, 1)*np.clip((noise(k, .5, 5)-.25)*2, 0, 1)*f[:, 0]; col[k] = col[k]*(1-f)+A([22, 20, 9])*(.6+.6*noise(k, .1, 1))[:, None]*f; RO[k] = .76-.14*f[:, 0]; HGT[k] = .7*(noise(k, .5, 2)-.5)+1.6*(vs-.5)*f[:, 0]; col[k] = col[k]*(.7+.6*vs*f[:, 0]+.3*(1-f[:, 0]))[:, None]*(1-fo[:, None]*.7)+A([170, 176, 164])*fo[:, None]*.7; RO[k] += .3*fo
        # 水：暗い青緑。落ちる筋の芯は暗く、縁と砕けた所だけ白い泡
        k = is_('Water'); r_ = np.hypot(X[k]/170, Y[k]/138); a_ = np.arctan2(Y[k]/138, X[k]/170); fall = np.clip((Z[k]-9)/10, 0, 1); n1, n2, n3 = noise(k, .16, 5), noise(k, .47, 2), noise(k, 1.15, 8)
        vs = .5+.5*np.sin(a_*92+2.1*np.sin(a_*17)+.5*np.sin(Z[k]*.045)); vein = np.clip((vs-.80)/.18, 0, 1)*np.clip((noise(k, .06, 3)-.34)*2.6, 0, 1); cr_ = np.clip((Z[k]-26)/16, 0, 1)*np.clip((62-Z[k])/14, 0, 1)*np.clip((r_-.96)/.03, 0, 1)*np.clip((n2*.55+n3*.55-.42)*5, 0, 1); foam_f = np.clip(.8*cr_+vein*.95*np.clip((n2-.3)*2.5, .1, 1)+np.clip((30-Z[k]+16*n1)/22, 0, 1)*np.clip((n2*.5+n3*.6-.60)*9, 0, 1), 0, 1)
        lace = np.exp(-((np.abs(np.sin(r_*15+2.4*np.sin(a_*5+r_*4)+1.5*np.sin(a_*13))))/.16)**2)*np.clip((n1*.5+n2*.5-.40)*4, 0, 1); rim = np.exp(-((r_-1.18-.05*np.sin(a_*11))/.075)**2)*np.clip((n2*.55+n3*.55-.52)*8, 0, 1); foam_p = np.clip(lace*.55*np.clip((1.62-r_)/.3, .15, 1)+1.25*rim, 0, 1)
        fo = (foam_f*fall+foam_p*(1-fall))[:, None]*(.55+.45*n3[:, None]); deep = A([25, 23, 9])*(.55+.55*n1+.22*(1-vs)*fall)[:, None]; deep = deep*(1-.25*np.clip((r_-1.2)/.4, 0, 1))[:, None]; col[k] = deep*(1-fo)+A([204, 208, 198])*fo; RO[k] = .36+.10*n2+.42*fo[:, 0]; HGT[k] = 1.1*(vs-.5)*fall+.8*fo[:, 0]+.5*(n2-.5)
        k = is_('Foam'); col[k] = A([226, 230, 222])*(.80+.24*noise(k, .5, 4))[:, None]; RO[k] = .62
        # 縄・板・網：潮で黒ずみ、下ほど湿っている
        damp = lambda k: np.clip(1.06-.34*np.clip((330-Z[k])/250, 0, 1)-.42*np.clip((noise(k, .045, 6)-.42)*2.4, 0, 1), .34, 1.05)
        import uv7      # 縄：三つ撚り。絵の横が周り、縦が長さ（より目四つ分）
        for v_, (x0, y0, w0, h0) in enumerate(uv7.TILE['Rope']):
            k = is_('Rope') & (TEX[:, 0] > x0-.002) & (TEX[:, 0] < x0+w0+.002); a_, b_ = (TEX[k, 0]-x0)/w0, (TEX[k, 1]-y0)/h0; tp = 2*np.pi; f = (3*a_+4*b_+.03*np.sin(tp*(5*a_+3*b_))) % 1; up = np.sqrt(np.clip(1-(2*f-1)**2, 0, 1)); fib = .5+.5*np.sin(tp*(15*a_+20*b_)+.35*np.sin(tp*(4*a_-3*b_))); fi2 = .5+.5*np.sin(tp*(21*a_+29*b_)+.5*np.sin(tp*(7*a_+2*b_))); sp = .5+.25*(np.sin(tp*(2*a_+b_)+.7+v_)+np.sin(tp*(3*a_-2*b_)+2.1*v_)); hue = A(((44, 70, 96), (38, 64, 82), (32, 52, 68))[v_], float)
            col[k] = hue*((.17+.95*up**1.2)*(.86+.14*fib+.06*fi2)*(.84+.30*sp))[:, None]; gm = np.clip((sp-.5)*3, 0, 1)*(.12, .42, .30)[v_]*(1-.4*up); col[k] = col[k]*(1-gm[:, None])+A([28, 52, 46])*gm[:, None]; HGT[k] = 12.*up+.5*fib+.2*fi2; RO[k] = (.60, .62, .44)[v_]+.12*fib-.10*up; col[k] = col[k]*(1-.30*np.clip((np.sin(tp*(a_+2*b_)+2.3*v_)*.5+np.sin(tp*(2*a_-b_)+1.1)*.5-.1)*2, 0, 1))[:, None]
        k = is_('Net'); tex(k, 'tex_ito', 2., (62, 92, 106), .4); col[k] *= (.55+.45*damp(k))[:, None]; RO[k] = .76; k = is_('Chain'); e_ = noise(k, .5)[:, None]; col[k] = A([26, 38, 66])*(.7+.5*e_)+A([14, 34, 62])*np.clip((e_-.55)*2.5, 0, 1); RO[k] = .82
        # 板：木目は長さに沿う。割れ目は暗く、角は擦れて明るい茶
        ita = cv2.GaussianBlur(np.random.default_rng(5).normal(size=(256, 512)).astype(np.float32), (0, 0), 34, sigmaY=1.5); it2 = cv2.GaussianBlur(np.random.default_rng(6).normal(size=(256, 512)).astype(np.float32), (0, 0), 60, sigmaY=3.); ita, it2 = [(q-q.mean())/q.std() for q in (ita, it2)]
        for v_, (x0, y0, w0, h0) in enumerate(uv7.TILE['Plank']):
            k = is_('Plank') & (TEX[:, 0] > x0-.002) & (TEX[:, 0] < x0+w0+.002); a_, b_ = np.clip((TEX[k, 1]-y0)/h0, 0, 1), np.clip((TEX[k, 0]-x0)/w0, 0, 1); s_ = lambda q: ndi.map_coordinates(np.roll(q, 80*v_, 0), [a_*255, b_*511], order=1); g1, g2 = s_(ita), s_(it2); edge = np.min([np.abs(a_-q) for q in (.02, .46, .49, .52, .96)], 0); worn = np.exp(-(edge/.014)**2); crk = np.clip((-g1-.9)*1.4, 0, 1)
            col[k] = A(((62, 92, 128), (54, 80, 116), (70, 98, 126))[v_], float)*((.72+.09*g1+.11*g2)*(1-.60*crk))[:, None]*(1-.30*worn[:, None]); end = np.exp(-((b_-.08)/.05)**2); col[k] *= (1-.25*end)[:, None]; HGT[k] = 1.7*np.clip(g1, -2, 2)-5.*crk; RO[k] = .74
        k = is_('Weed'); u_ = noise(k, .05, 1)[:, None]; b_ = noise(k, .5, 2)[:, None]; col[k] = (A([18, 38, 35])*(1-u_)+A([25, 59, 58])*u_)*(.6+.7*b_); RO[k] = .60-.12*b_[:, 0]; HGT[k] = .6*(b_[:, 0]-.5)
        k = is_('Barn'); barn(k, (13, 16, 18)); g1, g2 = grain(k, .75, 40), grain(k, .16, 41); col[k] = A([158, 171, 178])*((.70+.34*np.clip(nor[k, 2]*.5+.5, 0, 1))*(.80+.36*g1)*(1-.34*np.clip((g2-.55)*4, 0, 1)))[:, None]; HGT[k] = 2.4*(g1-.5); RO[k] = .93; k = is_('Hole'); col[k] = A([13, 16, 18]); RO[k] = .95
        k = is_('Float'); col[k] = A([74, 104, 68])*(.7+.5*np.clip(nor[k, 2]*.5+.5, 0, 1))[:, None]+A([70, 80, 70])*(np.clip(nor[k]@A([-.4, -.6, .7]), 0, 1)**14)[:, None]
        k = is_('Float'); RO[k] = .28; col[k] = col[k]*.85
        k = is_('WebL', 'WebR'); vn = np.clip((noise(k, .16, 6)-.62)*5, 0, 1); col[k] = A([92, 118, 128])*(.72+.45*noise(k, .10, 2)+.10*noise(k, .8, 4))[:, None]*(1-.22*vn)[:, None]; RO[k] = .46; HGT[k] = .5*(noise(k, .3, 8)-.5)
        # 灯籠：赤茶に錆びた鉄。明るい錆・黒ずみ・赤錆の三色がまだらに混ざる
        k = is_('Lantern'); an = np.arctan2(Y[k]+160, X[k]); zl = Z[k]-330; rl = np.hypot(X[k], Y[k]+160); b_, e_, s_ = grain(k, .07, 30)[:, None], grain(k, .8, 31)[:, None], grain(k, .24, 32)[:, None]; m1 = np.clip((b_*.45+s_*.4+e_*.15-.50)*6, 0, 1); m2 = np.clip((e_*.2+s_*.35+(1-b_)*.45-.45)*7, 0, 1); col[k] = A([25, 42, 76])*(.70+.55*e_); col[k] = col[k]*(1-m1*.75)+A([34, 62, 122])*(.7+.5*e_)*m1*.75; col[k] = col[k]*(1-m2*.85)+A([17, 20, 29])*m2*.85; RO[k] = .80+.10*e_[:, 0]; HGT[k] = 1.7*(e_[:, 0]-.5)+1.4*m1[:, 0]-1.6*m2[:, 0]
        win = (zl > 67.5) & (zl < 78.5) & (np.abs((an/(2*np.pi)*12) % 1-.5) < .30) & (rl > 20) & (np.abs(nor[k, 2]) < .8); rim_ = (zl > 65.5) & (zl < 80.5) & (np.abs((an/(2*np.pi)*12) % 1-.5) < .38) & ~win; dot = np.hypot((an+np.pi/2)*40, (zl-55)*1.3) < 4.6; col[k] = np.where((win | dot)[:, None], A([9, 10, 12.]), np.where(rim_[:, None], col[k]*1.12, col[k])); HGT[k] = np.where(win | dot, -7., HGT[k]); RO[k] = np.where(win | dot, .95, RO[k])
        # 灯籠のガラス：曇り、煤と潮の汚れが、縁と下に溜まる
        k = is_('Glass'); zz = (Z[k]-Z[k].min())/max(np.ptp(Z[k]), 1); n1, n2, n3 = noise(k, .07, 2), noise(k, .19, 5), noise(k, .6, 1); dirt = np.clip(1.25*(1-zz)**2+.9*np.clip((zz-.78)/.22, 0, 1)+1.5*(n1*.6+n2*.4-.46)+.25*(n3-.5), 0, 1)[:, None]; an = np.arctan2(Y[k]-Y[k].mean(), X[k])/(2*np.pi)*8; pane = np.maximum(1-np.abs((an+.5) % 1-.5)*2/.34, 1-np.min([np.abs(Z[k]-q) for q in (292, 330)], 0)/8.); pane = np.clip(pane+.7*(n2-.5), 0, 1); dirt = np.clip(dirt*.8+.62*pane[:, None], 0, 1); film = np.clip((noise(k, .31, 14)*.5+noise(k, 1.3, 15)*.5-.50)*7, 0, 1)[:, None]*np.clip(1.15-zz, .2, 1)[:, None]; col[k] = A([25, 34, 32])*(1-dirt*.6)+A([112, 134, 134])*(film*.62+.16)*(1-dirt*.5); RO[k] = .14+.50*film[:, 0]+.22*dirt[:, 0]; wk = np.exp(-(np.hypot(X[k]/7., (Z[k]-332)/15.))**2)*(Y[k] < -160); col[k] = col[k]*(1-.35*wk[:, None])+A([132, 158, 164])*.35*wk[:, None]
        k = is_('Eye'); RO[k] = .22; global EXTRA7; EXTRA7 = (HGT, RO)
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
