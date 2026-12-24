"""3人の 新キャラ：メロディ（音）・パピヨン（蝶）・ミラー（鏡）。art/ch_*.png と art/ev_*.png に あわせる。
名前 … 変身中の 全身、g_… … ふだんの 装備、…2 … 進化、…fx … 手に もつ 武器と わざの 部品"""
from chars import *
from gear import mitt, cuff, boot, pad, belt, strap
from evo2 import sheet, T4
import girlface
D = math.radians
BK, BZ, GO, G2, GR = rgb('2a272c'), rgb('4a4038'), rgb('dca43a'), rgb('8d6320'), rgb('16161a')
SKN, SK2 = rgb('ffdcc4'), rgb('f2b598')


def smooth(P, m=5):
    P = [V(p) for p in P]; Q = []
    for i in range(len(P) - 1):
        a, b, c, d = P[max(0, i - 1)], P[i], P[i + 1], P[min(len(P) - 1, i + 2)]
        for j in range(m): t = j / m; Q.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return Q + [P[-1]]


# ---------------------------------------------------------------- かわいい 顔（絵は girlface.py。build.py が やきこむ）
FM = {}
def facecol(c, n):
    """R, G … 絵の いち、B … 正面の つよさ"""
    return ((c.x + .55) / 1.1, (c.y - 1.0) / 1.3, max(0, min(1, (-n.z - .02) * 5)))


def face(K, key):
    """アニメの 顔：まるい ほお・小さい あご・大きな 目"""
    P = [(1.03, .1, .12, 0, -.06), (1.045, .27, .27, 0, -.05, 2.1), (1.085, .385, .385, 0, -.04, 2.2), (1.15, .475, .47, 0, -.02, 2.3), (1.26, .54, .53, 0, -.01, 2.4), (1.42, .572, .553, 0, 0, 2.45), (1.65, .578, .557, 0, 0, 2.4), (1.9, .565, .545, 0, 0, 2.3), (2.16, .46, .45), (2.36, .1, .1)]
    K.loft(HEAD, P, facecol, 'face:' + key, seg=40, sub=5); K.loft(HEAD, [(.84, .15, .16), (1.0, .14, .15, 0, .0), (1.2, .15, .16, 0, .04)], SKN, 'clean', seg=14)


def strand(K, P, w, col, part=HEAD, th=.34, m=5, c=None, tipk=1.5):
    """毛たば：ひらたく、まん中に うねが あり、先が とがる。c … 頭の 中心（毛の 面が 外を むく）"""
    Q = smooth(P, m); n = len(Q) - 1; c = V(c) if c is not None else V((0, 1.75, .05)); bm = bmesh.new(); R = []
    for i, p in enumerate(Q):
        t = i / n; d = (Q[min(n, i + 1)] - Q[max(0, i - 1)]).normalized(); o = p - c; o = (o - d * o.dot(d)); o = o.normalized() if o.length > 1e-4 else V((0, 0, -1)); s = d.cross(o).normalized(); r = w * min(1, .55 + t * 2.2) * max(0, 1 - max(0, (t - .3) / .7) ** tipk); r = max(r, .004)
        R.append([bm.verts.new(p + s * r * a + o * r * th * b) for a, b in ((-1, -.15), (-.62, .55), (-.2, .82), (0, .66), (.24, .86), (.66, .5), (1, -.15), (0, -.6))])
    for a, b in zip(R, R[1:]):
        for j in range(8): bm.faces.new((a[j], a[(j + 1) % 8], b[(j + 1) % 8], b[j]))
    bm.faces.new(R[0]); bm.faces.new(R[-1]); return K.add(part, bm, col, 'hair')


def E(az, el, k=1.0, c=(0, 1.72, .03), r=(.6, .66, .59)):
    """頭の まわりの 点。az … 0 まえ・90 みぎ・180 うしろ、el … 高さ（度）"""
    a, e = D(az), D(el); return V((c[0] + math.sin(a) * math.cos(e) * r[0] * k, c[1] + math.sin(e) * r[1] * k, c[2] - math.cos(a) * math.cos(e) * r[2] * k))


