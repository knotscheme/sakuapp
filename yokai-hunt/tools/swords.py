"""打てる刀を、1本ずつ別の形で作る。python tools/swords.py 名前 …
→ art/rbx/sw_<名前>.glb（Blade=抜き身, Sheath=鞘。原点は鍔、+z が切先、+x が刃）、art/rbx/sw_<名前>_{color,normal,rough,metal}、art/rbx/ui/sword_<名前>.png"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import cv2
A = f'{ROOT}/art/rbx'; T = 1024; PI = math.pi; R = np.random.default_rng(3)
C = lambda h: np.array([int(h[i:i+2], 16) for i in (0, 2, 4)], np.float32)/255
st = lambda a, b, x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))
def noise(h, w, fy, fx, o=4):
    z = np.zeros((h, w), np.float32); k = 1.
    for i in range(o): z += k*cv2.resize(R.random((max(2, int(fy*2**i)), max(2, int(fx*2**i)))).astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC); k *= .5
    z -= z.min(); return z/z.max()
mix = lambda a, b, t: a*(1-t[..., None])+b*t[..., None]
# ---- 質感：返り値は 色, 高さ, 粗さ, 金属。横=長さ、縦=周り
yx = lambda h, w: np.mgrid[0:h, 0:w].astype(np.float32)
def flat(h, w, c, r=.6, m=0., g=.12, hn=.3): n = noise(h, w, 8, 8); return C(c)*(1-g+2*g*n[..., None]), n*hn, r+.15*(n-.5), np.full((h, w), m, np.float32)
def t_iron(h, w, c='3a3836', rust='6a3a22', a=.35): n, d = noise(h, w, 9, 9, 3), noise(h, w, 4, 4, 5); ru = np.clip((d-1+a+.15)*4, 0, 1); return mix(C(c)*(.7+.6*n[..., None]), C(rust)*(.6+.8*noise(h, w, 30, 30, 3)[..., None]), ru), .8*n+.25*ru, .42+.4*ru, .85-.75*ru
def t_silk(h, w, c, k=22): y, x = yx(h, w); s = np.sin((x+y)*2*PI/w*k)*np.sin((x-y)*2*PI/w*k); return C(c)*(.72+.28*(s[..., None]*.5+.5)+.12*(noise(h, w, 6, 6)[..., None]-.5)), s*.5+.5, np.full((h, w), .72), np.zeros((h, w))
def t_rope(h, w, c): y, x = yx(h, w); s = np.abs(np.sin((x/w*9+y/h*2)*PI)); f = noise(h, w, 60, 14, 3); return C(c)*(.35+.65*s[..., None])*(.75+.5*f[..., None]), s+.3*f, np.full((h, w), .88), np.zeros((h, w))
def t_bone(h, w, c='d8cbab', d='5a452e'): n = noise(h, w, 3, 18, 5); q = np.clip((n-.52)*3, 0, 1)*.7; return mix(C(c)*(.9+.2*n[..., None]), C(d)[None, None], q), n*.7, .48+.2*n, np.zeros((h, w))
def t_fur(h, w, c='ece6da', d='8f877a'): n = noise(h, w, 90, 5, 3); return mix(C(d)[None, None]*np.ones((h, w, 1), np.float32), C(c)[None, None], st(.2, .75, n)), n, np.full((h, w), .9), np.zeros((h, w))
def t_wood(h, w, c='6b4e33', d='2b1c11'): n = noise(h, w, 14, 1.6, 4); y, x = yx(h, w); g = .5+.5*np.sin(n*38+y*.05); k = np.clip((noise(h, w, 50, 2, 3)-.68)*7, 0, 1); return mix(mix(C(d)[None, None], C(c)[None, None], .35+.65*g*n+.1), C('120b07')[None, None], k), g*.4-k, .8-.1*g, np.zeros((h, w))
def t_cloth(h, w, c='33466a', d='7f8794'):
    y, x = yx(h, w); wv = .5+.25*np.sin(x*1.3)+.25*np.sin(y*1.3); n = noise(h, w, 5, 5); col = mix(C(c)[None, None], C(d)[None, None], np.clip((n-.55)*2.2, 0, .8))*(.75+.4*wv[..., None]); H = wv*.3
    for a, b, k in ((.05, .5, '46587c'), (.55, .95, '2a3552'), (.3, .8, '5d5348')):
        s = (y/h > a) & (y/h < a+.38) & (x/w > b-.4) & (x/w < b); col[s] = (C(k)*(.75+.4*wv[..., None]))[s]; H[s] += .5; e = s & ((np.abs(y/h-a) < .02) | (np.abs(y/h-a-.38) < .02) | (np.abs(x/w-b) < .02) | (np.abs(x/w-b+.4) < .02)) & ((x+y) % 14 < 8); col[e] = C('c9bfa8')
    return col, H, np.full((h, w), .92), np.zeros((h, w))
def t_blade(h, w, hi='eef2f5', lo='8d9498', mune='5e6468', amp=.10, per=60, straight=0., skin=0., glow=None, etch=None):
    """縦：0=刃先 → 1=棟"""
    y, x = yx(h, w); v = y/h; wave = noise(8, w, 2, w/per, 3)[3]*(1-straight)+.5*straight; ln = .24+amp*2*(wave-.5); d = v-ln[None]; ha = 1/(1+np.exp(d*70)); ni = np.exp(-(d/.013)**2); g = .5+.5*np.sin(noise(h, w, 9, 14, 3)*46)
    k = noise(h, w, 10, 60, 4); rough = np.clip((k-.42)*4, 0, 1)*skin*(1-ha); c = mix(mix(C(lo)*(.86+.2*g[..., None]), C(mune)*(.9+.12*g[..., None]), (v > .62).astype(np.float32)), C(hi)[None, None]*np.ones((h, w, 1)), ha)+ni[..., None]*.16
    if glow: c = mix(c, C(glow)[None, None], np.exp(-((d-.03)/.05)**2)*.75)
    c = mix(c, C('1d1a19')*(.6+.9*k[..., None]), rough); H = -.9*rough*k; r = (.20+.05*g)*(1-ha)+.30*ha+.45*rough; m = 1-.55*rough
    if etch is not None: c = mix(c, C('d9c79a')[None, None], etch*.85); H = H-.5*etch
    return np.clip(c, 0, 1), H, r, m
def t_lac(h, w, c, wear='3a2014', a=.25, gloss=.22): n = noise(h, w, 5, 20, 5); q = np.clip((n-1+a+.12)*6, 0, 1)*.8; return mix(C(c)*(.88+.24*noise(h, w, 3, 7)[..., None]), C(wear)*(.7+.6*noise(h, w, 60, 60, 2)[..., None]), q), -.5*q, gloss+.4*q, np.zeros((h, w))
def lines(h, w, pts, t): m = np.zeros((h*2, w*2), np.uint8); [cv2.polylines(m, [(np.array(p)*[w*2, h*2]*16).astype(np.int32)], False, 255, max(1, int(t*2)), cv2.LINE_AA, 4) for p in pts]; return cv2.resize(m, (w, h), interpolation=cv2.INTER_AREA).astype(np.float32)/255
def on(t, m, c, metal=0., rough=None, dh=.3): a, b, r, k = t; return mix(a, C(c)[None, None], m), b+m*dh, r*(1-m)+(rough if rough is not None else .3)*m, k*(1-m)+metal*m
DOLL = np.array([(0, -1), (.28, -.92), (.32, -.62), (.16, -.42), (.95, -.38), (.95, -.05), (.34, .02), (.45, 1), (.06, .95), (0, .45), (-.06, .95), (-.45, 1), (-.34, .02), (-.95, -.05), (-.95, -.38), (-.16, -.42), (-.32, -.62), (-.28, -.92)])
def dolls(h, w, ps): m = np.zeros((h, w), np.uint8); [cv2.fillPoly(m, [((DOLL*s @ np.array([[math.cos(a), math.sin(a)], [-math.sin(a), math.cos(a)]])+[x*w, y*h])*16).astype(np.int32)], 255, cv2.LINE_AA, 4) for x, y, s, a in ps]; return m.astype(np.float32)/255
# ---- 形
class Sword:
    def __init__(s, sori, L): s.sori, s.L, s.parts, s.atlas = sori, L, {'Blade': [], 'Sheath': []}, {}; s.to = 'Blade'; s.cells = {}
    def curve(s, z): return -s.sori*4*(z/s.L)**2*(1 if z > 0 else .6)
    def tex(s, name, slot, t): x, y, w, h = {'blade': (0, 0, 1024, 256), 'saya': (0, 256, 1024, 256)}.get(slot) or (int(slot) % 4*256, 512+int(slot)//4*256, 256, 256); s.cells[name] = (x, y, w, h); s.atlas[name] = t
    def size(s, name): return s.cells[name][3], s.cells[name][2]
    def add(s, V, F, UV, cell, bend=True, smooth=True):
        x, y, w, h = s.cells[cell]; q = lambda u, v: ((x+3+(w-6)*min(1, max(0, v)))/T, 1-(y+3+(h-6)*min(1, max(0, u)))/T); V = [(p[0]+(s.curve(p[2]) if bend else 0), p[1], p[2]) for p in V]
        o = mesh('p', V, F, [[q(*uv) for uv in f] for f in UV], None, smooth); s.parts[s.to].append(o); return o
    def sweep(s, rings, cell, cap=True, closed=True, bend=True, smooth=True, u=(0, 1), v=(0, 1)):
        n, m = len(rings[0]), len(rings); V = [p for r in rings for p in r]; F, UV = [], []; U = lambda i: u[0]+(u[1]-u[0])*(1-abs(2*i/n-1) if closed else i/(n-1)); W = lambda j: v[0]+(v[1]-v[0])*j/(m-1)
        for j in range(m-1):
            for i in range(n if closed else n-1): k = (i+1) % n; F.append((j*n+i, j*n+k, (j+1)*n+k, (j+1)*n+i)); UV.append([(U(i), W(j)), (U(i+1), W(j)), (U(i+1), W(j+1)), (U(i), W(j+1))])
        if cap: F += [tuple(reversed(range(n))), tuple((m-1)*n+i for i in range(n))]; UV += [[(.5, W(0))]*n, [(.5, W(m-1))]*n]
        return s.add(V, F, UV, cell, bend, smooth)
    def oval(s, a, b, z, n=28, cx=0, cy=0): return [(cx+a*math.cos(2*PI*i/n), cy+b*math.sin(2*PI*i/n), z) for i in range(n)]
    def tube(s, P, r, cell, n=8, flat=1., bend=True, rep=1.):
        P = [np.array(p, float) for p in P]; m = len(P); rr = []; up = np.array([.31, .22, .92])
        for i, p in enumerate(P):
            t = P[min(i+1, m-1)]-P[max(i-1, 0)]; t /= np.linalg.norm(t)+1e-9; a = np.cross(t, up); a /= np.linalg.norm(a)+1e-9; b = np.cross(t, a); q = r(i/(m-1)) if callable(r) else r; rr.append([tuple(p+(a*math.cos(2*PI*k/n)+b*math.sin(2*PI*k/n)*flat)*q) for k in range(n)])
        return s.sweep(rr, cell, bend=bend)
    def plate(s, poly, z0, z1, cell, tilt=None):      # 薄い板（輪郭は中心から見える形）
        n = len(poly); c = np.mean(poly, 0); V = [(x, y, z1) for x, y in poly]+[(x, y, z0) for x, y in poly]+[(*c, z1), (*c, z0)]; F, UV = [], []; k = np.abs(np.array(poly)).max()*2; q = lambda i: (.5+V[i][0]/k, .5+V[i][1]/k)
        for i in range(n):
            j = (i+1) % n
            for f in ((i, j, 2*n), (n+j, n+i, 2*n+1), (n+i, n+j, j, i)): F.append(f); UV.append([q(a) for a in f])
        if tilt: V = [tilt(*p) for p in V]
        return s.add(V, F, UV, cell, True, False)
    def ringplate(s, ro, ri, z0, z1, cell, n=72):
        P = lambda f, z: [(f(a)*math.cos(a), f(a)*math.sin(a), z) for a in (2*PI*i/n for i in range(n))]; e = .0008; o, i_ = (ro if callable(ro) else lambda a: ro), (ri if callable(ri) else lambda a: ri)
        return s.sweep([P(i_, z0), P(lambda a: o(a)-e, z0), P(o, z0+e), P(o, z1-e), P(lambda a: o(a)-e, z1), P(i_, z1), P(i_, z0)], cell, cap=False)
    def blade(s, w0, w1, t, cell='blade', hi=0., edge=None, back=None, N=110, kiss=.045):
        L = s.L; rings = []; us = [0, .30, .60, .66, .74, .82, .90, 1.]; us = us+us[-2:0:-1]
        for j in range(N+1):
            z = L*j/N; q = z/L; w = w0+(w1-w0)*q; k = max(0, (z-(L-kiss))/kiss); bk = s.curve(z)-w*.5-(back(z) if back else 0); ed = s.curve(z)-w*.5+w*max(.02, math.sqrt(max(0, 1-k**1.8)))-(edge(z) if edge else 0); W = ed-bk; th = t*(1-.35*q)*max(.05, min(1, W/w)**.6); g = hi*st(.02, .05, q)*st(.80, .74, q); X = lambda u: ed-W*u
            sd = [(0, 0), (.30, .62), (.60, 1), (.66, .97), (.74, .97-g), (.82, .97-g), (.90, .92), (1., .55)]; pts = [(X(a), th*b, z) for a, b in sd]+[(X(a), -th*b, z) for a, b in sd[-1:0:-1]]; rings.append(pts)
        n = len(rings[0]); uu = [a for a, _ in sd]+[a for a, _ in sd[-1:0:-1]]; V = [p for r in rings for p in r]; F, UV = [], []
        for j in range(N):
            for i in range(n): k = (i+1) % n; F.append((j*n+i, j*n+k, (j+1)*n+k, (j+1)*n+i)); u2 = uu[k] if k else 0; UV.append([(uu[i], j/N), (u2, j/N), (u2, (j+1)/N), (uu[i], (j+1)/N)])
        o = s.add(V, F, UV, cell, False, True); return o
    def grip(s, core, HL=.255, a0=.0158, b0=.011):
        s.HL = HL; s.ha = lambda z: a0-.0016*math.sin(PI*min(1, max(0, -z/HL))); s.hb = lambda z: s.ha(z)*b0/a0; s.sweep([s.oval(s.ha(z), s.hb(z), z) for z in np.linspace(-HL, -.010, 24)], core)
    def ito(s, cell, turns=13, hw=.0052, both=True, lift=1., z0=-.022, z1=None, flat=False):
        z1 = z1 or -s.HL+.020
        for sg in ((1, -1) if both else (1,)):
            for ph in ((0, PI) if both else (0,)):
                rr = []; M = turns*(12 if both else 22); tr = turns/2 if both else turns
                for j in range(M+1):
                    q = j/M; z = z0+(z1-z0)*q; a = sg*2*PI*tr*q+ph; ov = (.0011+.0009*(.5+.5*sg*math.cos(2*a)))*lift if both else .0016*lift
                    sec = [((s.ha(z)+ov*l+.0002)*math.cos(a), (s.hb(z)+ov*l+.0002)*math.sin(a), z+d*hw) for d, l in (((-1, 0), (-.6, 1), (0, 1.25), (.6, 1), (1, 0)) if not flat else ((-1.05, .3), (-.8, .8), (.1, 1.2), (.9, 1.7), (1.08, .2)))]; rr.append(sec if sg > 0 else sec[::-1])
                s.sweep(rr, cell, cap=False, closed=False)
    def cap(s, cell, k=1.): HL = s.HL; s.sweep([s.oval(.0178, .0128, z) for z in (-.024, -.023, -.009, -.008)], cell); s.sweep([s.oval(.0178*q*k, .0128*q*k, z) for q, z in ((.45, -HL-.009), (.80, -HL-.0075), (.97, -HL-.003), (1, -HL+.003), (1, -HL+.013), (.96, -HL+.014))], cell)
    def habaki(s, cell, a=.0170, b=.0056, h=.026): s.sweep([s.oval(a, b, z) for z in (-.002, 0, h-.002, h)], cell)
    def seppa(s, cell): [s.sweep([s.oval(.0205, .0105, q-.0014), s.oval(.0205, .0105, q+.0014)], cell) for q in (-.0008, -.0078)]
    def fur(s, pts, cell, n, ln, r0, spread=.5, th=.0013):      # 毛の束。pts: (根元, 向き) を返す関数
        V, F, UV = [], [], []
        for i in range(n):
            p, d = pts(R.random()); p = np.array(p, float); d = np.array(d, float)+R.normal(0, spread, 3); d /= np.linalg.norm(d); l = ln*R.uniform(.6, 1.15); a = np.cross(d, R.normal(0, 1, 3)); a /= np.linalg.norm(a); b = np.cross(d, a); p = p+(a*R.uniform(-1, 1)+b*R.uniform(-1, 1))*r0; dr = np.array([0, 0, -1.])*0+R.normal(0, .18, 3); k = len(V); v0 = R.random()
            for q, t in ((0, th), (.45, th*.9), (1, 0)):
                c = p+d*l*q+dr*l*q*q
                V += [tuple(c+(a*math.cos(2*PI*e/3)+b*math.sin(2*PI*e/3))*t) for e in range(3)] if t else [tuple(c)]
            for e in range(3): f = (e+1) % 3; F += [(k+e, k+f, k+3+f, k+3+e), (k+3+e, k+3+f, k+6)]; UV += [[(v0, 0), (v0, 0), (v0, .5), (v0, .5)], [(v0, .5), (v0, .5), (v0, 1)]]
        s.add(V, F, UV, cell)
    def saya(s, cell, a0=.0208, b0=.0126, a1=.0172, b1=.0100, n=32, prof=None, end=None, N=48):
        s.to = 'Sheath'; E = end or s.L+.020; prof = prof or (lambda t, q: 1.); rr = []
        for z in np.linspace(.012, E-.010, N): q = z/E; a, b = a0+(a1-a0)*q, b0+(b1-b0)*q; rr.append([(a*prof(t, q)*math.cos(t)-.001, b*prof(t, q)*math.sin(t), z) for t in (2*PI*i/n for i in range(n))])
        s.sweep(rr, cell); s.sa = lambda z: a0+(a1-a0)*z/E; s.sb = lambda z: b0+(b1-b0)*z/E; s.E = E
    def band(s, z, h, cell, k=1.07, e=.0012): s.sweep([s.oval(s.sa(z)*k-c, s.sb(z)*k-c, z+d, cx=-.001) for d, c in ((-h, e), (-h*.8, 0), (h*.8, 0), (h, e))], cell)
    def coil(s, z, n, r, cell, k=1.02, hang=None): P = []; [P.append(((s.sa(z)*k+r)*math.cos(2*PI*i/18)-.001, (s.sb(z)*k+r)*math.sin(2*PI*i/18), z+2.05*r*i/18)) for i in range(n*18+1)]; s.tube(P, r, cell)
def antler(s, base, d, ln, r, cell, side, curl, br=()):      # 鬼の角：曲がりながら細くなり、枝が出る
    P = []; p = np.array(base, float); d = np.array(d, float); n = 16
    for i in range(n+1): P.append(tuple(p)); d = d+np.array(curl)/n; d /= np.linalg.norm(d); p = p+d*ln/n
    s.tube(P, lambda q: r*(1-q)**.7*(1+.12*math.sin(q*40))+.0006, cell, 9)
    for q, dd, l, rr in br: i = int(q*n); antler(s, P[i], dd, l, rr, cell, side, np.array(curl)*.6)
def nail(s, x, y, z, nx, ny, r, cell): # 頭の丸い鋲
    N = np.array([nx, ny, 0.]); N /= np.linalg.norm(N); a = np.array([0, 0, 1.]); b = np.cross(N, a); s.sweep([[tuple(np.array([x, y, z])+N*h*r+(a*math.cos(t)+b*math.sin(t))*q*r) for t in (2*PI*i/10 for i in range(10))] for h, q in ((-.3, 1), (.15, 1), (.55, .75), (.75, .3))], cell)
def shide(s, p, d, w, ln, cell, y=0):      # 折り紙の垂れ
    V, F, UV = [], [], []; x, z = p; k = 4
    for i in range(k):
        x0 = x+(i % 2-.5)*w*.55+d[0]*ln*i/k; z0 = z+d[1]*ln*i/k; x1 = x0+d[0]*ln/k*1.15; z1 = z0+d[1]*ln/k*1.15; e = (.0012 if i % 2 else -.0012)+y; b = len(V); nx, nz = -d[1]*w/2, d[0]*w/2
        for t in (0, .0006): V += [(x0-nx, e+t, z0-nz), (x0+nx, e+t, z0+nz), (x1+nx, e*1.4+t, z1+nz), (x1-nx, e*1.4+t, z1-nz)]
        F += [(b, b+1, b+2, b+3), (b+7, b+6, b+5, b+4)]; UV += [[(0, i/k), (1, i/k), (1, (i+1)/k), (0, (i+1)/k)]]*2
    s.add(V, F, UV, cell, True, False)
