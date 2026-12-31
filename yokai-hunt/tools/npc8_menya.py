"""お面屋の店主（menya）。着物と羽織は番頭、襟と羽織の襟は朧、束ね髪は澪と朧から写し、狐の半面と、胸に下げた面と札だけを新しく作る。単位は npc8_shape.py と同じ"""
import numpy as np
from sculpt import *
from scipy.interpolate import CubicSpline
A = np.array; N8 = lambda: __import__('npc8_shape'); st = lambda u: (lambda v: v*v*(3-2*v))(np.clip(u, 0, 1))
ID = 'menya'; SKIN = A([128, 160, 204.])
P = dict(CX=417, SY=205, BX=391, H=1.76/1034, tris=20000, rough=.88, face=(873, 1030, -72, 62, 54), eye=(26, 948), nose=(920, -78, 7), mouth=899, eyew=15)
EAR = (51, 9, 938); HAND = ((106, 32, 806), (142, 36, 668), (153, 22, 536)); LEG = ((52, 0, 500), (60, -2, 285), (67, 38, 60), (15, -90, -58), (-4, 26, -58), 130)
ARM = ([(452, 135, 5), (475, 134, 17), (500, 143, 26), (530, 153, 37), (555, 160, 46), (572, 160, 48), (600, 156, 45), (650, 148, 40), (700, 139, 35), (750, 128, 32), (803, 106, 32)], [(150, 24, 574), (153, 19, 536)], (155, 8, 500),
       [(54, 12), (52, 27), (44, 35), (37, 42), (30, 48), (30, 49), (33, 48), (38, 46), (41, 43), (42, 40), (42, 33)], 5, None, .1, 1.02)
KAO = dict(z=((870, 896, 921, 951, 1016), (873, 898, 920, 948, 1022)), w=(5, 11, 19, 27, 33, 38, 42, 45.5, 47.5, 48.5, 46, 37, 14), F=(-46, -54, -59, -62, -64.5, -65, -62, -59, -58, -58, -56, -48, -28), dy=0, ear=(51, 9, 938))
HL = ((-80, -46, -36, -24, -12, 0, 16, 22, 27, 33, 60, 90), (1004, 1000, 984, 962, 950, 948, 948, 934, 914, 899, 893, 890))
EZ = (300, 360, 700, 800, 850, 885); ER = lambda z: np.interp(z, EZ, (-59, -58, -56, -53, -49, -44)); EL = lambda z: -ER(z)
HAORI = [(0, 11, 360, 129, 104), (0, 11, 385, 129, 104), (0, 9, 440, 126, 100), (0, 7, 500, 122, 97), (0, 5, 600, 119, 96), (0, 8, 700, 119, 95), (0, 14, 750, 121, 87), (0, 22, 795, 119, 73), (0, 30, 828, 106, 55), (0, 36, 850, 80, 45), (0, 39, 868, 58, 37), (0, 41, 886, 45, 32)]
# 下げた面（x, z, 半幅, 半高, 角か耳）と札（x, z, 傾き）。前の絵から
MEN = [(-80, 763, 18.5, 27, 'k'), (76, 760, 18.5, 28, 'o'), (-78, 647, 18.5, 29, 'o'), (77, 647, 19, 29, 'o'), (37, 512, 20, 30, 'o')]; FUDA = [(-89, 703, .12), (85, 704, -.18), (-91, 587, .12), (89, 587, -.12), (37, 446, .04)]
grid = lambda s: np.meshgrid(*[(s.lo[i]+s.h*np.arange(s.n[i])).astype(np.float32) for i in range(3)], indexing='ij', sparse=True)
def curve(Q, m=40): u = np.arange(len(Q)); return np.stack([CubicSpline(u, A(Q, float)[:, i])(np.linspace(0, len(Q)-1, m)) for i in range(3)], 1)


