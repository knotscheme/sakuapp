"""二章の妖怪の骨組み・重みと、体と別の絵を使う部品（翼・羽団扇・大槌）。mob_rig.py から使う。"""
import os, cv2, numpy as np
from scipy import ndimage as ndi
import wings
A = np.array; st = lambda x: (lambda t: t*t*(3-2*t))(np.clip(x, 0, 1)); LR = (('L', 1), ('R', -1)); ROOT = wings.ROOT
RIG2 = ('karasu', 'mokugyo', 'datara', 'tengu'); EXTRA = dict(mamedanuki='kazari', nekomata='kazari', shishi='shishihead', kitsune='tailfox', karasu='wing', tengu='wing', datara='hammer')      # 二枚目の絵
FAN = (-232., -92., 350.); HAM = (-298., -2., 332.)


def skel(n, B, LIMB, SOFT):
    def lr(a, par, p):
        for k, s in LR: B[a+k] = (par+k if par+k in B else par, (s*p[0], p[1], p[2]))
    def spine(q):
        for a, b, p in zip(('Hips', 'Spine', 'Chest', 'Neck', 'Head'), ('Root', 'Hips', 'Spine', 'Chest', 'Neck'), q): B[a] = (b, p)
    def arms(q, pole=(.6, .55, -.6)):
        for a, b, p in zip(('UpperArm', 'Forearm', 'Hand', 'Fingers'), ('Chest' if 'Chest' in B else 'Hips', 'UpperArm', 'Forearm', 'Hand'), q): lr(a, b, p)
        for s, g in LR: LIMB['h'+s] = ('UpperArm'+s, 'Forearm'+s, 'Hand'+s, 'Elbow'+s, (g*pole[0], pole[1], pole[2]), None)
    def wing():
        from ch2_shape import CH2
        r, z = CH2[n]['wing']
        for k, s in LR:
            for w, (p, j) in wings.joints(s, (s*r[0], r[1], r[2]), z).items(): B[w+k] = (p+k if p else 'Chest', tuple(j))
    if n == 'karasu':
        spine(((0, 0, 540), (0, 0, 620), (0, 8, 700), (0, 14, 835), (0, -14, 880))); arms(((115, 18, 770), (172, 24, 628), (216, -10, 446), (232, -34, 382)))
        for a, b, p in zip(('Thigh', 'Shin', 'Foot'), ('Hips', 'Thigh', 'Shin'), ((60, 0, 480), (90, 2, 285), (97, 28, 62))): lr(a, b, p)
        for s, _ in LR: LIMB['f'+s] = ('Thigh'+s, 'Shin'+s, 'Foot'+s, 'Knee'+s, (0, -1, 0), [(0, -132, -60), (0, 78, -60)])
        wing()
    if n == 'tengu':
        spine(((0, 0, 500), (0, -8, 590), (0, -34, 690), (0, -40, 800), (0, -170, 900))); arms(((116, -4, 742), (160, 42, 560), (222, -74, 402), (234, -100, 330)))
        for a, b, p in zip(('Thigh', 'Shin', 'Hock', 'Foot'), ('Hips', 'Thigh', 'Shin', 'Hock'), ((68, 8, 455), (112, -48, 280), (85, 82, 182), (110, 34, 46))): lr(a, b, p)
        for s, _ in LR: LIMB['f'+s] = ('Thigh'+s, 'Shin'+s, 'Hock'+s, 'Knee'+s, (0, -1, 0), [(20, -200, -178), (0, 28, -178)])
        B['Beads'] = ('Chest', (0, -60, 800)); SOFT['Beads'] = ((0, -150, 640), 160, 14, .5, 30); wing(); B['Fan'] = ('HandR', FAN)
        for k, p in (('SkF', (0, -100, 450)), ('SkB', (0, 110, 450))): B[k] = ('Hips', p); SOFT[k] = ((p[0], p[1]*1.1, 190), 120, 11, .5, 40)
    if n == 'datara':
        spine(((0, 0, 500), (0, -4, 600), (0, 8, 710), (0, -30, 840), (0, -108, 852))); arms(((182, 28, 792), (249, 66, 594), (286, 12, 406), (304, -10, 338)))
        for a, b, p in zip(('Thigh', 'Shin', 'Foot'), ('Hips', 'Thigh', 'Shin'), ((0, 2, 480), (0, -8, 262), (0, 38, 66))): B[a] = (b, p)
        LIMB['f'] = ('Thigh', 'Shin', 'Foot', 'Knee', (0, -1, 0), [(0, -172, -66), (0, 66, -66)]); B['Hammer'] = ('HandR', HAM)
        for k, p in (('SkF', (0, -140, 500)), ('SkB', (0, 140, 500))): B[k] = ('Hips', p); SOFT[k] = ((0, p[1]*1.15, 300), 140, 13, .5, 35)
    if n == 'mokugyo':
        B.update(Hips=('Root', (0, 0, 430)), Jaw=('Hips', (0, 70, 478)), Crown=('Hips', (0, -18, 770)), Pad=('Hips', (0, 120, 640))); SOFT['Pad'] = ((0, 180, 420), 260, 15, .35, 16)
        for a, b, p in (('Tong1', 'Jaw', (0, -172, 452)), ('Tong2', 'Tong1', (0, -194, 360)), ('Tong3', 'Tong2', (0, -188, 270))): B[a] = (b, p)
        SOFT.update(Tong1=((0, -194, 360), 90, 9, .6, 60), Tong2=((0, -188, 270), 80, 8, .6, 60), Tong3=((0, -182, 170), 70, 7, .5, 60)); arms(((198, 22, 576), (264, 54, 452), (290, -42, 320), (298, -66, 274)))
        for a, b, p in zip(('Thigh', 'Shin', 'Foot'), ('Hips', 'Thigh', 'Shin'), ((92, 32, 340), (118, -4, 205), (93, 54, 48))): lr(a, b, p)
        for s, _ in LR: LIMB['f'+s] = ('Thigh'+s, 'Shin'+s, 'Foot'+s, 'Knee'+s, (0, -1, 0), [(0, -112, -48), (0, 30, -48)])


