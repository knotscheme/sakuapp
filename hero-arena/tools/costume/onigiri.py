"""ロックの 特別アバター「なかみナイショおにぎり」。g_onigiri … ふだん（三角の おにぎり・のり・げた）、onigiri … 変身中（こんがり 焼けた 焼きおにぎり。具は わざで つかう）"""
from chars import *

RI, RI2, NO, NO2, BK, WH, PK, RD, RD2, WD, WD2 = [rgb(h) for h in ('fffaf0', 'ded3bd', '2c4636', '14241b', '17131a', 'ffffff', 'ffab8f', 'e8323c', 'a5141f', 'c98a4b', '8a5426')]
soft = lambda a, b: (lambda c, n: lerp(a, b, n.y * .5 + .6))
rice = lambda c, n: lerp(RI2, RI, max(0, min(1, n.y * .3 + .82 + c.y * .05)))
nori = lambda c, n: lerp(NO2, NO, .5 + .5 * math.sin(c.x * 23 + math.sin(c.y * 17) * 2) * math.sin(c.y * 19 + c.x * 5))
TA, TA2, TA3 = rgb('f2b65a'), rgb('bd6f22'), rgb('6e3510')
def toast(c, n):   # しょうゆの こげ目：ふちと まだらが こい
    k = .5 + .5 * math.sin(c.x * 3.1 + 1.3 * math.sin(c.y * 2.3)) * math.sin(c.y * 2.7 + c.z * 2)
    return lerp(lerp(TA, TA2, k * .7), TA3, max(0, min(.6, (abs(c.x) / WX(c.y) - .8) * 1.8)) if -1.6 < c.y < 2.6 else .2)
# 三角の りんかく：高さ → よこ はば・おくゆき
PR = [(-1.62, 1.0, .5), (-1.52, 1.4, .78), (-1.25, 1.74, .97), (-.85, 1.9, 1.06), (-.35, 1.88, 1.08), (.25, 1.74, 1.06), (.85, 1.56, 1.02), (1.4, 1.36, .97), (1.85, 1.15, .9), (2.2, .93, .81), (2.45, .7, .68), (2.6, .44, .48), (2.67, .1, .14)]
PW = 2.5   # 四角っぽさ（2＝だ円）


def prof(y, i):
    y = max(PR[0][0], min(PR[-1][0], y))
    for k in range(len(PR) - 1):
        a, b = PR[k], PR[k + 1]
        if y <= b[0]:
            p, q = PR[max(0, k - 1)], PR[min(len(PR) - 1, k + 2)]; h = b[0] - a[0]; t = (y - a[0]) / h; m0 = (b[i] - p[i]) / (b[0] - p[0]) * h; m1 = (q[i] - a[i]) / (q[0] - a[0]) * h
            return (2 * t ** 3 - 3 * t * t + 1) * a[i] + (t ** 3 - 2 * t * t + t) * m0 + (3 * t * t - 2 * t ** 3) * b[i] + (t ** 3 - t * t) * m1


WX, DZ = lambda y: max(.02, prof(y, 1)), lambda y: max(.02, prof(y, 2))
def at(a, y, k=1):
    c, s = math.cos(a), math.sin(a); f = lambda v: math.copysign(abs(v) ** (2 / PW), v); return V((f(c) * WX(y) * k, y, f(s) * DZ(y) * k))
def front(x, y): return -DZ(y) * max(.001, 1 - abs(x / WX(y)) ** PW) ** (1 / PW)


