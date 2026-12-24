"""ちょうの 羽の 絵：つけねから 放射の すじ・グラデーションの セル・ふちの 水玉。形も ここで 決める（R(角度)）"""
import numpy as np, math
from PIL import Image
U = [(-8, .75), (-3, 1.15), (6, 1.42), (18, 1.55), (30, 1.78), (40, 2.08), (48, 2.36), (54, 2.42), (59, 2.1), (64, 1.5), (70, .85), (78, .3)]
L = [(-88, .5), (-80, .85), (-72, 1.15), (-66, 1.32), (-62.5, 1.95), (-60, 2.12), (-57.5, 1.95), (-54, 1.42), (-44, 1.5), (-32, 1.52), (-20, 1.5), (-8, 1.42), (2, 1.2), (12, .7)]
T = [(-100, .3), (-92, 1.0), (-86, 1.7), (-81, 2.05), (-76, 1.75), (-70, 1.15), (-62, .4)]
SHAPES = {'U': (U, 9, .045), 'L': (L, 8, .05), 'T': (T, 4, .0)}
X0, X1, Y0, Y1 = -.15, 2.05, -2.15, 2.1
hx = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)
PAL = {'papillon': dict(k='16131f', a='9a6af0', b='58e0e0', c='a8f4ea', d='b48cff', e='e2d0ff', eye=False), 'papillon2': dict(k='c9a24a', a='fff4d0', b='9af0f0', c='f4fffb', d='fff2b4', e='ffffff', eye=True, body='efe6cf')}


def R(sh, a):
    K, n, sc = SHAPES[sh]; A = [k[0] for k in K]; B = [k[1] for k in K]; t = np.interp(a, A, B); a0, a1 = A[0], A[-1]
    return t * (1 - sc * np.abs(np.sin((np.asarray(a) - a0) / (a1 - a0) * n * math.pi)) ** .6 + sc * .6)


def draw(path, sh, pal, size=1024):
    p = PAL[pal]; W = int(size * (X1 - X0) / (Y1 - Y0)); xs = np.linspace(X0, X1, W); ys = np.linspace(Y1, Y0, size); x, y = np.meshgrid(xs, ys); r = np.hypot(x, y); a = np.degrees(np.arctan2(y, x)); a = np.where(a > 100, a - 360, a)
    K, n, _ = SHAPES[sh]; a0, a1 = K[0][0], K[-1][0]; rm = np.maximum(R(sh, np.clip(a, a0, a1)), .01); u = r / rm; q = np.clip((a - a0) / (a1 - a0), 0, .9999) * n; c = q.astype(int); f = q - c; rng = np.random.default_rng(3); j = rng.random(40)
    out = np.empty((size, W, 3)); out[:] = hx(p['k']); w = np.minimum(f, 1 - f) * (a1 - a0) / n * math.pi / 180 * r   # すじ までの きょり
    st = np.sin(a * 5.2 + 3 * np.sin(a * 1.7)) * .5 + np.sin(a * 11.3) * .3   # ほそい すじ もよう
    top = .73 + .07 * j[c] + st * .025; m = np.clip((w - .016) / .012, 0, 1) * np.clip((top - u) / .03, 0, 1) * np.clip((u - .05) / .04, 0, 1)
    if sh != 'T': bar = .4 + .05 * np.sin(c * 1.9); m = m * np.clip((np.abs(u - bar) - (.012 + .012 * (c % 2))) / .01, 0, 1)
    v = np.clip(u / top + st * .03, 0, 1)[..., None]; S = [(0, p['a']), (.28, p['a']), (.45, p['b']), (.6, p['c']), (.74, p['b']), (1, p['d'])]; col = np.zeros_like(out)
    for i in range(3): col[..., i] = np.interp(v[..., 0], [s[0] for s in S], [hx(s[1])[i] for s in S])
    if p.get('body'): col = col * .86 + hx(p['body']) * .14
    col = col * (.93 + .09 * st[..., None])
    if p.get('body'):   # 象牙色の ふち。すじと りんかくだけ 金
        iv = np.clip((w - .014) / .01, 0, 1) * np.clip((.985 - u) / .012, 0, 1) * np.clip((u - .04) / .03, 0, 1); out = out * (1 - iv[..., None]) + (hx('f6ecd2') * (.94 + .06 * st[..., None])) * iv[..., None]
    out = out * (1 - m[..., None]) + np.clip(col, 0, 255) * m[..., None]
    for uc, rx, ry, cc in ((.865, .3, .045, 'ffffff' if p.get('body') else p['d']), (.95, .2, .02, p['e'])):   # ふちの 水玉
        d = np.hypot((f - .5) / rx, (u - uc) / ry); mm = np.clip((1 - d) / .18, 0, 1)[..., None]; out = out * (1 - mm) + hx(cc) * mm
    if p['eye'] and sh == 'U':
        d = np.hypot(x - .86, y - .86)
        for rr, h in ((.24, 'd8b45c'), (.215, 'fff6d8'), (.175, '58c8d4'), (.115, 'fffbe8'), (.075, '2e6a86'), (.03, 'ffffff')): mm = np.clip((rr - d) / .012, 0, 1)[..., None]; out = out * (1 - mm) + hx(h) * mm
    if p.get('body'): pass
    Image.fromarray(np.clip(out, 0, 255).astype('uint8')).save(path)