def hcol(K, h0, h1, tip=None, t0=1.3, t1=.7, key=None):
    """髪の 色：上に 天使の輪、毛先は tip の 色"""
    def f(c, n):
        a = lerp(h1, h0, n.y * .35 + .72 + .16 * math.sin(c.x * 23 + c.z * 17)); h = (c.y - 1.72) / .66
        if abs(c.x) < .66: a = lerp(a, (1, .95, .88), max(0, 1 - abs(h - .62 - .05 * math.sin(c.x * 26 + c.z * 9)) * 9) * .42)
        if tip: v = key(c) if key else c.y; a = lerp(a, tip, max(0, min(1, (t0 - v) / (t0 - t1))))
        return a
    return f


def hairdone(K, tris, vox=.02, part='Hair', smooth=2):
    K.fuse(part, tris, vox, smooth, 'hair'); o = K.objs.pop(part)[0]; K.objs.setdefault(HEAD, []).append(o)
    for q in o.data.polygons: q.use_smooth = True


HR = 'Hair'
def cap(K, col): K.ball(HR, (0, 1.77, .08), (.655, .665, .62), col, 'hair', u=36, v=26)


def bangs(K, col, L, w=.17):
    """まえがみ：(むき, 先の y, 太さ, まがり)。まるい 頭に ぴったり そって ながれる"""
    for az, y, k, b in L:
        x = .6 * math.sin(D(az)); z = -.6 * max(.25, math.cos(D(az))) ** .55
        strand(K, [E(az * .3 + b * .4, 82, 1.05), E(az * .75 + b * .7, 54, 1.09), (x * .95 - b * .004, 2.02, z * .99), (x, (2.02 + y) / 2, z * 1.02), (x + b * .006, y, z * .98)], w * k, col, HR, th=.42, m=5, tipk=2.6)


def backhair(K, col, y, n=9, w=.24, a0=78, k=1.1, wave=0, out=0):
    for i in range(n):
        az = a0 + (360 - 2 * a0) * i / (n - 1); p = E(az, 0, k); u = V((p.x, 0, p.z - .03)).normalized(); P = [E(az, 80, 1.02), E(az, 46, k), E(az, 4, k + .02)]; m = 5 if y < .8 else 3; yy = y + .1 * math.sin(i * 2.4)
        for j in range(1, m + 1): t = j / m; q = u * (.65 + out * t + wave * math.sin(t * 6 + i * 1.7)) + V((u.z, 0, -u.x)) * wave * 1.1 * math.cos(t * 5 + i); P.append((q.x, 1.72 + (yy - 1.72) * t, q.z + .03))
        strand(K, P, w, col, HR, m=4, th=.5, tipk=2.6)


# ---------------------------------------------------------------- ほそい 体（関節も 内がわ：Mutation.SLIM と shot.py の SLIM）
AX = 1.5; LX = .5