def hair(s, hae):
    """後ろへ梳いて、首の後ろで一つに結ぶ。耳の前と首の脇に、細い後れ毛"""
    o = s.f.copy(); s.f[:] = 30.; s.loft([(0, 48, 893, 14, 9), (0, 46, 899, 26, 17), (0, 41, 908, 38, 25), (0, 31, 920, 49, 36), (0, 17, 934, 56, 48), (0, 7, 946, 58.5, 59), (0, 4, 962, 59.5, 63), (0, 1, 982, 58.5, 63), (0, -2, 1002, 52, 58), (0, -3, 1014, 43, 48), (0, -2, 1023, 31, 35), (0, 0, 1028, 19, 22), (0, 2, 1031, 8, 10)], 4, fold=.9, nf=36, seed=4)
    X, Y, Z = grid(s); d = hae(ID, X, Y, Z); s.f = np.minimum(o, np.maximum(s.f+7*np.clip((16-d)/16, 0, 1.4)**2*np.clip((-4-Y)/10, 0, 1), -d)).astype(np.float32); s.ell((0, 58, 930), (17, 12, 13), 8, mir=False)
    def w(Q, R): u = np.arange(len(Q)); v = np.linspace(0, len(Q)-1, 16); s.path(curve(Q, 16).tolist(), tuple(np.interp(v, u, R)), 1.4)
    for g in (1, -1):
        w([(g*50, -22, 964), (g*53, -18, 940), (g*52, -16, 918), (g*49, -17, 896)], (4, 3.4, 2.4, .8)); w([(g*55, -8, 958), (g*57, -6, 934), (g*54.5, -7, 914), (g*53, -8, 900)], (3.4, 3, 2., .8)); w([(g*54, 22, 926), (g*55, 24, 906), (g*50, 24, 886)], (2.8, 2.2, .8))


MZ = (906, 911, 916, 922, 930, 940, 950, 962, 975, 988, 998, 1005, 1009); MW = (12, 24, 34, 41, 46, 49, 50, 50, 49, 47, 43, 36, 26); MF = (-68, -69, -69.5, -70, -70.5, -71, -71.5, -72, -72, -70.5, -68, -65, -61)
def men():
    """白い狐の半面。鼻先・耳・目の切れ込み。裏は埋めて、縁だけが肌から浮く"""
    s = Field((-60, -98, 898), (60, -14, 1042), 1.1); X, Y, Z = grid(s); f = lambda v: pchip(MZ, v)(np.clip(Z, MZ[0], MZ[-1])); w, a = f(MW), f(MF); c = -27.+np.clip((932-Z)/26, 0, 1)*-14
    e = (np.abs(X/w)**2.2+np.abs(np.minimum(Y-c, 0)/(c-a))**2.2)**(1/2.2); s.f = np.maximum(np.maximum((e-1)*np.minimum(w, c-a), Y-c), np.maximum(MZ[0]+np.clip(np.abs(X)-14, 0, 40)*.42-Z, Z-MZ[-1])).astype(np.float32)
    s.path([(0, -62, 946), (0, -70, 934), (0, -79, 924), (0, -84, 919.5)], (13, 12.5, 9.2, 6.4), 9); s.ell((8, -74, 918), (7, 8, 6), 5); s.ell((0, -88, 922), (4.6, 3.4, 3.2), 1.4, mir=False)      # 鼻先
    s.ell((31, -55, 933), (12, 11, 10), 12);      # ほお
    for g in (1, -1):
        s.path([(g*31, -50, 992), (g*32.5, -51, 1008), (g*33, -51, 1022), (g*32.5, -50, 1034)], (14, 11, 6.6, 1.6), 5); s.path([(g*32, -65, 1000), (g*32.5, -61, 1011), (g*32.5, -56, 1023)], (7, 5.4, 2.4), 1.5, sub=True) if 'sub' in s.path.__code__.co_varnames else s.ell((g*32.3, -64, 1008), (7, 7, 14), 2, mir=False, sub=True)
        s.ell((g*25, -73, 949), (12, 5, 3.8), 1.4, R=rot('y', -g*24), mir=False, sub=True)      # 目
    return s


def body(s, shell, feet):
    L = s.loft; E = s.ell
    L([(0, 3, 76, 112, 85), (0, 3, 100, 117, 88), (0, 3, 200, 115, 86), (0, 1, 300, 111, 82), (0, 0, 400, 108, 81), (0, -2, 500, 101, 79), (0, -4, 560, 95, 79), (0, -4, 605, 92, 78)], 4, p=2.5, fold=3.4, nf=7, seed=3)
    s.path([(-78, -52, 80), (-80, -50, 200), (-80, -48, 330)], 4, 6)      # 前合わせの端
    L([(0, -3, 596, 92, 78), (0, -1, 625, 94, 80), (0, 1, 700, 96, 80), (0, 9, 750, 92, 74), (0, 19, 800, 80, 66), (0, 28, 835, 60, 50), (0, 33, 858, 45, 38), (0, 36, 874, 37, 31)], 5, p=2.45, fold=3, nf=7, seed=5)
    shell(s, lambda: L(HAORI, 4, p=2.5, jag=3, fold=4.5, nf=9, seed=6), lambda x, y, z: np.where(y < 8, EL(z)-np.abs(x), -30.))      # 羽織
    feet(s, 67, 32, 15, 20, .30); X, Y, Z = grid(s); s.f = np.maximum(s.f, .7-Z).astype(np.float32)


