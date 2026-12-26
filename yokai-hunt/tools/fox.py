"""九尾の衣の大狐（奥義と、避けた後の残像）。尾は光の帯なので、体には根元だけ。形・骨・重み・動き・毛並み。単位は dog.py と同じ"""
import numpy as np
from dog import curve, field, tufts, A, st, LR
import dog
FOX = dict(kitsune=dict(CX=369, SY=520, BX=215, H=.50/600, tex=2048, tris=18500, rough=.95))
JAW = (0, -300, 634)      # あごの付け根


def build():
    """細く長い首、深い胸、締まった腹、尖った鼻面、大きな耳。口は、開いた形で彫る（噛む時に閉じる）"""
    import os
    F_ = field(); r = np.random.default_rng(7); s = F_((-190, -580, -4), (190, 376, 960), 3.0); E, T = s.ell, s.tube; o = []
    E((0, -140, 456), (84, 128, 128), 30, mir=False); E((0, -10, 482), (74, 160, 82), 60, mir=False); E((0, 120, 494), (68, 140, 70), 60, mir=False); E((0, 214, 474), (82, 88, 98), 60, mir=False); E((0, -214, 450), (60, 66, 82), 50, mir=False)
    T([(0, -150, 520, 72), (0, -214, 590, 70), (0, -262, 664, 64), (0, -276, 706, 60)], 46, mir=False); T([(0, -250, 470, 50), (0, -262, 540, 50), (0, -274, 610, 44)], 46, mir=False)
    T([(54, -136, 470, 52), (70, -146, 382, 46), (74, -138, 300, 32), (74, -124, 230, 25), (74, -122, 150, 20), (74, -128, 70, 19), (74, -140, 32, 23)], 34)
    T([(52, 200, 466, 72), (74, 190, 392, 68), (86, 184, 310, 46), (96, 236, 238, 27), (102, 302, 178, 19), (104, 322, 150, 18), (104, 322, 80, 17), (104, 312, 34, 21)], 34)
    for q in (1, -1):
        for x, y, w in ((74, -164, .86), (104, 290, .80)):
            s.ell((q*x, y, 22), (32*w, 44*w, 21), 14, mir=False)
            for k in (-1.5, -.5, .5, 1.5): s.ell((q*(x+k*15*w), y-34+abs(k)*8, 17), (9.5*w, 24, 15), 4, mir=False); s.tube([(q*(x+k*15.5*w), y-52+abs(k)*8, 13, 5), (q*(x+k*16*w), y-66+abs(k)*8, 5, 1.2)], 2, 3, mir=False)
    # 頭：平たい額、細い鼻筋、張った頬
    E((0, -296, 726), (88, 84, 64), 30, mir=False); E((60, -282, 692), (50, 58, 46), 30); T([(0, -340, 708, 50), (0, -392, 694, 32), (0, -448, 681, 21), (0, -474, 677, 15)], 24, mir=False); T([(14, -392, 680, 21), (10, -452, 668, 15)], 10)
    T([(24, -356, 742, 10), (50, -330, 750, 10), (62, -306, 748, 8)], 16)
    T([(20, -296, 652, 24), (16, -358, 632, 16), (7, -410, 614, 11), (0, -434, 609, 9)], 12); T([(0, -322, 636, 24), (0, -384, 618, 14)], 14, mir=False)      # 下あご（開いている）
    T([(0, -326, 664, 14), (0, -386, 654, 13), (0, -430, 648, 11)], 5, mir=False, sub=True)      # 口の中
    for q in (1, -1):
        s.tube([(q*36, -276, 772, 26), (q*48, -274, 806, 24), (q*66, -272, 850, 13), (q*76, -274, 886, 3)], 14, mir=False); s.tube([(q*82, -262, 766, 26), (q*86, -264, 806, 22), (q*82, -268, 850, 12), (q*77, -274, 886, 3)], 14, mir=False)
        s.tube([(q*64, -262, 768, 28), (q*70, -264, 812, 24), (q*74, -268, 850, 11)], 8, mir=False); s.tube([(q*62, -310, 780, 13), (q*68, -306, 808, 20), (q*74, -294, 846, 11), (q*76, -286, 870, 2)], 6, mir=False, sub=True)
    # 尾の根元だけ（九つの光の尾が、ここから開く）
    TA = [(0, 268, 512, 32), (0, 306, 546, 30), (0, 336, 586, 20), (0, 350, 622, 6)]; T(TA, 16, mir=False)
    tuft = tufts(s)
    for z0, m, L in ((650, 13, 52), (608, 15, 62), (562, 16, 74), (516, 17, 82), (470, 17, 78)):      # 首から胸の、長い毛
        for i in range(m):
            a = (i+.5*(z0 % 4 == 0))/m*6.283
            if z0 > 600 and np.cos(a) > .55: continue      # あごの下は、毛を立てない
            c = A([0, -232-(650-z0)*-.05-(z0 < 560)*(560-z0)*.10, z0+(-34*np.cos(a))]); dr = A([np.sin(a), -np.cos(a), 0]); q = s.shoot(c, dr); tuft(q, (dr[0]*.22, .30-.25*(np.cos(a) > .2), -.95), L*r.uniform(.8, 1.15), r.uniform(9, 14), 15, .12)
    for q in (1, -1):
        for z, y, L in ((676, -286, 58), (700, -272, 62), (722, -262, 54), (654, -290, 46)): p = s.shoot((0, y, z), (q, .10, 0)); tuft(p, (q*.35, .8, -.42), L*r.uniform(.9, 1.1), 12, 14, .20)      # 頬の毛
        for i in range(20): z = 440-i*9; p = s.shoot((q*74, 184, z), (q*(-.35+.42*(i % 3)), 1, 0)); tuft(p, (0, .45, -1), r.uniform(30, 48), 9, 16, .07)
        for i in range(6): z = 300-i*34; p = s.shoot((q*74, -128, z), (q*.1, 1, 0)); tuft(p, (0, .4, -1), 34, 7, 9, .14)
        for i in range(8): y = -90+i*28; p = s.shoot((q*28, y, 440), (q*.25, 0, -1)); tuft(p, (0, .9, -.45), r.uniform(32, 46), 8, 14, .11)
        for i in range(3): p = s.shoot((q*(56+i*8), -262+i*4, 782+i*12), (q*-.2, -1, 0)); tuft(p, (q*-.1, -.2, 1), 26, 5, 5, .1)      # 耳の中の毛
    for i in range(15): y = -170+i*30; p = s.shoot((0, y, 480), ((-.4, .4, 0)[i % 3], 0, 1)); tuft(p, (0, 1, .10), r.uniform(34, 50), 10, 15, .12)      # 背筋
    E((8, -487, 680), (4.5, 6, 4), 3, sub=True); ey = []
    for q in (1, -1): p = s.shoot((q*36, -290, 720), (q*.22, -1, 0)); g_ = A([q*.56, -.80, .18]); ey.append((p, g_)); s.tube([(*(p+[q*-9, -7, -7]), 6), (*p, 8.5), (*(p+[q*13, 10, 9]), 5)], 4, 4, mir=False, sub=True)      # 吊り上がった切れ長の目
    s.f = np.maximum(s.f, (.7-s.lo[2]-s.h*np.arange(s.n[2]))[None, None, :].astype(np.float32)); o.append(('Body', s, .90))
    e = F_((-90, -420, 670), (90, -270, 770), 1.4)
    for p, g_ in ey: q = np.sign(p[0]); e.tube([(*(p-g_*7+[q*-9, -7, -7]), 5.5), (*(p-g_*8), 8), (*(p-g_*6+[q*12, 9, 8]), 4.5)], 1, 4, mir=False)
    o.append(('Eyes', e, .02)); t = F_((-60, -540, 560), (60, -300, 720), 1.5)
    for q in (1, -1):      # 牙
        t.tube([(q*11, -455, 668, 6.5), (q*12, -459, 648, 5), (q*12, -455, 626, 1)], 1, 4, mir=False)
        for i in range(6): t.tube([(q*(13+i*2.2), -438+i*15, 666-i*.4, 5), (q*(13+i*2.2), -437+i*15, 650-i*.4+3*(i % 2), 1)], 5, 2, mir=False)
    o.append(('Teeth', t, .05)); t = F_((-60, -540, 560), (60, -290, 720), 1.5)
    for q in (1, -1):
        t.tube([(q*7, -424, 616, 6), (q*9, -432, 634, 4.4), (q*10, -434, 652, 1)], 1, 4, mir=False)
        for i in range(5): t.tube([(q*(10+i*2.4), -404+i*15, 624+i*4.4, 5), (q*(10+i*2.4), -404+i*15, 639+i*4.4, 1)], 5, 2, mir=False)
    o.append(('TeethLow', t, .03)); np.savez(f'{os.environ["WORK"]}/fox_pts.npz', eye=A([p for p, _ in ey]), f=s.f.astype(np.float16), lo=s.lo, h=s.h); return o