def slim(K, col, kind='gloss', arms=None, akind=None, hand=None):
    """肩 → くびれ → 腰 が なめらかに つづく。腰は 高め、足は 長め"""
    ac, ak = arms or col, akind or kind
    K.loft(CHEST, [(-.9, .42, .3), (-.72, .37, .265), (-.52, .315, .225), (-.34, .3, .215), (-.14, .335, .235, 0, -.01), (.1, .4, .28, 0, -.02), (.34, .445, .3, 0, -.025), (.58, .47, .27, 0, -.01), (.76, .47, .22), (.87, .4, .19), (.95, .24, .165), (1.02, .15, .145), (1.22, .14, .14)], col, kind, seg=32)
    for x in (1, -1): K.ball(CHEST, (x * .2, .34, -.19), (.215, .2, .165), col, kind, u=18, v=12)
    K.fuse(CHEST, 1900, .026, 5)
    K.loft(HIP, [(-1.26, .16, .2), (-1.16, .38, .29), (-1.02, .47, .335, 0, .015), (-.86, .455, .32, 0, .01), (-.7, .39, .275), (-.55, .33, .24)], col, kind, seg=28); K.fuse(HIP, 800, .026, 4)
    K.loft(UA, [(.96, .09, .1, AX - .05, 0), (.88, .15, .16, AX - .04, 0), (.7, .165, .175, AX - .02, 0), (.35, .13, .14, AX, 0), (.02, .11, .115, AX, 0), (-.1, .1, .1, AX, 0)], ac, ak, seg=20)
    K.loft(LA, [(.12, .1, .1, AX, 0), (.02, .11, .115, AX, 0), (-.2, .125, .135, AX, 0), (-.5, .1, .11, AX, 0), (-.76, .075, .085, AX, 0), (-.86, .072, .082, AX, 0)], ac, ak, seg=20)
    K.loft(UL, [(-.8, .14, .16, LX, 0), (-.92, .245, .27, LX, 0), (-1.12, .255, .28, LX, 0), (-1.45, .205, .225, LX, 0), (-1.76, .15, .165, LX, 0), (-1.95, .13, .14, LX, 0)], col, kind, seg=24)
    K.loft(LL, [(-1.72, .13, .14, LX, 0), (-1.84, .148, .16, LX, -.01), (-2.06, .162, .185, LX, .03), (-2.32, .14, .16, LX, .035), (-2.62, .092, .105, LX, .02), (-2.86, .085, .1, LX, .02)], col, kind, seg=24)
    fist(K, hand or ac, ak, .56, tris=1000)


def plate(K, part, secs, col, trim=None, w=.03, kind='gloss', seg=26, sub=3, top=True, bot=True, arc=None, th=.05):
    """体を まく 板 ＋ 金の ふち"""
    K.loft(part, secs, col, kind, seg=seg, sub=sub, arc=arc, th=th, bevel=0)
    if trim is None: return
    for ok, q in ((bot, secs[0]), (top, secs[-1])):
        if not ok: continue
        y, rx, rz, cx, cz = (tuple(q) + (0, 0))[:5]; a0, a1 = arc or (0, 360); N = 34; P = [(cx + math.cos(D(a)) * (rx + (th if arc else 0)), y, cz - math.sin(D(a)) * (rz + (th if arc else 0))) for a in [a0 + (a1 - a0) * i / N for i in range(N + 1)]]; K.tube(part, P, w, trim, 'gold', seg=7)


def line(K, part, P, w, col=GO, kind='gold', neon=False, idx=None, lift=.012, sub=5):
    """面に そう ほそい かざり線"""
    return K.vein(part, P, w, col, neon=neon, bvh=K.surf(part, idx) if idx is not None else None, lift=lift, sub=sub, taper=False, kind=kind, seg=6)


def heel(K, col, trim, kind='gloss', s=1, tk='gold'):
    """ほそい ブーツの 足さき"""
    K.loft(FOOT, [(-3.0, .15 * s, .33, .5, -.12), (-2.92, .155 * s, .335, .5, -.12), (-2.83, .125 * s, .24, .5, -.05, 2), (-2.68, .095, .115, .5, .02, 2)], col, kind, seg=24); K.loft(FOOT, [(-3.02, .16 * s, .345, .5, -.12), (-2.96, .162 * s, .35, .5, -.12)], trim, tk, seg=24, sub=1); K.ball(FOOT, (.5, -2.91, -.37), (.13 * s, .085, .12), trim, tk, u=18, v=10)


def spk(K, part, M, r, cone=rgb('3a3a42'), rim=GO, cap_=GO, neon=False, d=.09):
    """スピーカー（M の -Z が おもて）"""
    at = lambda z: M @ V((0, 0, z)); rt = [math.degrees(a) for a in (M @ Matrix.Rotation(math.pi / 2, 4, 'X')).to_euler()]
    K.tube(part, [at(d), at(-d * .4)], r * .98, GR, 'metal', seg=22); K.ring(part, at(-d * .4), r * .93, r * .14, rim, 'gold', rot=rt, seg=26, rs=8); K.tube(part, [at(-d * .45), at(-d * .5)], [r * .8, r * .8], cone, 'metal', seg=22); K.ring(part, at(-d * .55), r * .56, r * .045, lerp(cone, (0, 0, 0), .55), rot=rt, seg=22, rs=5)
    if neon: K.ring(part, at(-d * .5), r * .73, r * .06, 1, rot=rt, seg=24, rs=5, neon=True)
    q = M @ Matrix.Translation((0, 0, -d * .6)); bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=14, v_segments=8, radius=1); bm.transform(q @ Matrix.Diagonal((r * .34, r * .34, r * .22, 1))); K.add(part, bm, cap_, 'gold')


