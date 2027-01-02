"""人の手。前腕の見える所から指先までを、指を一本ずつ分けて彫り、肌も手で塗る（三面図の袖の絵が、手首へ写り込まないように）。
手の座標 (u, v, w)：u=指先の向き, v=親指側, w=手のひら側。左手で作り、右は鏡写し。"""
import numpy as np
from sculpt import *
A = np.array; nz = lambda v: v/(np.linalg.norm(v)+1e-9); ss = lambda x: (lambda t: t*t*(3-2*t))(np.clip(x, 0, 1))
from npc8_shape import SIZE8
SIZE = dict(**SIZE8, nadakichi=1.03, rokurota=1.13, zenimaru=1.05, tomori=.95, hatsu=.93, okinu=.94, itono=.94, chiyo=.95, otaki=.92, sayo=.90, kotaro=.93, sumi=.95, tanmonoya=.94, shino=.94, banto=.98, namie=.95)
TRIS = 820; H = .85
tris = lambda n: 1500 if n in SIZE8 else TRIS
# 付け根 (u, v, w), 長さ, 太さ, 付け根・中・先の曲がり（度）, 横への開き（度）
FING = [((50, 17.5, -1), 38, 6.0, (12, 22, 14), 5), ((53, 6, -2.4), 43, 6.2, (15, 25, 15), 1), ((50.5, -5.6, -1.8), 40, 5.9, (19, 28, 16), -3), ((45, -16.2, .4), 31, 5.2, (24, 30, 17), -8)]
THUMB = [(9, 11, 6), (30, 24.5, 11.5), (50, 30, 14), (66, 30, 16.5)]
# 八章の人：指をそろえ、まっすぐ気味に垂らす（曲げて開くと、幽霊の手に見える）
FING8 = [((46, 18, -1.2), 45, 6.5, (8, 16, 10), 1.5), ((48.5, 6, -2.4), 50, 6.7, (10, 18, 11), .3), ((46.5, -6, -1.8), 47, 6.4, (13, 20, 12), -1), ((42, -17, .2), 37, 5.6, (17, 22, 13), -3)]
THUMB8 = [(9, 11, 6), (27, 21, 13), (44, 25, 19), (59, 23, 23)]


def fingers(n_=None):
    """[(付け根, 第二関節, 第一関節, 指先), 太さ, 甲の向き]"""
    o = []
    for b, L, r, bend, sp in (FING8 if n_ in SIZE8 else FING):
        p = [A(b, float)]; a = 0.; s = np.radians(sp); n = []
        for k, d in zip((.46, .30, .24), bend): a += np.radians(d); t = A([np.cos(a)*np.cos(s), np.cos(a)*np.sin(s), np.sin(a)]); n.append(nz(A([np.sin(a), 0, -np.cos(a)]))); p.append(p[-1]+t*L*k)
        o.append((p, r, n))
    return o


def roll(n): return 0 if n == 'rokurota' else 12 if n in SIZE8 else 18 if n in ('ibuki', 'kotaro', 'sumi') else 55      # 休みの姿勢で、手のひらを後ろへ向けておく角度（手を重ねた時の、前腕のねじれを減らす）


def frame(n, wrist, hand, sl):
    """手の座標 → 体の座標（左手）"""
    e, a, b = [A(q, float) for q in wrist]; W = (b+A(hand, float))/2; u = nz(A([sl, -.13, -1.])); r = np.radians(roll(n)); w = A([-np.cos(r), np.sin(r), 0]); w = nz(w-u*(w@u)); return np.stack([u, np.cross(w, u), w], 1), W, a, e