def paint(nm, pos, nor):
    """白い毛並みを、流れに沿って描く。奥は青く沈み、耳の先と足先は墨、額と目元に金の隈取り（狐の面と同じ）。BGR"""
    from scipy import ndimage as ndi
    from scipy.spatial import cKDTree
    import os
    Z = np.load(f'{os.environ["WORK"]}/fox_pts.npz'); x, y, z = pos.T; ax = np.abs(x); f = Z['f'].astype(np.float32); lo, h = Z['lo'], float(Z['h']); r = np.random.default_rng(3); sm = lambda a, b, v: st((v-a)/(b-a))
    vol = ndi.gaussian_filter(r.standard_normal((128,)*3).astype(np.float32), .8, mode='wrap'); vol /= vol.std(); mix = lambda a, b, w: a*(1-w[:, None])+b*w[:, None]
    head = sm(-215, -262, y)*sm(600, 660, z); neck = (1-head)*sm(-80, -190, y)*sm(380, 470, z); leg = sm(330, 250, z); fl = np.zeros_like(pos)+[0, .92, -.38]; away = pos-A([0, -470, 690]); away /= np.linalg.norm(away, axis=1)[:, None]+1e-6
    fl = mix(fl, A([[0, .38, -.92]]), neck); fl = mix(fl, A([[0, .22, -.98]]), leg); fl = mix(fl, away, head); fl -= nor*(fl*nor).sum(1)[:, None]; fl /= np.linalg.norm(fl, axis=1)[:, None]+1e-6; fl = fl+.28*np.sin(pos @ A([.031, .043, .021])*1.7)[:, None]*np.cross(nor, fl)
    def lic(p, L, m=11): return sum(ndi.map_coordinates(vol, ((pos+fl*t)/p).T % 127, order=1, mode='wrap') for t in np.linspace(-L/2, L/2, m))/m**.5
    a, b, e = [q/q.std() for q in (lic(2.1, 30), lic(5.5, 60), lic(17, 70))]; ao = np.zeros(len(pos))
    for t, w in ((7, .30), (18, .35), (44, .35)): ao += w*np.clip(ndi.map_coordinates(f, ((pos+nor*t-lo)/h).T, order=1, mode='nearest')/t, 0, 1)
    under = np.clip(-nor[:, 2], 0, 1)*sm(440, 340, z)*(z > 60); shade = np.clip(1.2*(1-ao)+.5*under, 0, 1); WH, CR, SH, INK, GOLD = [A(q, float) for q in ((250, 248, 242), (238, 230, 214), (196, 150, 104), (92, 62, 40), (70, 164, 214))]
    col = mix(np.zeros_like(pos)+WH, CR, np.clip(.40+.30*b+.22*e, 0, 1)); col = mix(col, SH, np.clip(shade*.95, 0, .85)); col *= (1+.045*a+.035*b)[:, None]
    tip = np.maximum(sm(836, 874, z), sm(120, 40, z)*np.clip(.8+.3*b, 0, 1)*.8); col = mix(col, INK, np.clip(tip*.85, 0, .85)); ink = np.clip((-a-1.3)/.9, 0, 1)*np.clip(.15+.4*neck+.4*shade, 0, .6)*(1-.7*head); col = mix(col, INK, ink*.5)
    body = nm == 'Body'
    def stroke(P_, w):      # 先の細い筆の線。左右同じ
        C = curve([(*p, 1) for p in P_], 14)[:, :3]; d, i = cKDTree(C).query(np.c_[ax, y, z]); u = i/len(C); return np.clip((w*np.sin(np.pi*np.clip(u*.92+.06, 0, 1))**.7-d)/1.6, 0, 1)*body
    def on(P_):      # 正面から見た点を、頭の表面へ落とす
        o = []
        for px, pz in P_: t = np.arange(-560, -200, 1.); g = ndi.map_coordinates(f, ((np.c_[np.full(len(t), px), t, np.full(len(t), pz)]-lo)/h).T, order=1); k = np.flatnonzero(g < 0); o.append((px, t[k[0]] if len(k) else -300, pz))
        return o
    for P_, w in (([(0, 742), (3, 762), (2, 784)], 5.5), ([(12, 748), (18, 768), (12, 788)], 4.2), ([(26, 712), (44, 726), (60, 744), (66, 762)], 4.5), ([(40, 690), (58, 688), (74, 700)], 4.), ([(34, 676), (54, 668), (72, 676)], 3.6)): m = stroke(on(P_), w); col = mix(col, GOLD*(.85+.12*a)[:, None], m*.95)
    for p in Z['eye']: q = pos-p; d = np.linalg.norm(q*[1, .6, 1.5], axis=1); col = mix(col, INK*.6, np.clip((27-d)/7, 0, 1)*body)
    mouth = body*sm(655, 648, z-np.clip(-330-y, 0, 200)*-.05)*sm(630, 640, z+np.clip(-330-y, 0, 200)*.16)*(ax < 26)*(y > -440)*(y < -300); col = mix(col, A([[70, 44, 96.]]), mouth*.8); ns = np.clip((20-np.linalg.norm((pos-A([0, -486, 679]))*[1, .8, 1.1], axis=1))/3, 0, 1)*body; col = mix(col, A([[48, 40, 44.]]), ns)
    col[nm == 'Eyes'] = A([250, 236, 120.]); k = (nm == 'Teeth') | (nm == 'TeethLow'); col[k] = A([226, 240, 246.])*(.86+.05*a[k])[:, None]; return col