def pleats(K, y, rx, rz, L, col, trim, n=14, flare=.5, kind='cloth', part=HIP, up=.0):
    """プリーツ スカート"""
    N = n * 4; rows = []
    for i in range(6):
        t = i / 5; row = []
        for j in range(N + 1): a = math.tau * j / N; w = (.09 if j % 4 in (1, 2) else -.07) * t; q = 1 + flare * t ** .85 + w; row.append((math.cos(a) * rx * q, y - L * t + up * t * abs(math.sin(a)), -math.sin(a) * rz * q))
        rows.append(row)
    sheet(K, part, rows, lambda c, nn: trim if c.y < y - L * .9 else lerp(col, tuple(v * .55 for v in col), .5 - nn.y * .3 - (c.y - y) * -.2), kind, .05)


def catphones(K, z=.05, col=GR, rim=GO, r=.27, s=1, ear=True):
    P = [(math.cos(a) * .74 * s, 1.86 + math.sin(a) * .68 * s, z) for a in [D(8 + 164 * i / 16) for i in range(17)]]; K.tube(HEAD, P, .055 * s, col, 'gloss', seg=10, flatz=1.5); K.tube(HEAD, [(x, y + .05, q) for x, y, q in P[2:-2]], .025, rim, 'gold', seg=6)
    for x in (1, -1):
        K.tube(HEAD, [(x * .56 * s, 1.66, z), (x * .72 * s, 1.66, z)], [r * 1.0, r * 1.06], col, 'metal', seg=22); spk(K, HEAD, T4(x * .78 * s, 1.66, z, 0, -90 * x), r, neon=True, rim=rim); K.box(HEAD, (x * .74 * s, 1.98, z), (.1, .2, .14), rim, bevel=.03)
        if ear:
            M = T4(x * .42 * s, 1.86 + .56 * s, z - .02, 0, 0, -24 * x); K.slab(HEAD, [(-.24, 0), (.24, 0), (.1, .32), (0, .46), (-.1, .32)], .2, col, 'metal', M, bevel=.05); K.slab(HEAD, [(-.17, .04), (.17, .04), (.07, .27), (0, .36), (-.07, .27)], .23, rim, 'metal', M, bevel=.02); spk(K, HEAD, M @ T4(0, .14, -.11), .1, neon=True, d=.04, rim=col)


# ============================================================ メロディ
HA, HB, AQ = rgb('ffb45c'), rgb('d9762c'), rgb('74eef8')
EVM = dict(key='melody2', suit=rgb('26222b'), arm=rgb('b3202a'), arm2=rgb('5c0c14'), rim=rgb('f2b84a'), skirt=rgb('26222b'), h0=rgb('4a4652'), h1=rgb('25222c'), tip=rgb('ff6a22'))
STM = dict(key='melody', suit=rgb('2e2a30'), arm=rgb('4c4342'), arm2=rgb('2a2527'), rim=rgb('e4ab42'), skirt=rgb('322d34'), h0=HA, h1=HB, tip=AQ)