def body(K, part, y0, y1, col, cut=None, ny=26, k=1):
    bm = bmesh.new(); n = 56; R = []
    for j in range(ny + 1):
        y = y0 + (y1 - y0) * j / ny; e = k
        R.append([bm.verts.new(at(i / n * math.tau, y + (cut(i / n * math.tau) if cut and j == ny else 0), e)) for i in range(n)])
    for a, b in zip(R, R[1:]):
        for i in range(n): bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    bm.faces.new(R[0][::-1]); bm.faces.new(R[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); return K.add(part, bm, col, 'plush')


def grains(K, part, y0, y1, num, col, seed, skip=None):
    """ごはん粒：ひょうめんに 半分 うまった 小さな つぶ"""
    import random; r = random.Random(seed); done = []
    for _ in range(num * 14):
        if len(done) >= num: break
        y = r.uniform(y0, y1)
        if r.random() > (WX(y) + .15) / 1.9: continue
        p = at(r.uniform(0, math.tau), y)
        if (skip and skip(p)) or any((p - q).length < .24 for q in done): continue
        done.append(p); n = V((p.x / WX(y) ** 2, .28, p.z / DZ(y) ** 2)).normalized(); a = math.degrees(math.atan2(n.x, -n.z))
        K.ball(part, p - n * .034, (.056, .11, .056), col, 'plush', rot=(0, -a, r.uniform(-80, 80)), u=8, v=6)


def eye(K, x, y, r, droop=20):
    for s in (1, -1):
        z = front(x, y); K.ball(HEAD, (s * x, y, z), (r * 1.1, r * .92, r * .42), BK, 'skin', rot=(0, -s * 14, s * -droop), u=20, v=14)
        K.ball(HEAD, (s * x - r * .2, y + r * .28, z - r * .36), (r * .27, r * .27, r * .16), WH, 'skin', u=10, v=7)


def face(K, mad):
    ex, ey = .56, 1.5; eye(K, ex, ey, .105)
    for s in (1, -1): K.ball(HEAD, (s * .88, 1.25, front(.88, 1.25) + .02), (.17, .11, .05), PK if not mad else rgb('ff7d5a'), 'plush', rot=(0, -s * 26, 0))
    # ひみつを まもる 口：ぎゅっと「へ」。変身中は きりっと した まゆ
    if mad:
        for q in (1, -1): K.tube(HEAD, [(q * (ex - .17), ey + .19, front(ex - .17, ey + .19) - .01), (q * (ex + .15), ey + .31, front(ex + .15, ey + .31) - .01)], [.04, .034], BK, 'skin', seg=8)
    if True:
        P = [(x, 1.33 - abs(x) ** 1.4 * .5, front(x, 1.3) - .015) for x in [i / 8 * .17 for i in range(-8, 9)]]; K.tube(HEAD, P, [.012 + .022 * (1 - (i / 8 - 1) ** 2) ** .5 for i in range(17)], BK, 'skin', seg=8)


def patch(K, y0, y1, w, col):
    """のり：おなかを したから まく 四角い シート（前と 後ろ・おしりの 下で つながる）"""
    bm = bmesh.new(); nx = 14; L = []
    ys = [y1 - (y1 - y0) * j / 14 for j in range(15)]
    path = [(y, -1) for y in ys] + [(y, 1) for y in ys[::-1]]
    for y, s in path:
        L.append([bm.verts.new((x + .015 * math.sin(y * 9) * (abs(x) / w), y - (.05 if y <= y0 + .01 else 0), s * (-front(x, y) + .035))) for x in [w * (i / nx * 2 - 1) for i in range(nx + 1)]])
    for a, b in zip(L, L[1:]):
        for i in range(nx): bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); h = K.add(CHEST, bm, col, 'plush'); m = h.modifiers.new('s', 'SOLIDIFY'); m.thickness = .05; m.offset = 0; K.apply(h); K.paint(h, col)