def field(n, wrist, hand, sl, bw):
    k = SIZE.get(n, 1.); M, W, a, e_ = frame(n, wrist, hand, sl); q, e_ = [(M.T @ (o-W))/k for o in (a, e_)]; lo, hi = A([min(q[0], -30)-16, -34, -24]), A([106, 44, 42]); lo = np.minimum(np.minimum(lo, q-18), e_-18); hi = np.maximum(np.maximum(hi, q+18), e_+18); s = Field(lo, hi, H); C = lambda p, q, r1, r2, kk=3.: s.cap(p, q, r1, r2, kk, mir=False)
    # 前腕：手首へ細く、手首は平たく
    m = q*.45; big = 1.12 if n in ('rokurota',) else 1.
    C(e_, q, 13*big, 13*big, 6)
    for e in (-1, 1): C(q+A([0, e*4.5, 0]), m+A([0, e*4.2, 0]), 12.6*big, 11.6*big, 5); C(m+A([0, e*4.2, 0]), A([2, e*4.6, 0]), 11.6*big, 8.6, 5)
    C((-8, -9, -4), (-3, -9.4, -4.4), 4.2, 3.6, 4)      # 小指側のくるぶし
    F = fingers(n)
    for i, (p, r, _) in enumerate(F): v0 = (7.5, 2.6, -2.6, -7.6)[i]; C((3, v0, -.8), p[0]-A([4, 0, -.4]), 7.6, r+1.9, 6)      # 甲の骨
    C((12, 13, 7), (34, 20.5, 8.5) if n not in SIZE8 else (30, 18, 11), 9.4, 8.0, 6); C((12, -10.5, 5.5), (36, -14.5, 5), 8.2, 6.6, 6); C((44, 13, 4.5), (41, -11, 4.8), 6.2, 5.6, 6)      # 親指の付け根・小指側・指の付け根のふくらみ
    pal = s.f.copy()
    mix = lambda a, b, kk: np.minimum(a, b)-(np.maximum(kk-np.abs(a-b), 0)/kk)**2*kk/4
    def ray(P, R, bone):
        t = Field(lo, hi, H); t.n = s.n; t.f = np.full(s.f.shape, 30., np.float32)
        for a_, b_, r1, r2 in zip(P[:-1], P[1:], R[:-1], R[1:]): t.cap(a_, b_, r1*.95, r2*.95, 1.2, mir=False)
        for j, r in list(zip(P, R))[1:-1]: t.cap(j, j+A([.1, 0, 0]), r*1.04, r*1.04, 2.2, mir=False)
        t.cap(P[-1]-nz(P[-1]-P[-2])*2+bone*-1.4, P[-1]-nz(P[-1]-P[-2])*1+bone*-1.4, R[-1]*.86, R[-1]*.80, 2., mir=False); return t.f
    out = []
    for p, r, nn in F:
        f = ray(p, [r*1.06, r, r*.90, r*.74], nn[2]); f = mix(pal, f, 4.5); out.append(f)
    P = [A(q_, float) for q_ in (THUMB8 if n in SIZE8 else THUMB)]; out.append(mix(pal, ray(P, [9.2, 7.6, 6.7, 5.0], nz(A([-.35, .6, -.7]))), 6.))
    s.f = np.minimum.reduce(out); return s, (M, W, k, F, P)      # 指どうしは、くっつけない


def kodomo(v, f):
    """子どもの手：骨ばった所をならし、少しふっくらさせる（街の女の子の手と同じやり方）"""
    E = np.unique(np.sort(np.r_[f[:, :2], f[:, 1:], f[:, ::2]], 1), axis=0); c = np.bincount(E.ravel(), minlength=len(v))[:, None]+1e-9
    for _ in range(26): v = v+(np.stack([np.bincount(E[:, 0], v[E[:, 1], i], len(v))+np.bincount(E[:, 1], v[E[:, 0], i], len(v)) for i in range(3)], 1)/c-v)*.5
    return v+normals(v, f)*.9


def hands(n, wrist, hand, sl, bw):
    s, (M, W, k, F, P) = field(n, wrist, hand, sl, bw); v, f = clean(*s.mesh(.55), 300); v = kodomo(v, f) if n == 'otama' else v; V = (v*k) @ M.T+W; return [('HandL', (V, f), 1.), ('HandR', (V*[-1, 1, 1], f[:, ::-1]), 1.)]