def twintail(K, C):
    """ふわっと 外へ ながれて、先が くるんと まがる"""
    for s in (1, -1):
        col = hcol(K, C['h0'], C['h1'], C['tip'], -1.12, -1.62, lambda c: -(abs(c.x) + max(0, 1.3 - c.y) * .7)); b = V((s * .5, 2.2, .2)); K.ring(HEAD, b + V((s * .03, .04, 0)), .1, .045, C['rim'], 'gold', rot=(0, 0, 58 * s), seg=18, rs=7)
        for dy, dz, w, L, cu in ((.16, .02, .2, 1.0, .1), (.06, .16, .21, 1.06, .16), (-.06, -.1, .19, .94, .12), (-.02, .06, .24, 1.0, .0), (.1, -.14, .15, .86, .2), (-.14, .12, .17, .84, .18), (.02, .26, .14, 1.12, .24), (-.2, .0, .12, .74, .1)):
            x = lambda t: s * (.5 + t * L); P = [b, (x(.28), 2.42 + dy, .24 + dz), (x(.62), 2.34 + dy * 1.6, .3 + dz * 1.3), (x(.86), 2.0 + dy * 2.2, .36 + dz * 1.5), (x(.93), 1.56 + dy * 2.4, .4 + dz * 1.6), (x(1.02 + cu * .5), 1.18 + dy * 2.2, .4 + dz * 1.6), (x(1.24 + cu), 1.02 + dy * 2 + cu * .7, .36 + dz * 1.5), (x(1.32 + cu), 1.22 + dy * 2 + cu, .32 + dz * 1.4)]
            strand(K, P, w * 1.15, col, HR, c=(s * 1.0, 1.7, .3 + dz * .2), m=5, tipk=2.4, th=.62)
        hairdone(K, 3300, .022)


def m_head(K, C, wink=0):
    face(K, C['key']); h = hcol(K, C['h0'], C['h1']); cap(K, h)
    backhair(K, h, 1.02, 9, .27)
    bangs(K, h, [(-64, 1.5, 1.0, 0), (-46, 1.66, 1.2, 4), (-26, 1.76, 1.3, 8), (-6, 1.74, 1.2, 12), (15, 1.86, 1.1, -10), (31, 1.74, 1.3, -10), (49, 1.64, 1.2, -4), (64, 1.5, 1.0, 0)], .19)
    for s in (1, -1): strand(K, [E(s * 62, 70, 1.05), E(s * 74, 34, 1.1), (s * .635, 1.6, -.26), (s * .625, 1.3, -.3), (s * .57, 1.04, -.36), (s * .47, .86, -.4)], .15, h, HR, th=.45, tipk=2.4)
    def lay(az, y, w, b): x = .6 * math.sin(D(az)); z = -.6 * max(.25, math.cos(D(az))) ** .55; strand(K, [E(az * .4 + b * .4, 78, 1.1), E(az * .8 + b * .6, 52, 1.17), (x * 1.0 - b * .004, 2.0, z * 1.1), (x * 1.02, (2.0 + y) / 2, z * 1.13), (x + b * .007, y, z * 1.08)], w, h, HR, th=.42, m=5, tipk=2.2)
    for q in ((-54, 1.5, .13, 5), (-35, 1.66, .15, 9), (-15, 1.7, .16, 13), (5, 1.75, .12, 12), (23, 1.72, .15, -12), (40, 1.64, .15, -9), (57, 1.5, .13, -4)): lay(*q)
    for i in range(6): az = 96 + 168 * i / 5; p0 = E(az, 2, 1.17); strand(K, [E(az, 74, 1.08), E(az, 44, 1.16), p0, (p0.x * 1.0, 1.36, p0.z), (p0.x * .9, 1.0, p0.z * .92)], .17, h, HR, th=.36, m=4, tipk=2.4)
    hairdone(K, 6000, .0135, smooth=5)
    for x, y, z in ((.1, 2.6, .1), (-.14, 2.55, .16)): strand(K, [E(x * 90, 80, 1.0), (x, y - .06, -.02), (x * 2.2, y, z - .22)], .05, h, m=3)
    twintail(K, C); catphones(K, z=.06, col=C['arm'] if C is EVM else GR, rim=C['rim'], r=.235, s=.92)


def eqbars(K, part, M, L, w=.045, g=.075, col=GO, th=.05):
    for i, l in enumerate(L): K.slab(part, [(-w / 2, -l), (w / 2, -l), (w / 2, l), (-w / 2, l)], th, col, 'metal', M @ T4((i - (len(L) - 1) / 2) * g, 0, 0), bevel=.008, seg=1)


def edge(K, part, P, w, col): K.tube(part, P, w, col, 'gold', seg=6)