def limbs(K, col):
    # うで：ごはんの ちいさな ぷっくり（にぎりこぶし）
    K.loft(UA, [(.72, .16, .18, 1.5, 0), (.56, .3, .32, 1.62, 0), (.2, .34, .35, 1.76, 0), (-.1, .32, .33, 1.82, 0), (-.24, .2, .2, 1.84, 0)], col, 'plush', seg=22)
    K.loft(LA, [(.12, .2, .2, 1.8, 0), (-.02, .32, .33, 1.82, 0), (-.4, .34, .35, 1.84, -.02), (-.6, .3, .31, 1.84, -.03), (-.7, .18, .18, 1.84, -.03)], col, 'plush', seg=22)
    K.ball(HAND, (1.84, -.84, -.05), (.4, .39, .42), col, 'plush', u=26, v=18); K.ball(HAND, (1.54, -.76, -.26), (.15, .2, .17), col, 'plush', rot=(0, 0, 24))
    K.fuse(HAND, 900, .03, 4)
    # あし：ひざの つぎ目を 見せない 短い つつ ＋ げた
    K.loft(UL, [(-1.0, .3, .34, .62, 0), (-1.2, .44, .47, .63, 0), (-1.7, .43, .46, .63, 0), (-2.05, .42, .45, .63, 0), (-2.2, .34, .37, .63, 0), (-2.3, .18, .2, .63, 0)], col, 'plush', seg=24)
    K.loft(LL, [(-1.65, .18, .2, .63, 0), (-1.78, .36, .39, .63, 0), (-1.95, .424, .454, .63, 0), (-2.35, .42, .46, .63, -.02), (-2.52, .34, .38, .63, -.02)], col, 'plush', seg=24)


def geta(K, col, wood):
    K.ball(FOOT, (.63, -2.52, -.14), (.44, .2, .6), col, 'plush', u=26, v=14)
    K.box(FOOT, (.63, -2.72, -.14), (.98, .13, 1.44), wood, 'wood', bevel=.06)
    for z in (-.5, .24): K.box(FOOT, (.63, -2.89, z), (.9, .26, .17), wood, 'wood', bevel=.03)
    for s in (1, -1): K.tube(FOOT, [(.63, -2.62, -.68), (.63 + s * .2, -2.36, -.46), (.63 + s * .42, -2.5, -.06), (.63 + s * .44, -2.66, .08)], [.05, .07, .07, .05], soft(RD2, RD), 'plush', seg=10)


def g_onigiri(K):
    body(K, HEAD, .74, 2.67, rice); body(K, CHEST, -1.62, 1.0, rice, k=.992); body(K, HIP, -1.5, -.6, rice, ny=8, k=.93)
    keep = lambda p: p.z < 0 and abs(p.x) < 1.02 and 1.0 < p.y < 1.9
    grains(K, HEAD, .85, 2.55, 80, rice, 3, keep); grains(K, CHEST, -1.4, .66, 110, rice, 5, lambda p: abs(p.x) < .84)
    face(K, False); patch(K, -1.62, .42, .78, nori)
    limbs(K, rice); geta(K, rice, soft(WD2, WD))


def onigiri(K):
    # こんがり 焼けた からだ（のり なし）
    body(K, HEAD, .74, 2.67, toast); body(K, CHEST, -1.62, 1.0, toast, k=.992); body(K, HIP, -1.5, -.6, toast, ny=8, k=.93)
    keep = lambda p: p.z < 0 and abs(p.x) < 1.02 and 1.0 < p.y < 1.9
    grains(K, HEAD, .85, 2.55, 80, toast, 3, keep); grains(K, CHEST, -1.4, .66, 125, toast, 5)
    face(K, True)
    # やきあみの あと：前と 後ろに ななめ 3本
    for s in (1, -1):
        for y in (-1.0, -.5, 0):
            P = [(x, y + x * .22, s * (front(x, y + x * .22) + .012)) for x in [i / 12 * 1.12 for i in range(-12, 13)]]; K.tube(CHEST, P, [.012 + .062 * (1 - (i / 12 - 1) ** 2) ** .5 for i in range(25)], TA3, 'plush', seg=8)
    limbs(K, toast); geta(K, toast, soft(rgb('3a2416'), rgb('6a4326')))


ONIGIRI = {'g_onigiri': (g_onigiri, 'ffdf9a'), 'onigiri': (onigiri, 'ffb04a')}
