"""六章の妖怪の色。make_mob.py から使う。view: 絵の写し方を部品ごとに直す / paint: 写らない所と、絵に無い小物を塗る。色は BGR。"""
import os, cv2, numpy as np
from scipy import ndimage as ndi
from scipy.spatial import cKDTree
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); A = np.array
sw = lambda a, *p: np.any([np.char.startswith(a, q) for q in p], 0)


def near(p, Q):
    Q = A(Q, float); return np.min([np.linalg.norm(p-a-np.clip((p-a)@(b-a)/((b-a)@(b-a)), 0, 1)[:, None]*(b-a), axis=1) for a, b in zip(Q[:-1], Q[1:])], 0)


def view(n, v, nm, pos, nor, x, y, w, c):
    sd = v in ('left', 'right'); X, Y, Z = pos.T; g = y+Z
    def shift(k, z, own, img):      # 絵の手足は前後にずれて描かれている：中心どうしを合わせて写す
        nonlocal x; x = np.where(k, Y-np.interp(Z, z, own)+np.interp(Z, z, img), x)
    if n == 'nunobito':
        if sd:
            shift(sw(nm, 'Leg'), (0, 30, 60, 100, 180, 265, 340), (18, 40, 50, 48, 24, -10, -6), (408, 425, 455, 448, 420, 383, 385)); shift(sw(nm, 'Arm'), (160, 200, 260, 320, 390, 480), (-128, -126, -118, -106, -78, -34), (300, 305, 300, 292, 318, 355))
            w = np.where(np.isin(nm, ('Robe', 'Chest')) & (Y > -95) & (Y < 45) & (Z < 770), w*.0005, w); w = np.where((nm == 'Skirt') & (Y < 20), w*.0005, w); w = np.where((nm == 'Obi') & (np.abs(Y) < 60), 0, w); w = np.where((nm == 'Head') & (Y < -215) & (np.abs(nor[:, 1]) > .5), w*.2, w)
        else: w = np.where(sw(nm, 'Sleeve') & (np.abs(X) < 104) | sw(nm, 'Arm') & (np.abs(X) < 125), w*.001, w); w = np.where((nm == 'Robe') & (np.abs(X) > 90), w*.01, w); w = np.where((nm == 'Chest') & (v == 'back'), 0, w)
    if n == 'teshoji': w = np.where(sd | np.isin(nm, ('Frame', 'Lattice', 'Board', 'Flaps')), 0, w); w = np.where(sw(nm, 'Arm', 'Leg') & (np.abs(nor[:, 1]) < .3), w*.02, w); w = np.where((nm == 'Paper') & (v == 'front') & ((nor[:, 1] > -.12) | (np.hypot(X, Z-530) > 165)), 0, w); w = np.where((nm == 'Paper') & (v == 'back'), 0, w)
    if n == 'yanushi':
        own = np.isin(nm, ('Thatch', 'Thatch2', 'Straw', 'House', 'Shoji', 'LampL', 'LampR', 'Rope', 'Strips', 'Beam'))
        if sd: shift(sw(nm, 'Leg'), (0, 60, 130, 240, 330), (0, 45, 45, 8, 30), (500, 545, 520, 440, 440)); w = np.where((nm == 'Body') & (Y > -30) & (Y < 100) | (nm == 'Body') & (Y > 120) | np.isin(nm, ('ArmR', 'Apron', 'Tail')), w*.0005, w); shift(nm == 'ArmL', (250, 300, 360, 430, 495, 650), (-22, -8, 8, 38, 52, 18), (320, 335, 350, 375, 395, 355))
        else: w = np.where((nm == 'Body') & (np.abs(X) > 118) & (Z > 480), w*.01, w); w = np.where((nm == 'Body') & (v == 'back') & (Z > 430), 0, w); w = np.where((nm == 'ArmR') & (Z < 270), w*.02, w)
        w = np.where(own, 0, w)
    if n == 'gashadokuro':
        w = np.where(~np.isin(nm, ('Skull', 'Jaw')) | (v == 'back'), 0, w)
        if sd: w = np.where(np.abs(nor[:, 0]) < .55, w*.05, w)
        if v == 'front': w = np.where(np.abs(nor[:, 1]) < .35, 0, w)
    return x, y, w