def weights(n, part, V, B, chain, segd):
    x, y, z = V.T; W = {}; one = np.ones(len(V))
    def add(D, m=1.):
        for k, v in D.items(): W[k] = W.get(k, 0)+v*m
    if part[:3] == 'Arm' and len(part) == 4:
        s = part[-1]; add(chain(V, None, [('UpperArm'+s, 'Elbow'+s), ('Forearm'+s, None), ('Hand'+s, None), ('Fingers'+s, None)], B, {'karasu': (28, 14, 14), 'mokugyo': (18, 12, 10), 'datara': (52, 32, 20), 'tengu': (28, 18, 16)}[n]))
        if n != 'mokugyo':      # 肩の奥は胴と一緒に動く
            g = 1 if s == 'L' else -1; j = B['UpperArm'+s][1]; r = {'karasu': 26, 'datara': 62, 'tengu': 34}[n]; k = st((j[0]*g-x*g+r*.2)/r)*.75*st((z-j[2]+r*2)/r)
            for b in list(W): W[b] = W[b]*(1-k)
            add({'Chest': k})
    elif n == 'mokugyo':
        if part == 'Pad': W['Pad'] = one
        elif part == 'Tongue': add(chain(V, None, [('Tong1', None), ('Tong2', None), ('Tong3', None)], B, (26, 26)))
        elif part == 'Legs':
            for s, g in LR: add(chain(V, None, [('Thigh'+s, 'Knee'+s), ('Shin'+s, None), ('Foot'+s, None)], B, (18, 13)), (x*g > 0)*1.)
        else: k = st((478-z)/22)*st((60-y)/110); k = np.where(y > -45, st((476-z)/60)*st((60-y)/110), k); W['Jaw'] = k; W['Hips'] = 1-k
    elif part == 'Bell': W['Chest'] = one
    elif part == 'Beads': k = st((800-z)/60); W['Beads'] = k; W['Chest'] = 1-k
    elif part == 'Head':
        if n == 'karasu': h = np.maximum(st((z-.25*y-862)/34), (y < -78)*1.); W['Head'] = h; W['Neck'] = 1-h
        elif n == 'datara': W['Head'] = h = np.maximum(st((-y+.3*(z-840)-34)/40), 0); W['Neck'] = 1-h
        else: t = (y-(-190))/140+((880-z)/130)*.35; h = st((.42-t)/.45); c = st((t-.95)/.45); W['Head'] = h; W['Chest'] = (1-h)*c; W['Neck'] = (1-h)*(1-c)
    else:      # 胴・裾・脚
        lf = one.copy()
        q = {'karasu': (('Neck', st((z-815)/40)*.7), ('Chest', st((z-625)/110)), ('Spine', st((z-545)/90))), 'datara': (('Neck', st((z-835)/50)*st((130-np.abs(x))/60)*.7*(y < 40)), ('Chest', st((z-620)/120)), ('Spine', st((z-525)/100))), 'tengu': (('Neck', st((z-800)/50)*.5), ('Chest', st((z-600)/110)), ('Spine', st((z-505)/110)))}[n]
        for b, s in q: W[b] = lf*s; lf = lf*(1-s)
        if n == 'datara':
            leg = np.hypot(x, y-np.interp(z, [62, 105, 180, 262, 330, 470], [38, 34, 26, 4, 2, 4])) < np.interp(z, [60, 110, 180, 260, 300, 400], [400, 70, 84, 74, 88, 102]); leg = np.where(z < 262, 1., np.where(z < 455, leg*1., 0)); c = chain(V, None, [('Thigh', 'Knee'), ('Shin', None), ('Foot', None)], B, (44, 26)); up = st((500-z)/90); add(c, lf*leg*up); sk = lf*(1-leg)*up; f = st((60-y)/120)
            W['Hips'] = lf*(1-up)+sk*.30; W['Thigh'] = W['Thigh']+sk*.25; W['SkF'] = sk*.45*f; W['SkB'] = sk*.45*(1-f)
        else:
            t = n == 'tengu'; ax = np.abs(x); P = [(60, 6, 470), (112, -48, 280), (85, 82, 182), (110, 34, 46), (124, -60, 14)] if t else [(60, 0, 470), (90, 4, 285), (97, 28, 62), (110, -60, 14)]; dl = segd(np.c_[ax, y, z], P); lim = np.interp(z, [0, 60, 180, 280, 360, 440], [400, 60, 46, 56, 62, 40]) if t else np.interp(z, [0, 150, 360, 372, 480], [400, 400, 120, 76, 60])
            leg = np.where(z < 172, 1., st((lim+7-dl)/14)*(z < 440)) if t else np.where(z < 362, 1., st((lim-dl)/14)*(z < 470)); up = st((480-z)/110) if t else st((490-z)/130); sx = st((x+26)/52)
            for s, m in (('L', sx), ('R', 1-sx)):
                add(chain(V, None, [('Thigh'+s, 'Knee'+s), ('Shin'+s, None)]+([('Hock'+s, None)] if t else [])+[('Foot'+s, None)], B, (34, 20, 14) if t else (34, 14)), lf*leg*np.where(z < 420, 1, up)*m)
            ov = lf*leg*(1-np.where(z < 420, 1, up)); sk = lf*(1-leg)*up; wx = st((x+80)/160); f = st((50-y)/100); a, b = (.42, .33) if t else (.62, 0)
            W['Hips'] = ov+lf*(1-leg)*(1-up)+sk*(1-a-b)
            for s, m in (('L', wx), ('R', 1-wx)): W['Thigh'+s] = W['Thigh'+s]+sk*a*m
            if t: W['SkF'] = sk*b*f; W['SkB'] = sk*b*(1-f)
    return W