def ue(X): return 535+np.clip(np.abs(X)-138, -20, 80)*.40      # 袖口の、斜めの切り口
def sode(s):
    """広い袖口。前は斜めに開き、後ろは袋になって下がる。中は空ける"""
    X, Y, Z = grid(s); o = s.f; k = np.maximum(ue(X)-Z, 0)-0.; fr = np.where(Y < 44, 1, 0); cut = np.maximum(ue(X)-Z, Y-44); s.f = np.maximum(np.maximum(o, cut if 0 else np.minimum(ue(X)-Z, 44-Y)), np.minimum(np.minimum(-(o+5.4), ue(X)+46-Z), np.where(Y < 48, 30., -30.)+0*Z+0*X)).astype(np.float32); return s


def men_ko(s, x, y, z, w, h, k):
    """胸に下げた小さな面"""
    s.ell((x, y, z), (w*.92, 9.5, h*.93), 2, mir=False); s.ell((x, y-2, z+h*.22), (w*.82, 9, h*.44), 5, mir=False); s.ell((x, y-8, z-h*.10), (w*.20, 5, h*.24), 4, mir=False); s.ell((x, y-5, z-h*.52), (w*.44, 5, h*.22), 4, mir=False)
    for g in (1, -1): s.ell((x+g*w*.42, y-8, z+h*.12), (w*.24, 4, h*.09), 1.5, mir=False, sub=True); s.path([(x+g*w*.55, y, z+h*.62), (x+g*w*.82, y-1, z+h*.90), (x+g*w*.76, y-2, z+h*1.18)], (w*.26, w*.19, w*.05) if k == 'o' else (w*.34, w*.26, w*.05), 3)