def melody(K, C=STM):
    evo = C is EVM; G = C['rim']; f = C['suit']; a = lambda c, n: lerp(C['arm2'], C['arm'], n.y * .5 + .65); dk = lerp(f, G, .35)
    slim(K, f); m_head(K, C); b0 = K.surf(CHEST, 0)
    # むね当て：体に ぴったり。下は V の かたち
    plate(K, CHEST, [(-.02, .39, .285, 0, -.02), (.12, .435, .35, 0, -.045), (.32, .475, .39, 0, -.055), (.54, .495, .335, 0, -.03), (.74, .48, .25, 0, 0), (.86, .36, .205, 0, 0)], a, G, .02)
    K.slab(CHEST, [(-.3, .03), (.3, .03), (0, -.3)], .05, a, 'gloss', T4(0, -.02, -.285, -5), bevel=.015); edge(K, CHEST, [(-.31, .0, -.3), (0, -.32, -.27), (.31, .0, -.3)], .018, G); spk(K, CHEST, T4(0, .33, -.45, 2), .165, neon=True, rim=G)
    for x in (1, -1):
        edge(K, CHEST, smooth([(x * .29, 0, -.32), (x * .33, .28, -.385), (x * .33, .58, -.31), (x * .33, .84, -.12), (x * .32, .84, .12), (x * .3, .6, .26), (x * .27, .0, .25)], 4), .028, G); K.box(CHEST, (x * .335, .52, -.355), (.1, .08, .06), G, 'gold', bevel=.02)
        eqbars(K, CHEST, T4(x * .2, .57, -.35, 16, -12 * x), (.025, .06, .04, .02), .018, .03, th=.04)
        K.vein(CHEST, [(x * .2, -.2, -.4), (x * .15, -.42, -.4), (x * .2, -.6, -.36), (x * .2, -.78, -.4)], .013, 1, bvh=b0, lift=.005); K.vein(CHEST, [(x * .33, -.12, -.16), (x * .27, -.4, -.16), (x * .3, -.7, -.16)], .011, 1, bvh=b0, lift=.005)
    plate(K, CHEST, [(.92, .215, .19, 0, 0), (1.04, .175, .17, 0, 0)], f, G, .014, bot=False)
    # 肩：小さく、うでに かぶさる
    M = (0, 0, -20); K.ball(UA, (AX, .82, 0), (.215, .17, .23), a, 'gloss', rot=M, u=26, v=16); K.ball(UA, (AX + .035, .68, 0), (.195, .15, .21), a, 'gloss', rot=M, u=26, v=16); K.ring(UA, (AX + .035, .66, 0), .2, .016, G, 'gold', rot=M, seg=30, rs=7)
    spk(K, UA, T4(AX + .19, .86, 0, 0, -90) @ T4(0, 0, 0, -24), .1, rim=G, d=.045); spk(K, UA, T4(AX + .02, .82, -.215, 10), .075, rim=G, d=.04)
    if evo:
        for q, z in ((-.08, -.1), (.05, .09), (.15, -.06)): K.horn(UA, (AX + q, .92, z), (AX + q * 1.6 + .03, 1.18, z * 1.3), .042, G, 'gold', n=4, seg=10)
    plate(K, LA, [(-.7, .102, .112, AX, 0), (-.5, .12, .13, AX, 0), (-.26, .145, .155, AX, 0), (-.12, .14, .15, AX, 0)], a, G, .015); plate(K, LA, [(-.78, .118, .128, AX, 0), (-.7, .125, .135, AX, 0)], G, None, kind='gold')
    eqbars(K, LA, T4(AX + .135, -.4, 0, 0, 90) @ T4(0, 0, 0, 0, 0, 90), (.03, .06, .1, .055, .085, .04), .018, .036, th=.035); eqbars(K, UA, T4(AX + .12, .3, 0, 0, 90) @ T4(0, 0, 0, 0, 0, 90), (.025, .065, .045, .025), .016, .033, th=.05)
    # スカート（高い ところから みじかく ひろがる）・ベルト
    pleats(K, -.66, .385, .275, .56, C['skirt'], G, 13, 1.1)
    for x in (1, -1):
        Q = T4(x * .5, -.84, -.08, 0, -80 * x) @ T4(0, 0, 0, 40); K.slab(HIP, [(-.14, .15), (.14, .15), (.17, -.1), (0, -.22), (-.17, -.1)], .045, a, 'gloss', Q, bevel=.015); edge(K, HIP, [Q @ V(q) for q in ((-.14, .15, -.02), (-.17, -.1, -.02), (0, -.22, -.02), (.17, -.1, -.02), (.14, .15, -.02))], .013, G)
    plate(K, HIP, [(-.76, .43, .31, 0, 0), (-.6, .37, .265, 0, 0)], a, G, .018, seg=30); K.slab(HIP, [(-.12, .08), (.12, .08), (.14, -.04), (0, -.16), (-.14, -.04)], .07, G, 'gold', T4(0, -.67, -.31), bevel=.02); K.slab(HIP, [(0, .055), (.055, -.015), (0, -.095), (-.055, -.015)], .09, 1, 'metal', T4(0, -.67, -.32), bevel=0, neon=True)
    # あし
    K.slab(LL, [(-.1, .11), (0, .16), (.1, .11), (.12, -.03), (0, -.17), (-.12, -.03)], .1, G, 'gold', T4(.5, -1.85, -.14, -4), bevel=.035)
    plate(K, LL, [(-2.72, .115, .13, .5, .02), (-2.52, .135, .155, .5, .03), (-2.26, .175, .2, .5, .035)], a, G, .017); plate(K, LL, [(-2.8, .13, .15, .5, .01), (-2.71, .132, .152, .5, .015)], G, None, kind='gold'); spk(K, LL, T4(.655, -2.4, .03, 0, -90), .085, rim=G, neon=True, d=.04); heel(K, f, G)
    if evo:
        for x in (1, -1):   # せなかの スピーカーの つばさ
            M = T4(x * .85, .95, .62, 0, x * 16, x * -26); O = ((-.3, -.75), (.3, -.75), (.4, .6), (0, 1.15), (-.4, .6)); K.slab(CHEST, O, .32, GR, 'gloss', M, bevel=.04); edge(K, CHEST, [M @ V((*q, -.17)) for q in O + O[:1]], .03, G)
            for y, r in ((-.38, .24), (.15, .2), (.55, .14)): spk(K, CHEST, M @ T4(0, y, -.17), r, neon=True, rim=G, cone=rgb('8a1a20')); spk(K, CHEST, M @ T4(0, y, .17, 0, 180), r, neon=True, rim=G, cone=rgb('8a1a20'))
            K.tube(CHEST, [(x * .2, .5, .2), (x * .5, .55, .5)], .05, G, 'gold', seg=8)
        K.tube(HIP, smooth([(.32, -.7, -.28), (.5, -.95, -.22), (.54, -.93, .06), (.4, -.7, .18)]), .02, G, 'gold', seg=6)