def paint(n, arg, nm, pos, nor, base):
    """base: 肌の色 (BGR)。くぼみを暗く、関節と指先を赤く、爪、手の甲の筋、筆の濃淡"""
    s, (M, W, k, F, P) = field(n, *arg); sg = A([1. if nm == 'HandL' else -1., 1, 1]); q = ((pos*sg-W) @ M)/k; N = (nor*sg) @ M; ins = (s.f < 0).astype(np.float32); occ = 0
    for r, w in ((2.4, .45), (5.5, .55)): g = ((q+N*r*.55-s.lo)/s.h).T; occ = occ+w*ndi.map_coordinates(ndi.gaussian_filter(ins, r/s.h), g, order=1, mode='nearest')
    ao = np.clip(1.34-occ*1.35, .34, 1.08); old = n in ('hatsu', 'gensai', 'tomori', 'otaki', 'rokurota', 'enkei', 'banto', 'namie', 'nadakichi', 'okami', 'genji'); red = np.zeros(len(q)); nail = red.copy(); line = red.copy()
    for (p, r, nn) in F:
        for j, w, a in ((0, 1.3, .9), (1, 1., .9), (2, .8, .6)): d = q-(p[j]+nn[min(j, 2)]*r*.9); red = np.maximum(red, a*np.exp(-(d**2).sum(1)/(r*w)**2)); t = nz(p[min(j+1, 3)]-p[max(j-1, 0)]); x = np.abs(((q-p[j]) @ t)); side = np.linalg.norm(q-p[j], axis=1) < r*1.5; line = np.maximum(line, (j > 0)*side*np.exp(-(x/.75)**2)*(.55 if old else .3))
        t = nz(p[3]-p[2]); b = nn[2]; b = nz(b-t*(b@t)); c = np.cross(t, b); d = q-(p[3]-t*r*.35); nail = np.maximum(nail, ss((1-(np.abs(d@t/(r*.78))**2.6+np.abs(d@c/(r*.60))**2.6))*2.2)*((d@b) > r*.18)); red = np.maximum(red, .5*np.exp(-((q-p[3])**2).sum(1)/(r*1.1)**2))
    t = nz(P[3]-P[2]); b = nz(A([-.35, .6, -.7])); b = nz(b-t*(b@t)); c = np.cross(t, b); d = q-(P[3]-t*2.2); nail = np.maximum(nail, ss((1-(np.abs(d@t/5.2)**2.6+np.abs(d@c/4.1)**2.6))*2.2)*((d@b) > 1.1))
    for j in (1, 2): red = np.maximum(red, .7*np.exp(-((q-P[j]-b*6)**2).sum(1)/60.)); line = np.maximum(line, (np.linalg.norm(q-P[j], axis=1) < 10)*np.exp(-((q-P[j]) @ t/.8)**2)*.4)
    ten = np.zeros(len(q))
    for i, (p, r, _) in enumerate(F):      # 甲の筋
        a_, b_ = A([4, (7.5, 2.6, -2.6, -7.6)[i], -8.]), p[0]+A([0, 0, -r]); D = b_-a_; u = np.clip((q-a_) @ D/(D@D), 0, 1); x = np.abs((q-a_-u[:, None]*D)[:, 1]); ten = np.maximum(ten, np.exp(-(x/1.7)**2)*(N[:, 2] < -.3)*ss(u*5)*ss((1-u)*4))
    br = .5*np.sin(q[:, 0]*.31+np.sin(q[:, 1]*.23)*1.7)*np.sin(q[:, 1]*.37+q[:, 2]*.29)+.5*np.sin(q[:, 0]*.11+q[:, 1]*.19+1.3); base = A(base, float); col = base*(1+.055*br[:, None]); pal = ss((N[:, 2]-.1)/.6)[:, None]; col = col*(1-pal*.35)+base*A([.98, .99, 1.04])*pal*.35
    col = col*(1-red[:, None]*A([.15, .12, .03])); col = col*(1+ten[:, None]*(.09 if old else .045)); col = col*(1-line[:, None]*.36); col = col*(1-nail[:, None])+(base*.72+A([168, 176, 206])*.30)*nail[:, None]; dk = ss((.80-ao)/.42)[:, None]; col = col*ao[:, None]; col = col*(1-dk*.5)+A([34, 40, 66])*dk*.5
    if n == 'ryonen':      # 手首の数珠
        x = q[:, 0]+13+q[:, 1]*.10; th = np.arctan2(q[:, 2], q[:, 1]); m = ss((3.6-np.abs(x))/1.0)[:, None]; bd = (.5+.5*np.cos(th*17))[:, None]*(1-(np.abs(x)/4.4)[:, None].clip(0, 1)); col = col*(1-m)+(A([26, 40, 70])+A([44, 62, 92])*bd**1.5)*m
    return np.clip(col, 0, 255)