def dogu(d):
    e8 = N8(); o = []; K = e8.Kawa([d['Body']]); tape = e8.obi_tape; s = Field((-128, -132, 344), (128, 90, 904), 1.75)      # 羽織の襟
    S = [((-16, 61, 884), (0, .4, -.92)), ((0, 61, 882), (0, .4, -.92)), ((30, 56, 883), (.4, .3, -.85)), ((48, 35, 880), (.75, .15, -.62)), ((55, 10, 872), (.85, 0, -.52)), ((57, -14, 858), (.88, -.15, -.45))]; zz = (832, 805, 770, 730, 690, 650, 610, 570, 530, 490, 450, 410, 370, 358)
    for g, E_ in ((-1, ER), (1, EL)): Q = [(E_(z)+g*12, K.y(E_(z)+g*14, z)-1.4, z) for z in zz]; tape(s, [(g*a, b, c) for (a, b, c), _ in S]+Q, [(g*a, b, c) for _, (a, b, c) in S]+[(g*.92, 0, -.35)]*2+[(1.*g, 0, 0)]*(len(Q)-2), 13., 3.)
    o.append(('Kubi', s, .14)); s = Field((-112, -108, 548), (112, 100, 620), 1.7)      # 赤い帯
    s.loft([(0, -4, 564, 98, 81.5), (0, -4, 602, 96.5, 80.5)], 3, p=2.5, fold=1., nf=9, seed=2)
    for z, a, f in ((569, 2.4, 0), (579, -3, 1), (590, 3, 2.4), (599, -1.6, .6)): s.path([(97*np.sign(np.sin(q))*np.abs(np.sin(q))**.86, -4-80.5*np.sign(np.cos(q))*np.abs(np.cos(q))**.86, z+a*np.sin(q+f)) for q in np.linspace(0, 6.283, 50)], 5, 2)
    o.append(('Obi', s, .08)); B = e8.Kawa([d['Body'], s, dict((a, b) for a, b, _ in o)['Kubi']]); s = Field((-124, -150, 404), (124, 40, 878), 1.35); y = lambda x, z: B.y(x, z)      # 下げた面・札・紐
    yk = {}
    for i, (x, z, w, h, k) in enumerate(MEN): yk[i] = min(y(x+a*w, z+b*h) for a in (-.6, 0, .6) for b in (-.6, 0, .6))-8.; men_ko(s, x, yk[i], z, w, h, k)
    for i, (x, z, t) in enumerate(FUDA):
        q = min(y(x+a, z+b) for a in (-10, 0, 10) for b in (-20, 0, 20))-3.4; u = A([np.sin(t), 0, np.cos(t)])*(22 if i < 4 else 25); e8.plate(s, A([x, q, z])+u, A([x, q, z])-u, 13.5 if i < 4 else 15, 1.7); p = A([x, q, z])+u; m = MEN[i]; s.path([(m[0], yk[i]+2, m[1]-m[3]*.8), tuple(p-A([0, 1.5, 4]))], 1.7, .8)
    r = lambda Q, e=1.6: [(a, y(a, b)-e, b) for a, b in Q]
    for g in (1, -1): s.path([(g*57, 8, 872), (g*62, -10, 862)]+r([(g*72, 838), (g*78, 812), (g*79, 790)]), 2.4, 1); s.path(r([(g*78, 738), (g*80, 712), (g*79, 678)]), 1.9, 1)
    c = [(x, min(y(x, z), -76)-3, z) for x, z in ((-74, 714), (-54, 692), (-32, 676), (-8, 668), (0, 667), (8, 668), (32, 677), (54, 694), (74, 716))]; s.path(curve(c, 30).tolist(), 2.5, 1); yb = y(0, 660)-5      # 羽織の紐と、結び
    s.ell((0, yb, 667), (5, 4.4, 5), 1.5, mir=False)
    for g in (1, -1): s.path([(g*2, yb, 667), (g*12, yb-2, 668), (g*17, yb-1, 655), (g*9, yb-1, 652), (g*2, yb-1, 665)], 2., .8); s.path([(g*1.5, yb, 664), (g*5, yb, 645), (g*(10 if g > 0 else 3), yb, 622)], (2.3, 2.2, 2.6), .8)
    s.path([(37, y(37, 606)-2, 606), (37, y(37, 580)-2.5, 580), (37, yk[4], 540)], 2.6, 1); o.append(('Kake', s, .16)); o.append(('Men', men(), .10))
    s = Field((-40, 44, 778), (40, 124, 944), 1.4); s.loft([(0, 94, 790, 3, 3), (1, 95, 806, 8, 5), (0, 95, 828, 16, 9), (0, 92, 850, 21, 12), (0, 87, 872, 22, 14), (0, 80, 892, 19, 14), (0, 72, 910, 14, 12), (0, 65, 926, 11, 11)], 3, mir=False, p=2.2, fold=2., nf=13, seed=6)      # 束ねた髪
    for Q in ([(-13, 93, 846), (-17, 95, 822), (-12, 96, 802)], [(13, 93, 846), (18, 95, 824), (13, 97, 806)]): s.path(Q, (5, 3.6, 1.), 3)
    o.append(('Fusa', s, .08)); s = Field((-66, -60, 916), (66, 92, 976), 1.2)      # 面の紐と、髪の結い紐
    w = e8.un_(A([0, 14., -12])); v = np.cross(w, [1, 0, 0])
    for h in (-4, 0, 4): s.path([A([0, 62, 929])+w*h+A([1, 0, 0])*12*np.cos(t)+v*11.2*np.sin(t) for t in np.linspace(0, 6.283, 22)], 2.3, 1)
    H = e8.Kawa([d['Hair'], d['Head']])
    for g in (1, -1): s.path([(g*49.5, -30, 953), (g*57.5, -12, 954), (g*60.5, 4, 953), (g*60, 20, 951), (g*55, 38, 948), (g*44, 53, 944), (g*28, 63, 939), (g*13, 66, 934)], 1.7, .8)
    o.append(('Himo', s, .04)); return o