def g_melody(K, C=STM):
    evo = C is EVM; a = lambda c, n: lerp(C['arm2'], C['arm'], n.y * .5 + .65); G = C['rim']
    catphones(K, z=.0, col=C['arm'] if evo else GR, rim=G, r=.31, s=1.02)
    mitt(K, C['suit'], 'suit', 1.02); cuff(K, -.84, .1, .58, .6, a, bevel=.03); pad(K, a, 'metal', .68, .5, bevel=.03); spk(K, UA, T4(2.2, .78, 0, 0, -90), .3, rim=G, neon=True); spk(K, UA, T4(1.54, .8, -.68), .24, rim=G)
    for y in (.08, -.76): K.loft(LA, [(y + .08, .65, .65, 1.5, 0, 5), (y - .08, .65, .65, 1.5, 0, 5)], G, 'metal', seg=26, sub=1, bevel=.03)
    eqbars(K, LA, T4(2.13, -.34, 0, 0, 90) @ T4(0, 0, 0, 0, 0, 90), (.1, .22, .32, .16, .26, .12), .055, .095, th=.07)
    K.loft(UA, [(.42, .7, .72, 1.55, 0, 3.6), (.54, .7, .72, 1.55, 0, 3.6)], G, 'metal', seg=24, sub=1, bevel=.02)
    for x in (1, -1): strap(K, x * .62, G, .18, 'metal')
    K.slab(CHEST, [(-.84, .44), (-.3, .54), (.3, .54), (.84, .44), (.8, .02), (.4, -.36), (-.4, -.36), (-.8, .02)], .2, a, 'metal', T4(0, .4, -.56), bevel=.07); spk(K, CHEST, T4(0, .42, -.7), .36, neon=True, rim=G)
    for x in (1, -1): eqbars(K, CHEST, T4(x * .6, .6, -.67), (.05, .13, .09, .05), .04, .065)
    pleats(K, -.74, 1.06, .6, .74, C['skirt'], G, 18, .3); belt(K, a, G); K.ball(HIP, (0, -.72, -.68), (.11, .11, .05), 1, neon=True, u=10, v=7)
    boot(K, a, 'metal', sole=G); spk(K, LL, T4(1.1, -2.4, 0, 0, -90), .24, rim=G, neon=True); K.slab(LL, [(-.3, .24), (0, .36), (.3, .24), (.3, -.1), (0, -.32), (-.3, -.1)], .16, G, 'metal', T4(.5, -2.22, -.6), bevel=.05)
    K.loft(LL, [(-2.02, .62, .62, .5, 0, 5), (-2.14, .62, .62, .5, 0, 5)], G, 'metal', seg=26, sub=1, bevel=.025); K.box(FOOT, (.5, -2.78, -.7), (.9, .22, .36), G, bevel=.09)
    if evo:
        for q, z in ((1.4, -.15), (1.7, .15)): K.horn(UA, (q, 1.05, z), (q + .14, 1.5, z), .13, G, 'metal', n=3, seg=8)
        for x in (1, -1):
            M = T4(x * 1.3, 1.0, 1.1, 0, x * 16, x * -24); K.slab(CHEST, [(-.48, -1.0), (.48, -1.0), (.56, .8), (0, 1.45), (-.56, .8)], .52, GR, 'metal', M, bevel=.05)
            for y, r in ((-.5, .37), (.2, .29), (.74, .19)): spk(K, CHEST, M @ T4(0, y, -.28), r, neon=True, rim=G, cone=rgb('8a1a20')); spk(K, CHEST, M @ T4(0, y, .28, 0, 180), r, neon=True, rim=G, cone=rgb('8a1a20'))
            K.tube(CHEST, [(x * .3, .5, .5), (x * .85, .6, 1.0)], .08, G, 'metal', seg=6)