def paint(n, nm, pos, nor, col, wt, S, c, load):
    X, Y, Z = pos.T; is_ = lambda *a: np.isin(nm, a); lu = col.mean(1); cr = col.max(1)-col.min(1); rg = np.random.default_rng(1)
    def tri(f, s, k):
        t = cv2.imread(f'{ROOT}/art/raw/{f}.jpg').astype(np.float32); h, w = t.shape[:2]; p = pos[k]; b = np.abs(nor[k])**4; b /= b.sum(1, keepdims=True); return sum(t[(np.round(p[:, j]*s).astype(int) % h), (np.round(p[:, i]*s+37*a).astype(int) % w)]*b[:, a:a+1] for a, (i, j) in enumerate(((1, 2), (0, 2), (0, 1))))
    def tex(k, f, s, q, a=1.): t = tri(f, s, k).mean(1, keepdims=True); col[k] = np.clip(t/t.mean(), .3, 1.8)**a*A(q, float)
    def heal(k, m, w=10):
        if k.sum() == 0 or m.sum() < 50: return
        gi = np.flatnonzero(m)[::3]; _, ii = cKDTree(np.c_[pos[gi], nor[gi]*w]).query(np.c_[pos[k], nor[k]*w], k=6, workers=1); col[k] = np.median(col[gi][ii], 1); print('埋めた', int(k.sum()))
    def wood(k, d, q, s=3.): u = un_(A(d, float)); t = pos[k] @ u; r = np.linalg.norm(np.cross(pos[k], u), axis=1); im = cv2.imread(f'{ROOT}/art/raw/tex_ita.jpg').astype(np.float32).mean(2); f = im[(r*s*1.7).astype(int) % im.shape[0], (t*s*.7).astype(int) % im.shape[1]][:, None]; col[k] = np.clip(f/im.mean(), .35, 1.7)*A(q, float)
    un_ = lambda v: v/np.linalg.norm(v)
    def wrap(k, seed, w=20., q=(150, 172, 180), n_=46, tilt=.6, skin=None):      # 巻いた布：何本もの帯を重ね、縁に影を落とす
        g = np.random.default_rng(seed); p = pos[k]; lo, hi = p[:, 2].min(), p[:, 2].max(); t = tri('tex_nuno', 2.2, k).mean(1); t = np.clip(t/t.mean(), .55, 1.35); o = np.ones(len(p))*.8; e = np.zeros(len(p))
        for i in range(n_): a, b = g.uniform(-tilt, tilt), g.uniform(-tilt*.5, tilt*.5); m = p.mean(0); u = p[:, 2]+a*(p[:, 0]-m[0])+b*(p[:, 1]-m[1])+2*np.sin(p[:, 0]*.09+i)-g.uniform(lo-10, hi+10); h = w*g.uniform(.55, 1.1); d = np.abs(u)-h; s_ = g.uniform(.80, 1.1); o = np.where(d < 0, s_*(1-.16*np.clip((u+h)/(2*h), 0, 1)), o); e = np.where(d < 0, np.exp(-(d/1.5)**2), np.maximum(e, np.exp(-(np.maximum(d, 0)/3.4)**2)*.85))
        r = A(q, float)*(o*t)[:, None]*(1-.52*e)[:, None]; st_ = np.clip(np.sin(p[:, 0]*.031+1)*np.sin(p[:, 2]*.023+2)*np.sin(p[:, 1]*.027)*2.2, 0, 1)[:, None]; r = r*(1-.35*st_*A([.62, .42, .28])); return r
    if n == 'nunobito':
        k = is_('Head'); q = wrap(k, 5, 15, (158, 178, 186), 34); low = np.clip((872-Z[k]+.25*(X[k]+45)-.0*Y[k])/8, 0, 1)*np.clip((-228-Y[k])/14, 0, 1); f = wt[k] > .2; m = (.35*f*(1-low))[:, None]; q = q*(1-m)+col[k]*m; col[k] = q*(1-low[:, None])+A([112, 120, 128])*(.8+.2*np.clip(lu[k]/120, 0, 1.4))[:, None]*low[:, None]
        r = np.sqrt(((X[k]+43)/19)**2+((Z[k]-859)/14)**2); mo = np.clip((1.02-r)/.12, 0, 1)*(Y[k] < -215); col[k] = col[k]*(1-mo[:, None])+A([13, 11, 12])*mo[:, None]; dr = np.clip(1-np.abs(X[k]+43)/15, 0, 1)*np.clip((862-Z[k])/6, 0, 1)*np.clip((Z[k]-822)/22, 0, 1)*(Y[k] < -215)*(np.sin(X[k]*1.7) > -.1); col[k] = col[k]*(1-.8*dr[:, None])      # 口から垂れた墨
        k = is_('ArmL', 'ArmR'); m = k & ((cr < 6) & (lu > 175) | (col[:, 2] > col[:, 0]*1.35)); heal(m, k & ~m); d = np.clip((296-Z[k])/90, 0, 1)[:, None]; col[k] = col[k]*(1-.80*d)+A([16, 15, 15])*.8*d
        k = is_('LegL', 'LegR'); m = k & ((col[:, 2] > col[:, 0]*1.30) | (cr < 4) & (lu > 170)); heal(m, k & ~m); k = is_('Robe', 'SleeveL', 'SleeveR', 'Skirt', 'Obi'); m = k & (cr < 22); heal(m, k & ~m); k = is_('Chest'); m = k & (col[:, 2] > col[:, 0]*1.32); heal(m, k & ~m)
        for q, r0 in (('Skirt', 0.),): k = is_(q); i_ = (nor[k, 0]*X[k]+nor[k, 1]*(Y[k]+15)) < 0; j = np.flatnonzero(k)[i_]; col[j] *= .42
        k = is_('SleeveL', 'SleeveR'); cx = np.sign(X[k])*np.interp(Z[k], (408, 500, 660), (164, 158, 132)); j = np.flatnonzero(k)[(nor[k, 0]*(X[k]-cx)+nor[k, 1]*(Y[k]+31) < 0) & (Z[k] < 640)]; col[j] *= .42
    if n == 'teshoji':
        k = is_('Paper', 'Flaps'); t = tri('tex_shoji' if os.path.exists(f'{ROOT}/art/raw/tex_shoji.jpg') else 'tex_nuno', 1.3, k).mean(1); t = np.clip(t/t.mean(), .75, 1.2); st = np.clip(np.sin(X[k]*.034+2)*np.sin(Z[k]*.027+1)+.55*np.sin(X[k]*.09)*np.sin(Z[k]*.077)-.55, 0, 1); q = A([138, 178, 198])*(t*(1.02-.30*st))[:, None]*np.stack([1-.18*st, 1-.06*st, np.ones_like(st)], 1)
        e = np.minimum(np.min([np.abs(X[k]-a) for a in (-162, -81, -1, 81, 162)], 0), np.min([np.abs(Z[k]-a) for a in (234, 308, 390, 471, 553, 635, 717, 800, 886)], 0)); q *= (1-.22*np.exp(-(e/9)**2)*(Y[k] > -9))[:, None]; f = np.clip((wt[k]-.05)/.3, 0, 1)*np.clip((140-np.hypot(X[k], Z[k]-530))/50, 0, 1)*(nm[k] == 'Paper')*(cr[k] > 26)*(lu[k] > 84); f = f[:, None]*.85; col[k] = q*(1-f)+col[k]*f
        from ch6_shape import HOLES
        for hx, hz, a, b in HOLES: r = np.hypot((X[k]-hx+392)/a, (Z[k]-hz)/b); col[k] *= (1-.42*np.exp(-(np.maximum(r-1, 0)/.22)**2))[:, None]
        for q, d, cc in (('Lattice', None, (52, 68, 82)),): k = is_(q); v_ = np.min([np.abs(X[k]-a) for a in (-81, -1, 81)], 0) < 5; i = np.flatnonzero(k); mk = np.zeros(len(X), bool); mk[i[v_]] = True; wood(mk, (0, 0, 1), cc); mk[:] = False; mk[i[~v_]] = True; wood(mk, (1, 0, 0), cc)
        k = is_('Frame'); i = np.flatnonzero(k); v_ = np.abs(X[k]) > 158; mk = np.zeros(len(X), bool); mk[i[v_]] = True; wood(mk, (0, 0, 1), (56, 72, 88)); mk[:] = False; mk[i[~v_]] = True; wood(mk, (1, 0, 0), (56, 72, 88)); wood(is_('Board'), (1, 0, 0), (58, 78, 98))
        k = sw(nm, 'Arm', 'Leg'); m = k & ((col[:, 2] > col[:, 0]*1.24) | (lu < 34)); heal(m, k & ~m & (wt > .1), 6); l = col[k].mean(1, keepdims=True); col[k] = col[k]*.35+l*A([.94, .97, 1.])*.65; ref = np.median(col[sw(nm, 'Leg')].mean(1)); [col.__setitem__(j_, col[j_]*np.clip(ref/np.median(col[j_].mean(1)), .8, 2.4)) for j_ in [is_('Arm'+a_) for a_ in 'ABCDE']]; tip = np.zeros(len(X)); [tip.__setitem__(slice(None), np.maximum(tip, is_('Arm'+a)*np.clip(((pos-A(w, float))@un_(A(e_, float))-24)/60, 0, 1))) for a, w, e_ in (('A', (-256, -94, 412), (-34, -46, -58)), ('B', (64, -186, 712), (-12, -106, 36)), ('C', (26, -128, 338), (-32, -42, -58)))]; col *= (1-.45*tip)[:, None]
    if n == 'yanushi':
        k = is_('Body'); q = wrap(k, 3, 24, (142, 160, 166), 90, .55); f = np.clip((wt[k]-.15)/.4, 0, 1)*np.clip((-60-Y[k])/60, 0, 1)*.75; f = f[:, None]; q = q*(1-f)+col[k]*f; ri = np.clip((-20-Y[k])/60, 0, 1)*(Z[k] > 560)*(np.hypot(X[k], Z[k]-672) > 62); q = q*(1-.30*ri*np.exp(-((np.mod(Y[k]+4*np.sin(np.arctan2(X[k], Z[k]-672)*5), 26)-13)/4)**2))[:, None]; col[k] = q
        for a, sd, w_ in (('Head', 8, 13), ('LegL', 11, 17), ('LegR', 12, 17), ('ArmR', 13, 18), ('ArmL', 14, 17), ('Jaw', 2, 9)):
            k = is_(a); q = wrap(k, sd, w_, (146, 164, 170), 60 if a != 'Head' else 26, .5); sk = A([112, 126, 146])*(.8+.25*np.clip(lu[k]/130, .4, 1.4))[:, None]
            b = {'LegL': np.exp(-((Z[k]-236)/34)**2*1.)*(Y[k] < 30)*1.4+np.clip((58-Z[k]-.18*(Y[k]+20))/14, 0, 1), 'ArmR': np.exp(-((Z[k]-486)/30)**2)*1.1*(Y[k] < 10)+np.exp(-((Z[k]-625)/26)**2)*1.2*(X[k] < -190)+np.clip((236-Z[k])/14, 0, 1), 'ArmL': np.exp(-((Z[k]-500)/34)**2)*1.5+np.clip((398-Z[k])/12, 0, 1)+np.exp(-((Z[k]-630)/20)**2)*1.2*(X[k] > 190)}.get('LegL' if a == 'LegR' else a, np.zeros(k.sum())); b = np.clip(b, 0, 1)[:, None]; col[k] = q*(1-b)+sk*b
        k = is_('Head'); mz = Z[k]-(630-(X[k]/46)**2*8); m = np.clip((17-np.abs(mz)-(np.abs(X[k])/46)**2*11)/2, 0, 1)*(np.abs(X[k]) < 48)*(Y[k] < -186); col[k] = col[k]*(1-m[:, None])+A([12, 12, 14])*m[:, None]; k = is_('Jaw') & (nor[:, 2] > .6); col[k] = A([14, 13, 16])
        k = is_('Apron', 'Tail'); tex(k, 'tex_nuno', 2.2, (118, 134, 142)); col[k] *= (.45+.55*np.clip((Z[k]-150)/170, 0, 1))[:, None]; tex(is_('Strips'), 'tex_nuno', 2.2, (120, 138, 146)); tex(is_('Rope'), 'tex_ito', 2.4, (74, 104, 126), .8); k = is_('Rope'); col[k] *= (.82+.3*np.sin((X[k]+Y[k]+Z[k])*.7))[:, None]
        k = is_('Beam'); D = A([520, -250, -248.]); wood(k, D, (42, 44, 46)); t = tri('tex_kumo', 1.4, k).mean(1); col[k] *= np.clip(.5+.6*t/t.mean(), .55, 1.35)[:, None]; k = is_('House'); tex(k, 'tex_ita', 3., (52, 66, 80))
        k = is_('Thatch', 'Thatch2', 'Straw'); tex(k, 'tex_ita', 2., (70, 108, 132), .5); s_ = np.sin(X[k]*.95+np.sin(Z[k]*.08)*2+Y[k]*.8)+.6*np.sin(X[k]*2.3+Z[k]*.06+Y[k]); col[k] *= (1+.20*s_)[:, None]; k = is_('Shoji'); tex(k, 'tex_nuno', 1.4, (150, 180, 190), .5)
        k = is_('LampL', 'LampR'); z0 = np.where(X[k] > 0, 672, 698); dz = Z[k]-z0; q = A([134, 166, 182])*(.86+.14*np.cos(dz*2*np.pi/8.))[:, None]; cx, cy = np.where(X[k] > 0, 240, -256), np.where(X[k] > 0, 122, 26); an = np.arctan2(X[k]-cx, -(Y[k]-cy)); h_ = (np.hypot((an-.3)/.5, (dz-2)/11)+.2*np.sin(an*9)) < 1; q[h_] = A([24, 28, 32]); q[np.abs(dz) > 33] = A([34, 36, 40]); col[k] = q
    if n == 'gashadokuro':
        bo = is_('Skull', 'Jaw', 'Spine', 'Ribs', 'Pelvis', 'ArmL', 'ArmR'); sk = is_('Skull', 'Jaw') & (wt > .15) & (lu > 40); keep = col[sk].copy(); t = tri('tex_ito', 1.6, bo).mean(1, keepdims=True); base = np.clip(t/t.mean(), .55, 1.35)**.7*A([142, 172, 186]); u = .5+.5*np.sin(pos[bo]@A([.05, .033, .041])+1.7*np.sin(pos[bo]@A([-.02, .05, .03]))); col[bo] = base*(1-.26*u[:, None]*A([1.15, 1., .8])); f = np.clip((wt[sk]-.15)/.35, 0, 1)[:, None]*.8; col[sk] = col[sk]*(1-f)+keep*f
        k = is_('Skull'); e = np.min([np.sqrt(((np.abs(X[k])-37)/30)**2+((Z[k]-640)/25)**2+(np.maximum(0, -300-Y[k])/60)**2)], 0); m = np.clip((1.02-e)/.25, 0, 1)*(Y[k] > -322)*(Y[k] < -240); col[k] = col[k]*(1-m[:, None])+A([14, 16, 18])*m[:, None]; m = np.clip((1.1-np.hypot((np.abs(X[k])-8)/10, (Z[k]-604)/16))/.3, 0, 1)*(Y[k] > -334)*(Y[k] < -270); col[k] = col[k]*(1-m[:, None])+A([16, 18, 20])*m[:, None]
        k = is_('Ribs'); d = np.clip(1-np.hypot(X[k]/120, (Y[k]+30)/120), 0, 1); col[k] *= (1-.6*np.clip(d*2, 0, 1))[:, None]; i_ = (nor[k, 0]*X[k]+nor[k, 1]*(Y[k]+30)) < -10; j = np.flatnonzero(k)[i_]; col[j] *= .55; k = is_('Spine', 'Pelvis') & (nor[:, 2] < -.3); col[k] *= .7; k = is_('ArmL', 'ArmR'); d = np.min([np.abs(Z[k]-z) for z in (394, 230, 164)], 0) < 9
        r = np.zeros(k.sum(), bool)
        for z, cx, cy in ((396, 234, 6), (384, 238, 9), (230, 256, -28), (170, 234, -72), (158, 230, -80)): r |= (np.abs(Z[k]-z) < 7) & (np.abs(np.hypot(np.abs(X[k])-cx, Y[k]-cy)-25) < 4.6)
        i = np.flatnonzero(k); col[i[r]] = A([64, 88, 104])*(.8+.3*np.sin((X[i[r]]+Y[i[r]])*.8))[:, None]
        k = is_('TeethU', 'TeethD'); g_ = np.where(is_('TeethU')[k], np.clip((Z[k]-566)/14, 0, 1), np.clip((536-Z[k])/12, 0, 1)); col[k] = A([150, 184, 198])*(1-.5*g_**1.5)[:, None]; k = is_('Wrap', 'Ends', 'Rags', 'Train'); col[k] = wrap(k, 4, 12, (144, 162, 168), 40, .7) if 0 else np.clip(tri('tex_nuno', 2.2, k).mean(1, keepdims=True)/120, .6, 1.3)*A([140, 160, 166]); k = is_('Ends', 'Rags'); col[k] *= .82; k = is_('Train'); col[k] *= (.6+.5*np.clip(Z[k]/90, 0, 1))[:, None]
        tex(is_('Wood'), 'tex_ita', 3., (54, 78, 100)); tex(is_('Rope'), 'tex_ito', 2.4, (66, 92, 110), .8); k = is_('Tatami'); t = 1+.14*np.sin(X[k]*1.9)+.08*np.sin(Z[k]*.5); col[k] = A([92, 148, 162])*t[:, None]; e = np.clip((np.abs(np.abs(X[k])-120)-34)/3, 0, 1)[:, None]; col[k] = col[k]*(1-e)+A([58, 72, 66])*e
        k = bo & is_('Ribs', 'Spine', 'Pelvis', 'ArmL', 'ArmR'); cav = np.clip(-nor[k, 2]*.6-.05, 0, .5)[:, None]; col[k] *= 1-cav*.7
    return np.clip(col, 0, 255)