# ---------- 色 ----------
ZERO = ('Kubi', 'Obi', 'Kake', 'Himo', 'Eri', 'Juban', 'Fusa')
def clean(v, S, im):
    """前の絵：胸の面・札・紐を、きれいな布の所で埋める。羽織は下の方、着物は左どなりから借りる"""
    if v != 'front': return im
    g, c = int(S['ground']), P['CX']; o = im.copy(); zz = np.arange(420, 842); f0 = (st((zz-420)/40)*st((846-zz)/30))[:, None]; B = S['back'].astype(np.float32); xx = np.arange(57, 116); f1 = st((116-xx)/12)[None]; gain = np.median(im[g-420:g-380, c+60:c+110].reshape(-1, 3), 0)/np.median(B[g-420:g-380, P['BX']+20:P['BX']+90].reshape(-1, 3), 0)
    for sg in (1, -1): f = (f0*f1)[..., None]; q = B[(g-zz)[:, None], (P['BX']-sg*(xx*.78-6)).round().astype(int)[None]]*(gain*.5+.5); a = (g-zz)[:, None], (c+sg*xx)[None]; o[a] = o[a]*(1-f)+q*f
    z = np.arange(408, 562); a = im[g-z][:, c-46:c+10].copy(); u = st(np.arange(56)/10)[None, :, None]*st((56-np.arange(56))/6)[None, :, None]; b = o[g-z][:, c+4:c+60]; o[(g-z)[:, None], np.arange(c+4, c+60)[None]] = b*(1-u)+a[:, ::-1]*u
    return o


def view(v, nm, pos, nor, x, y, w):
    X, Y, Z = pos.T; ax = np.abs(X); arm = np.char.startswith(nm, 'Arm'); sd = v in ('left', 'right'); w = np.where(np.isin(nm, ZERO), 0, w)
    if sd: w = np.where((nm == 'Body') & (Z > 364) | (nm == 'Head') | arm & (ax < 112) & (Z > 700), 0, w)
    else: w = np.where(arm & (v == 'back') & (ax < 112) & (Z < 700), 0, w); w = np.where((nm == 'Hair') & (np.abs(nor[:, 1]) < .5), w*.03, w); w = np.where((nm == 'Men') & (nor[:, 1] > -.35), w*.05, w)
    return x, y, w