def hammer(size=1.):
    """大槌：握る所が原点、柄は前(-y)へ。頭の打つ面は下(-z)"""
    V, F, U = [], [], []
    def rings(P, n, uvf, cap=True):
        b = len(V); m = len(P)
        for i, R in enumerate(P):
            for j in range(n+1): V.append(R[j % n]); U.append(uvf(i, j))
        for i in range(m-1):
            for j in range(n): p = b+i*(n+1)+j; F.extend([(p, p+1, p+n+2), (p, p+n+2, p+n+1)])
        for i, s in ((0, -1), (m-1, 1)):
            c = len(V); V.append(tuple(np.mean(P[i], 0))); U.append(uvf(i, n//4))
            for j in range(n): p = b+i*(n+1)+j; F.append((c, p+1, p) if s < 0 else (c, p, p+1))
    th = np.arange(10)*np.pi/5; ys = np.linspace(105, -505, 8); rings([[(15.5*(1+.10*np.cos(i*1.7))*np.cos(t), y, 19*(1+.05*np.sin(i))*np.sin(t)) for t in th] for i, y in enumerate(ys)], 10, lambda i, j: (.02+.96*(1-i/7), .02+.21*abs(1-2*((j % 10)/10))))
    # 頭：八角の断面を縦に積む。z は下が打つ面
    c8 = [(1, .55), (.62, 1), (-.62, 1), (-1, .55), (-1, -.55), (-.62, -1), (.62, -1), (1, -.55)]; Z = [(-136, 62, .0), (-128, 70, .02), (-92, 68, .16), (-86, 60, .20), (40, 60, .56), (52, 66, .60), (72, 62, .66), (150, 24, .97), (156, 16, 1.)]
    rings([[(p*r*.92 if z < 80 else p*56, -470+q*r, z) for p, q in c8] for z, r, _ in Z], 8, lambda i, j: (.01+.98*Z[i][2], .27+.71*(abs(1-2*(((j+2) % 8)/8)))))
    return A(V, float)*size, A(F, np.int32)[:, ::1], A(U, float)


def paint_hammer():
    s = cv2.imread(f'{ROOT}/art/raw/ch2_props.jpg').astype(np.float32); m = np.linalg.norm(s-A([225, 225, 225]), axis=2) > 60; m = ndi.binary_erosion(ndi.binary_fill_holes(m), iterations=2); s = s[tuple(ndi.distance_transform_edt(~m, return_distances=False, return_indices=True))]; im = np.zeros((512, 512, 3), np.float32); k = 1/.7
    def strip(a, b, h0, h1, H):
        a, b = A(a, float)*k, A(b, float)*k; d = b-a; e = A([-d[1], d[0]])/np.hypot(*d); v, u = np.mgrid[0:H, 0:512]/A([H-1, 511.])[:, None, None]; hw = (h0+(h1-h0)*u)*k*(v*2-1); X, Y = a[0]+d[0]*u+e[0]*hw, a[1]+d[1]*u+e[1]*hw; return np.stack([ndi.map_coordinates(s[..., c], [Y, X], order=1, mode='nearest') for c in range(3)], 2)
    im[:384] = strip((544, 72), (674, 104), 22, 9, 384); im[384:] = strip((602, 118), (536, 350), 12, 15, 128)      # UV は下が 0
    im = np.clip(im*1.02, 0, 235); g = cv2.cvtColor(im.astype(np.float32), cv2.COLOR_BGR2GRAY)/255; h = np.clip(g-ndi.gaussian_filter(g, 6), -.12, .12); gx, gy = cv2.Sobel(h, cv2.CV_32F, 1, 0)/8, cv2.Sobel(h, cv2.CV_32F, 0, 1)/8; nm = np.stack([-gx*8, gy*8, np.ones_like(gx)], 2); nm = nm/np.linalg.norm(nm, axis=2, keepdims=True)*.5+.5; r = np.full((512, 512), .48, np.float32); r[384:] = .8
    return im.astype(np.uint8), (nm[..., ::-1]*255).astype(np.uint8), (r*255).astype(np.uint8)


def extra(n):
    """[(部品名, 頂点px, 面, 絵の座標, {骨: 重み})]"""
    from ch2_shape import CH2
    o = []
    if n == 'shishi': import lion; return lion.extra()
    if n == 'kitsune': import fox; return fox.extra()
    if 'wing' in CH2[n]:
        r, z = CH2[n]['wing']
        for k, s in LR: V, F, U, W = wings.wing(s, (s*r[0], r[1], r[2]), z); o.append(('Wing'+k, V, F, U, {b+k: W[:, i] for i, b in enumerate(wings.BN)}))
    if n == 'tengu':
        from anim import eul
        V, F, U = wings.fan(250.); V = V @ (eul((38, -6, 0))).T+A(FAN); o.append(('Fan', V, F, U, {'Fan': np.ones(len(V))}))
    if n == 'datara': V, F, U = hammer(); o.append(('Hammer', V+A(HAM), F, U, {'Hammer': np.ones(len(V))}))
    return o


def paint_all():
    for k, f in (('wing', wings.paint), ('hammer', paint_hammer)):
        c, m, r = f(); cv2.imwrite(f'{ROOT}/art/tex/{k}_color.jpg', c, [1, 94]); cv2.imwrite(f'{ROOT}/art/tex/{k}_normal.png', m); cv2.imwrite(f'{ROOT}/art/tex/{k}_rough.jpg', r, [1, 90])
if __name__ == '__main__': paint_all()