def skel(B, LIMB, SOFT):
    dog.skel(B, LIMB, SOFT); B['Jaw'] = ('Head', JAW)
    for k in ('Tail2',): del B[k]


def weights(part, V, B, chain):
    one = np.ones(len(V)); x, y, z = V.T
    if part in ('Eyes', 'Teeth'): return {'Head': one}
    if part == 'TeethLow': return {'Jaw': one}
    W = dog.weights('Body', V, B, chain); W['Tail1'] = W.get('Tail1', 0)+W.pop('Tail2'); t = st((y-262)/40); 
    for k in list(W):
        if k != 'Tail1': W[k] = W[k]*(1-t*(z > 480))
    s = sum(W.values()); W['Tail1'] = W['Tail1']+np.maximum(1-s, 0)
    low = st((-306-y)/26)*st((664-.10*np.clip(-330-y, 0, 120)-z)/8)*(z > 570); W['Jaw'] = W['Head']*low+W.get('Neck', 0)*low; W['Head'] = W['Head']*(1-low); W['Neck'] = W.get('Neck', 0)*(1-low); return W


def motion(step, sin):
    """控え・駆ける・跳びかかって噛む"""
    shut = 17.
    def idle(p):
        br = sin(2*p); return {'move': (0, 0, 2*br), 'Spine': (.8*br, 0, 0), 'Chest': (-1.*br, 0, 1.5*sin(p)), 'Neck': (-6+1.5*br, 0, 6*sin(p, .2)), 'Head': (6-br, 3*sin(p, .1), 6*sin(p, .3)), 'Jaw': (-shut*.8, 0, 0), 'Tail1': (0, 0, 8*sin(p))}
    def run(p):      # 前足二本と後ろ足二本を、少しずらして送る駆け足。背がしなる
        q = {}; fx = sin(p, .02)
        for k, o in dict(bL=0., bR=.09, fL=.50, fR=.60).items(): y, z, a = step(p+o, 520, .30, 120 if k[0] == 'f' else 96, (-10, 30, 48 if k[0] == 'f' else 24)); q[k] = ((-20 if k[1] == 'L' else 20), y-14, z, a)
        q.update({'move': (0, 0, 8+26*sin(p, .30)), 'Hips': (13*fx, 0, 0), 'Spine': (-10*fx, 0, 0), 'Chest': (-11*fx, 0, 0), 'Neck': (16+7*sin(p, .1), 0, 0), 'Head': (-14-5*sin(p, .1), 0, 0), 'Jaw': (-shut*.45, 0, 0), 'Tail1': (-14+6*sin(p, -.2), 0, 0)}); return q
    def bite(p):
        T = 1.6; t = p*T; e = lambda a, b: st((t-a)/(b-a)); co = e(0, .30)*(1-e(.34, .46)); fly = e(.36, .50)*(1-e(.84, 1.0)); u = np.clip((t-.36)/.52, 0, 1); hit = e(.76, .82)*(1-e(1.05, 1.4)); op = e(.40, .62)*(1-e(.77, .82)); land = e(.86, .96)*(1-e(1.15, 1.5)); arc = 4*u*(1-u)
        q = {'move': (0, 70*co-560*st(u)*.5-560*u*.5, -88*co+235*arc-70*land), 'Hips': (9*co-34*fly*(1-u)**.7+16*fly*u, 0, 0), 'Spine': (6*co-8*fly*(1-u), 0, 0), 'Chest': (6*co-10*fly*(1-u)+5*hit, 0, 0), 'Neck': (18*co-4*op+13*hit, 0, 8*hit*sin(4*t)), 'Head': (-14*co+4*op+9*hit, 9*hit*sin(4*t), 10*hit*sin(4*t, .1)), 'Jaw': (-shut*(1-op)+16*op, 0, 0), 'Tail1': (-16*fly, 0, 0)}
        g = 560*u*.5+560*st(u)*.5
        for k, s in (('fL', -1), ('fR', 1)): q[k] = (s*18*fly, -70*co*0-g-250*fly*(1-.35*u)-16*land, (235*arc+215*(1-u)**.8)*fly, 46*fly*(1-u))
        for k, s in (('bL', 1), ('bR', -1)): b = e(.44, .62)*(1-e(.90, 1.04)); g2 = 560*e(.50, 1.02); q[k] = (s*12*b, -g+(g-g2)*(1-b)+(215*(1-u)-60*u)*b, (235*arc+70*u)*b, 60*b*(1-u))
        return q
    return {'move': (0, 0, -4)}, dict(idle=(4., idle, 0), run=(.46, run, 520/.30/.46), bite=(1.6, {k: [(i/30, bite(i/48)[k]) for i in range(49)] for k in bite(0)}))