def paint(nm, pos, nor, col, S, g, c, fr, nz):
    e8 = N8(); X, Y, Z = pos.T; ax = np.abs(X); body = nm == 'Body'; arm = np.char.startswith(nm, 'Arm'); pic = dict(front=clean('front', S, S['front'].astype(np.float32)), back=S['back'].astype(np.float32), side=S['side'].astype(np.float32))
    sm = lambda v, x, z: np.stack([ndi.map_coordinates(pic[v][..., i], [g-z, (x+c['CX']) if v == 'front' else (c['BX']-x) if v == 'back' else x+c['SY']], order=1, mode='nearest') for i in range(3)], 1); mixc = lambda a, b, f: a*(1-np.asarray(f, float)[:, None])+b*np.asarray(f, float)[:, None]
    med = lambda v, x0, x1, z0, z1: np.median(pic[v][int(g-z1):int(g-z0), int((c['CX']+x0) if v == 'front' else c['BX']-x1):int((c['CX']+x1) if v == 'front' else c['BX']-x0)].reshape(-1, 3), 0); hc_, kc = med('back', -70, 70, 560, 740), med('front', -30, 20, 640, 740); weave = .03*np.sin(Z*1.3)*np.sin(X*1.1+Y*1.1)
    e_ = lambda k: (np.abs(X/np.interp(Z, [q[2] for q in HAORI], [q[3]-k for q in HAORI]))**2.5+np.abs((Y-np.interp(Z, [q[2] for q in HAORI], [q[1] for q in HAORI]))/np.interp(Z, [q[2] for q in HAORI], [q[4]-k for q in HAORI]))**2.5)**.4; hao = body & (Z > 332) & (e_(4) > 1) & ~((Y < 4) & (ax < EL(Z)-1)); out = hao & (e_(1) > (.96 if 0 else np.where(Z < 392, .90, .96)))
    zc = np.clip(Z, 384, 836); xs = np.sign(X)*(34+np.abs((Y+150) % 116-58)); f = out*st((.72-np.abs(nor[:, 1]))/.3)*(Z < 850); col = mixc(col, sm('back', xs, zc)*(.95+.06*nz)[:, None], f)      # 羽織の脇
    col = mixc(col, sm('back', np.clip(X, -108, 108), zc), out*(nor[:, 1] > 0)*st((398-Z)/10)); col = mixc(col, sm('front', np.sign(X)*np.clip(ax, 64, 118), np.maximum(Z, 392)), out*(nor[:, 1] < -.2)*st((392-Z)/8))      # 裾の線
    xb = np.where(ax < 32, X+np.where(X >= 0, 50., -50.), X); col = mixc(col, sm('back', xb, zc), hao*(nor[:, 1] > 0)*st((Z-770)/14)*st((44-ax)/8))      # 束ね髪の跡
    f = np.maximum(out, arm)*st((Z-776)/18)*st((nor[:, 2]-.25)/.3); col = mixc(col, hc_*(1.02+.10*nz+weave)[:, None], f*.6)
    k = hao & ~out | body & (Z > 332) & (Z < 380) & (nor[:, 2] < -.88) & (e_(14) > 1); ow = (X*nor[:, 0]+(Y-10)*nor[:, 1]) > .25*np.hypot(X, Y-10); col[k] = hc_*np.where(ow[k] & (nor[k, 2] > -.88), .84, .42)[:, None]*(1+.10*nz[k])[:, None]      # 羽織の裏
    ins = body & ~hao & (Z > 362) & (Z < 860); f = ins*np.maximum(st((ax-44)/10), nor[:, 1] > -.2); col = mixc(col, kc*(.86+.10*nz+weave)[:, None], f)      # 羽織の下の着物
    lu, sk = col.mean(1), col[:, 2]-col[:, 0]; k = body & (Z > 90) & (sk > 44); col[k] = kc*(.95+.1*nz[k])[:, None]
    u = (body*(Y < 34)*st((np.interp(Z, (768, 800, 826, 860), (0, 11, 24, 40))-ax)/4)*(Z > 768))[:, None]; col = col*(1-u)+SKIN*(.76+.04*nz)[:, None]*u      # 胸もと
    k = body & (Z < 78); col[k] = kc*(.72+.24*np.clip(nor[k, 2], -.4, 1)+.08*nz[k])[:, None]; q = k & (Z < 15); col[q] = A([84, 118, 146])*(.76+.18*np.sin(X[q]*.6)*np.sin(Y[q]*.6)+.10*nz[q])[:, None]; J = fr; q = k & (nor[:, 1] < -.1) & (Z < 72) | k & (Z >= 15) & (nor[:, 2] > .3) & (Y < -10); col = mixc(col, J, q*.85)      # 足袋と草履
    k = nm == 'Kubi'; q = sm('front', X, Z); col[k] = hc_*(.96+.10*nz[k]+weave[k])[:, None]; col = mixc(col, q, k*st((-nor[:, 1]-.15)/.3)*st((840-Z)/14)*st((q.mean(1)-40)/20))
    k = nm == 'Eri'; col[k] = kc*(1.10+.10*nz[k]+weave[k])[:, None]; k = nm == 'Juban'; col[k] = A([150, 178, 196])*(.92+.08*nz[k]+weave[k])[:, None]
    k = nm == 'Obi'; col[k] = A([46, 52, 128])*(.82+.18*np.sin(Z[k]*.62+np.sin(X[k]*.05)*2.2)+.10*nz[k]+.22*np.clip(nor[k, 2], -.6, .8))[:, None]
    # 袖の内
    ay = np.interp(Z, [q[0] for q in ARM[0]], [q[1] for q in ARM[0]]); ry = np.interp(Z, [q[0] for q in ARM[0]], [q[0] for q in ARM[3]]); inn = arm & (Z < 590) & (((ax-ay)*np.sign(X)*nor[:, 0]+(Y-ry)*nor[:, 1]) < -4); col[inn] = hc_*(.40+.06*nz[inn])[:, None]
    k = arm & (col[:, 2]-col[:, 0] > 34); col[k] = hc_*(.80+.10*nz[k])[:, None]
    f = arm*(~inn)*st((576-Z)/22)*(nor[:, 1] > -.2)*.9; col = mixc(col, hc_*(.80+.08*nz+.06*np.sin(X*.22+Z*.05)+weave)[:, None], f)
    # 髪
    from npc5_shape import hair_paint; k = nm == 'Hair'; hc, rg = hair_paint(pos[k], (0, 60, 930.)); q = np.clip(col[k].mean(1), 24, 80); bg = (col[k][:, 2]-col[k][:, 0] > 26) | (col[k].mean(1) > 120); q = np.where(bg, 44, q); col[k] = A([8, 8, 9.])+hc*A([.94, .95, .97])*(.80+.45*(q/48-.6)).clip(.7, 1.35)[:, None]
    k = nm == 'Fusa'; a = X[k]/np.interp(Z[k], (790, 828, 850, 872, 910, 926), (4, 16, 21, 22, 14, 11)); s1 = .5+.5*np.sin(a*40+2*np.sin(a*9)); s2 = .5+.5*np.sin(a*17+1.3); col[k] = A([33, 33, 35])*(.56+.52*s1+.36*s2+.40*np.exp(-((Z[k]-872+10*np.sin(a*7))/20)**2)*s2*1.6+.08*nz[k])[:, None]
    k = nm == 'Himo'; col[k] = A([44, 58, 76])*(.8+.24*np.sin((X[k]+Y[k]+Z[k])*1.5)+.10*nz[k])[:, None]
    # 頭と首。口もとは前の絵から
    k = nm == 'Head'; ex, ey, ez = EAR; ear = k & (ax > 45) & (np.hypot((Y-ey)/14, (Z-ez)/20) < 1.15); e = np.hypot((Y-ey+1)/7, (Z-ez-1)/11); sh = 1.0-.26*st((874-Z)/22)*st((24-Y)/40)-.12*st((ax-30)/18)*(Z < 905)+.04*nz; sh = np.where(ear, .70+.32*np.clip((e-.45)/.5, 0, 1)-.12*np.exp(-((e-1.25)/.12)**2), sh); q = SKIN*sh[:, None]
    f = k*st((-nor[:, 1]-.15)/.35)*st((np.interp(Z, (872, 880, 890, 900, 912), (10, 19, 27, 33, 36))-ax)/6)*st((Z-874)/5)*st((913-Z)/3); q = mixc(q, fr, f); h = np.clip((e8.hae(ID, X, Y, Z)+1.6*np.sin(X*2.1+Z*.35)*np.sin(Y*1.7))/5, 0, 1)*(~ear)*(Z > 894); q = mixc(q, A([38, 40, 44])*(.8+.3*nz)[:, None], h); col[k] = q[k]
    # 半面：前と横の絵。縁と裏は木の色
    k = nm == 'Men'; iv = A([196, 212, 222])*(.96+.05*nz)[:, None]; bad = k & ((col[:, 2]-col[:, 0] > 50) | (ax > 40) & (Z < 990) & (Y > -36) & (col.mean(1) < 110) | (col.mean(1) < 70) & (np.hypot((ax-29)/25, (Z-951)/15) > 1)) & (np.hypot(X/8, (Z-921)/6) > 1); col = np.where(bad[:, None], iv, col); f = k*st((ax-38)/5)*np.exp(-((Z-951)/13)**4)*(Y > -62)*.8; col = mixc(col, iv, f); r = k & (nor[:, 1] > .45) & (Z < 996); col[r] = A([88, 112, 132])*(.8+.2*nz[r])[:, None]
    # 下げた面と札：前の絵をそのまま。横を向いた面は、少し内側の色
    k = nm == 'Kake'; q2 = np.c_[X, Z]; dm = A([np.maximum(np.abs(X-x)/(w*1.02), np.abs(Z-z)/(h*1.06)) for x, z, w, h, _ in MEN]); i = dm.argmin(0); near = dm.min(0) < 1; cx, cz, sw, shh = [A([m[j] for m in MEN])[i] for j in range(4)]; t = np.where(nor[:, 1] < -.5, 1., .84); m3 = lambda x, z: np.stack([ndi.map_coordinates(S['front'].astype(np.float32)[..., j], [g-z, x+c['CX']], order=1) for j in range(3)], 1)
    col[k] = A([56, 80, 104])*(.78+.24*np.sin((X[k]*.8+Z[k])*1.3)+.10*nz[k])[:, None]; q = m3(cx+(X-cx)*t*.94, cz+(Z-cz)*np.where(nor[:, 1] < -.5, .97, .84)); base = np.where((i == 0)[:, None], A([190, 206, 216]), A([62, 92, 122])); q = np.where(((nor[:, 1] > -.2) | (np.abs(q-hc_).sum(1) < 34))[:, None], base*(.72+.2*nz)[:, None], q); col = mixc(col, q, k*near)
    fd = np.min([np.maximum(np.abs(X-x-(Z-z)*t_)/14.5, np.abs(Z-z)/(25 if j < 4 else 28)) for j, (x, z, t_) in enumerate(FUDA)], 0) < 1; col[k & fd & ~near] = (A([150, 172, 186])*(.90+.10*nz+.025*np.sin(Z*.21+X*.1))[:, None])[k & fd & ~near]
    return col