FAT = {CHEST: (0, 0, 1.17, 1, 1.17), HIP: (0, 0, 1.17, 1, 1.17), UA: (AX, 0, 1.36, 1, 1.36), LA: (AX, 0, 1.36, 1, 1.36), HAND: (AX, -.8, 1.34, 1.22, 1.34), UL: (LX, 0, 1.3, 1, 1.26), LL: (LX, 0, 1.36, 1, 1.32), FOOT: (LX, -3.02, 1.36, 1.25, 1.16)}


def big(f, k=1.13, thin=1.0):
    """頭は すこし 大きく（くびを 中心に）。体は FAT ぶん ふっくら（うで・あしは じくを 中心に）"""
    def g(K):
        f(K); T = {HEAD: Matrix.Translation((0, 1.05, 0)) @ Matrix.Diagonal((k, k, k, 1)) @ Matrix.Translation((0, -1.05, 0))}
        for p, (x, y, a, b, c) in FAT.items(): a, b, c = [1 + (v - 1) * thin for v in (a, b, c)]; T[p] = Matrix.Translation((x, y, 0)) @ Matrix.Diagonal((a, b, c, 1)) @ Matrix.Translation((-x, -y, 0))
        for L in (K.objs, K.neon):
            for p, M in T.items():
                for o in L.get(p, []): o.data.transform(M)
    return g


GIRLS = {'melody': (big(melody), '74f0ff'), 'g_melody': (g_melody, '74f0ff'), 'melody2': (big(lambda K: melody(K, EVM)), 'ff5a2a'), 'g_melody2': (lambda K: g_melody(K, EVM), 'ff5a2a')}
