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
def t_cloth(h, w, c='26344c', d='6a7078', patch=True):
    y, x = yx(h, w); wv = .5+.25*np.sin(x*1.3)+.25*np.sin(y*1.3); n = noise(h, w, 5, 5); col = mix(C(c)[None, None], C(d)[None, None], np.clip((n-.55)*2.2, 0, .8))*(.75+.4*wv[..., None]); H = wv*.3
    for a, b, k in ((.05, .5, '32425e'), (.55, .95, '1e273a'), (.3, .8, '4a4138')) if patch else ():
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
def dolls(h, w, ps, sy=3.2): m = np.zeros((h, w), np.uint8); [cv2.fillPoly(m, [((DOLL*s @ np.array([[math.cos(a), math.sin(a)], [-math.sin(a), math.cos(a)]])*[1, sy]+[x*w, y*h])*16).astype(np.int32)], 255, cv2.LINE_AA, 4) for x, y, s, a in ps]; return m.astype(np.float32)/255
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
    def tube(s, P, r, cell, n=8, flat=1., bend=True, rep=1., v=(0, 1)):
        P = [np.array(p, float) for p in P]; m = len(P); rr = []; up = np.array([.31, .22, .92])
        for i, p in enumerate(P):
            t = P[min(i+1, m-1)]-P[max(i-1, 0)]; t /= np.linalg.norm(t)+1e-9; a = np.cross(t, up); a /= np.linalg.norm(a)+1e-9; b = np.cross(t, a); q = r(i/(m-1)) if callable(r) else r; rr.append([tuple(p+(a*math.cos(2*PI*k/n)+b*math.sin(2*PI*k/n)*flat)*q) for k in range(n)])
        return s.sweep(rr, cell, bend=bend, v=v)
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
    def ito(s, cell, turns=13, hw=.0052, both=True, lift=1., z0=-.022, z1=None, flat=False, hiro=0.):      # hiro: 刃と棟の側で帯を広げ、菱を真ん中だけに残す
        z1 = z1 or -s.HL+.020
        for sg in ((1, -1) if both else (1,)):
            for ph in ((0, PI) if both else (0,)):
                rr = []; M = turns*(12 if both else 22); tr = turns/2 if both else turns
                for j in range(M+1):
                    q = j/M; z = z0+(z1-z0)*q; a = sg*2*PI*tr*q+ph; ov = (.0011+.0009*(.5+.5*sg*math.cos(2*a)))*lift if both else .0016*lift
                    sec = [((s.ha(z)+ov*l+.0002)*math.cos(a), (s.hb(z)+ov*l+.0002)*math.sin(a), z+d*hw*(1+hiro*math.cos(a)**2)) for d, l in (((-1, 0), (-.6, 1), (0, 1.25), (.6, 1), (1, 0)) if not flat else ((-1.05, .3), (-.8, .8), (.1, 1.2), (.9, 1.7), (1.08, .2)))]; rr.append(sec if sg > 0 else sec[::-1])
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
def sickle(s, P, w, t, cell, N, m=26, bend=True):      # 鎌の形の刃。P: 中心線の制御点、w(q): 幅、N: 厚みの向き
    P = np.array(P, float); q = np.linspace(0, 1, m); k = len(P)-1; B = np.array([[math.comb(k, i)*(1-a)**(k-i)*a**i for i in range(k+1)] for a in q]) @ P; N = np.array(N, float); rr = []
    for i, p in enumerate(B): d = B[min(i+1, m-1)]-B[max(i-1, 0)]; d /= np.linalg.norm(d); c = np.cross(N, d); a = w(q[i])/2; h = t/2*min(1, w(q[i])/w(.3)+.1); rr.append([tuple(p+c*x*a+N*y*h) for x, y in ((1, 0), (.35, .8), (-.6, 1), (-1, .5), (-1, -.5), (-.6, -1), (.35, -.8))])
    s.sweep(rr, cell, bend=bend)
def ribbon(s, P, w, cell, N=(0, 1, 0)):      # 布の端
    P = np.array(P, float); N = np.array(N, float); rr = []; m = len(P)
    for i in range(m): d = P[min(i+1, m-1)]-P[max(i-1, 0)]; d /= np.linalg.norm(d); c = np.cross(N, d); c /= np.linalg.norm(c); k = w*(1-.25*i/m)/2; rr.append([tuple(P[i]+c*x*k+N*y*.0007) for x, y in ((1, 1), (-1, 1), (-1, -1), (1, -1))])
    s.sweep(rr, cell, smooth=False)
def spiral(s, r, cell, z0, z1, n, gap=.94): P = [((s.ha(z)+r*.5)*math.cos(a), (s.hb(z)+r*.5)*math.sin(a), z) for a, z in ((2*PI*i/14, z0+(z1-z0)*i/(n*14)) for i in range(n*14+1))]; s.tube(P, r, cell, 7)

def shiranagashi():
    s = Sword(.026, .72); s.tex('white', 0, t_silk(256, 256, 'f0ece0')); s.tex('silver', 1, flat(256, 256, 'c4c8c8', .26, 1., .16)); s.tex('paper', 2, flat(256, 256, 'f2ecdc', .9, 0, .08, .6)); s.tex('red', 3, t_rope(256, 256, '9c1c18')); s.tex('same', 4, flat(256, 256, 'd9d4c6', .6, 0, .2, 1)); s.tex('dark', 5, flat(256, 256, '34383a', .4, .9, .3))
    x = np.linspace(0, 1, 160); e = lines(256, 1024, [np.c_[x*.30+.03, .56+.05*np.sin(x*14+k)+k*.045*(1-x)] for k in range(4)], 2.0)
    s.tex('blade', 'blade', t_blade(256, 1024, 'fbfdff', 'b4bcc0', '828a8e', .035, 260, .3, etch=None)); s.atlas['blade'] = on(s.atlas['blade'], e, '6d787e', 1., .4, -.4)
    ly = t_lac(256, 1024, 'e9e4d6', 'b8b09c', .12, .16); w = lines(256, 1024, [np.c_[x, .5+(.30-.055*k)*np.sin(x*9+k*.33)*(.35+.65*x)+.02*k] for k in range(7)], 2.4); d = dolls(256, 1024, [(.36, .34, 15, 2.0), (.50, .62, 13, 1.1), (.64, .38, 15, 2.5), (.78, .64, 12, 1.4), (.90, .40, 13, 2.2)]); ly = on(on(ly, w, '9fa9ae', .9, .25), d, '9a201a', 0, .35); s.tex('saya', 'saya', ly)
    s.blade(.0300, .0225, .0070, hi=.30, kiss=.055); s.habaki('silver', .0165); s.grip('same', .265); s.ito('white', 15, .0048); s.cap('silver'); s.seppa('silver')
    wv = lambda a: .0400+.0022*math.sin(a*6); s.ringplate(wv, lambda a: wv(a)-.0042, -.0072, -.0014, 'silver'); s.ringplate(.0205, .012, -.0072, -.0014, 'silver')
    for k in range(6): a = 2*PI*k/6+PI/6; c, n = math.cos(a), math.sin(a); s.plate([((y*-.0092+.0288)*c-x*.0092*n, (y*-.0092+.0288)*n+x*.0092*c) for x, y in DOLL], -.0066, -.0020, 'dark' if k % 2 else 'silver')
    s.tube([(0, 0, -.272), (-.012, .002, -.285), (-.018, 0, -.300)], .0022, 'red'); shide(s, (-.018, -.298), (-.42, -.91), .021, .105, 'paper', .002); shide(s, (-.010, -.292), (.10, -.99), .019, .085, 'paper', -.003)
    s.saya('saya'); s.band(.018, .006, 'silver'); s.band(s.E-.022, .012, 'silver', 1.05); s.coil(.085, 5, .0030, 'red'); z = .10; s.tube([(s.sa(z)*.2, s.sb(z)+.004, z), (.018, .021, .105), (.040, .020, .120), (.052, .018, .165), (.047, .017, .215)], .0032, 'red'); s.tube([(s.sa(z)*.2, s.sb(z)+.004, z), (.016, .022, .09), (.036, .022, .098), (.040, .018, .145), (.034, .017, .185)], .0032, 'red'); return s
def uemura():
    s = Sword(.008, .66); s.tex('straw', 0, t_rope(256, 256, '8d754c')); s.tex('iron', 1, t_iron(256, 256)); s.tex('bone', 2, t_bone(256, 256, 'cfc0a0', '4a3520')); s.tex('bowl', 3, t_lac(256, 256, '7e1a12', '2a160d', .42, .30)); s.tex('rope', 4, t_rope(256, 256, '6e5736')); s.tex('nail', 5, flat(256, 256, '201b16', .5, .0, .4))
    s.tex('blade', 'blade', t_blade(256, 1024, 'c2c2bb', '55544f', '38332d', .05, 40, 0, skin=.95)); s.tex('saya', 'saya', t_wood(256, 1024))
    ch = [(R.uniform(.06, .62), R.uniform(.004, .013), R.uniform(.003, .009)) for _ in range(17)]; ed = lambda z: sum(d*max(0, 1-abs(z-a)/w)**.8 for a, w, d in ch)+.0012*math.sin(z*90)
    s.blade(.040, .050, .0088, edge=ed, back=lambda z: .0018*math.sin(z*41)+.0014*math.sin(z*97+1)-(.006 if .40 < z < .425 else 0), kiss=.060, N=230)
    n = 56; j = [R.uniform(-.0035, .0035) for _ in range(n)]; miss = lambda a: st(.55, .15, abs((a-.9+PI) % (2*PI)-PI)); pr = [(.012, -.006), (.024, -.0055), (.034, -.001), (.0405, .007), (.0430, .017), (.0405, .017), (.0375, .008), (.031, .0022), (.012, .001)]
    s.sweep([[((r-(.013*miss(a) if r > .035 else 0))*math.cos(a), (r-(.013*miss(a) if r > .035 else 0))*math.sin(a)*.86, z+(j[i]*(z > .012)-.012*miss(a)*(z > .005))) for i, a in enumerate(2*PI*i/n for i in range(n))] for r, z in pr], 'bowl', cap=False)
    s.habaki('iron', .0215, .0066, .030)
    for sg in (1, -1):
        for k, x in enumerate((-.015, 0, .015)): s.tube([(x*1.5, sg*.020, .002), (x*1.45, sg*.019, .020), (x*1.2, sg*.0135, .040), (x*1.05, sg*.0085, .056)], lambda q: .0050*(1-.35*q)+.0012*math.exp(-((q-.45)/.12)**2), 'bone', 9); s.tube([(x*1.05, sg*.0090, .053), (x*.9, sg*.0080, .066), (x*.7, sg*.0050, .080)], lambda q: .0036*(1-q)**.8+.0003, 'nail', 8)
    s.grip('rope', .235, .0150, .0112); spiral(s, .0032, 'straw', -.232, -.014, 34); s.sweep([s.oval(.017*k, .0135*k, z) for k, z in ((.5, -.246), (.95, -.242), (1.05, -.234), (.9, -.226))], 'iron')
    for q in range(3): s.tube([(-.006+.004*q, 0, -.240), (-.018+.004*q, .003*q, -.262), (-.014+.010*q, .004*q-.004, -.290-.010*q)], lambda t: .0026*(1-.6*t), 'straw', 6)
    s.saya('saya', .0270, .0148, .0290, .0125, prof=lambda t, q: 1+.035*math.sin(q*31+math.cos(t)*2)+.03*math.sin(3*t+q*9), N=80)
    for z in (.030, .27, .47, s.E-.020): s.band(z, .008, 'iron', 1.10); [nail(s, -.001, sg*s.sb(z)*1.08, z, 0, sg, .0036, 'iron') for sg in (1, -1)]
    s.coil(.095, 7, .0036, 'straw', 1.06); s.coil(.365, 4, .0036, 'straw', 1.07); return s
def honeshigure():
    s = Sword(.004, .70); s.tex('red', 0, flat(256, 256, 'a1231a', .7, 0, .30, .7)); s.tex('bone', 1, t_bone(256, 256)); s.tex('black', 2, flat(256, 256, '1c1a1a', .35, 0, .3)); s.tex('bamboo', 3, t_wood(256, 256, 'b08a50', '6e4d24')); s.tex('brass', 5, flat(256, 256, 'a8803e', .4, .9, .3)); s.tex('string', 6, t_rope(256, 256, '2a2320'))
    y, x = yx(256, 256); d = np.hypot(x-128, y-128)/128; an = np.arctan2(y-128, x-128); ir = noise(256, 256, 5, 5); c = mix(np.ones((256, 256, 3), np.float32)*C('e6dcc4'), C('8a2018')[None, None], np.clip((d-.62)*2.2, 0, 1)*(.45+.55*np.abs(np.sin(an*9+ir*4)))); i = st(.50, .47, d); c = mix(c, C('c08a24')*(.55+.6*np.abs(np.sin(an*22+ir*2)))[..., None], i); c = mix(c, C('0a0706')[None, None], st(.24, .20, d)); c = mix(c, C('ffffff')[None, None], st(.075, .05, np.hypot(x-102, y-98)/128)); s.tex('eye', 4, (c, ir*.1, np.full((256, 256), .07), np.zeros((256, 256))))
    s.tex('blade', 'blade', t_blade(256, 1024, 'f0ece6', '8b8987', '66605d', .16, 46)); pw = flat(256, 1024, '7e1c15', .7, 0, .34, .8); tr = noise(256, 1024, 6, 20, 5); s.tex('saya', 'saya', on(pw, np.clip((tr-.66)*8, 0, 1), '3a1a10', 0, .9, -.8))
    s.blade(.0310, .0290, .0080, kiss=.040); s.habaki('brass', .0175)
    for y in (.0046, -.0046): s.tube([(-.0185, y, .02), (-.0185, y, .30), (-.0180, y*.8, .56)], .0024, 'bone', 7)
    s.tube([(-.0205, 0, .02), (-.0210, 0, .32), (-.0200, 0, .60), (-.030, 0, .625)], lambda q: .0032*(1-.3*q), 'bone', 8)
    for z in np.arange(.045, .56, .064): s.sweep([[(-.0172+.0072*math.cos(t), .0078*math.sin(t), z+d) for t in (2*PI*i/12 for i in range(12))] for d in (-.0045, -.003, .003, .0045)], 'string')
    N = 12; tear = [R.uniform(.80, 1) if R.random() < .7 else R.uniform(.45, .7) for _ in range(N)]; con = lambda x, y, z: (x, y, z-.013*(math.hypot(x, y)/.046)**1.4+.006)
    for k in range(N):
        a0, a1 = 2*PI*k/N, 2*PI*(k+1)/N; A_ = np.linspace(a0, a1, 7); ro = lambda a, q: .0455*tear[k]*(1-.10*math.sin(PI*q)); s.sweep([[con(r*math.cos(a), r*math.sin(a), -.004+dz) for a, r in ((a, .013+(ro(a, i/6)-.013)*u) for i, a in enumerate(A_))] for u, dz in ((0, .0008), (.33, .0008), (.66, .0008), (1, .0008), (1, 0), (.66, 0), (.33, 0), (0, 0))], 'red', cap=False, closed=False, smooth=False); s.tube([con(r*math.cos(a0), r*math.sin(a0), -.002) for r in (.012, .024, .036, .0500)], .0017, 'bamboo', 6)
    s.sweep([s.oval(.0195*k, .0140*k, z) for k, z in ((.9, -.010), (1.05, -.006), (1, .004), (.8, .007))], 'black'); s.grip('bamboo', .270, .0140, .0128); [s.sweep([s.oval(.0150*k, .0138*k, z+d) for k, d in ((.97, -.005), (1.09, -.001), (1.09, .001), (.97, .005))], 'bamboo') for z in (-.075, -.145, -.215)]; spiral(s, .0021, 'string', -.140, -.082, 14); spiral(s, .0021, 'string', -.055, -.014, 10)
    s.sweep([s.oval(.0185*k, .0175*k, z) for k, z in ((.25, -.300), (.55, -.292), (.95, -.274), (1.08, -.262), (.8, -.258))], 'black'); s.tube([(0, 0, -.298), (0, 0, -.312)], .0036, 'brass')
    pl = lambda t, q: 1+(.05+.20*st(0, .35, q))*(abs(math.cos(4*t))-.55); s.saya('saya', .0225, .0150, .0190, .0125, n=64, prof=pl, end=.735)
    for k in range(8): t = 2*PI*k/8; g = lambda z, u=1.: (s.sa(z)*pl(t, z/s.E)*math.cos(t)*u-.001, s.sb(z)*pl(t, z/s.E)*math.sin(t)*u, z); s.tube([g(.05), g(.25), g(.5), g(.70), (s.sa(.7)*1.35*math.cos(t), s.sb(.7)*1.5*math.sin(t), .752)], .0018, 'bamboo', 6)
    s.band(.022, .012, 'black', 1.12); s.coil(.17, 5, .0022, 'string', 1.18); s.coil(.52, 4, .0022, 'string', 1.18)
    for sg in (1, -1):      # 一つ目
        rr = [[(-.001+q*.0185*math.cos(t), sg*(s.sb(.1)*.92+h), .098+q*.0185*math.sin(t)) for t in (2*PI*i/24 for i in range(24))] for q, h in ((1, 0), (.92, .0045), (.72, .0085), (.45, .0110), (.18, .0121), (.02, .0123))]; V = [p for r in rr for p in r]; F = [(j*24+i, j*24+(i+1) % 24, (j+1)*24+(i+1) % 24, (j+1)*24+i) for j in range(5) for i in range(24)]; q = lambda i: (.5+(V[i][0]+.001)/.037, .5+(V[i][2]-.098)/.037); s.add(V, F, [[q(i) for i in f] for f in F], 'eye'); s.tube([(-.001+.0195*math.cos(t), sg*(s.sb(.1)*.95+.0015), .098+.0195*math.sin(t)) for t in np.linspace(0, 2*PI, 25)], .0030, 'black', 7)
    return s
def tsujikaze():
    s = Sword(.036, .68); s.tex('steel', 0, flat(256, 256, 'a9b4ba', .25, 1, .2)); s.tex('fur', 1, t_fur(256, 256)); s.tex('gray', 2, t_silk(256, 256, '7f929c')); s.tex('dark', 3, flat(256, 256, '30383c', .45, .8, .35)); s.tex('same', 4, flat(256, 256, '4a555b', .6, 0, .25, 1)); s.tex('bone', 5, t_bone(256, 256, 'ddd6c4', '6a6258')); s.tex('tail', 6, t_fur(256, 256, '8d6f58', '4b382b'))
    s.tex('blade', 'blade', t_blade(256, 1024, 'f8fcff', '92a1a9', '5b676d', .20, 150, glow='c9e4f2')); x = np.linspace(0, 1, 200); ly = t_wood(256, 1024, '76858c', '3c474c'); w = lines(256, 1024, [np.c_[x, .5+.36*np.sin(x*16+k*.5)*np.sin(x*3+k)] for k in range(5)], 2.); s.tex('saya', 'saya', on(ly, w, 'cfdbe0', .6, .35))
    s.blade(.0320, .0270, .0070, hi=.18, kiss=.085); sickle(s, [(-.006, 0, .440), (-.010, 0, .510), (-.024, 0, .565), (-.058, 0, .555), (-.068, 0, .500)], lambda q: .037*(1-q)**.8*min(1, .25+q*3)+.0008, .0066, 'steel', (0, 1, 0))
    s.habaki('steel', .0180); s.seppa('steel'); s.ringplate(.0225, .012, -.0078, -.0008, 'dark')
    for k in range(3): a = 2*PI*k/3+.35; r = lambda R_, d: (R_*math.cos(a+d), R_*math.sin(a+d), -.0043); sickle(s, [r(.017, 0), r(.036, .15), r(.052, .75), r(.050, 1.55), r(.046, 2.0)], lambda q: .0165*(1-q)**.7+.0007, .0052, 'steel', (0, 0, 1))
    ring = lambda A0, B0, z, dz, out: (lambda q: ((A0*math.cos(2*PI*q), B0*math.sin(2*PI*q), z), (out*math.cos(2*PI*q), out*math.sin(2*PI*q), dz)))
    s.fur(ring(.0165, .0060, .006, 1, .30) , 'fur', 200, .040, .002, .22); s.grip('same', .260); s.ito('gray', 14, .0050); s.cap('dark')
    s.tube([(0, 0, -.266), (-.010, 0, -.280), (-.016, 0, -.292)], .0024, 'gray'); tl = [(-.016, 0, -.290), (-.026, 0, -.330), (-.052, 0, -.370), (-.085, 0, -.392)]
    def tail(q): i = min(2, int(q*3)); f = q*3-i; a, b = np.array(tl[i]), np.array(tl[i+1]); return a+(b-a)*f, (b-a)/np.linalg.norm(b-a)
    s.fur(tail, 'fur', 380, .040, .0085, .42); s.fur(lambda q: tail(.75+.25*q), 'tail', 150, .040, .0075, .30)
    s.saya('saya', a1=.0200, prof=lambda t, q: 1+.55*st(.70, .80, q)*st(1., .93, q)*max(0, -math.cos(t))); s.band(.018, .006, 'steel'); s.band(s.E-.018, .010, 'steel', 1.06)
    for z in (.060, .078, .096, .114): s.fur(ring(s.sa(z)*.98, s.sb(z)*.98, z, 1.25, .55), 'fur', 200, .034, .003, .30)
    s.coil(.145, 3, .0026, 'gray', 1.05)
    for sg in (1, -1): sickle(s, [(.012, sg*.013, .150), (.030, sg*.017, .170), (.034, sg*.017, .205), (.016, sg*.015, .235)], lambda q: .012*(1-q)**.7+.0006, .005, 'bone', (0, 1, 0))
    return s
def yakusoku():
    s = Sword(.019, .80); s.tex('indigo', 0, t_cloth(256, 256)); s.tex('iron', 1, t_iron(256, 256, '3a3737', '7a3018', .30)); s.tex('horn', 2, t_wood(256, 256, '9a7f5c', '46301e')); s.tex('rope', 3, t_rope(256, 256, '9c8658')); s.tex('paper', 4, flat(256, 256, 'e6dcc4', .9, 0, .15, .6)); s.tex('stud', 5, flat(256, 256, '4b4644', .35, .95, .4)); s.tex('red', 6, t_lac(256, 256, '6d1a14', '1d0f0c', .4, .4))
    s.tex('blade', 'blade', t_blade(256, 1024, 'e9d9cf', '4d4849', '2c2829', .13, 80, skin=.55, glow='b03a1c')); s.tex('saya', 'saya', t_iron(256, 1024, '2b2829', '4c1f15', .30))
    s.blade(.0440, .0390, .0105, kiss=.060); s.habaki('iron', .0235, .0075, .030)
    oc = lambda a: .0400/max(abs(math.cos((a+PI/8) % (PI/4)-PI/8)), .9); s.ringplate(oc, .012, -.0095, .0005, 'iron'); [nail(s, .0325*math.cos(a), .0325*math.sin(a), 0, 1, 0, .0001, 'stud') for a in (0,)]
    for k in range(8):
        a = 2*PI*k/8+PI/8; c, n = .0325*math.cos(a), .0325*math.sin(a)
        for z, g in ((.0005, 1), (-.0095, -1)): s.sweep([[(c+q*.0045*math.cos(t), n+q*.0045*math.sin(t), z+g*h) for t in (2*PI*i/10 for i in range(10))] for h, q in ((0, 1), (.0018, .9), (.0032, .5), (.0036, .05))], 'stud')
    antler(s, (-.034, 0, -.004), (-.95, 0, .35), .135, .0105, 'horn', -1, (.75, .10, 1.7), ((.38, (-1, .15, .45), .060, .0062), (.62, (-.8, -.2, .9), .040, .0045)))
    antler(s, (.034, 0, -.004), (.95, 0, .25), .092, .0100, 'horn', 1, (-.55, -.1, 1.6), ((.45, (1, -.15, .55), .040, .0055),))
    for x in (-.036, .036): s.sweep([[(x*k+.0125*math.cos(t)*0, .0120*math.cos(t), -.004+.0120*math.sin(t)) for t in (2*PI*i/14 for i in range(14))] for k in (.86, 1.24)], 'iron')
    s.grip('red', .300, .0175, .0130); s.ito('indigo', 11, .0145, both=False, flat=True, lift=1.6); s.cap('iron', 1.15); [nail(s, sg*.0185, 0, -.298, sg, 0, .0045, 'stud') for sg in (1, -1)]
    q = np.linspace(0, 1, 14); ribbon(s, np.c_[-.018-.052*q-.012*np.sin(q*7), .004+.010*np.sin(q*6), -.262-.115*q], .030, 'indigo', (.1, 1, .1)); ribbon(s, np.c_[-.014-.020*q+.010*np.sin(q*6), -.004-.008*np.sin(q*5), -.266-.085*q], .024, 'indigo', (.1, 1, -.1))
    s.saya('saya', .0285, .0160, .0260, .0135); s.band(.024, .012, 'iron', 1.10); s.band(s.E-.032, .022, 'iron', 1.10)
    for z in np.arange(.24, .74, .055):
        for x in (-.011, .011): [nail(s, x-.001, sg*s.sb(z)*math.sqrt(max(0, 1-(x/s.sa(z))**2)), z, 0, sg, .0050, 'stud') for sg in (1, -1)]
    P = []; [P.append(((s.sa(.12)*1.04+.0058)*math.cos(2*PI*i/20), (s.sb(.12)*1.04+.0058)*math.sin(2*PI*i/20), .105+.0125*i/20)) for i in range(61)]; s.tube(P, .0062, 'rope', 9)
    for y in (.026, -.026): shide(s, (.012, .128), (.9, .42), .022, .085, 'paper', y); shide(s, (-.006, .135), (.55, .83), .020, .080, 'paper', y)
    return s
# ---- 二章・三章の刀。影だけで見分けられるよう、刃の形から変える
def strip(s, xa, xb, th, z0, z1, cell, sec=((0, 0, 0), (.35, .7, .3), (.7, 1, .62), (1, .6, 1)), N=60, y=0, bend=True, tap=(0, 0), v=None, cap=True):
    """xa(z)=刃の側, xb(z)=反対側。sec: (幅の中の位置, 厚み, 絵の縦)。tap: 両端で薄くなる長さ"""
    f = lambda q, z: q(z) if callable(q) else q; q = list(sec); n0 = len(q); rr, UV, F = [], [], []; two = q[-1][1] == 0; ids = [(a, b, c) for a, b, c in q]+[(a, -b, c) for a, b, c in (q[-2:0:-1] if two else q[-1:0:-1])]; n = len(ids); v = v or (z0/s.L, z1/s.L)
    for j in range(N+1):
        z = z0+(z1-z0)*j/N; a, b = f(xa, z), f(xb, z); k = f(th, z)
        if tap[0]: k *= min(1, (z-z0)/tap[0]+.08)
        if tap[1]: k *= min(1, (z1-z)/tap[1]+.08)
        rr += [(a+(b-a)*u, f(y, z)+t*k/2, z) for u, t, _ in ids]
    for j in range(N):
        for i in range(n): k = (i+1) % n; F.append((j*n+i, j*n+k, (j+1)*n+k, (j+1)*n+i)); V = lambda e: min(1, max(0, v[0]+(v[1]-v[0])*(j+e)/N)); UV.append([(ids[i][2], V(0)), (ids[k][2], V(0)), (ids[k][2], V(1)), (ids[i][2], V(1))])
    if cap: F += [tuple(reversed(range(n))), tuple(N*n+i for i in range(n))]; UV += [[(.5, v[0])]*n, [(.5, v[1])]*n]
    return s.add(rr, F, UV, cell, bend)
def vane(s, base, d, ln, w, cell, y=0, th=.0016, bow=.18, m=14, cut=0, N=(0, 1, 0)):      # 一枚の羽。base: 付け根, d: 伸びる向き
    base, d, N = np.array(base, float), np.array(d, float), np.array(N, float); d /= np.linalg.norm(d); c = np.cross(N, d); V, F, UV = [], [], []; pro = lambda q: (min(1, q*5+.35)*max(0, 1-q**3.2)**.6)
    for i in range(m+1):
        q = i/m; p = base+d*ln*q+c*bow*ln*q*q+N*y; h = w*pro(q)/2; g = 1-cut*(.5+.5*math.sin(q*23))*st(.45, .8, q)
        for x, e in ((-h*.62, 0), (0, th), (h*g, 0)): V += [tuple(p+c*x+N*e), tuple(p+c*x-N*e)]
    for i in range(m):
        a, b = i*6, i*6+6
        for k in (0, 2): F += [(a+k, a+k+2, b+k+2, b+k), (a+k+1, b+k+1, b+k+3, a+k+3)]; u = (k/4, k/4+.5); UV += [[(u[0], i/m), (u[1], i/m), (u[1], (i+1)/m), (u[0], (i+1)/m)], [(u[0], i/m), (u[0], (i+1)/m), (u[1], (i+1)/m), (u[1], i/m)]]
        for k in (0, 4): F.append((a+k, a+k+1, b+k+1, b+k)); UV.append([(k/4, i/m)]*2+[(k/4, (i+1)/m)]*2)
    s.add(V, F, UV, cell, False, True)
def ball(s, p, r, cell, n=12, sq=(1, 1, 1)):
    s.sweep([[(p[0]+r*sq[0]*math.sin(b)*math.cos(2*PI*i/n), p[1]+r*sq[1]*math.sin(b)*math.sin(2*PI*i/n), p[2]-r*sq[2]*math.cos(b)) for i in range(n)] for b in np.linspace(.12, PI-.12, max(5, n//2+1))], cell, bend=False)
def t_feather(h, w, c='0d1118', sheen=('1d4468', '34286a', '125052'), quill='7d8794'):      # 縦=羽の幅、横=根元から先。濡れた黒に、青と紫が浮く
    y, x = yx(h, w); v = y/h-.42; b = .5+.5*np.sin((x/w*46-np.abs(v)*30)*2*PI/1.6); n = noise(h, w, 4, 5, 3); m = noise(h, w, 3, 3, 3); col = C(c)*(.75+.5*b[..., None]); sh = mix(mix(C(sheen[0])[None, None], C(sheen[1])[None, None], st(.35, .6, n)), C(sheen[2])[None, None], st(.62, .85, n)); col = mix(col, sh*(.7+.5*b[..., None]), .75*st(.3, .75, m)); q = np.exp(-(v/.022)**2); return mix(col, C(quill)[None, None], q), .5*b+1.2*q, .30+.12*b, np.full((h, w), .25)
def t_shell(h, w, c='4a4c30', d='1c1f16', nx=4, ny=2):      # 甲羅
    y, x = yx(h, w); r = np.random.default_rng(5); P = np.array([((i+.5+.5*(j % 2)+r.uniform(-.1, .1))*w/nx, (j+.5+r.uniform(-.1, .1))*h/ny) for j in range(-1, ny+1) for i in range(-1, nx+1)]); D = np.sort(np.array([np.hypot((x-a), (y-b)*nx/ny*h/w) for a, b in P]), 0); e = (D[1]-D[0])/(w/nx); q = st(.0, .16, e); g = .5+.5*np.sin(D[0]/(w/nx)*62); n = noise(h, w, 9, 9); ms = np.clip((noise(h, w, 5, 9, 4)-.58)*5, 0, .85)
    c_ = mix(C(d)[None, None], C(c)*(.7+.35*g[..., None]+.4*(n[..., None]-.5)), q); return mix(c_, C('4d5a2a')*(.6+.8*noise(h, w, 50, 50, 2)[..., None]), ms), q*.9+.18*g*q+.3*ms, .42+.35*ms+.2*(1-q), np.zeros((h, w))
def t_chitin(h, w, c='20262e', hi='4a5866', seg=1):
    y, x = yx(h, w); n = noise(h, w, 6, 26, 4); p = noise(h, w, 40, 40, 2); g = .5+.5*np.sin(x/w*2*PI*seg*3+n*6); k = np.clip((p-.70)*7, 0, 1); return mix(mix(C(c)[None, None], C(hi)[None, None], .55*g*n+.12), C('0b0d10')[None, None], k), .5*g*n-.7*k, .28+.25*n, np.full((h, w), .35)
def t_verdigris(h, w, c='7a5a34', p='4f8a78', a=.40): n = noise(h, w, 5, 9, 5); q = np.clip((n-1+a+.10)*5, 0, 1); return mix(C(c)*(.7+.6*noise(h, w, 9, 9)[..., None]), C(p)*(.65+.6*noise(h, w, 40, 40, 2)[..., None]), q), .6*n+.2*q, .34+.45*q, .92-.8*q

def nureba():      # 刃が、一枚の濡れた風切羽
    s = Sword(.012, .78); s.tex('feather', 0, t_feather(256, 256)); s.tex('shaft', 1, flat(256, 256, '2b3340', .22, .8, .2)); s.tex('band', 2, t_silk(256, 256, '1c2430')); s.tex('dark', 3, flat(256, 256, '17191d', .32, .7, .3)); s.tex('beak', 4, t_bone(256, 256, '3b3a3c', '17181b')); s.tex('cord', 5, t_rope(256, 256, '3c4c66')); s.tex('silver', 6, flat(256, 256, '8f9aa4', .28, 1., .2))
    y, x = yx(256, 1024); v = y/256; bl = t_blade(256, 1024, 'e8f2fa', '232a34', '14181f', .07, 70, skin=.15, glow='6fa6d8'); f = t_feather(256, 1024); k = st(.30, .42, v); s.tex('blade', 'blade', (mix(bl[0], f[0], k*.8), bl[1]*(1-k)+f[1]*k*.6, bl[2]*(1-k)+f[2]*k, bl[3]*(1-k*.4))); s.tex('saya', 'saya', t_lac(256, 1024, '12151a', '3a4150', .2, .14))
    w = lambda z: .027+.017*math.sin(PI*min(1, max(0, z/s.L))**.8); tipk = lambda z: max(0, (z-.60)/.14); ed = lambda z: .013+.013*st(0, .30, z)-(.040*tipk(z)**2.0 if z > .60 else 0); bk = lambda z: -.013-.004*st(0, .3, z)-(.010*tipk(z)**1.6 if z > .60 else 0)
    s.sweep([s.oval(.0150, .0055, z) for z in (-.002, 0, .022, .024)], 'silver'); strip(s, ed, lambda z: min(bk(z), ed(z)-.0012), .0070, .004, s.L, 'blade', N=110, tap=(0, .10))
    s.tube([(-.0105-.004*st(0, .3, z)-(.010*tipk(z)**1.6 if z > .60 else 0), 0, z) for z in np.linspace(-.004, .725, 40)], lambda q: .0046*(1-q)**.6+.0008, 'shaft', 9)      # 羽軸が、峰になる
    for i in range(11):      # 峰から、風切羽が片翼のように開く。先へいくほど長く、指のように分かれる
        q = i/10; z = .030+.590*q; l = .135+.115*q; a = math.radians(58-36*q); x0 = s.curve(z)+bk(z)+.006
        vane(s, (x0, 0, z), (-math.sin(a), 0, math.cos(a)), l, .050-.012*q, 'feather', (i % 2-.5)*.0030, .0022, -.16, 18, cut=.5 if i in (3, 7) else .05)
        if i < 10: vane(s, (x0+.002, 0, z+.030), (-math.sin(a*.8), 0, math.cos(a*.8)), l*.50, .036, 'feather', (1 if i % 2 else -1)*.0040, .0014, -.10)
    for sg in (1, -1):      # 鍔：畳んだ二枚の翼
        for k in range(6): a = .30+k*.20; vane(s, (sg*.010, 0, -.006), (sg*math.cos(a)*1.0, 0, -math.sin(a)*.55+.62-.10*k), .066-.0052*k, .020, 'feather', .0024*(k-2.5), .0014, -sg*.22)
    s.sweep([s.oval(.0185*k, .0135*k, z) for k, z in ((.8, -.014), (1, -.010), (1.02, -.003), (.85, .001))], 'dark'); s.grip('dark', .262, .0150, .0112); spiral(s, .0052, 'band', -.250, -.018, 24); s.sweep([s.oval(.0165*k, .0125*k, z) for k, z in ((.9, -.268), (1.05, -.262), (1.05, -.252), (.9, -.248))], 'silver')
    s.tube([(0, 0, -.255), (.001, 0, -.278), (.006, 0, -.298), (.018, 0, -.318), (.032, 0, -.326)], lambda q: .0150*(1-q)**.75+.0008, 'beak', 12, .85); ball(s, (.001, .0118, -.272), .0032, 'silver', 8); ball(s, (.001, -.0118, -.272), .0032, 'silver', 8)      # 柄頭は、鴉の嘴
    s.tube([(-.008, 0, -.258), (-.020, .003, -.272), (-.026, .002, -.296), (-.024, 0, -.318)], .0020, 'cord', 6)
    for k in range(3): vane(s, (-.024, 0, -.314+.004*k), (-.25+.28*k, .0, -1), .080-.012*k, .018, 'feather', .002*(k-1), .0013, .2)
    s.saya('saya', .0225, .0128, .0165, .0092, prof=lambda t, q: 1+.45*st(.02, .25, q)*st(1.0, .55, q)*max(0, -math.cos(t))); s.band(.018, .007, 'silver')
    for r_ in range(9):      # 鞘：羽が瓦のように重なる
        z = .055+r_*.066
        for k in range(8): a = 2*PI*(k+.5*(r_ % 2))/8; q = z/s.E; px = 1+.45*st(.02, .25, q)*st(1.0, .55, q)*max(0, -math.cos(a)); n_ = np.array([math.cos(a), math.sin(a)*1.4, 0]); n_ /= np.linalg.norm(n_); p = (s.curve(z)+s.sa(z)*px*math.cos(a)*1.01-.001, s.sb(z)*px*math.sin(a)*1.02, z); vane(s, p, (-.10-.10*q+.10*n_[0], .10*n_[1], 1), .098, .030-.006*q, 'feather', .001, .0011, .02, 9, N=tuple(n_))
    s.coil(.040, 3, .0030, 'cord', 1.12); return s
def yamaoroshi():      # 先へ広がる羽団扇。鐘の青銅でできた大刀
    s = Sword(0., .80); s.tex('bronze', 0, t_verdigris(256, 256, '5b4a32', '4d8374', .34)); s.tex('bead', 1, t_wood(256, 256, '6e3f22', '2c150b')); s.tex('ochre', 2, t_cloth(256, 256, '9a7430', '6e5426', False)); s.tex('straw', 3, t_rope(256, 256, 'b39a63')); s.tex('wood', 4, t_wood(256, 256, '4d3a28', '1d130b')); s.tex('red', 5, t_rope(256, 256, '7a231b')); s.tex('edge', 6, flat(256, 256, 'd9d3c0', .22, 1., .16)); s.tex('wrap', 7, t_cloth(256, 256, 'a89a78', 'c9bd9c', False))
    y, x = yx(256, 1024); v, u = y/256, x/1024; b = t_verdigris(256, 1024, '3c3529', '3f7466', .24); wob = .012*np.sin(x/19)+.008*np.sin(x/7); ha = np.maximum(1/(1+np.exp((v-.15-wob)*60)), st(.915, .945, u+wob*.6-.05*np.abs(v-.55))); ni = np.exp(-((v-.19-wob)/.016)**2); b0 = b[0]*(.80+.5*np.abs(np.sin(v*31+u*3))[..., None]*.4); s.tex('blade', 'blade', (mix(b0, C('f0e9d6')[None, None], ha)+ni[..., None]*.10, b[1]*(1-ha), b[2]*(1-ha)+.16*ha, np.maximum(b[3], ha)))
    w8 = np.abs(np.mod(u*21+v*1.3, 1)-.5)*2; n = noise(256, 1024, 6, 14, 4); s.tex('saya', 'saya', (C('857a63')*(.30+.70*st(.02, .22, 1-w8))[..., None]*(.75+.5*n[..., None])*(.9+.1*np.sin(x*1.4)*np.sin(y*1.4))[..., None], st(.0, .35, 1-w8)*1.1+n*.3, np.full((256, 1024), .92, np.float32), np.zeros((256, 1024))))
    # 七枚の羽の刃を、少しずつずらして重ねる。前の一枚が一番長く、背へいくほど短い
    n = 7; TOP = [.800, .775, .735, .690, .640, .585, .525]
    for k in range(n):
        a = math.radians(-6.0+3.1*k); d = np.array([-math.sin(a), 0, math.cos(a)]); L = TOP[k]-.02; O = np.array([.008-.0045*k, 0, .02]); c = np.array([d[2], 0, -d[0]]); yy = (k-(n-1)/2)*-.0017; m = 44; V, F, UV = [], [], []; bw = .034 if k == 0 else .026
        hw = lambda q: (.0125+(bw-.0125)*st(0, .75, q))*(1 if q < .82 else max(.02, 1-((q-.82)/.18)**1.7)); lead = lambda q: hw(q)*.55*st(.80, 1, q); sec = [(1, 0, 0), (.62, .75, .17), (.10, 1., .45), (-.10, 1.7, .5), (-.24, 1., .56), (-1, .45, .95)]; ids = sec+[(p, -t, u) for p, t, u in sec[::-1]]; nn = len(ids)
        for j in range(m+1):
            q = j/m; h = hw(q); p = O+d*L*q+c*(.050*st(.70, 1, q)*(-1)*(.35 if k == 0 else .6)*q); V += [tuple(p+c*u*h+np.array([0, yy+t*.0028*(1-.35*q), 0])) for u, t, _ in ids]
        for j in range(m):
            for i in range(nn): e = (i+1) % nn; F.append((j*nn+i, j*nn+e, (j+1)*nn+e, (j+1)*nn+i)); g = lambda i, q: (ids[i][2]*(1 if k == 0 else .84)+(0 if k == 0 else .16), .04+.96*q); UV.append([(g(i, j/m)), g(e, j/m), g(e, (j+1)/m), g(i, (j+1)/m)])
        F += [tuple(reversed(range(nn))), tuple(m*nn+i for i in range(nn))]; UV += [[(.6, .1)]*nn, [(.1, 1)]*nn]; s.add(V, F, UV, 'blade', False)
    for z, w, x0 in ((.070, .031, -.009), (.105, .034, -.010), (.300, .058, -.024)): s.sweep([[(x0+w*(1+e)*math.copysign(abs(math.cos(a))**.6, math.cos(a)), (.0125+e*.002)*math.copysign(abs(math.sin(a))**.6, math.sin(a)), z+dz+(x0-w*math.cos(a))*.25) for a in (2*PI*i/24 for i in range(24))] for e, dz in ((-.04, -.008), (0, -.006), (0, .006), (-.04, .008))], 'bronze', bend=False)      # 羽をまとめる、鐘の帯
    [ball(s, (-.024+x, sg*.0128, .300+(-.024-x)*.25), .0052, 'bronze', 10, (1, .8, 1)) for x in np.linspace(-.042, .042, 5) for sg in (1, -1)]      # 鐘の乳
    s.sweep([[(q*.030*math.cos(a), q*.0165*math.sin(a), z) for a in (2*PI*i/6 for i in range(6))] for q, z in ((.55, -.018), (1, -.012), (1.08, .004), (.85, .022), (.75, .052))], 'bronze', smooth=False)
    for i in range(15): a = 2*PI*i/15; ball(s, (.0385*math.cos(a), .0290*math.sin(a), .004+.006*math.cos(a)), .0084, 'bead', 10)      # 鍔のかわりに、大きな数珠
    s.grip('wood', .345, .0165, .0135); s.ito('ochre', 10, .0140, both=False, flat=True, lift=1.3, z0=-.030, z1=-.270); [s.sweep([s.oval(.0190*k, .0160*k, z+d) for k, d in ((.9, -.006), (1.03, -.003), (1.03, .003), (.9, .006))], 'bronze') for z in (-.026, -.276, -.338)]
    rg = [(.0*i+.026*math.cos(a), 0, -.374+.030*math.sin(a)) for i, a in enumerate(np.linspace(-PI, PI, 29))]; s.tube(rg, .0045, 'bronze', 8); s.sweep([s.oval(.012*k, .010*k, z) for k, z in ((.7, -.352), (1.2, -.348), (1.3, -.342), (1, -.338))], 'bronze')      # 錫杖の輪
    for a in (-2.2, -1.57, -.94): c_ = (.026*math.cos(a), 0, -.374+.030*math.sin(a)); s.tube([(c_[0], .011*math.cos(b), c_[2]-.009+.011*math.sin(b)) for b in np.linspace(0, 2*PI, 17)], .0018, 'edge', 6)
    q = np.linspace(0, 1, 12); ribbon(s, np.c_[.016+.050*q, .016+.006*np.sin(q*6), -.024-.105*q+.02*np.sin(q*5)], .020, 'ochre', (.2, 1, .1)); ribbon(s, np.c_[.014+.026*q, .018+.008*np.sin(q*5), -.026-.135*q], .015, 'red', (.1, 1, -.1))
    s.to = 'Sheath'; W = lambda z: .034+.032*st(.05, .60, z)-.010*st(.62, .80, z); s.E = .830; mx = lambda z: -.004-.030*st(0, .5, z)      # 鞘：晒で巻いた、扇なりの袋
    s.sweep([[(mx(z)+(W(z)+.004)*(1+.018*math.sin(z*70))*math.copysign(abs(math.cos(a))**.62, math.cos(a)), (.0165+.0015*math.sin(z*70+1))*math.copysign(abs(math.sin(a))**.7, math.sin(a)), z) for a in (2*PI*i/28 for i in range(28))] for z in np.linspace(.058, .800, 60)]+[[(mx(.8)+W(.8)*k*math.copysign(abs(math.cos(a))**.7, math.cos(a)), .0150*k*math.sin(a), z) for a in (2*PI*i/28 for i in range(28))] for k, z in ((.86, .822), (.55, .836), (.15, .842))], 'saya', bend=False)
    for z in (.090, .30, .56): s.tube([(mx(z)+(W(z)+.010)*math.copysign(abs(math.cos(a))**.6, math.cos(a)), .0225*math.copysign(abs(math.sin(a))**.7, math.sin(a)), z+.012*a/(2*PI)) for a in np.linspace(0, 6*PI, 85)], .0044, 'straw', 7)
    for i in range(9): a = PI*(.05+.9*i/8); ball(s, (mx(.3)+W(.30)*1.1*math.cos(a), .0265+.004*math.sin(a), .305+.060*math.sin(a)), .0074, 'bead', 9)
    for k, dx in enumerate((.0, .018, -.02)): ribbon(s, np.c_[.005+dx+.03*q, np.full(12, .028-.002*k), .575+.115*q+.012*np.sin(q*6+k)], .016, 'wrap', (.1, 1, .1))
    return s
def mizukagami():      # まっすぐな両刃。芯が抜け、水が張っている
    s = Sword(0., .76); y, x = yx(256, 1024); v = y/256; rp = sum(np.sin(np.hypot(x-a*1024, (y-128)*2.4)/b) for a, b in ((.18, 9), (.47, 12), (.80, 8)))/3; n = noise(256, 1024, 4, 12, 3); c = mix(C('8fb9c2')[None, None], C('f2fbfb')[None, None], np.clip(.45+.40*rp+.3*(n-.5), 0, 1)); ha = st(.24, .16, v+.02*np.sin(x/40)); s.tex('blade', 'blade', (mix(c, C('ffffff')[None, None], ha), rp*.12, .10+.10*n, np.full((256, 1024), .95, np.float32))); s.tex('saya', 'saya', t_shell(256, 1024, '4c5034', '171b14', 10, 3))
    s.tex('shell', 0, t_shell(256, 256)); d = np.hypot(*(a-128 for a in yx(256, 256)))/128; w0 = .5+.5*np.sin(d*30); s.tex('water', 1, (mix(C('0e3a44')[None, None], C('9fe0e2')[None, None], .25+.55*w0*st(.1, .9, d)), w0*.2, np.full((256, 256), .05), np.full((256, 256), .30))); s.tex('jade', 2, flat(256, 256, '4d7a6c', .22, .1, .3)); s.tex('net', 3, t_rope(256, 256, '6f7a5a')); s.tex('pearl', 4, flat(256, 256, 'e8ece4', .12, .1, .10)); s.tex('silver', 5, flat(256, 256, 'b9ced2', .18, 1., .12)); s.tex('moss', 6, t_fur(256, 256, '6d7f3a', '2c3a1a'))
    L = s.L; wv = lambda z: (.0250+.0050*math.sin(z*2*PI/.19-.6)*st(.04, .12, z)*st(.70, .5, z))*(1 if z < .58 else math.sqrt(max(0, 1-((z-.58)/(L-.58))**1.7))*.97+.03)      # さざ波の輪郭
    Z0, Z1 = .10, .56; hole = lambda z: .0098*math.sqrt(max(0, 1-(2*(z-Z0)/(Z1-Z0)-1)**6))*(1+.18*math.sin(z*2*PI/.19-.6)); half = ((0, 0, 0), (.35, .75, .20), (.75, 1, .5), (1, .95, .62)); full = ((0, 0, 0), (.175, .75, .20), (.375, 1, .5), (.5, .95, .62), (.625, 1, .5), (.825, .75, .20), (1, 0, 0))
    strip(s, lambda z: wv(z), lambda z: -wv(z), .0095, .004, Z0, 'blade', full, 14, bend=False, cap=False); strip(s, lambda z: wv(z), lambda z: -wv(z), .0095, Z1, L, 'blade', full, 44, bend=False, tap=(0, .08), cap=False)
    for sg in (1, -1): strip(s, lambda z: sg*wv(z), lambda z: sg*hole(z) if Z0 < z < Z1 else 0., .0095, Z0, Z1, 'blade', half, 90, bend=False, cap=False)
    zz = np.linspace(Z0+.002, Z1-.002, 40); s.sweep([[(hole(z)*u, (.0012+.0006*math.sin(z*90))*w, z) for u, w in ((1, 1), (0, 1.8), (-1, 1), (-1, -1), (0, -1.8), (1, -1))] for z in zz], 'water', bend=False)
    for z, r in ((.205, .0060), (.335, .0082), (.462, .0056)): ball(s, (0, 0, z), r, 'pearl', 14)      # 水の芯に浮く、三つの玉
    pr = [(.012, -.012), (.026, -.010), (.043, -.002), (.0560, .010), (.0590, .019), (.0560, .0185), (.0500, .0100), (.030, .0040), (.012, .0030)]; m = 40; wob = lambda a: 1+.035*math.sin(a*5+.6)+.02*math.sin(a*9)      # 鍔は、河童の皿
    s.sweep([[(r*math.cos(a)*(wob(a) if r > .04 else 1), r*math.sin(a)*(wob(a) if r > .04 else 1)*.80, z+(.004*math.sin(a*7) if z > .015 else 0)) for a in (2*PI*i/m for i in range(m))] for r, z in pr], 'shell', cap=False, bend=False)
    V = [(0, 0, .0115)]+[(.050*math.cos(a), .050*math.sin(a)*.80, .0115) for a in (2*PI*i/36 for i in range(36))]; s.add(V, [(0, 1+i, 1+(i+1) % 36) for i in range(36)], [[(.5, .5)]+[(.5+.48*math.cos(2*PI*(i+e)/36), .5+.48*math.sin(2*PI*(i+e)/36)) for e in (0, 1)] for i in range(36)], 'water', False)
    s.fur(lambda q: ((.057*math.cos(2*PI*q), .046*math.sin(2*PI*q), .014), (.5*math.cos(2*PI*q), .5*math.sin(2*PI*q), -1)), 'moss', 70, .015, .002, .35)
    s.sweep([s.oval(.0190, .0072, z) for z in (.002, .004, .030, .034)], 'silver'); s.grip('jade', .245, .0148, .0128)
    for sg in (1, -1):
        for k in range(4): s.tube([((s.ha(z)+.0012)*math.cos(a), (s.hb(z)+.0012)*math.sin(a), z) for a, z in ((sg*2*PI*(2.6*q)+k*PI/2, -.016-.212*q) for q in np.linspace(0, 1, 44))], .0013, 'net', 5)      # 魚の網で巻いた柄
    s.sweep([s.oval(.0175*k, .0155*k, z) for k, z in ((.8, -.232), (1, -.236), (1.1, -.244), (.9, -.250))], 'silver'); ball(s, (0, 0, -.268), .0215, 'pearl', 20)      # 蝦蟇の白玉
    for a in (0, PI/2, PI, 3*PI/2): s.tube([(.0165*math.cos(a), .0150*math.sin(a), -.244), (.0225*math.cos(a), .0215*math.sin(a), -.262), (.0150*math.cos(a), .0145*math.sin(a), -.284)], lambda q: .0028*(1-q*.8), 'silver', 7)
    s.to = 'Sheath'; s.E = .775; s.sa = lambda z: .0345-.004*z; s.sb = lambda z: .0150-.002*z      # 鞘は、甲羅の板をつないだ物
    s.sweep([[(s.sa(z)*k*math.cos(a), s.sb(z)*k*math.sin(a)*(1+.18*abs(math.cos(a*1.5))), z) for a in (2*PI*i/28 for i in range(28))] for z, k in [(z, 1.) for z in np.linspace(.026, .72, 40)]+[(.745, .86), (.765, .55), (.775, .15)]], 'saya', bend=False)
    for i in range(8):
        z = .075+i*.082; h = .045
        for sg in (1, -1): s.sweep([[(s.sa(z)*k*(.98 if abs(e) < .9 else .8)*math.cos(a), sg*(s.sb(z)*.70+q), z+e*h*(1-.35*abs(math.cos(a))**3)*0+h*k*math.sin(a)) for a in (2*PI*j/6+PI/6 for j in range(6))] for k, q, e in ((1.02, 0, 0), (.98, .0060, 0), (.66, .0105, 0), (.20, .0125, 0))], 'shell', bend=False, smooth=False)
    s.band(.030, .010, 'silver', 1.10); s.fur(lambda q: ((.030*math.cos(2*PI*q), .013*math.sin(2*PI*q), .055), (.4*math.cos(2*PI*q), .4*math.sin(2*PI*q), 1)), 'moss', 60, .022, .003, .4)
    for k in range(4): s.tube([(s.sa(z)*1.14*math.cos(a), s.sb(z)*1.95*math.sin(a), z) for a, z in ((2*PI*(1.5*q)+k*PI/2, .10+.30*q) for q in np.linspace(0, 1, 40))], .0016, 'net', 5, bend=False)
    return s
def yonaki():      # 逆に反る、節のある蜘蛛の脚。先は鉤爪
    s = Sword(-.020, .74); s.tex('chitin', 0, t_chitin(256, 256)); s.tex('horn', 1, t_bone(256, 256, '8d8068', '2e261c')); s.tex('claw', 2, t_bone(256, 256, 'd8d2bc', '4b463c')); s.tex('hair', 3, t_rope(256, 256, '14161a')); s.tex('bell', 4, flat(256, 256, 'a98a4a', .28, 1., .3)); s.tex('rag', 5, t_cloth(256, 256, '4b4238', '6d6252', False)); y, x = yx(256, 256); s.tex('venom', 6, (C('7f9a3c')*(.6+.7*noise(256, 256, 6, 6)[..., None]), noise(256, 256, 5, 5)*.5, np.full((256, 256), .14), np.zeros((256, 256)))); s.tex('dark', 7, flat(256, 256, '15181c', .4, .3, .4))
    ch = t_chitin(256, 1024, '1b2129', '54667a', 5); y, x = yx(256, 1024); v = y/256; ha = st(.30, .20, v+.03*np.sin(x/23)+.02*np.sin(x/9)); ve = np.exp(-((v-.31-.03*np.sin(x/23))/.030)**2); s.tex('blade', 'blade', (mix(mix(ch[0], C('e4e0cf')[None, None], ha), C('8fae42')[None, None], ve*.85), ch[1]*(1-ha), ch[2]*(1-ha)+.22*ha, ch[3]*(1-ha)+.7*ha)); s.tex('saya', 'saya', t_chitin(256, 1024, '1d232a', '46535f', 8))
    J = [.012, .155, .300, .435, .560]      # 節
    cx = lambda z: .030*math.sin(PI*min(1, z/.62))*-1 if z < .62 else 0      # 背へ張り出してから、刃の側へ巻き込む
    for i in range(4):
        a, b = J[i], J[i+1]; f = lambda z, a=a, b=b: (z-a)/(b-a); wd = lambda z, i=i, f=f: (.0230-.0022*i)*(1+.38*math.sin(PI*f(z)**.75)-.20*st(.8, 1, f(z))); strip(s, lambda z, wd=wd: cx(z)+wd(z)*1.05, lambda z, wd=wd: cx(z)-wd(z)*.75, lambda z, f=f, i=i: (.0150-.0018*i)*(1-.35*f(z)), a, b, 'blade', ((0, 0, 0), (.24, .34, .28), (.55, .9, .55), (.82, 1, .8), (1, .45, 1)), 26)
        zc = b-.004; ball(s, (s.curve(zc)+cx(zc)-.004, 0, zc), .0145-.0014*i, 'chitin', 14, (1.15, .72, .9)); z = a+(b-a)*.70; x0 = s.curve(z)+cx(z)-wd(z)*.55      # 関節の玉と、背の棘
        s.tube([(x0, 0, z), (x0-.020, 0, z+.010), (x0-.036+.004*i, 0, z+.034), (x0-.040+.004*i, 0, z+.060)], lambda q, i=i: (.0074-.0008*i)*(1-q)**.85+.0005, 'chitin', 9, .75, bend=False)
        for sg in (1, -1): s.tube([(s.curve(zc)+cx(zc)+.0125-.001*i, sg*.0050, zc-.012), (s.curve(zc)+cx(zc)+.0150, sg*.0056, zc), (s.curve(zc)+cx(zc)+.0125-.001*i, sg*.0050, zc+.012)], .0022, 'venom', 6, bend=False)
    X = s.curve(.556)+cx(.556); sickle(s, [(X-.002, 0, .548), (X-.040, 0, .655), (X-.010, 0, .800), (X+.085, 0, .775), (X+.128, 0, .665)], lambda q: .044*(1-q)**.62*min(1, .55+q*3)+.0007, .0105, 'claw', (0, 1, 0), 40, bend=False); s.tube([(X-.010, 0, .560), (X-.028, 0, .640), (X-.014, 0, .705)], lambda q: .0088*(1-q)**.7+.0006, 'chitin', 10, .8, bend=False)      # 先の鉤爪
    for sg, l, k in ((-1, .125, 1.), (1, .100, .85)):      # 鍔：牛の角
        P = [(sg*.010, 0, -.004), (sg*.045*k, 0, -.012), (sg*.080*k, 0, .010), (sg*.092*k, 0, .050), (sg*.074*k, 0, l*.80)]; q = np.linspace(0, 1, 20); B = np.array([[math.comb(4, i)*(1-a)**(4-i)*a**i for i in range(5)] for a in q]) @ np.array(P); s.tube(B, lambda t: .0125*(1-t)**.75*(1+.05*math.sin(t*70))+.0006, 'horn', 11, bend=False); p = B[7]; s.tube([(p[0]+.0125*math.cos(a)*.3, .0125*math.sin(a), p[2]+.0125*math.cos(a)) for a in np.linspace(0, 4*PI, 40)], .0022, 'rag', 6, bend=False)
        u = np.linspace(0, 1, 9); ribbon(s, np.c_[p[0]+sg*.008*u, .012+.004*np.sin(u*5), p[2]-.050*u], .013, 'rag', (.1, 1, .1))
    s.sweep([s.oval(.0205*k, .0155*k, z) for k, z in ((.75, -.020), (1.05, -.014), (1.10, .000), (.85, .012), (.6, .020))], 'chitin'); s.grip('dark', .262, .0152, .0125); spiral(s, .0021, 'hair', -.252, -.020, 56)      # 黒髪で巻いた柄
    s.sweep([s.oval(.0170*k, .0145*k, z) for k, z in ((.4, -.276), (.9, -.270), (1.08, -.260), (.95, -.250))], 'chitin')
    s.fur(lambda q: ((.004*math.cos(6.28*q), .004*math.sin(6.28*q), -.270), (-.35, .05, -1)), 'hair', 46, .100, .003, .10, .0009)
    s.tube([(.004, 0, -.272), (.016, .002, -.286), (.020, .001, -.304)], .0016, 'rag', 6); bz = -.320; s.sweep([[(.020+.0160*k*math.cos(a), .0160*k*math.sin(a), bz+h) for a in (2*PI*i/18 for i in range(18))] for k, h in ((.18, .017), (.62, .013), (.95, .004), (1.0, -.002), (1.07, -.003), (1.07, -.005), (.95, -.007), (.62, -.014), (.15, -.017))], 'bell', bend=False); s.sweep([[(.020+.0168*math.cos(a), .0168*math.sin(a)*.18, bz-.0145+h) for a in (2*PI*i/12 for i in range(12))] for h in (-.001, .001)], 'dark', bend=False)      # 夜に鳴く鈴
    s.to = 'Sheath'; s.E = .70; s.sa = lambda z: .036-.010*z; s.sb = lambda z: .0165-.004*z; n = 11      # 鞘：腹のように、殻が重なる
    for i in range(n):
        a, b = .022+i*.060, .022+(i+1)*.060+.014; k = 1-.018*i; s.sweep([[(cx((a+b)/2)*.7+s.sa(z)*k*e*math.cos(t)-.002, s.sb(z)*k*e*math.sin(t)*(1.25 if abs(math.sin(t)) > .97 else 1), z) for t in (2*PI*j/26 for j in range(26))] for z, e in ((a, .80), (a+.008, .94), (a+.035, 1.0), (b-.012, 1.10), (b-.003, 1.12), (b, 1.02))], 'saya')
        if 0 < i < n-1 and i % 2: zq = b-.008; x0 = s.curve(zq)+cx(zq)*.7-s.sa(zq)*k*1.02; s.tube([(x0, 0, zq), (x0-.012, 0, zq+.010), (x0-.018, 0, zq+.032)], lambda q: .0056*(1-q)**.8+.0005, 'horn', 8, .8, bend=False)
    s.sweep([s.oval(s.sa(.7)*k, s.sb(.7)*k, z, cx=-.002+cx(.68)*.7) for k, z in ((.9, .690), (.7, .712), (.3, .728), (.05, .732))], 'chitin'); P = [((s.sa(.1)*1.12+.003)*math.cos(2*PI*i/18)-.016, (s.sb(.1)*1.2+.003)*math.sin(2*PI*i/18), .088+.007*i/18) for i in range(73)]; s.tube(P, .0032, 'hair', 7)
    q = np.linspace(0, 1, 10); [ribbon(s, np.c_[.020+.026*q, .023+.004*np.sin(q*6+k), .10+(.09-.02*k)*q], .016, 'rag', (.1, 1, .1)) for k in (0, 1)]; return s
def makie(f=f'{ROOT}/art/raw/kyubi_sword.jpg'):
    """設計図の鞘（上下の真ん中）から、蒔絵の線だけを取り出して、筒に巻ける向きに直す。返り値：線の濃さ 256x1024（縦：0=刃側 → 1=棟側）"""
    im = cv2.imread(f)[..., ::-1].astype(np.float32); X = np.linspace(325, 930, 1024, dtype=np.float32); bg = np.array([134, 134, 134.])
    xs = np.arange(325, 931, 5); lo, hi = [], []
    for x in xs: d = np.abs(im[325:430, x-1:x+2].mean(1)-bg).sum(1) > 40; k = np.flatnonzero(d); lo.append(325+k[0]); hi.append(325+k[-1])
    t, b = [np.polyval(np.polyfit(xs[8:], np.array(v)[8:], 3), X) for v in (lo, hi)]; u = (np.arange(256)+.5)/256; q = (1-np.cos(PI*u))/2      # 周りの角度 → 横から見た高さ
    Y = (b-3.)[None]+((t+3.)-(b-3.))[None]*q[:, None]; a = cv2.remap(cv2.resize(im, None, fx=4, fy=4, interpolation=cv2.INTER_CUBIC), np.repeat(X[None]*4+1.5, 256, 0).astype(np.float32), (Y*4+1.5).astype(np.float32), cv2.INTER_AREA)
    d = a[..., 0]-a[..., 2]; g = cv2.GaussianBlur(np.percentile(d, 22, axis=0).astype(np.float32)[None], (0, 0), 30)[0]; g = np.interp(np.arange(1024), [0, 420, 560, 700, 1023], [np.percentile(d[:, 330:420], 40)]*2+[np.median(g[540:580]), np.median(g[680:720]), np.median(g[900:1000])])
    fill = np.clip((d-g[None]-9)/26, 0, 1); l = a.mean(-1); ln = np.clip((cv2.GaussianBlur(l, (0, 0), 7)-l-5)/20, 0, 1)*st(.0, .4, fill); hide = 1-st(.075, .085, X*0+np.arange(1024)/1024)*(1-st(.175, .185, np.arange(1024)/1024))      # 縄の下は描かない
    return cv2.GaussianBlur(fill, (0, 0), .8)*hide, ln*hide
def kyubi():      # 九尾の衣の刀。設計図 art/raw/kyubi_sword.jpg, kyubi_sword_parts.jpg
    s = Sword(.0235, .72); G = 'a98a4c'; s.tex('gold', 0, flat(256, 256, G, .36, 1., .13, .12)); s.tex('ito', 1, t_silk(256, 256, 'dccfb4', 9)); s.tex('rope', 2, t_rope(256, 256, 'c4a878')); s.tex('paper', 3, flat(256, 256, 'f2ecdc', .9, 0, .06, .4)); s.tex('dark', 6, flat(256, 256, '33271a', .8, 0, .2))
    y, x = yx(256, 256); cy, cx_ = np.mgrid[0:256, 0:256].astype(np.float32); g = np.zeros((256, 256), np.float32)      # 鮫皮の粒
    for j in range(19):
        for i in range(65): cv2.ellipse(g, (int((2+i*4+(j % 2)*2)*16), (5+j*14)*16), (28, 90), 0, 0, 360, 1., -1, cv2.LINE_AA, 4)
    g = cv2.GaussianBlur(g, (0, 0), .7); s.tex('same', 4, (mix(np.full((256, 256, 3), C('b7a98c')), C('f0e8d6')[None, None], g), g*1.1, .55-.1*g, np.zeros((256, 256))))
    v = x/256; n = noise(256, 256, 40, 4, 3); w = st(.52, .92, v+.22*(n-.5)); c = mix(C(G)*(.72+.5*n[..., None]), C('efe9dc')*(.80+.28*n[..., None]), w); s.tex('tail', 5, (c, n*.9, .36+.25*w, 1-.8*w))      # 鍔の尾：根元は金、先は白
    f = flat(256, 256, 'c2a05c', .28, 1., .14, .3); k = np.zeros((256, 256), np.float32)      # 狐の面の目貫。目と鼻
    for q in (1, -1): cv2.fillPoly(k, [np.array([(128+q*20, 142), (128+q*44, 118), (128+q*52, 120), (128+q*40, 140)], np.int32)], 1., cv2.LINE_AA)
    cv2.circle(k, (128, 206), 7, 1., -1, cv2.LINE_AA); s.tex('mask', 7, on(f, k, '4a3516', .6, .5, -.8))
    Y, X = yx(256, 1024); v = Y/256; q = X/1024      # 刀身：炎のように揺れる刃文が、淡く光る
    a = q*46+1.4*np.sin(q*17)+.8*np.sin(q*41); wv = .26+.055*np.abs(np.sin(a/2))**1.6+.035*np.sin(a*.5+1)+.018*np.sin(a*1.9); d = v-wv; ha = 1/(1+np.exp(d*85)); n = noise(256, 1024, 6, 10, 3); gr = noise(256, 1024, 60, 14, 3); lo = mix(C('8b98a2')*(.96+.10*n[..., None]+.05*gr[..., None]), C('aeb8bf')*(.97+.06*gr[..., None]), (v > .62).astype(np.float32))
    c = mix(lo, C('f3f9fc')[None, None], ha*.92); c = mix(c, C('8fdcf6')[None, None], np.exp(-((d-.012)/.032)**2)*.62+np.exp(-((d-.05)/.075)**2)*.30); s.tex('blade', 'blade', (c, -.12*ha, .22+.10*ha, 1-.25*ha))
    y, x = yx(256, 1024); r = x/1024; base = mix(np.full((256, 1024, 3), C('f4efe3')), C('9cc6d6')[None, None], st(.52, .90, r)); (m, ln) = makie(); nn = noise(256, 1024, 20, 60, 3)
    s.tex('saya', 'saya', (mix(mix(base, C('c8a868')*(.80+.40*nn[..., None]), m*.72), C('8a6830')[None, None], ln*.85), m*.3+ln*.4, .16+.16*m, .75*m)); cv2.imwrite(f'{os.environ["WORK"]}/kyubi_saya.png', (s.atlas['saya'][0][..., ::-1]*255).clip(0, 255))
    s.blade(.0325, .0250, .0062, hi=0, kiss=.062); s.habaki('gold', .0188, .0082, .030); s.seppa('gold')
    # 鍔：四つに膨らんだ輪、九つの尾、両脇の小さな輪
    mk = lambda a: .0405+.0024*abs(math.cos(2*a))**.5*1.0; s.ringplate(mk, lambda a: mk(a)-.0032, -.0075, -.0015, 'gold', 72)
    s.sweep([[(a*math.cos(t), b*math.sin(t), z) for t in (2*PI*i/40 for i in range(40))] for a, b, z in ((.0170, .0105, -.0078), (.0182, .0117, -.0070), (.0182, .0117, -.0020), (.0170, .0105, -.0012))], 'gold')
    for q in (1, -1): s.tube([(.0062*math.cos(a), q*(.0146+.0062*math.sin(a)), -.0045) for a in np.linspace(0, 2*PI, 25)], .0013, 'gold', 6)
    for i in range(9):
        a0 = 2*PI*(i+.5)/9; P = []
        for q in np.linspace(0, 1, 15): rr = .0125+.0265*q; a = a0+.62*q+.30*math.sin(q*PI*1.25)-.42*max(0, q-.72)/.28; P.append((rr*math.cos(a), rr*math.sin(a), -.0045))
        s.tube(P, lambda q: .0010+.0044*math.sin(PI*min(1, q*.80+.13))**1.3*(1-.55*max(0, q-.75)/.25), 'tail', 10, .62)
        for d in (-1, 1): Q = [(p[0]+d*.0016*math.cos(math.atan2(p[1], p[0])+PI/2)*math.sin(PI*j/10), p[1]+d*.0016*math.sin(math.atan2(p[1], p[0])+PI/2)*math.sin(PI*j/10), p[2]+.0019) for j, p in enumerate(P[2:13])]; s.tube(Q, lambda q: .0008*math.sin(PI*min(.98, q*.9+.06))+.0002, 'tail', 5)
    HL = .262; s.grip('same', HL, .0166, .0120); s.ito('ito', 15, .0040, lift=.95)
    s.sweep([s.oval(.0184, .0136, z) for z in (-.032, -.031, -.009, -.008)], 'gold'); s.sweep([s.oval(.0190, .0142, z) for z in (-.0315, -.0305, -.0285, -.0275)], 'gold')      # 縁
    s.sweep([s.oval(.0186*q, .0140*q, z) for q, z in ((.40, -HL-.0125), (.80, -HL-.0105), (.97, -HL-.005), (1, -HL+.002), (1, -HL+.024), (1.05, -HL+.0245), (1.05, -HL+.028), (.97, -HL+.0285))], 'gold')      # 頭
    MASK = [(0, -1), (.13, -.80), (.30, -.42), (.52, -.10), (.60, .16), (.74, .62), (.66, 1.0), (.40, .74), (.24, .52), (0, .56)]; MASK = MASK+[(-a, b) for a, b in MASK[-2:0:-1]]
    for q in (1, -1):      # 狐の面。左右の柄に一つずつ、鼻先は切先へ
        zc = -.076; k = .0185; hb = s.hb(zc)+.0012; V, F, UV = [], [], []; n = len(MASK); rs = ((1, 0), (.94, .0016), (.62, .0034), (.28, .0048))
        for e, h in rs: V += [(-(b*e-.05*(1-e))*k*.80, q*(hb+h+(.0016 if e < .9 and abs(a) < .2 else 0)), zc+a*e*k*1.05) for a, b in MASK]
        V.append((.003, q*(hb+.0056), zc)); uv = lambda i: (.5-(MASK[i % n][1]*rs[i//n][0])*.42, .5+MASK[i % n][0]*rs[i//n][0]*.42)
        for j in range(3):
            for i in range(n): a, b = j*n+i, j*n+(i+1) % n; F.append((a, b, b+n, a+n)); UV.append([uv(a), uv(b), uv(b+n), uv(a+n)])
        for i in range(n): a, b = 3*n+i, 3*n+(i+1) % n; F.append((a, b, 4*n)); UV.append([uv(a), uv(b), (.5, .5)])
        s.add(V, F, UV, 'mask')
        nail(s, s.curve(-.050)*0, q*(s.hb(-.05)+.0014), -.050, 0, q, .0026, 'gold')      # 目釘
        nail(s, 0, q*.0136, -HL+.012, 0, q, .0052, 'dark')
    # 柄頭から下がる組み紐、鈴、房
    e = -HL+.012; s.tube([(0, .0150, e), (.003, .0165, e-.006), (.006, .010, e-.022), (.008, .002, e-.036)], .0021, 'ito', 7); s.tube([(0, -.0150, e), (.003, -.0165, e-.006), (.006, -.010, e-.022), (.008, -.002, e-.036)], .0021, 'ito', 7)
    s.sweep([[(.008+.0052*c_*math.cos(2*PI*i/12), .0052*c_*math.sin(2*PI*i/12), e-.034-h) for i in range(12)] for c_, h in ((.5, 0), (1, .003), (1, .008), (.5, .011))], 'ito')
    s.tube([(.008, .001, e-.043), (.013, .002, e-.060), (.0155, .002, e-.075)], .0017, 'ito', 6); s.tube([(.008, -.001, e-.043), (.003, -.003, e-.062), (-.001, -.004, e-.084)], .0017, 'ito', 6)
    bz = e-.085; O = lambda k, h: [(.016+.0112*k*math.cos(2*PI*i/20), .002+.0112*k*math.sin(2*PI*i/20), bz+h) for i in range(20)]
    s.sweep([O(k, h) for k, h in ((.16, .0135), (.22, .0112), (.60, .0092), (.88, .0055), (1, .0012), (1.09, .0010), (1.09, -.0010), (1, -.0012), (.88, -.0055), (.60, -.0092), (.15, -.0112))], 'gold'); s.plate([(.016+a, .002+b) for a, b in ((-.0008, -.0082), (.0008, -.0082), (.0008, .0082), (-.0008, .0082))], bz-.0122, bz-.0070, 'dark')
    s.sweep([[(-.001+.0036*k*math.cos(2*PI*i/10), -.004+.0036*k*math.sin(2*PI*i/10), e-.083-h) for i in range(10)] for k, h in ((.5, 0), (1, .002), (1, .008), (.7, .010))], 'ito'); s.fur(lambda q: ((-.001, -.004, e-.092), (-.06, 0, -1)), 'ito', 30, .034, .0032, .13, .0008)
    # 鞘
    s.saya('saya', .0222, .0140, .0184, .0112, 36); s.band(.018, .0075, 'gold', 1.08); s.sweep([s.oval(.0222, .0140, z, cx=-.001) for z in (.0100, .0118)], 'dark')
    E = s.E; ze = E-.070; n = 48; nt = lambda t: .034*math.exp(-(math.cos(t)/.42)**4)-.010*math.exp(-((abs(math.cos(t))-.62)/.16)**2)      # 先の金具：両脇は丸くえぐれて、鞘の青がのぞく
    s.sweep([[(s.sa(ze)*k*math.cos(t)-.001, s.sb(ze)*k*math.sin(t), ze+nt(t)*(1, 1, .5, 0, 0, 0)[j]+dz) for t in (2*PI*i/n for i in range(n))] for j, (k, dz) in enumerate(((1.00, 0), (1.12, .001), (1.13, .024), (1.10, .046), (.98, .062), (.60, .072)))], 'gold')
    for x0, y0, l, w in ((-.95, 0, .062, 1.25), (-.62, .50, .050, 1.0), (-.62, -.50, .050, 1.0), (-.25, .72, .040, .95), (-.25, -.72, .040, .95), (.15, .70, .030, .9), (.15, -.70, .030, .9), (-.35, 0, .054, 1.2), (.30, 0, .038, 1.1), (.72, 0, .024, 1.0)):      # 背へなびく炎の房
        X = s.sa(E)*x0-.001; Y = s.sb(E)*y0; z = E-.026-.004*abs(y0); s.tube([(X*.96, Y*.96, z), (X-.0005, Y*1.05, z+l*.30), (X-.0030, Y*.95, z+l*.58), (X-.0075, Y*.70, z+l*.82), (X-.0145, Y*.45, z+l)], lambda q, w=w: .0085*w*(math.sin(PI*min(1, .28+q*.72)))**.9*(1-.25*q)+.0003, 'gold', 10, .62)
    for sg in (1, -1):      # 注連縄：筋交いに二重
        for o_ in (0, .0068): s.tube([((s.sa(.09)+.0030)*math.cos(t)-.001, (s.sb(.09)+.0030)*math.sin(t), .092+o_-.0034+sg*.016*math.cos(t)*(1 if True else 0)) for t in np.linspace(0, 2*PI, 37)], .0030, 'rope', 8)
    for q in (1, -1): s.tube([(-.004, q*(s.sb(.09)+.004), .092), (.006, q*(s.sb(.09)+.0075), .089), (.004, q*(s.sb(.09)+.0075), .098), (-.006, q*(s.sb(.09)+.005), .094)], .0032, 'rope', 7); shide(s, (.006, .100), (-.55, .83), .013, .050, 'paper', q*(s.sb(.09)+.0042)); shide(s, (.004, .084), (-.72, -.50), .012, .036, 'paper', q*(s.sb(.09)+.0046))
    return s
#HAT>
def unroll(f, top, bot, x0, x1, cyl):      # 設計図の刃や鞘を、まっすぐに伸ばす（縦：0=刃の側 → 1=背の側）
    i = cv2.imread(f'{ROOT}/art/raw/{f}.jpg'); X = np.linspace(x0, x1, 1024*2); p = np.linspace(0, 1, 512); p = (1-np.cos(PI*p))/2 if cyl else p
    t, b = (np.interp(X, *zip(*q)) for q in (top, bot)); my = b[None]+(t-b)[None]*p[:, None]; return cv2.remap(i, np.tile(X, (512, 1)).astype(np.float32), my.astype(np.float32), cv2.INTER_CUBIC).astype(np.float32)
def fan(h, ends, rs, ks=.18):      # 巣：中心 h から張る糸と、垂れて渡る横糸。寸法は m
    h = np.array(h, float); E = [np.array(e, float) for e in ends]; L_ = [np.array([h+(e-h)*q for q in np.linspace(0, 1, 5)]) for e in E]
    for a, b in zip(E, E[1:]):
        for q in rs: u, v = h+(a-h)*q, h+(b-h)*q; m = (u+v)/2; m = m+(h-m)*ks*2; L_.append(np.array([(1-t)**2*u+2*t*(1-t)*m+t*t*v for t in np.linspace(0, 1, 9)]))
    return L_
def half(m): return cv2.resize(m.astype(np.float32), (1024, 256), interpolation=cv2.INTER_AREA)
def hataori():      # 絡新婦の刀。設計図 art/raw/hataori_sword.jpg, hataori_sword_parts.jpg
    s = Sword(.030, .75); s.tex('iron', 0, t_iron(256, 256, '4a413d', '5e3628', .14)); s.tex('leg', 1, t_iron(256, 256, '35302f', '4a2c24', .08)); s.tex('ito', 2, t_silk(256, 256, '343a5c', 9)); s.tex('silk', 3, t_rope(256, 256, 'dcd8cc')); s.tex('red', 5, t_rope(256, 256, 'a5322a')); ty, _ = yx(256, 256); tn = np.repeat(noise(256, 1, 40, 1, 3), 256, 1); ts = np.abs(np.sin(ty/256*PI*7+tn*1.2))**.6; s.tex('thread', 6, (C('f1eee6')*(.42+.60*ts[..., None])*(.90+.16*tn[..., None]), ts*1.2, np.full((256, 256), .62), np.zeros((256, 256))))      # 引きそろえた絹糸の束
    y, x = yx(256, 256); r = np.hypot(x-128, y-128)/128; s.tex('eye', 7, (mix(np.full((256, 256, 3), C('5a0a08')), C('ff4a2c')[None, None], st(.75, .05, r)), 0*r, np.full((256, 256), .12), np.zeros((256, 256))))
    g = np.zeros((256, 256), np.float32)
    for j in range(20):
        for i in range(34): cv2.ellipse(g, (int((4+i*8+(j % 2)*4)*16), (6+j*13)*16), (52, 86), 0, 0, 360, 1., -1, cv2.LINE_AA, 4)
    s.tex('same', 4, (mix(np.full((256, 256, 3), C('8c8a86')), C('dedbd2')[None, None], cv2.GaussianBlur(g, (0, 0), .8)), g*1.1, .55-.1*g, np.zeros((256, 256))))
    # 刀身：絵の赤い巣と刃文を、そのまま写す
    B = unroll('hataori_sword', ((476.7, 213.5), (551, 219.4), (676, 221.7), (807, 221.7), (888, 218), (936.7, 215.3), (1064, 201.7), (1250.5, 173.3), (1283.9, 164.4)), ((476.7, 266.1), (560, 268), (660, 268.9), (760, 267.2), (870, 262.2), (970, 255), (1070, 244.7), (1170, 227.2), (1214.4, 217.8), (1258.9, 193.3), (1283.9, 164.4)), 478, 1283, False)
    rd = B[..., 2]-(B[..., 1]+B[..., 0])/2; rd[:, :6] = rd[:, 12:18]; LN = []; top, bot = .0232, .0122      # 棟側の黒と刃文のあいだ（幅 40 mm のうち）
    for hx, es, rs in ((.012, (0, .012, .030, .050), (.35, .62, .9)), (.062, (-.044, -.024, -.006, .012, .034), (.3, .55, .78, 1.)), (.115, (-.036, -.012, .010, .034), (.35, .6, .85)), (.158, (-.034, -.010, .014, .036, .060), (.3, .55, .8)), (.232, (-.034, -.012, .012, .036), (.35, .6, .85, 1.)), (.395, (-.040, -.014, .008), (.4, .7, 1.)), (.452, (-.050, -.028, -.008, .014, .034), (.3, .52, .76, 1.)), (.505, (-.034, -.012, .012, .030), (.35, .62, .9)), (.560, (-.036, -.010, .014, .036), (.35, .62, .9)), (.612, (-.030, -.008), (.4, .7, 1.))): LN += fan((hx, top), [(hx+e, bot+.0012*math.sin(e*300)) for e in es], rs)
    q = np.linspace(0, 1, 30); LN += [np.c_[.232+.105*q, top-(top-bot)*q**1.6], np.c_[.300+.095*q, bot+(top-bot)*q**1.7], np.c_[.318+.050*q, bot+.001+(top-bot)*.8*q], np.c_[.0+.64*q, np.full(30, top)], np.c_[.232+.12*q, top-.0045*np.sin(q*PI)]]
    web = lines(256, 1024, [np.c_[l[:, 0]/.75, l[:, 1]/.040] for l in LN], 2.0); glow = cv2.GaussianBlur(web, (0, 0), 4); V_ = (np.arange(256)/256)[:, None]
    l = B.mean(-1); l[cv2.dilate((rd > 14).astype(np.uint8), np.ones((9, 9), np.uint8)) > 0] = 60; l = cv2.medianBlur(np.clip(l, 0, 255).astype(np.uint8), 21).astype(np.float32); ha = half(np.clip((cv2.GaussianBlur(l, (0, 0), 2)-112)/16, 0, 1))*st(.50, .40, V_); ha = np.maximum(ha, st(.17, .13, V_)); n = noise(256, 1024, 6, 10, 3); gr = noise(256, 1024, 60, 14, 3)
    c = mix(C('2a2c30')*(.8+.35*n[..., None]+.12*gr[..., None]), C('565a62')*(.85+.2*gr[..., None]), (st(.60, .63, V_)*np.ones((1, 1024))).astype(np.float32)); c = mix(c, C('d6dadd')*(.92+.12*gr[..., None]), ha*.95); c = mix(c, C('8a1408')[None, None], np.clip(glow*.8, 0, .55)); c = mix(c, C('ff5a34')[None, None], web); s.tex('blade', 'blade', (c, .35*web-.10*ha, .30+.05*gr-.05*ha, 1-.85*np.clip(web+glow*.6, 0, 1)))
    # 鞘：黒漆に、巣へ掛かった金と銀の鶴
    A_ = unroll('hataori_sword', ((444, 505.6), (596.7, 509), (680, 511), (857.8, 507.8), (954.6, 501.6), (1059, 491.5), (1152, 479.8), (1215, 471)), ((444, 563.9), (596.7, 571), (680, 569.4), (850, 565.6), (954.6, 556.9), (1059, 546.7), (1152, 536.5), (1215, 527)), 446, 1213, True)
    hsv = cv2.cvtColor(np.clip(A_, 0, 255).astype(np.uint8), cv2.COLOR_BGR2HSV); L_ = A_.mean(-1); th = L_-cv2.medianBlur(np.clip(L_, 0, 255).astype(np.uint8), 41).astype(np.float32); gm = np.clip((A_[..., 2]-A_[..., 0]-34)/22, 0, 1); wm = np.clip((th-17)/16, 0, 1)*(1-gm)
    gr_ = np.median(L_, 1)[:, None]; L2 = np.clip(L_-np.maximum(gr_-20, 0), 0, 255); go = np.clip((A_[..., 2]-A_[..., 0]-24)/20, 0, 1); far = lambda xs: np.clip(sum((np.abs((np.arange(2048)/2048*767+446)-a) < b).astype(np.float32) for a, b in xs), 0, 1)[None]      # 絵の中の鶴の居る所
    fl = (np.maximum(go, (L2 > 70).astype(np.float32)*far(((742, 38), (1060, 26)))) > .5).astype(np.uint8); body = cv2.dilate(cv2.morphologyEx(cv2.morphologyEx(fl, cv2.MORPH_CLOSE, np.ones((7, 7), np.uint8)), cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (13, 13))), np.ones((27, 27), np.uint8)); _, lb, st_, _ = cv2.connectedComponentsWithStats(body); body = cv2.GaussianBlur(((st_[lb, 4] > 7000) & (lb > 0)).astype(np.float32), (0, 0), 3)*far(((654, 34), (742, 42), (822, 32), (918, 36), (1060, 40)))
    crane = np.clip((L2-62)/40, 0, 1)*body; gm = go*np.clip((L_-48)/30, 0, 1)
    W_, H_ = .72, .062; q = np.linspace(0, 1, 40); LN = []; st2 = lambda x0, x1, a, b, k=0, f=1.: np.c_[x0+(x1-x0)*q, H_*(a+(b-a)*(.5-.5*np.cos(q*PI*f+k)))]
    for d_ in (0, .0022): LN += [st2(.150, .270, .06+d_*9, .97), st2(.205, .300, .02, .95-d_*20), st2(.268, .385, .97, .05+d_*12), st2(.352, .452, .04, .96-d_*10), st2(.415, .520, .95, .10+d_*9), st2(.505, .600, .06, .80)]
    LN += [np.c_[.236+.020*q, H_*(.62-.55*q)], np.c_[.300+.018*q, H_*(.75-.5*q)], np.c_[.392+.030*q, H_*(.20+.45*q)], np.c_[.250+.030*q, H_*(.80+.02*np.sin(q*9))], np.c_[.436+.02*q, H_*(.7-.4*q*q)]]
    for h_, R_, rs in (((.560, .034), .052, (.28, .46, .64, .82, 1.)), ((.716, .034), .085, (.25, .42, .58, .75, .92))): LN += fan(h_, [(h_[0]+R_*(1+.18*math.sin(k*2.3))*math.cos(a), h_[1]+R_*.62*math.sin(a)) for k, a in enumerate(np.linspace(0, 2*PI, 12))], rs, .12)
    wm = cv2.resize(lines(256, 1024, [np.c_[l[:, 0]/W_, l[:, 1]/H_] for l in LN], 1.5), (2048, 512))*.8
    X = (np.arange(2048)/2048*(1213-446)+446)[None]; keep = 1-(X < 616)-(X > 1160)*.0; edge = st(0, .05, np.linspace(0, 1, 512))[:, None]*st(1, .95, np.linspace(0, 1, 512))[:, None]; gm, wm, crane = gm*keep*edge*body, wm*keep*edge, crane*keep*edge
    sh = half(np.clip(L_/170, .35, 1.25)); gm, wm, crane = half(gm), half(wm), half(crane); curl = lambda x0, y0, r0, n, sg, a0: np.c_[x0+r0*(1-q)*np.cos(a0+sg*q*n), y0+r0*(1-q)*np.sin(a0+sg*q*n)]      # 口元の金の唐草
    SC = [curl(x0, y0, r0, n, sg, a0) for x0, y0, r0, n, sg, a0 in ((.045, .040, .0105, 9, 1, 3.6), (.040, .021, .0085, 8, -1, 2.6), (.056, .024, .0060, 8, 1, 0.5), (.030, .031, .0060, 7, 1, 5.2), (.058, .044, .0050, 7, -1, 1.2))]+[np.c_[.020+.040*q, .031+.010*np.sin(q*5)], np.c_[.020+.036*q, .031-.012*np.sin(q*4)]]; gm = np.maximum(gm, lines(256, 1024, [np.c_[l[:, 0]/W_, l[:, 1]/H_] for l in SC], 1.7)); base = t_lac(256, 1024, '15161a', '2a2024', .06, .12); t = on(on(base, crane, 'd9d6cc', .25, .4, .35), gm, 'd8a94e', .85, .30, .35); sg = np.maximum(gm, crane)[..., None]; t = (t[0]*(1-sg)+t[0]*sg*(sh[..., None]*1.3-.12).clip(.1, 1.25),)+t[1:]; s.tex('saya', 'saya', on(t, wm, 'cfd4d6', .2, .4, .45)); cv2.imwrite(f'{os.environ["WORK"]}/hat_tex.png', (np.vstack([s.atlas['blade'][0], s.atlas['saya'][0]])[..., ::-1]*255).clip(0, 255))
    s.blade(.0400, .0330, .0074, hi=0, kiss=.105, N=58); s.habaki('iron', .0218, .0088, .036); s.seppa('iron')
    for i, z in enumerate((.070, .185, .305, .428, .548)):      # 背から生えた、節のある脚の棘
        k = 1-.05*i; w = .040-.007*z/.75; X0 = s.curve(z)-w/2+.004; f = lambda x, d: (X0-x*k, 0, z+d*k)
        s.tube([f(-.002, -.012), f(.004, -.004), f(.014, .008), f(.022, .019), f(.0265, .0265)], lambda q: .0066*k*(1.25-1.35*q+.75*q*q)+.0004, 'leg', 9, .62, bend=False); ball(s, f(.0268, .0270), .0050*k, 'leg', 7, (1, .8, 1))
        s.tube([f(.0268, .0270), f(.0320, .040), f(.0365, .056), f(.0385, .076)], lambda q: .0046*k*(1-q)**.75+.0003, 'leg', 8, .70, bend=False)
    # 鍔：蜘蛛。八本の脚が外へ開き、刃の側へ折れる。間に巣が張る
    s.sweep([[(a*math.cos(t), b*math.sin(t), z) for t in (2*PI*i/40 for i in range(40))] for a, b, z in ((.0220, .0165, -.0130), (.0262, .0200, -.0110), (.0275, .0212, -.0060), (.0262, .0200, .0005), (.0225, .0165, .0030))], 'iron')
    legs = []
    for i, a in enumerate((-66, -38, 38, 66, 114, 142, 218, 246)):
        a = math.radians(a); far = 1.0 if abs(math.cos(a)) > .7 else .80; c_, n_ = math.cos(a), math.sin(a); sw = .16*(1 if math.sin(2*a) > 0 else -1)*0
        p = lambda r_, z, d=0.: (r_*math.cos(a+d), r_*math.sin(a+d), z); q0, q1, q2, q3 = p(.022, -.005), p(.050*far, -.013), p(.083*far, .006), p(.100*far, .052); d = np.array
        for u, v, r0, r1 in ((q0, q1, .0052, .0040), (q1, q2, .0046, .0036)): s.tube([tuple(d(u)+(d(v)-d(u))*h) for h in np.linspace(0, 1, 6)], lambda q, r0=r0, r1=r1: (r0+(r1-r0)*q)*(1+.28*(abs(2*q-1)**4)), 'leg', 8, bend=False)
        for v, r_ in ((q1, .0062), (q2, .0054)): ball(s, v, r_, 'leg', 7)
        m1 = d(q2)+(d(q3)-d(q2))*.5+d(p(.010, .0))*1.; s.tube([tuple((1-h)**2*d(q2)+2*h*(1-h)*m1+h*h*d(q3)) for h in np.linspace(0, 1, 9)], lambda q: .0042*(1-q)**.7+.0003, 'leg', 8, bend=False); legs.append((q0, q1, q2, m1))
    for i, j in ((0, 1), (1, 2), (2, 3), (4, 5), (5, 6), (6, 7)):      # 脚のあいだの巣
        P, Q = legs[i], legs[j]; along = lambda L_, h: d(L_[0])+(d(L_[1])-d(L_[0]))*min(1, h*2) if h < .5 else d(L_[1])+(d(L_[2])-d(L_[1]))*(h*2-1); wide = (i, j) in ((1, 2), (5, 6))
        for h in (.30, .48, .66, .84): u, v = along(P, h), along(Q, h); m = (u+v)/2; m = m*(1-.16*h*(1.5 if wide else 1)); m[2] = (u[2]+v[2])/2; s.tube([tuple((1-e)**2*u+2*e*(1-e)*m+e*e*v) for e in np.linspace(0, 1, 5)], .00050, 'thread', 3, bend=False)
        for e in ((.33, .67) if wide else (.5,)): s.tube([tuple((1-e)*along(P, h)*(1-.10*h)+e*along(Q, h)*(1-.10*h)) for h in np.linspace(.05, .92, 5)], .00045, 'thread', 3, bend=False)
    for a, r_, z in ((0, .0082, -.005), (180, .0082, -.005), (30, .0045, .001), (-30, .0045, .001), (150, .0045, .001), (210, .0045, .001), (90, .0068, -.005), (270, .0068, -.005)):
        a = math.radians(a); ball(s, (.0262*math.cos(a), .0200*math.sin(a), z), r_*.80, 'eye', 8, (.75, .75, 1))
    # 柄：紺の菱巻き。柄頭は、白い絹の繭
    HL = .235; s.grip('same', HL, .0170, .0124); s.ito('ito', 13, .0047, lift=1.15, z0=-.030, z1=-HL+.004); s.sweep([s.oval(.0200, .0150, z) for z in (-.036, -.034, -.014, -.012)], 'iron')
    for q in (1, -1): s.tube([(.006*math.cos(t)*0+.0145*math.sin(t*.5-.8), q*.0155, -.025+.0045*math.sin(t)) for t in np.linspace(0, 6.28, 13)], .0010, 'thread', 4)
    # 柄から続けて糸を斜めに巻き重ねた、いびつなこぶ。背の側へ少し張り出し、先は丸く平たい
    PF = ((0, .0182), (.12, .0188), (.28, .0200), (.46, .0212), (.64, .0214), (.80, .0198), (.91, .0156), (.97, .0095), (1, .0020)); co = lambda q: float(np.interp(q, *zip(*PF))); zc = lambda q: -HL+.026-.060*q; bend_ = lambda q: -.0030*math.sin(PI*min(1, q*.9)); lump = lambda q, t: 1+.045*math.sin(2*t+q*5)+.030*math.sin(3*t-q*9)
    at = lambda q, t, up=0.: ((co(q)*lump(q, t)+up)*math.cos(t)+bend_(q), (co(q)*.86*lump(q, t)+up)*math.sin(t), zc(q))
    s.sweep([[at(q, 2*PI*i/20) for i in range(20)] for q in np.linspace(0, 1, 12)], 'thread')
    def wrap(f, w, lift_, M=25):      # 平たい糸の束を、面に沿って巻く
        rr = []
        for t in np.linspace(0, 2*PI, M): c = f(t); rr.append([at(min(.985, max(.0, c+d*w)), t, lift_+h) for d, h in ((-.5, -.0006), (-.34, .0008), (.34, .0008), (.5, -.0006))])
        s.sweep(rr, 'thread', cap=False, closed=False)
    for k in range(4): wrap(lambda t: .03+.055*k+.010*math.sin(t+k), .075, .0002)      # 口元は、柄に沿って締める
    for k in range(15): ph = k*2.4; q0 = (.40, .62, .52, .72, .46)[k % 5]; tl = (.26, .20, .34, .16, .30)[k % 5]; wrap(lambda t: q0+tl*math.cos(t-ph), .085+.03*(k % 3), .0002+.00016*k)
    kz = -HL-.012; s.tube([(.014, .003, kz), (.024, .001, kz-.001), (.031, .001, kz+.002), (.0405, .001, kz+.009)], .0036, 'red', 7)      # 赤い組み紐と、二つの房
    for q, L_, sw in ((1, .118, .030), (-1, .088, .046)):
        P = [(.033, .002*q, kz+.002), (.043, .004*q, kz+.012), (.056, .005*q, kz+.028*sw/.03), (.064+L_*.30, .006*q, kz+.030+L_*.30), (.066+L_*.62, .005*q, kz+.026+L_*.42)]; u = np.linspace(0, 1, 18); Bz = np.array([[math.comb(4, i)*(1-a)**(4-i)*a**i for i in range(5)] for a in u]) @ np.array(P); s.tube(Bz, .0023, 'red', 7, bend=False); e, dr = Bz[-1], Bz[-1]-Bz[-3]; dr /= np.linalg.norm(dr); ball(s, tuple(e), .0046, 'red', 9); s.fur(lambda q_, e=e, dr=dr: (e+dr*.003, dr), 'red', 20, .034, .0028, .16, .0011)
    # 鞘
    pr = lambda t, q: 1.; s.saya('saya', .0262, .0165, .0232, .0140, 36, pr, .735); s.band(.013, .0085, 'iron', 1.10); E = s.E; s.band(.0225, .0016, 'iron', 1.06)
    for z0 in (.083, .131):      # 白い糸の束
        for sg in (1, -1): s.tube([((s.sa(z0)+.0016)*math.cos(t)-.001, (s.sb(z0)+.0016)*math.sin(t), z0+sg*.010*math.cos(t)) for t in np.linspace(0, 2*PI, 33)], .0026, 'silk', 6)
        for k in range(7): z = z0-.0135+.0045*k; s.tube([((s.sa(z)+.0008)*math.cos(t)-.001, (s.sb(z)+.0008)*math.sin(t), z+.0012*math.sin(t+k)) for t in np.linspace(0, 2*PI, 29)], .0027, 'silk', 6)
    bx = -s.sa(.107)-.005; s.tube([(s.curve(z)*0+bx-.002*math.cos((z-.107)*60), 0, z) for z in np.linspace(.076, .139, 12)], .0062, 'silk', 9)      # 背の、結びの芯
    for k in range(9): z = .079+.007*k; s.tube([(bx-.002*math.cos((z-.107)*60)+.0066*math.cos(t), .0066*math.sin(t), z) for t in np.linspace(0, 2*PI, 13)], .0021, 'silk', 5)
    for sg in (1, -1):      # 赤い蝶結び
        zc_ = .107+sg*.034; P = [(bx, .002, zc_), (bx-.016, .004, zc_+sg*.016), (bx-.022, .005, zc_+sg*.040), (bx-.008, .006, zc_+sg*.046), (bx-.001, .004, zc_+sg*.026), (bx+.001, .002, zc_)]; u = np.linspace(0, 1, 20); Bz = np.array([[math.comb(5, i)*(1-a)**(5-i)*a**i for i in range(6)] for a in u]) @ np.array(P); Bz[:, 0] = bx+(Bz[:, 0]-bx)*1.35; Bz[:, 2] = zc_+(Bz[:, 2]-zc_)*1.35; ribbon(s, Bz, .0095, 'red', (.25, 1, 0))
    u = np.linspace(0, 1, 8); ribbon(s, np.c_[bx+.004-.004*np.sin(u*6), .004+.003*u, .143+.050*u], .0085, 'red', (.2, 1, 0))
    for q in (1, -1):
        for sg in (1, -1): s.tube([(bx+.002, q*.007, .107-sg*.018), (-.012, q*(s.sb(.1)+.0035), .107-sg*.006), (.004, q*(s.sb(.1)+.0040), .107+sg*.010)], .0034, 'red', 7, .7)
    s.tube([(.003+.0085*math.cos(t), s.sb(.107)+.004, .107+.013*math.sin(t)) for t in np.linspace(0, 2*PI, 25)], .0030, 'iron', 7)      # 栗形
    # 先の金具と、曲がった鉤爪
    ze = E-.082; n = 48; nt = lambda t: .030*math.exp(-((abs(math.cos(t))-1)/.16)**2)-.008; hole_ = lambda t: .024*math.exp(-(math.cos(t)/.30)**4)
    s.sweep([[(s.sa(ze)*k*math.cos(t)-.001, s.sb(ze)*k*math.sin(t), ze-nt(t)*w+hole_(t)*w+dz) for t in (2*PI*i/n for i in range(n))] for k, dz, w in ((1.00, 0, 1), (1.11, .001, 1), (1.14, .022, .6), (1.12, .048, .2), (1.02, .068, 0), (.70, .082, 0))], 'iron')
    for q in (1, -1): s.tube([(-.001+(.0085+.002*math.cos(2*t))*math.cos(t), q*(s.sb(ze)*1.02), ze+.026+.015*math.sin(t)) for t in np.linspace(0, 2*PI, 29)], .0024, 'iron', 7)
    for x_, l in ((1.0, .030), (-1.05, .020)): s.tube([(x_*s.sa(E)*.95, 0, E-.030), (x_*s.sa(E)*1.12, 0, E-.012), (x_*s.sa(E)*1.05, 0, E-.012+l)], lambda q: .0062*(1-q)**.8+.0004, 'iron', 8, 1.3)
    X_ = s.curve(E); s.tube([(X_, 0, E-.022), (X_-.001, 0, E+.004), (X_-.006, 0, E+.030), (X_-.018, 0, E+.058), (X_-.036, 0, E+.082), (X_-.058, 0, E+.102)], lambda q: .0158*(1-q**1.25)**.85*(1-.12*q)+.0004, 'leg', 12, .70, bend=False)
    return s
#<HAT
#<KAMI
def relief(s, f, box, thr, cell, zc, L, side, up, N=(54, 34)):      # 絵の金具を、そのまま浮き彫りにする（右=切先、下=刃）
    im = cv2.imread(f'{ROOT}/art/raw/{f}.jpg').astype(np.float32); x0, y0, x1, y1 = box; c = im[y0:y1, x0:x1]; m = (thr(c)).astype(np.uint8); m = cv2.morphologyEx(cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8)), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    k, lab, st_, _ = cv2.connectedComponentsWithStats(m); m = (lab == 1+np.argmax(st_[1:, 4])).astype(np.uint8); cn = max(cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0], key=len); m = cv2.drawContours(m*0, [cn], -1, 1, -1)
    if side is None: return c, m
    h, w = m.shape; nx, ny = N; d = cv2.distanceTransform(cv2.copyMakeBorder(m, 1, 1, 1, 1, cv2.BORDER_CONSTANT), cv2.DIST_L2, 5)[1:-1, 1:-1]; lum = cv2.GaussianBlur(c.mean(-1), (0, 0), 1.6); lum = (lum-90)/110; H = np.minimum(d/9, 1)**.55*(.0026+.0016*np.clip(lum, -.4, 1)); id_, V, F, UV = {}, [], [], []
    sc = L/w; g = lambda i, j: (min(w-1, i*(w-1)/nx), min(h-1, j*(h-1)/ny))
    def vt(i, j):
        if (i, j) not in id_: a, b = g(i, j); x, z = (b-h/2)*sc, (a-w/2)*sc; id_[i, j] = len(V); V.append((x, side*(up(x)+float(H[int(b), int(a)])), zc+z))
        return id_[i, j]
    for j in range(ny):
        for i in range(nx):
            a, b = g(i+.5, j+.5)
            if m[int(b), int(a)]: q = [(i, j), (i+1, j), (i+1, j+1), (i, j+1)]; q = q if side > 0 else q[::-1]; F.append(tuple(vt(*e) for e in q)); UV.append([(g(*e)[1]/h, g(*e)[0]/w) for e in q])
    # 縁は面へ落とす
    ed = {}
    for f_ in F:
        for a, b in zip(f_, f_[1:]+f_[:1]): ed[a, b] = 1
    base = {}
    for a, b in [e for e in ed if (e[1], e[0]) not in ed]:
        for q in (a, b):
            if q not in base: p = V[q]; base[q] = len(V); V.append((p[0], side*(up(p[0])-.0012), p[2]))
        F.append((b, a, base[a], base[b])); k0 = lambda q: ((V[q][0]/sc+h/2)/h, ((V[q][2]-zc)/sc+w/2)/w); UV.append([k0(b), k0(a), k0(a), k0(b)])
    s.add(V, F, UV, cell)
def hatsuhi():      # 大獅子の刀。設計図 art/raw/hatsuhi_sword.jpg, hatsuhi_sword_parts.jpg
    s = Sword(.030, .74); s.tex('iron', 0, t_iron(256, 256, '3b3a3a', '4a3a30', .10)); s.tex('gold', 1, flat(256, 256, 'a5813c', .34, 1., .16, .2)); s.tex('cord', 7, t_rope(256, 256, 'd9d2c2'))
    y, x = yx(256, 256); n = noise(256, 256, 40, 6, 4); k = np.abs(np.sin(y/256*PI)); s.tex('ito', 2, (C('841d17')*(.62+.45*n[..., None])*(.55+.55*k[..., None]**.6), n*.8+.5*k, .62+.15*n, np.zeros((256, 256))))      # 赤い革
    g = np.zeros((256, 256), np.float32)
    for j in range(20):
        for i in range(34): cv2.ellipse(g, (int((4+i*8+(j % 2)*4)*16), (6+j*13)*16), (52, 86), 0, 0, 360, 1., -1, cv2.LINE_AA, 4)
    s.tex('same', 4, (mix(np.full((256, 256, 3), C('0c0c0d')), C('3a3a3b')[None, None], cv2.GaussianBlur(g, (0, 0), .8)), g*1.1, .5-.1*g, np.zeros((256, 256))))
    au = lambda c: (c[..., 1] > .66*c[..., 2]) & (c[..., 1]-c[..., 0] > 14) & (c.mean(-1) > 40); BX = (872, 200, 1002, 292); c, m = relief(s, 'hatsuhi_sword_parts', BX, au, None, 0, 0, None, None); c = c[..., ::-1]/255; c = np.where(m[..., None] > 0, c, c[m > 0].mean(0)); c = cv2.resize(cv2.inpaint((c*255).astype(np.uint8), 1-cv2.erode(m, np.ones((3, 3), np.uint8)), 4, cv2.INPAINT_TELEA), (256, 256), interpolation=cv2.INTER_CUBIC).astype(np.float32)/255
    s.tex('lion', 5, (np.clip(c*1.08, 0, 1), c.mean(-1)*1.2, .34-.1*c.mean(-1), np.full((256, 256), .95, np.float32)))
    # 鍔：絵の面を、そのまま写す
    im = cv2.imread(f'{ROOT}/art/raw/hatsuhi_sword_parts.jpg')[95:403, 72:362].astype(np.float32); t = cv2.resize(im, (256, 256), interpolation=cv2.INTER_AREA)[..., ::-1]/255; gd = np.clip(((t[..., 0]-t[..., 2])*255-22)/26, 0, 1); hole = cv2.GaussianBlur((t.max(-1) < 0).astype(np.float32), (0, 0), 1); rr = np.hypot((x-128)/128, (y-128)/128); base = t_iron(256, 256, '3a3836', '4a3426', .22); gd = gd*(rr < .97)
    for q in (1, -1): h_ = (np.hypot((x-128-q*66)/16, (y-138)/30) < 1).astype(np.float32); hole = np.maximum(hole, cv2.GaussianBlur(h_, (0, 0), 1.)); gd = np.maximum(gd*(1-hole), 0)
    tc = mix(base[0], C('b08c48')*(.7+.6*noise(256, 256, 20, 20)[..., None]), gd); tc = mix(tc, C('060606')[None, None], hole); s.tex('face', 3, (np.clip(tc, 0, 1), base[1]*.6+gd*.8-2.2*hole, base[2]*(1-gd)+.32*gd, base[3]*(1-hole)))
    # 刀身：黒みのある地鉄。刃文が、鍔元から切先まで、朝焼けの色に燃える
    Y, X = yx(256, 1024); v = Y/256; q = X/1024; a = q*2*PI*13+1.2*np.sin(q*9)+.5*np.sin(q*21); w = .24+.050*(np.abs(np.sin(a/2))**.8*2-1)*(.75+.25*np.sin(q*17))+.010*np.sin(a*1.7+1); w = w*(1-.35*st(.93, 1, q)); d = v-w; ha = 1/(1+np.exp(d*70)); n = noise(256, 1024, 9, 14, 4); gr = noise(256, 1024, 70, 10, 3); wd = .5+.5*np.sin(n*40)
    c = mix(C('4a4f56')*(.80+.22*wd[..., None]+.14*gr[..., None]), C('2b2e33')*(.9+.18*gr[..., None]), (st(.60, .63, v)*np.ones_like(q))); c = mix(c, C('c9ced2')*(.9+.14*gr[..., None]), ha*.86); c = c+(np.exp(-((v-.615)/.010)**2)*.22)[..., None]
    pulse = .72+.28*np.sin(q*9+2*n); em = mix(np.ones((256, 1024, 3), np.float32)*C('ffc25a'), C('ff4a22')[None, None], st(-.10, .06, d)); e = np.clip(np.exp(-((d+.02)/.085)**2)*.95+np.exp(-((d-.04)/.13)**2)*.42, 0, 1)*pulse; c = mix(c, em, np.clip(e, 0, .96)); s.tex('blade', 'blade', (np.clip(c, 0, 1), -.10*ha, .26+.10*ha, .92-.5*np.clip(e, 0, 1)))
    s.emb = e
    l = t_lac(256, 1024, '9c1f17', '6e130e', .02, .17); s.tex('saya', 'saya', l)
    s.blade(.0345, .0255, .0072, hi=.10, kiss=.062, N=80); s.habaki('gold', .0196, .0090, .034); s.seppa('gold')
    R_ = lambda a: .0462-.0030*math.sin(a)**2; n = 64; P = [(R_(2*PI*i/n)*math.cos(2*PI*i/n), R_(2*PI*i/n)*math.sin(2*PI*i/n)) for i in range(n)]; k = .955; s.plate([(a*k, b*k) for a, b in P], -.0070, -.0022, 'face')
    s.sweep([[(a*e_, b*e_, z) for a, b in P] for e_, z in ((.93, -.0068), (.945, -.0082), (.985, -.0084), (1, -.0070), (1, -.0022), (.985, -.0008), (.945, -.0010), (.93, -.0024))], 'iron', cap=False)
    s.sweep([s.oval(.0215, .0145, z) for z in (-.0085, -.0080, -.0012, -.0004)], 'gold')
    HL = .270; s.grip('same', HL, .0180, .0128); s.ito('ito', 12, .0056, lift=1.35, z0=-.036, z1=-HL+.030); s.sweep([s.oval(a, b, z) for a, b, z in ((.0192, .0140, -.0325), (.0202, .0150, -.0315), (.0202, .0150, -.0095), (.0192, .0140, -.0085))], 'iron')      # 縁
    for sg in (1, -1):      # 縁の唐草
        for x0, z0, r0, d_ in ((.008, -.0165, .0036, 1), (.001, -.0245, .0034, -1), (-.007, -.0165, .0036, 1), (.012, -.0255, .0026, -1), (-.0115, -.0255, .0026, -1)): u = np.linspace(0, 1, 16); f_ = lambda x: sg*(.0150*math.sqrt(max(0, 1-(x/.0202)**2))+.0002); s.tube([(xx, f_(xx), z0+r0*(1-.85*e_)*math.sin(d_*e_*8)) for e_, xx in ((e_, x0+r0*(1-.85*e_)*math.cos(d_*e_*8)) for e_ in u)], .00042, 'gold', 4)
        relief(s, 'hatsuhi_sword_parts', BX, au, 'lion', -.095, .042, sg, lambda x: s.hb(-.095)*math.sqrt(max(.1, 1-(x/s.ha(-.095))**2))+.0046)
        nail(s, 0, sg*(s.hb(-.058)+.0026), -.058, 0, sg, .0034, 'gold')
    # 柄頭：黒鉄。環に、白い髪を結ぶ
    s.sweep([s.oval(.0196*q, .0144*q, z) for q, z in ((.42, -HL-.0140), (.78, -HL-.0125), (.95, -HL-.0070), (1, -HL), (1, -HL+.026), (1.05, -HL+.0268), (1.05, -HL+.0305), (.98, -HL+.0312))], 'iron')
    kz = -HL+.004; s.tube([(.0055*math.cos(t), 0, 0) for t in (0, 1)], .0001, 'iron', 3)
    for sg in (1, -1): s.tube([(.004+.0068*math.cos(t), sg*.0152, kz+.0068*math.sin(t)) for t in np.linspace(0, 2*PI, 21)], .0016, 'gold', 6)
    s.tex('hair', 6, t_hair())
    for sg in (1, -1): s.tube([(.004, 0, kz), (.004, sg*.0155, kz), (.010, sg*.0165, kz-.008), (.002, sg*.010, kz-.020), (-.006, 0, kz-.030)], .0042, 'hair', 8, v=(0, .4))      # 環から出て、一つに結ぶ
    B_ = lambda t: np.array([-.006-.034*t, 0, kz-.030-.040*t]); s.tube([tuple(B_(t)) for t in np.linspace(-.25, .55, 9)], lambda q: .0060+.0050*q, 'hair', 12, v=(0, .3))
    for e_ in (.0, .16): c0 = B_(e_); d_ = np.array([-.65, 0, -.76]); u_ = np.array([.76, 0, -.65]); s.tube([tuple(c0+u_*.0088*math.cos(t)+np.array([0, 1, 0])*.0088*math.sin(t)+d_*.0016*math.sin(t+e_*9)) for t in np.linspace(0, 2*PI, 21)], .0040, 'hair', 7, v=(0, .4))
    s.tail = B_(.5)
    # 鞘
    s.saya('saya', .0232, .0150, .0196, .0122, 36, None, .772); s.band(.0215, .0105, 'iron', 1.07); s.sweep([s.oval(.0232, .0150, z, cx=-.001) for z in (.0108, .0118)], 'iron'); E = s.E; ze = E-.060
    s.sweep([s.oval(s.sa(z)*k-.0, s.sb(z)*k, z, cx=-.001) for k, z in ((1.00, ze), (1.09, ze+.001), (1.10, ze+.006), (1.05, ze+.0075), (1.07, ze+.030), (1.08, E-.008), (1.0, E-.001), (.7, E+.0035), (.2, E+.0045))], 'iron')
    for sg in (1, -1):      # 猪の目の窓（赤い漆がのぞく）
        Q = [(.0115, -.013), (.0078, -.016), (.0030, -.0135), (0, -.0150), (-.0030, -.0135), (-.0078, -.016), (-.0115, -.013), (-.0100, -.007), (-.0045, -.003), (-.0055, .004), (-.0095, .010), (-.0060, .0150), (0, .0130), (.0060, .0150), (.0095, .010), (.0055, .004), (.0045, -.003), (.0100, -.007)]; zc = ze+.033; f_ = lambda x: sg*(s.sb(zc)*1.075*math.sqrt(max(.05, 1-(x/(s.sa(zc)*1.075))**2)))
        V = [(a*.9, f_(a*.9)+sg*.0005, zc+b) for a, b in Q]+[(0, f_(0)+sg*.0005, zc)]; m_ = len(Q); s.add(V, [(i, (i+1) % m_, m_) if sg < 0 else ((i+1) % m_, i, m_) for i in range(m_)], [[(.5, .5), (.52, .5), (.5, .52)]]*m_, 'saya', True, False)
    # 白い組み紐：二つの帯で巻き、結び目と、蝶の輪
    for z0, tl in ((.098, -.10), (.107, -.10), (.134, .10), (.143, .10)): s.tube([((s.sa(z0)+.0018)*math.cos(t)-.001, (s.sb(z0)+.0018)*math.sin(t), z0-tl*.09*math.cos(t)) for t in np.linspace(0, 2*PI, 33)], .0043, 'cord', 7, .55)
    for sg in (1, -1):
        yy = lambda x, z, h=.0035: sg*(s.sb(z)*math.sqrt(max(.03, 1-(x/s.sa(z))**2))+h)
        for u, w_ in (((-.013, .100), (.006, .141)), ((-.013, .141), (.006, .100)), ((-.017, .108), (-.004, .133)), ((-.017, .133), (-.004, .108))): s.tube([(u[0]+(w_[0]-u[0])*t, yy(u[0]+(w_[0]-u[0])*t, u[1]+(w_[1]-u[1])*t, .0040), u[1]+(w_[1]-u[1])*t) for t in np.linspace(0, 1, 9)], .0042, 'cord', 7, .6)
        s.tube([(.004+.0085*math.cos(t), yy(.004+.0085*math.cos(t), .1205, .0035), .1205+.0055*math.sin(t)) for t in np.linspace(0, 2*PI, 21)], .0028, 'saya', 7)      # 栗形
    xb = -s.sa(.12)-.0045
    for k in range(3): s.tube([(xb+.001+.0048*math.cos(t), .0085*math.sin(t), .112+.0085*k) for t in np.linspace(0, 2*PI, 17)], .0036, 'cord', 7)
    for sg in (1, -1):
        P = np.array([(xb, .001, .1205+sg*.004), (xb-.013, .002, .1205+sg*.018), (xb-.026, .004, .1205+sg*.040), (xb-.024, .005, .1205+sg*.066), (xb-.003, .004, .1205+sg*.056), (xb+.001, .001, .1205+sg*.012)], float); u = np.linspace(0, 1, 26); Bz = np.array([[math.comb(5, i)*(1-t)**(5-i)*t**i for i in range(6)] for t in u]) @ P; s.tube([tuple(p) for p in Bz], .0040, 'cord', 7, .55)
    s.tube([(xb+.001, .001, .134), (xb-.002, .006, .150), (xb+.004, .010, .172), (xb+.008, .0125, .192)], lambda q: .0040+.0016*max(0, q-.85)/.15, 'cord', 7, .6)
    return s
def t_hair():      # 白い髪。横=根元から先（先は朱に染まる）
    y, x = yx(256, 256); n = noise(256, 256, 90, 3, 3); m = noise(256, 256, 26, 2, 3); c = mix(C('c4bcae')[None, None]*np.ones((256, 256, 1), np.float32), C('fffdf9')[None, None], st(.15, .70, .6*n+.4*m)); return mix(c, C('d9604e')*(.7+.5*n[..., None]), st(.70, .98, x/256+.10*(m-.5))), n, np.full((256, 256), .62), np.zeros((256, 256))
def mane(s, tip=1., N=300, sd=5):      # 絵だけに使う、長い髪（ゲームでは client/Kami が動かす）
    r = np.random.default_rng(sd); o = s.tail; G = np.array([o, o+(-.075, 0, -.040), (-.27, 0, -.40), (-.43, 0, -.22), (-.345, 0, .02), (-.400, 0, .20), (-.350, 0, .44)]); s.to = 'Hair'; s.parts['Hair'] = []; Bz = lambda P, u: np.array([[math.comb(len(P)-1, i)*(1-t)**(len(P)-1-i)*t**i for i in range(len(P))] for t in u]) @ P
    for i in range(N):      # 太い束を芯に、細い毛を外へ
        big = i < N*.45; stray = i > N*.90; a = r.uniform(0, 2*PI); k = r.random()**.5*(.80 if big else 1.); L_ = r.uniform(.80, 1.) if big else r.uniform(.45, 1.); u = np.linspace(0, L_, 34); P = Bz(G, u); sp = .009+.050*np.sin(PI*np.clip(u/1.04, 0, 1))**.8; T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; nn = np.stack([T[:, 2], T[:, 1]*0, -T[:, 0]], 1); ph = a+r.uniform(-.7, .7)
        off = k*math.cos(a)*sp+.020*u*np.sin(u*11+ph*.6)+(.030 if stray else .012)*(u/L_)**3*r.normal(); P = P+nn*off[:, None]+np.array([0, 1, 0])*(k*math.sin(a)*sp*.55+.010*u*np.cos(u*13+ph))[:, None]; w = r.uniform(.0050, .0092) if big else .0010 if stray else r.uniform(.0018, .0036)
        s.tube([tuple(p) for p in P], lambda q: w*min(1, .42+q*2.2)*(1-q**2.4)**.9+.0002, 'hair', 6 if big else 4, .7, bend=False)
#KAMI>
#<ICE
def shard(s, p, d, ln, r, cell='ice', N=(0, 1, 0), sq=.62, n=5, rot=0.):      # 氷の棘。根元は細く、三割で太り、先は針
    p, d, N = (np.array(q, float) for q in (p, d, N)); d /= np.linalg.norm(d); a = np.cross(N, d); a /= np.linalg.norm(a); b = np.cross(d, a)
    s.sweep([[tuple(p+d*ln*q+(a*math.cos(2*PI*i/n+rot)+b*math.sin(2*PI*i/n+rot)*sq)*r*k) for i in range(n)] for q, k in ((0, .60), (.10, .92), (.30, 1), (.62, .56), (1, .02))], cell, bend=False, smooth=False)
def petal(s, a, R0, R1, w, z0, rise, curl, cell='petal', ov=1., m=11, th=.0011):      # 椿の一枚。a: 向き、R0→R1: 根元と先、rise: 先の高さ、curl: 先の反り
    c_, n_ = math.cos(a), math.sin(a); rr = []; K = 7
    for j in range(m):
        q = j/(m-1); r = R0+(R1-R0)*q; ww = w*(math.sin(PI*(.16+.70*q))**.75)*(1-.0*q) if q < .72 else w*(math.sin(PI*(.16+.70*.72))**.75)*max(.03, 1-((q-.72)/.28)**1.35); z = z0+rise*q**1.5-curl*max(0, q-.55)**2*5
        f = []
        for sg in (1, -1):
            for i in range(K):
                u = (-1+2*i/(K-1))*sg*-1; cup = (.30*abs(u)**2-.10*math.exp(-(u/.12)**2))*ww*(1-.55*q); t = th*(1-abs(u)**4)*(1-.6*q)*sg; f.append(((r-.10*ww*u*u)*c_-u*ww*n_, ((r-.10*ww*u*u)*n_+u*ww*c_)*ov, z+cup+t))
        rr.append(f)
    s.sweep(rr, cell, bend=False)
def hyoka():      # 骨女の刀。設計図 art/raw/hyoka_sword.jpg
    L = .80; s = Sword(.024, L); y, x = yx(256, 256); n = noise(256, 256, 8, 8)
    s.tex('wood', 0, (lambda t: (t[0]*.96+C('4a1f1c')*.10, t[1]*.6, t[2]*.55, t[3]))(t_wood(256, 256, '6a3630', '321615'))); s.tex('gold', 1, flat(256, 256, 'b98f45', .30, 1., .18, .25)); s.tex('string', 2, flat(256, 256, 'e6dcc0', .35, .1, .10))
    sp = np.sin((y/256*1.0+x/256*13)*2*PI); s.tex('cord', 3, (mix(C('a5281c')*(.62+.5*n[..., None]), C('c99a4a')[None, None], st(.55, .8, sp)), .5+.5*sp, np.full((256, 256), .75), np.zeros((256, 256))))
    # 花びら：根元は深い紅、先と縁は霜。横=根元から先
    v, u = x/256, np.abs(y/128-1); f1, f2 = noise(256, 256, 34, 10, 4), noise(256, 256, 90, 90, 2); vein = .5+.5*np.cos((y/128-1)*26*(1.1-.35*v)); fr = np.clip(st(.68, 1.0, v+.30*(f1-.5)+.12*u*u)+st(.88, 1.04, u+.18*(f1-.5))*st(.3, .7, v)*.7, 0, 1); sg = (f2 > .78)*st(.4, .8, v)*.35
    red = C('c42a22')*(.66+.50*st(0, .7, v)[..., None])*(.86+.16*vein[..., None])*(.9+.2*n[..., None]); ice = mix(C('b9d6e6')[None, None], C('f3fafd')[None, None], np.clip(f1*1.1, 0, 1)); s.tex('petal', 4, (mix(red, ice, np.maximum(fr, sg)), .35*vein+.5*fr*f2, .42-.18*fr, np.zeros((256, 256))))
    k = noise(256, 256, 5, 3, 4); s.tex('ice', 5, (mix(mix(C('5fa9c8')[None, None], C('d9f1fa')[None, None], np.clip(.15+.75*v+.5*(k-.5), 0, 1)), C('ffffff')[None, None], np.clip((np.abs(np.sin(k*24))-.90)*7, 0, 1)*.8), k*.6, .10+.10*k, np.full((256, 256), .08)))
    s.tex('tuft', 7, t_fur(256, 256, 'c23a26', '6e1a12')); s.tex('ivory', 6, (lambda t: (np.clip(t[0]*1.0, 0, 1), t[1]*.5, t[2]*.8, t[3]))(t_bone(256, 256, 'e6d9b8', 'a58c5e')))
    # 刀身：絵の氷と刃文を、そのまま写す
    B = unroll('hyoka_sword', ((509, 226), (600, 231.5), (700, 234.5), (800, 234.5), (880, 230.5), (960, 225), (1040, 216), (1120, 205), (1180, 194), (1240, 178), (1287, 163)), ((509, 276), (600, 281), (700, 284), (800, 284), (900, 279.5), (1000, 269), (1100, 250), (1160, 234), (1210, 214), (1250, 194), (1287, 164)), 510, 1285, False)[..., ::-1]/255
    c = cv2.resize(B, (1024, 256), interpolation=cv2.INTER_AREA); Y = np.arange(256)[:, None]/256; c[:6] = c[6:7]; c[-10:] = c[-11:-10]; c = np.clip(c*1.16+.03, 0, 1); l = c.mean(-1); c = mix(c, C('bfe6f4')[None, None], .16*np.ones((256, 1024))); s.tex('blade', 'blade', (np.clip(c, 0, 1), (l-cv2.GaussianBlur(l, (0, 0), 7))*.7, .14+.10*(1-l), np.full((256, 1024), .22, np.float32)))
    # 鞘：朱漆に金の椿、雪の結晶、先は氷
    A_ = unroll('hyoka_sword', ((490, 541), (600, 543), (700, 545), (800, 546), (900, 543), (950, 536), (1040, 527), (1100, 522), (1166, 513)), ((490, 597), (600, 601), (700, 602), (800, 600), (900, 594), (1000, 584), (1060, 574), (1120, 563), (1166, 555)), 492, 1164, True)[..., ::-1]/255; c = cv2.resize(A_, (1024, 256), interpolation=cv2.INTER_AREA); hs = cv2.cvtColor(c.astype(np.float32), cv2.COLOR_RGB2HSV); Q = np.arange(1024)[None]/1024
    au = np.clip((hs[..., 0]-18)/9, 0, 1)*np.clip((62-hs[..., 0])/8, 0, 1)*np.clip((hs[..., 1]-.30)/.15, 0, 1)*st(.62, .55, Q); wh = np.clip((.62-hs[..., 1])/.22, 0, 1)*np.clip((c.mean(-1)-.30)/.2, 0, 1)*st(.40, .46, Q); l = c.mean(-1); c = c*(1+.10*(1-wh[..., None])); s.icy = st(.56, .72, Q)*np.ones((256, 1)); s.tex('saya', 'saya', (np.clip(c, 0, 1), .30*au+(l-cv2.GaussianBlur(l, (0, 0), 6))*1.6*s.icy, .20+.12*au-.06*s.icy, .85*au))
    s.blade(.0460, .0385, .0082, hi=0, kiss=.125, N=64); s.sweep([s.oval(a, b, z) for a, b, z in ((.0225, .0088, .012), (.0238, .0098, .013), (.0238, .0098, .0445), (.0244, .0104, .046), (.0244, .0104, .049), (.0232, .0092, .050))], 'gold')
    # 棟に咲く、氷の羽。根元と、切先寄りの二か所
    bk = lambda z: s.curve(z)-(.046-.0075*z/L)/2+.0035; g = np.random.default_rng(12)
    for z, ln, r, an in ((.055, .026, .0036, 40), (.070, .040, .0044, 33), (.088, .030, .0036, 45), (.100, .052, .0050, 31), (.122, .034, .0036, 26), (.140, .030, .0030, 17),
                         (.425, .030, .0032, 20), (.446, .058, .0050, 29), (.470, .034, .0038, 40), (.492, .070, .0060, 36), (.515, .046, .0048, 48), (.532, .098, .0074, 38), (.556, .052, .0054, 50), (.574, .112, .0084, 40), (.600, .060, .0058, 28), (.622, .066, .0054, 22), (.648, .040, .0040, 15)):
        for k in range(3): a = math.radians(an+(0, 11, -9)[k]); q = (1, .56, .44)[k]; e = (0, .0024, -.0024)[k]; shard(s, (bk(z)+.004, e, z+(0, .006, -.007)[k]), (-math.sin(a), e*60, math.cos(a)), ln*q, r*(1, .72, .66)[k], rot=g.uniform(0, 1))
    for z0, z1, m in ((.055, .185, 9), (.42, .69, 17)):      # 刃の面へ伏せる、細い羽枝
        for i in range(m):
            z = z0+(z1-z0)*(i+.5)/m; sg = 1 if i % 2 else -1; h = .0046-.0011*z/L; x0 = bk(z)+.006+.002*(i % 3); a = math.radians(g.uniform(14, 34)); shard(s, (x0, sg*h, z), (math.sin(a)*(1 if i % 3 else -.6), 0, math.cos(a)), g.uniform(.022, .040), .0024, N=(0, sg, 0), sq=.42)
    # 鍔：霜の降りた椿。三重の花びらが、刃の側へ開く
    for m, R0, R1, w, z0, rise, curl, ph in ((8, .012, .0760, .0235, -.0110, .010, .012, .20), (7, .012, .0620, .0205, -.0040, .021, .010, .52), (5, .012, .0445, .0165, .0020, .029, .004, .10)):
        for i in range(m): petal(s, 2*PI*i/m+ph, R0, R1*(1+.05*math.sin(i*2.7)), w, z0+.0016*(i % 2), rise, curl, ov=.94)
    s.sweep([s.oval(a, b, z) for a, b, z in ((.016, .012, -.013), (.024, .019, -.012), (.024, .019, -.007), (.016, .012, -.004))], 'gold')
    for i in range(22): a = 2*PI*i/22; e = 1+.10*(i % 2); s.tube([(.0225*math.cos(a), .0110*math.sin(a), .004), (.0262*math.cos(a)*e, .0148*math.sin(a)*e, .018), (.0290*math.cos(a)*e, .0180*math.sin(a)*e, .030-.003*(i % 2))], .00115, 'gold', 5, bend=False); ball(s, (.0292*math.cos(a)*e, .0182*math.sin(a)*e, .0312-.003*(i % 2)), .0023, 'gold', 7)
    for sx, an, ln in ((-1, 22, .098), (-1, 47, .100), (1, 22, .094), (1, 46, .098)):      # 簪：二股の足と、丸い頭
        a = math.radians(an); d = np.array([sx*math.cos(a), .10 if an < 30 else -.10, -math.sin(a)]); d /= np.linalg.norm(d); o = np.array([sx*.012, 0, -.008]); e = np.cross(d, (0, 1, 0)); at = lambda q, k=0.: tuple(o+d*ln*q+e*k)
        for sg in (1, -1): s.tube([at(.20, .0030*sg), at(.45, .0036*sg), at(.66, .0034*sg), at(.72, .0012*sg)], .0016, 'gold', 6, bend=False)
        s.tube([at(.70), at(.76), at(.84), at(.90)], lambda q: .0032-.0012*math.sin(PI*q), 'gold', 8, bend=False); s.tube([at(.88), at(.92), at(.965), at(1.0), at(1.02)], lambda q: .0022+.0032*math.sin(PI*min(1, q*.95+.05)), 'gold', 9, bend=False)
    # 柄：三味線の棹。鍔元が太く、糸倉へ細くなる
    s.HL = HL = .325; zk = ((-.012, .0190, .0140), (-.10, .0176, .0132), (-.185, .0160, .0124), (-.205, .0168, .0126), (-.216, .0212, .0130), (-.228, .0216, .0130), (-.240, .0196, .0126)); f_ = lambda i: (lambda z: float(np.interp(-z, [-q[0] for q in zk], [q[i] for q in zk]))); s.ha, s.hb = f_(1), f_(2)
    box_ = lambda hx, hy, z, cx=0., p=3.2: [(cx+hx*np.sign(math.cos(t))*abs(math.cos(t))**(2/p), hy*np.sign(math.sin(t))*abs(math.sin(t))**(2/p), z) for t in (2*PI*i/24 for i in range(24))]
    s.sweep([box_(s.ha(z), s.hb(z), z, p=2.6) for z in np.r_[np.linspace(-.2280, -.2050, 5), np.linspace(-.19, -.012, 12)]], 'wood')
    s.sweep([box_(s.ha(-.02)+a, s.hb(-.02)+a, z, p=2.6) for a, z in ((.0002, -.0345), (.0018, -.0335), (.0012, -.0310), (.0012, -.0170), (.0020, -.0150), (.0020, -.0125))], 'gold')
    for sg in (1, -1): s.sweep([box_(hx, .0125, z, cx=sg*cx) for hx, cx, z in ((.0064, .0120, -.293), (.0058, .0126, -.280), (.0056, .0138, -.255), (.0062, .0148, -.226))], 'wood')      # 糸倉の、二本の枠
    def head(q): z = -.288-.044*q; return .0186+.0135*q**1.7, .0127-.0010*q, z
    s.sweep([[(a, b, z-.0085*q*(1-(a/hx)**2)) for a, b, z in box_(hx, hy, z, p=4)] for q in np.linspace(1, 0, 9) for hx, hy, z in (head(q),)], 'wood')      # 海老尾
    s.sweep([box_(.0156, .0136, z, p=5) for z in (-.2330, -.2325, -.2295, -.2290)], 'gold')      # 糸を受ける金
    for sg in (1, -1):
        for k in (-1, 0, 1): s.tube([(k*.0072, sg*(s.hb(-.03)*.965+.0014), -.030), (k*.0066, sg*(s.hb(-.12)*.96+.0013), -.12), (k*.0056, sg*(s.hb(-.21)*.97+.0013), -.21), (k*.0050, sg*.0146, -.2312), (k*.0045, sg*.0040, -.2460-.0135*(k+1))], .00062, 'string', 5)
    for sx, z, y0 in ((-1, -.250, .001), (-1, -.274, -.001), (1, -.256, -.001), (1, -.280, .001)):      # 糸巻き
        s.tube([(-sx*.014, y0, z), (sx*.024, y0, z-.001*sx)], .0030, 'gold', 8); s.sweep([[(sx*(.022+.046*q), y0+r*math.sin(2*PI*i/6+.26), z-.004*q*0-.006*q+r*math.cos(2*PI*i/6+.26)) for i in range(6)] for q, r in ((0, .0034), (.10, .0036), (.22, .0040), (.90, .0072), (.97, .0070), (1, .0056))], 'gold', smooth=False)
    s.tube([(.0125, .0135*math.cos(t), -.2865+.0085*math.sin(t)*0+.0*t) if 0 else (.0125+.0085*math.cos(t), .0142*math.sin(t), -.2870) for t in np.linspace(0, 2*PI, 21)], .0024, 'cord', 7)
    for q, ln, y1 in ((1, .096, .010), (-1, .070, -.008)):      # 紅と金の組み紐、二つの房
        P = np.array([(.019, y1*.4, -.287), (.036, y1, -.300), (.036+ln*.45, y1*1.2, -.300), (.040+ln*.75, y1, -.288+.010*q), (.040+ln, y1, -.282+.018*q)]); u = np.linspace(0, 1, 16); Bz = np.array([[math.comb(4, i)*(1-a)**(4-i)*a**i for i in range(5)] for a in u]) @ P; s.tube(Bz, .0023, 'cord', 7, bend=False); e, dr = Bz[-1], Bz[-1]-Bz[-2]; dr /= np.linalg.norm(dr); ball(s, tuple(e), .0044, 'gold', 9); s.fur(lambda q_, e=e, dr=dr: (e+dr*.003, dr), 'tuft', 34, .030, .0026, .15, .0011) if 'tuft' in s.cells else None
    # 鞘
    E_ = .815; nz = np.random.default_rng(5).uniform(0, 6.28, 6); ic = lambda q: float(st(.60, .74, q)); pr = lambda t, q: 1+ic(q)*(.075*math.sin(3*t+nz[0]+q*21)+.05*math.sin(5*t-q*37+nz[1])+.05*math.sin(q*63+2*t+nz[2])+.05)
    s.saya('saya', .0290, .0175, .0268, .0162, 32, pr, E_, 64); s.sweep([s.oval(.0290*k, .0175*k, z, cx=-.001) for k, z in ((1.0, .0105), (1.13, .0110), (1.13, .0165), (1.06, .0175), (1.06, .0400), (1.13, .0415), (1.13, .0465), (1.0, .0475))], 'gold')
    g = np.random.default_rng(8)
    for i in range(26): t = g.uniform(0, 2*PI); z = g.uniform(.50, .74); shard(s, (s.curve(z)-.001+s.sa(z)*.97*math.cos(t), s.sb(z)*.97*math.sin(t), z), (math.cos(t)*.20, math.sin(t)*.20, 1), g.uniform(.018, .042), g.uniform(.0022, .0042), sq=.5)
    # 先：金の口金と、象牙の撥
    ze = E_-.034; X_ = s.curve(ze); sl = (s.curve(ze+.01)-s.curve(ze-.01))/.02; fx = lambda x_, y_, z: (X_-.001+x_+sl*(z-ze), y_, z)
    def fan_(q, hx, hy): return [(a, b, ze+.012+.105*q+.016*q*q*(1-(a/hx)**2)) for a, b, _ in box_(hx, hy, 0, p=5)]
    s.sweep([[fx(*p) for p in fan_(q, .0245+.0325*q**1.9, .0135*(1-q)**.8+.0022)] for q in np.linspace(0, 1, 14)], 'ivory', bend=False)
    s.sweep([[fx(a, b, ze+dz) for a, b, _ in s.oval(s.sa(ze)*k, s.sb(ze)*k, 0)] for k, dz in ((1.0, -.006), (1.12, -.005), (1.15, .000), (1.09, .002), (1.09, .016), (1.15, .018), (1.13, .023), (.95, .024))], 'gold', bend=False)
    Q = [(.0275, 0), (.0275, .014), (.0215, .020), (.0245, .033), (.0165, .028), (.0105, .030), (.0060, .046), (0, .056)]; Q = Q+[(-a, b) for a, b in Q[-2::-1]]; W_ = [(.0275, 0), (.0215, -.008), (.0135, -.007), (.0085, -.017), (0, -.034)]; W_ = W_+[(-a, b) for a, b in W_[-2::-1]]
    for sg in (1, -1):      # 猪の目の唐草の飾り板。撥の側と、鞘の側へ
        for P, dz, hh in ((Q, .010, lambda x_, z: .0135*(1-max(0, z-.012)/.105)**.8+.0032), (W_, -.002, lambda x_, z: s.sb(ze)*1.13*math.sqrt(max(.10, 1-(x_/(s.sa(ze)*1.16))**2))+.0008)):
            m = len(P); cz = sum(b for _, b in P)/m; V = []; F = []; UV = []
            for k, up in ((1, -.003), (1, .0006), (.86, .0018), (.45, .0022)):
                V += [fx(a*k, sg*(hh(a*k, dz+cz+(b-cz)*k)+up), ze+dz+cz+(b-cz)*k) for a, b in P]
            V.append(fx(0, sg*(hh(0, dz+cz)+.0022), ze+dz+cz)); N_ = len(V)-1
            for r in range(3):
                for i in range(m): j = (i+1) % m; q = (r*m+i, r*m+j, (r+1)*m+j, (r+1)*m+i); F.append(q if sg > 0 else q[::-1]); UV.append([(.2*r, i/m), (.2*r, j/m), (.2*r+.2, j/m), (.2*r+.2, i/m)])
            for i in range(m): j = (i+1) % m; q = (3*m+i, 3*m+j, N_); F.append(q if sg > 0 else q[::-1]); UV.append([(.6, i/m), (.6, j/m), (.8, .5)])
            s.add(V, F, UV, 'gold', False)
            s.tube([fx(a*.72, sg*(hh(a*.72, dz+cz+(b-cz)*.72)+.0024), ze+dz+cz+(b-cz)*.72) for a, b in P+P[:1]], .0007, 'gold', 4, bend=False)
    return s
#ICE>
#WADACHI<
def bar(s, p, q, w, t, cell, N=(0, 0, 1), k=1., m=2, jag=None):      # 角のある棒。w: 幅、t: 厚み、N: 厚みの向き、k: 先の細り
    p, q, N = (np.array(v, float) for v in (p, q, N)); d = q-p; d /= np.linalg.norm(d); c = np.cross(N, d); rr = []
    for j in range(m):
        e = j/(m-1); g = 1+(k-1)*e; o = p+(q-p)*e; sh = jag(e) if jag else np.zeros(8)
        rr.append([tuple(o+c*w/2*g*a*(1+sh[i])+N*t/2*g*b*(1+sh[i])+d*sh[i]*w*.8*(e > .9)) for i, (a, b) in enumerate(((1, .6), (.7, 1), (-.7, 1), (-1, .6), (-1, -.6), (-.7, -1), (.7, -1), (1, -.6)))])
    return s.sweep(rr, cell, bend=False, smooth=False)
def arcbar(s, a0, a1, r0, r1, z0, z1, cell, n=20, jag=0., seed=0, ends=(0, 0), e=.0010, prof=None, v=(0, 1)):      # 弧の角材。角度はラジアン。jag: 端の欠け
    g = np.random.default_rng(seed); rr = []
    for j in range(n):
        q = j/(n-1); a = a0+(a1-a0)*q; k = max(ends[0]*st(.35, 0, q), ends[1]*st(.65, 1, q)); u = prof(q) if prof else 1.; ri = r1-(r1-r0)*u; sec = ((r1-e, z1), (ri+e, z1), (ri, z1-e), (ri, z0+e), (ri+e, z0), (r1-e, z0), (r1, z0+e), (r1, z1-e)); o = []
        for i, (r, z) in enumerate(sec): f = jag*k*g.uniform(-1, .15); aa = a+f*(.075 if j in (0, n-1) else .012)*(-1 if ends[0] and q < .5 else 1); o.append((-(r+(f*.0035 if r > (r0+r1)/2 else -f*.0035))*math.sin(aa), (r+(f*.0035 if r > (r0+r1)/2 else -f*.0035))*math.cos(aa), z+f*.0012))
        rr.append(o)
    return s.sweep(rr, cell, bend=False, v=v)
def t_same(c='e2dcc8', d='8f866c'):
    y, x = yx(256, 256); g = np.zeros((256, 256), np.float32); r = np.random.default_rng(3)
    for j in range(20):
        for i in range(34): cv2.ellipse(g, (int((4+i*8+(j % 2)*4+r.uniform(-1, 1))*16), int((6+j*13+r.uniform(-1.5, 1.5))*16)), (int(r.uniform(44, 60)), int(r.uniform(74, 96))), 0, 0, 360, float(r.uniform(.75, 1)), -1, cv2.LINE_AA, 4)
    g = cv2.GaussianBlur(g, (0, 0), .8); return mix(np.full((256, 256, 3), C(d)), C(c)[None, None], g), g*1.1, .55-.1*g, np.zeros((256, 256))
def t_ito(c, k=.55): y, x = yx(256, 256); n = noise(256, 256, 60, 5, 4); w = .5+.5*np.sin(x/256*2*PI*46+np.sin(y/256*2*PI*3)); e = np.abs(np.sin(y/256*PI*3)); return C(c)*(.60+.45*n[..., None])*(k+.45*w[..., None])*(.72+.28*e[..., None]**.5), n*.5+.4*w+.4*e, .72+.12*n, np.zeros((256, 256))      # 絹の平紐
def window(s, Q, zc, hx, hy, cell, lift=.0005, x0=0., N=1):      # 金物に開いた窓（中の色がのぞく）
    for sg in (1, -1):
        f = lambda x: sg*(hy*math.sqrt(max(.05, 1-(x/hx)**2))+lift); m = len(Q); V = [(x0+a, f(a), zc+b) for a, b in Q]+[(x0, f(0), zc)]; s.add(V, [((i+1) % m, i, m) if sg > 0 else (i, (i+1) % m, m) for i in range(m)], [[(.5+a*9, .5+b*9) for a, b in (Q[i], Q[(i+1) % m], (0, 0))] for i in range(m)], cell, True, False)
        P = Q+Q[:1]; s.tube([(x0+a, f(a)+sg*.0002, zc+b) for a, b in P], .0007, 'gold' if 'gold' in s.cells else 'iron', 4)
TREFOIL = [(.0105*(.62+.38*math.cos(3*t))*math.cos(t)*1.25, .0125*(.62+.38*math.cos(3*t))*math.sin(t)) for t in np.linspace(0, 2*PI, 30, endpoint=False)]
def bow(s, cell, z=(.098, .112, .148, .162), w=.0062, mid=.130):      # 平たい紐：四巻きと、前の交わり、背の蝶結び
    fl = lambda P, r=w, f=.34, m=9: s.tube([tuple(p) for p in P], r, cell, m, f)
    for z0 in z: s.sweep([[((s.sa(z0)+d)*math.cos(t)-.001, (s.sb(z0)+d)*math.sin(t), z0+dz) for d, dz in ((.0002, -w), (.0020, -w*.8), (.0026, 0), (.0020, w*.8), (.0002, w))] for t in np.linspace(0, 2*PI, 33)], cell, cap=False, closed=False)
    for sg in (1, -1):
        yy = lambda x, zz, h: sg*(s.sb(zz)*math.sqrt(max(.03, 1-(x/s.sa(zz))**2))+h)
        for (x0, z0), (x1, z1), h in (((-.018, z[1]), (.004, z[2]), .0034), ((-.018, z[2]), (.004, z[1]), .0046), ((-.018, z[0]), (-.010, z[3]), .0030)): P = [(x0+(x1-x0)*t, yy(x0+(x1-x0)*t, z0+(z1-z0)*t, h), z0+(z1-z0)*t) for t in np.linspace(0, 1, 9)]; V = [[(a+dx, b+sg*dy, c+dz) for dx, dy, dz in ((-.0030, -.0010, -w*.7), (0, .0008, 0), (.0030, -.0010, w*.7))] for a, b, c in P]; s.sweep(V if sg > 0 else [v[::-1] for v in V], cell, cap=False, closed=False)
        s.sweep([[(.006+.0068*math.cos(t)*k, yy(.006+.0068*math.cos(t)*k, mid, h), mid+.0115*math.sin(t)*k) for t in (2*PI*i/16 for i in range(16))][::-sg] for k, h in ((1.05, .0), (1.05, .0042), (.62, .0060), (.1, .0062))], 'saya')      # 栗形
    xb = -s.sa(mid)-.0030; B5 = lambda P, n=26: np.array([[math.comb(len(P)-1, i)*(1-t)**(len(P)-1-i)*t**i for i in range(len(P))] for t in np.linspace(0, 1, n)]) @ np.array(P, float)
    rib = lambda P, ww, cell=cell: s.sweep([[(p[0]+n[0]*(h*.5+b*.86), p[1]+b*.5-h*.86, p[2]+n[1]*(h*.5+b*.86)) for b, h in ((-ww, 0), (0, .0011), (ww, 0), (0, -.0011))] for p, n in zip(P, [(lambda d: (-d[2], d[0]))(v/ (np.linalg.norm(v)+1e-9)) for v in np.gradient(P, axis=0)])], cell)
    for k in (-1, 0, 1): s.tube([(xb+.0005+.0042*math.cos(t), .0090*math.sin(t), mid+k*.0075) for t in np.linspace(0, 2*PI, 17)], .0040, cell, 7)
    for sg in (1, -1):
        rib(B5([(xb, .001, mid+sg*.006), (xb-.016, .002, mid+sg*.018), (xb-.034, .004, mid+sg*.044), (xb-.030, .005, mid+sg*.086), (xb-.002, .004, mid+sg*.074), (xb+.001, .001, mid+sg*.014)]), .0062)
        T_ = B5([(xb, .003, mid+sg*.008), (xb-.007, .011, mid+sg*.030), (xb+.004, .013, mid+sg*.056), (xb+.006, .0145, mid+sg*.078)], 14); rib(T_, .0056); rib(np.array([T_[-1], T_[-1]+(.002, .0004, sg*.008)]), .0076)
def wadachi():      # 朧車の刀。設計図 art/raw/wadachi_sword.jpg, wadachi_sword_parts.jpg
    L = .78; s = Sword(.030, L); y, x = yx(256, 256); n = noise(256, 256, 8, 8)
    s.tex('gold', 0, flat(256, 256, 'a07c3a', .36, 1., .24, .35)); s.tex('ito', 1, t_ito('74407a')); s.tex('same', 2, t_same())
    g = noise(256, 256, 60, 4, 4); s.tex('lac', 3, (C('1b1a1a')*(.7+.7*g[..., None])+C('5a4030')*np.clip((noise(256, 256, 40, 7, 4)-.70)*4, 0, 1)[..., None], g*.35, .30+.16*g, np.zeros((256, 256)))); s.tex('spoke', 4, t_wood(256, 256, '7d4d38', '3a2119'))
    # 焼け残り：炭の割れ目が、奥で赤く燃える。横=先へ行くほど燃える
    a, b = noise(256, 256, 5, 4, 4), noise(256, 256, 22, 22, 3); cr = np.clip(1-np.abs(np.sin(a*13))*2.0, 0, 1); up = st(.18, .98, x/256); hot = np.clip(cr*(.25+1.1*up)+st(.62, 1.02, up+.30*(b-.5))*1.05, 0, 1); em = mix(C('dd3208')[None, None]*np.ones((256, 256, 1), np.float32), C('ffc65a')[None, None], np.clip(hot*1.5-.55, 0, 1)); s.tex('ember', 5, (mix(C('1c1614')*(.6+.9*b[..., None]), em, np.clip(hot*1.3, 0, 1)), -cr*1.2+b*.6, .85-.3*hot, np.zeros((256, 256))))
    s.tex('cord', 6, t_ito('7d4a80', .62)); s.tex('plate', 7, flat(256, 256, 'b08c45', .33, 1., .30, .5))
    B = unroll('wadachi_sword', ((436, 292), (500, 295), (600, 298), (700, 299), (800, 297.5), (900, 292.5), (1000, 284), (1100, 273.5), (1200, 260), (1290, 245)), ((436, 330), (500, 333), (600, 336.5), (700, 337.5), (800, 335.5), (900, 330), (1000, 320.5), (1100, 308), (1200, 291.5), (1240, 282), (1270, 266), (1290, 246)), 438, 1288, False)[..., ::-1]/255
    c = cv2.resize(B, (1024, 256), interpolation=cv2.INTER_AREA); c[:6] = c[6:7]; c[-10:] = c[-11:-10]; l = c.mean(-1); c = np.clip(c*1.14+.02, 0, 1); gr = noise(256, 1024, 70, 10, 3); c = c*(.94+.12*gr[..., None]); s.tex('blade', 'blade', (np.clip(c, 0, 1), (l-cv2.GaussianBlur(l, (0, 0), 7))*.6, .18+.14*(1-l), np.full((256, 1024), .72, np.float32)))
    # 鞘：黒漆に、一筋の金の霞
    m = np.zeros((1024, 4096), np.float32)
    for P, w0 in (([(330, 134), (400, 131), (450, 126), (492, 99), (540, 80), (590, 92), (640, 138), (686, 164), (716, 146), (708, 104), (722, 66), (760, 77), (805, 108), (850, 126), (925, 114), (985, 118)], 5.0), ([(452, 125), (484, 112), (504, 122), (498, 140), (478, 143)], 3.0), ([(640, 138), (700, 172), (738, 150), (728, 104), (722, 68)], 3.4), ([(800, 104), (842, 108), (890, 92)], 2.4)):
        P = np.array(P, float); t = np.arange(len(P)); u = np.linspace(0, len(P)-1, 500); from scipy.interpolate import CubicSpline; q = CubicSpline(t, P)(u); n_ = len(q)
        for k in range(n_-1): cv2.line(m, tuple(int(v*64) for v in q[k]), tuple(int(v*64) for v in q[k+1]), 1., max(1, int(w0*2.0*math.sin(PI*min(1, (k+8)/(n_+10)))**.6)), cv2.LINE_AA, 4)
    m = cv2.resize(m, (1024, 256), interpolation=cv2.INTER_AREA)
    l = t_lac(256, 1024, '141416', '2c2622', .06, .16); s.tex('saya', 'saya', on(l, m, 'c79a4a', .9, .32, .5))
    s.blade(.0345, .0255, .0074, hi=.12, kiss=.066, N=80); s.habaki('gold', .0196, .0088, .036)
    # 鍔：牛車の車輪。上は焼け落ち、断ち口に火が残る
    R = .076; ri = R*.765; dg = math.radians
    s.sweep([s.oval(a_, b_, z) for a_, b_, z in ((.0225, .0168, -.0112), (.0240, .0182, -.0102), (.0240, .0182, .0002), (.0225, .0168, .0012))], 'plate')
    arcbar(s, dg(102), dg(414), ri, R, -.0092, -.0008, 'lac', 72)
    for r_ in (R-.0004,): arcbar(s, dg(118), dg(398), r_-.0006, r_+.0010, -.0062, -.0038, 'gold', 56, e=.0003)
    arcbar(s, dg(94), dg(122), ri*.985, R*1.012, -.0098, -.0002, 'ember', 16, 1.5, 4, (1, 0), v=(1, 0)); arcbar(s, dg(398), dg(420), ri*.985, R*1.012, -.0098, -.0002, 'ember', 14, 1.5, 9, (0, 1))
    for i in range(12):
        t = dg(30*i); d = np.array([-math.sin(t), math.cos(t), 0]); r0 = 1/math.hypot(math.sin(t)/.0225, math.cos(t)/.0168)
        if i == 3: r1, e_ = R*.60, 1
        elif i == 2: r1, e_ = R*.70, 1
        else: r1, e_ = ri+.002, 0
        bar(s, d*r0*.9+(0, 0, -.005), d*(r1-(.011 if e_ else 0))+(0, 0, -.005), .0074, .0056, 'spoke', k=.86, m=3)
        if e_: g_ = np.random.default_rng(i); J = g_.uniform(-.8, .5, 8); bar(s, d*(r1-.013)+(0, 0, -.005), d*r1+(0, 0, -.005), .0074, .0060, 'ember', k=.8, m=4, jag=lambda e, J=J: J*(e > .5)*e)
    for a_, h in ((145, 15), (35, 14), (-33, 14), (-90, 13), (-148, 14)):      # 金具：山形の縁
        arcbar(s, dg(a_-h), dg(a_+h), ri-.0050, R+.0016, -.0104, .0004, 'gold', 19, prof=lambda q: .80+.20*(1-abs(2*q-1))**.5*(.75+.25*math.cos((2*q-1)*3*PI)))
        for o in (-.55, 0, .55): t = dg(a_+h*o); p_ = R*.885; [s.sweep([[(-p_*math.sin(t)+r_*math.cos(v), p_*math.cos(t)+r_*math.sin(v), (.0004 if sg > 0 else -.0104)+sg*z_) for v in (2*PI*i/8 for i in range(8))][::sg] for r_, z_ in ((.0017, 0), (.0015, .0009), (.0005, .0014))], 'plate', bend=False) for sg in (1, -1)]
    HL = .268; s.grip('same', HL, .0182, .0130); s.ito('ito', 11, .0050, lift=1.3, z0=-.034, z1=-HL+.030)
    s.sweep([s.oval(a_, b_, z) for a_, b_, z in ((.0194, .0142, -.0325), (.0206, .0153, -.0315), (.0206, .0153, -.0125), (.0194, .0142, -.0112))], 'gold')
    for sg in (1, -1):
        for x0, z0, r0, d_ in ((.008, -.0185, .0036, 1), (0, -.0255, .0032, -1), (-.008, -.0185, .0036, 1)): u = np.linspace(0, 1, 16); f_ = lambda q: sg*(.0153*math.sqrt(max(0, 1-(q/.0206)**2))+.0002); s.tube([(xx, f_(xx), z0+r0*(1-.85*e_)*math.sin(d_*e_*8)) for e_, xx in ((e_, x0+r0*(1-.85*e_)*math.cos(d_*e_*8)) for e_ in u)], .00045, 'plate', 4)
        for z in (-.068, -.090): nail(s, 0, sg*(s.hb(z)+.0024), z, 0, sg, .0036, 'gold')
    s.sweep([s.oval(.0204*q, .0152*q, z) for q, z in ((.45, -HL-.0150), (.80, -HL-.0135), (.96, -HL-.0080), (1, -HL), (1, -HL+.026), (1.05, -HL+.0268), (1.05, -HL+.0305), (.98, -HL+.0312))], 'gold')
    window(s, TREFOIL, -HL+.009, .0204, .0152, 'same'); s.sweep([s.oval(.0204*k, .0152*k, z) for k, z in ((.98, -HL+.0315), (1.09, -HL+.0325), (1.09, -HL+.0385), (.98, -HL+.0395))], 'ito')
    for sg in (1, -1): [s.tube([(.006*sx+.0045*math.cos(t), sg*(.0152+.0022), -HL+.036+.0045*math.sin(t)) for t in np.linspace(0, 2*PI, 13)], .0030, 'ito', 6, .6) for sx in (-1, 1)]
    # 鞘
    s.saya('saya', .0232, .0150, .0205, .0128, 36, None, L+.030); s.sweep([s.oval(.0232*k, .0150*k, z, cx=-.001) for k, z in ((1.0, .0108), (1.10, .0113), (1.12, .0135), (1.12, .0290), (1.10, .0305), (1.0, .0310))], 'gold'); bow(s, 'cord'); E = s.E; ze = E-.062
    s.sweep([s.oval(s.sa(z)*k, s.sb(z)*k, z, cx=-.001) for k, z in ((1.0, ze), (1.10, ze+.001), (1.12, ze+.007), (1.06, ze+.0085), (1.08, ze+.030), (1.09, E-.010), (1.0, E-.001), (.7, E+.0040), (.2, E+.0052))], 'gold'); window(s, TREFOIL, ze+.036, s.sa(ze+.036)*1.085, s.sb(ze+.036)*1.085, 'lac', x0=-.001)
    return s
def mokko(r=1., n=72):      # 木瓜形：四つの丸みと、四つのくびれ
    o = []
    for i in range(n): t = 2*PI*i/n; k = abs(math.sin(2*t)); q = 1.0+.035*k-.115*k**14; o.append((-r*.0490*math.sin(t)*q, r*.0452*math.cos(t)*q))
    return o
def yatsuka():      # 八握。土蜘蛛の刀。設計図 art/raw/yatsuka_sword.jpg, yatsuka_sword_parts.jpg
    L = .72; s = Sword(.040, L); u = .00086; y, x = yx(256, 256); n, f = noise(256, 256, 7, 7, 4), noise(256, 256, 40, 40, 3)
    s.tex('iron', 0, (C('35363a')*(.66+.55*n[..., None]+.22*f[..., None]), n*.9+f*.5, .40+.18*f, np.full((256, 256), .8))); s.tex('leg', 1, (C('2c2d31')*(.62+.50*noise(256, 256, 3, 12, 4)[..., None]+.25*f[..., None]), f*.6+n*.4, .34+.14*f, np.full((256, 256), .75)))
    s.tex('kawa', 2, (lambda t: (t[0], t[1]*.6, .70+.1*n, t[3]))(t_ito('573a2d', .70))); s.tex('same', 3, t_same('4a4c50', '17181b')); s.tex('asa', 4, t_rope(256, 256, '9c917c')); s.tex('nail', 5, flat(256, 256, 'a39a84', .4, .9, .2, .4))
    im = cv2.imread(f'{ROOT}/art/raw/yatsuka_sword.jpg'); mk = np.zeros(im.shape[:2], np.uint8)      # 刃に重なる爪の先を、まわりの地金で埋める
    for q in (((524, 218), (540, 240), (552, 262), (565, 278)), ((612, 218), (630, 240), (640, 256), (648, 272)), ((524, 358), (545, 335), (565, 300)), ((612, 356), (625, 338), (645, 312)), ((566, 216), (584, 256))): cv2.polylines(mk, [np.array(q, np.int32)], False, 255, 13)
    cv2.imwrite(f'{ROOT}/art/raw/_yat.jpg', cv2.inpaint(im, mk, 7, cv2.INPAINT_TELEA), [1, 98])
    B = unroll('_yat', ((452, 250), (560, 254), (700, 255), (800, 254), (900, 250), (1000, 243), (1100, 233), (1200, 220), (1291, 206)), ((452, 321), (560, 325), (700, 326), (800, 324), (900, 319), (1000, 312), (1100, 300), (1200, 282), (1224, 272), (1248, 256), (1272, 234), (1291, 208)), 456, 1289, False)[..., ::-1]/255; os.remove(f'{ROOT}/art/raw/_yat.jpg')
    c = cv2.resize(B, (1024, 256), interpolation=cv2.INTER_AREA)
    c[:6] = c[6:7]; c[-8:] = c[-9:-8]; l = c.mean(-1); hot = np.clip((c[..., 0]-c[..., 2]-.16)*4.5, 0, 1); gr = noise(256, 1024, 60, 12, 3); up = np.clip((np.arange(256)[:, None]/255-.50)*8, 0, 1); c = np.clip(c*1.12*(.92+.16*gr[..., None]), 0, 1); c = mix(c, C('ffb648')[None, None], cv2.GaussianBlur(hot, (0, 0), 1.0)*.75)
    s.tex('blade', 'blade', (c, (l-cv2.GaussianBlur(l, (0, 0), 7))*1.1+up*noise(256, 1024, 26, 70, 4)*.8, .20+.16*(1-l)+.26*up*gr+.3*hot, (.85-.25*up)*(1-hot)*np.ones((256, 1024), np.float32)))
    # 鞘：ひび割れた、つやのない赤茶の漆。設計図の縄より先を、そのまま伸ばす
    P = ((395, 509), (455, 514), (575, 521), (695, 523), (815, 522), (935, 518), (1055, 509), (1175, 495), (1215, 490)); Q = tuple((a, b+d) for (a, b), d in zip(P, (71, 70, 70, 70, 70, 68, 67, 66, 65))); S_ = unroll('yatsuka_sword', tuple((a, b+2) for a, b in P), tuple((a, b-2) for a, b in Q), 600, 1200, True)[..., ::-1]/255
    S_ = cv2.resize(S_, (752, 256), interpolation=cv2.INTER_AREA); S_ = np.concatenate([S_[:, :272][:, ::-1], S_], 1); l = S_.mean(-1); S_ = S_/(.35+.65*cv2.GaussianBlur(l, (0, 0), 40)[..., None]/l.mean()); l = S_.mean(-1); s.tex('saya', 'saya', (np.clip(S_*.92, 0, 1), np.clip((l-cv2.GaussianBlur(l, (0, 0), 5))*5, -1, .3), .56+.12*noise(256, 1024, 30, 90, 3), np.zeros((256, 1024))))
    s.blade(.0500, .0440, .0092, hi=.10, kiss=.074, N=80); s.habaki('iron', .0270, .0096, .044)
    # 鍔：楕円の黒い鉄の座から、八本の脚。四本は上へ、四本は下へ。刃の根元を抱く
    s.sweep([s.oval(a, b, z) for a, b, z in ((.0300, .0185, -.0165), (.0318, .0200, -.0150), (.0318, .0200, -.0070), (.0300, .0186, -.0055))], 'iron')
    for sg in (1, -1): s.sweep([s.oval(a, b, z, 20, cy=sg*c_) for a, b, c_, z in ((.0200, .0110, .0080, -.006), (.0185, .0112, .0090, .000), (.0150, .0100, .0090, .008), (.0155, .0104, .0090, .015), (.0190, .0110, .0085, .021), (.0175, .0070, .0070, .0245))], 'iron')
    def leg(P, r=.0054):      # 節のある脚。最後の一節は、細い爪
        P = [np.array(p, float) for p in P]; m = len(P)
        for i in range(m-2):
            a, b = P[i], P[i+1]; s.tube([a+(b-a)*q for q in np.linspace(-.03, 1.02, 11)], lambda q, i=i: r*(1-.10*i)*(.70+.46*abs(2*q-1)**2.6+.10*(q > .9)-.30*(q < .02 or q > .985)), 'leg', 9, bend=False)
        for i in range(m-1): ball(s, tuple(P[i]), r*(1.12-.08*i), 'leg', 9)
        a, b, d = P[-2], P[-1], P[-2]-P[-3]; d = d/np.linalg.norm(d); c_ = a+d*np.linalg.norm(b-a)*.42; s.tube([(1-q)**2*a+2*q*(1-q)*c_+q*q*b for q in np.linspace(0, 1, 13)], lambda q: r*.86*(1-q)**.8*(1+.25*math.exp(-(q/.08)**2))+.00025, 'leg', 9, bend=False)
    g = lambda px, py: ((py-430)/3*u*.86, (px-120)/3*u*.86+.008)      # 三倍に拡げた設計図の画素 → 刃の向き, 長さの向き
    for sg, K in ((1, (((86, 350), .012), ((92, 190), .030), ((210, 78), .030), ((352, 37), .010))), (-1, (((122, 345), .013), ((222, 138), .032), ((300, 124), .035), ((484, 62), .030), ((654, 120), .010))), (1, (((150, 355), .016), ((296, 190), .040), ((368, 206), .045), ((508, 238), .042), ((610, 402), .024))), (-1, (((165, 350), .016), ((400, 148), .044), ((478, 156), .048), ((680, 176), .046), ((856, 386), .024))),
                  (-1, (((74, 490), .012), ((72, 655), .030), ((178, 784), .030), ((308, 832), .010))), (1, (((112, 495), .013), ((206, 708), .032), ((272, 742), .035), ((434, 812), .030), ((612, 776), .010))), (-1, (((150, 492), .016), ((280, 668), .040), ((344, 674), .045), ((494, 650), .042), ((608, 494), .024))), (1, (((165, 495), .016), ((390, 710), .044), ((462, 720), .048), ((664, 708), .046), ((846, 528), .024)))):
        leg([(g(*p)[0], sg*d, g(*p)[1]) for p, d in K])
    HL = .262; s.grip('same', HL, .0196, .0146); s.ito('kawa', 11, .0062, lift=1.5, z0=-.036, z1=-HL+.030)
    s.sweep([s.oval(a_, b_, z) for a_, b_, z in ((.0212, .0160, -.0345), (.0228, .0174, -.0335), (.0228, .0174, -.0170), (.0214, .0162, -.0160))], 'iron')
    for sg in (1, -1):
        for x0, z in ((.0015, -.070), (-.0015, -.092)): nail(s, x0, sg*(s.hb(z)+.0026), z, 0, sg, .0040, 'nail')
    s.sweep([s.oval(.0226*q, .0174*q, z) for q, z in ((.45, -HL-.0130), (.86, -HL-.0118), (.98, -HL-.0070), (1, -HL), (1.02, -HL+.024), (1.05, -HL+.0250), (1.05, -HL+.0285), (.96, -HL+.0295))], 'iron')
    KW = [(.0085, -.012), (.0085, .012), (.003, .012), (.003, .004), (-.003, .004), (-.003, .012), (-.0085, .012), (-.0085, -.012)]; window(s, KW, -HL+.018, .0230, .0178, 'same'); [s.sweep([s.oval(.0226*k, .0174*k, z) for k, z in ((.98, z0), (1.08, z0+.001), (1.08, z0+.0055), (.98, z0+.0065))], 'kawa') for z0 in (-HL+.0300, -HL+.0375)]
    for sg in (1, -1): [s.tube([(a*.0062, sg*(.0174+.0016), -HL+.012+b) for a, b in ((k-1, 0), (k-1, .012), (k-.6, .024))], .0031, 'kawa', 7, .7) for k in (0, 2)]
    # 鞘と、麻縄の結び
    s.to = 'Sheath'; s.E = E = L+.026; s.sa = lambda z: .0325-.0025*z/E; s.sb = lambda z: .0200-.0020*z/E
    s.sweep([s.oval(s.sa(z), s.sb(z), z, 36, cx=-.001) for z in np.linspace(.030, E-.010, 48)], 'saya'); s.sweep([s.oval(.0325*k, .0200*k, z, cx=-.001) for k, z in ((1.0, .0285), (1.09, .0290), (1.11, .0305), (1.11, .0455), (1.08, .0470), (1.0, .0475))], 'iron')
    ze = E-.052; s.sweep([[(a, b, z+(.014*max(0, a/s.sa(z)) if j < 3 else 0)) for a, b, _ in s.oval(s.sa(z)*k, s.sb(z)*k, z, 36, cx=-.001)] for j, (k, z) in enumerate(((1.0, ze-.001), (1.07, ze), (1.09, ze+.004), (1.09, ze+.034), (1.07, E-.004), (.95, E+.0015), (.55, E+.0035), (.1, E+.004)))], 'iron')
    zc = .150
    for z in (zc-.016, zc-.0085, zc+.0085, zc+.016): s.coil(z, 1, .0036, 'asa', 1.02)
    for sg in (1, -1):
        h = lambda x_, z: sg*(s.sb(z)*math.sqrt(max(.05, 1-(x_/s.sa(z))**2))); s.tube([(x_, h(x_, zc)+sg*.0062, zc+dz) for x_, dz in ((-.020, -.014), (-.006, -.004), (.006, .005), (.018, .014))], .0036, 'asa', 8); s.tube([(x_, h(x_, zc)+sg*.0090, zc+dz) for x_, dz in ((-.020, .014), (-.006, .004), (.006, -.005), (.018, -.014))], .0036, 'asa', 8); ball(s, (s.curve(zc)-.001, sg*(s.sb(zc)+.0100), zc), .0082, 'asa', 11, (1, .7, 1.1))
        if sg > 0:
            for d in (-1, 1):
                T_ = [(.004, .030, zc+d*.006), (.016, .0275, zc+d*.020), (.034, .016, zc+d*.040), (.052, .008, zc+d*.054)]; s.tube(T_, .0036, 'asa', 8); e_, a_ = np.array(T_[-1]), np.array(T_[-1])-np.array(T_[-2]); a_ /= np.linalg.norm(a_); ball(s, (e_[0]+s.curve(e_[2]), e_[1], e_[2]), .0050, 'asa', 9); s.fur(lambda q_, e_=e_, a_=a_: ((e_[0]+s.curve(e_[2]), e_[1], e_[2]), a_), 'asa', 30, .020, .0030, .16, .0011)
    return s
def yuibi():      # 結灯。開発者から渡る刀。設計図 art/raw/yuibi_sword.jpg, yuibi_sword_parts.jpg
    L = .755; s = Sword(.030, L); y, x = yx(256, 256)
    s.tex('iron', 0, t_iron(256, 256, '45413d', '5a4638', .25)); s.tex('gold', 1, flat(256, 256, 'b58d45', .30, 1., .2, .35)); s.tex('ito', 2, t_ito('263c86')); s.tex('same', 3, t_same('e6dcc0', '9c8d68'))
    n, f = noise(256, 256, 7, 7, 4), noise(256, 256, 50, 50, 3); r = np.hypot(x-128, y-128)/128; w = np.clip(1-r*.72, 0, 1); s.tex('washi', 4, (np.clip(mix(C('f07a2c')[None, None], C('fff0c0')[None, None], np.clip(w*1.5-.05+.25*(n-.5), 0, 1))*(.92+.16*f[..., None]), 0, 1), f*.4, np.full((256, 256), .9), np.zeros((256, 256))))
    P5 = [C(q) for q in ('b8433c', '3f5f97', 'c9a24a', '6d8f5a', '7d5a94')]; q = (x/256*14+np.abs(((y/256*6) % 1)-.5)*2.); i = np.floor(q).astype(int) % 5; sh = np.abs((q % 1)-.5)*2; s.tex('kumi', 5, (np.array(P5)[i]*(1.05-.55*sh[..., None]**3)*(.85+.3*noise(256, 256, 40, 40, 3)[..., None]), 1-sh**2, np.full((256, 256), .7), np.zeros((256, 256))))
    s.tex('tuft', 6, (np.array(P5)[(noise(256, 256, 40, 1, 2)*17).astype(int) % 5]*.95, noise(256, 256, 90, 3, 3), np.full((256, 256), .75), np.zeros((256, 256))))
    B = unroll('yuibi_sword', ((458, 240.5), (560, 247), (660, 246.5), (760, 244), (860, 239.5), (960, 233), (1060, 225.5), (1160, 217), (1266, 206)), ((458, 292.5), (560, 294.5), (660, 294.5), (760, 292.5), (860, 288.5), (960, 281.5), (1060, 272), (1160, 260), (1205, 253), (1240, 234), (1266, 207)), 460, 1264, False)[..., ::-1]/255
    c = cv2.resize(B, (1024, 256), interpolation=cv2.INTER_AREA); c[:6] = c[6:7]; c[-10:] = c[-11:-10]; q = np.arange(1024)[None]/1024; l = c.mean(-1); fix = st(.10, .02, q)[..., None]; c = c*(1-fix)+l[..., None]*fix*.96; gr = noise(256, 1024, 70, 10, 3); c = np.clip(c*1.10*(.94+.12*gr[..., None]), 0, 1); s.tex('blade', 'blade', (c, (l-cv2.GaussianBlur(l, (0, 0), 7))*.6, .17+.14*(1-l), np.full((256, 1024), .80, np.float32)))
    v = np.abs(np.arange(256)[:, None]/255-.52); m = np.clip((.017-v)/.006, 0, 1)*st(.02, .03, q)*st(.995, .985, q); s.tex('saya', 'saya', on(t_lac(256, 1024, '141a33', '0c0f1c', .02, .13), m.astype(np.float32), 'b98f3f', .9, .30, .5))
    s.blade(.0350, .0260, .0074, hi=.12, kiss=.064, N=80); s.habaki('gold', .0196, .0088, .032)
    # 鍔：組子の格子。奥の和紙に、灯がともる
    O = mokko(); z0, z1 = -.0094, -.0016; zc = (z0+z1)/2; m_ = len(O)
    s.sweep([[(a*k, b*k, z) for a, b in O] for k, z in ((.905, z0+.0008), (.92, z0), (.985, z0), (1, z0+.0009), (1, z1-.0009), (.985, z1), (.92, z1), (.905, z1-.0008), (.905, z0+.0008))], 'iron', cap=False)
    u = .0490/152      # 絵の一画素
    Oa = np.array(O); rad = lambda p: float(np.interp(math.atan2(-p[0]/.0490, p[1]/.0452) % (2*PI), 2*PI*np.arange(m_+1)/m_, np.hypot(*np.r_[Oa, Oa[:1]].T))); lim = lambda f: max(e for e in np.linspace(.001, .06, 120) if math.hypot(*f(e)) < rad(f(e))*.955)
    for k in (-96, -72, -44, 0, 44, 72, 96): t_ = .0019 if k in (0,) else .0015; e_ = lim(lambda e: (e, k*u)); bar(s, (-e_, k*u, zc), (e_, k*u, zc), t_, z1-z0-.0012, 'iron')
    for k in (-108, -84, -54, 0, 54, 84, 108): t_ = .0019 if k == 0 else .0015; e_ = lim(lambda e: (k*u, e)); bar(s, (k*u, -e_, zc), (k*u, e_, zc), t_, z1-z0-.0012, 'iron')
    W_ = [(108, 72), (54+30, 72), (84, 96), (-84, 96), (-84, 72), (-108, 72), (-108, -72), (-84, -72), (-84, -96), (84, -96), (84, -72), (108, -72)]; s.plate([(a*u, b*u) for a, b in W_][::-1], zc-.0009, zc+.0009, 'washi')
    s.sweep([s.oval(a, b, z) for a, b, z in ((.0225, .0130, z0-.0012), (.0240, .0145, z0-.0004), (.0240, .0145, z1+.0004), (.0225, .0130, z1+.0012))], 'iron')
    for sg in (1, -1): Q = [((-.0112*math.sin(t))*(1+.10*math.cos(4*t)), sg*(.0142+.0082*max(0, math.cos(t))**.8)) for t in np.linspace(-PI/2, PI/2, 19)]; s.plate((Q if sg < 0 else Q[::-1]), z0-.0003, z1+.0003, 'washi'); s.tube([(a, b, z1) for a, b in Q], .0011, 'iron', 6, bend=False); s.tube([(a, b, z0) for a, b in Q], .0011, 'iron', 6, bend=False)
    s.sweep([s.oval(.0205, .0112, z) for z in (z1+.0010, z1+.0024)], 'gold')
    HL = .272; s.grip('same', HL, .0182, .0130); s.ito('ito', 11, .0050, lift=1.3, z0=-.036, z1=-HL+.030)
    s.sweep([s.oval(a, b, z) for a, b, z in ((.0194, .0142, -.0330), (.0206, .0153, -.0320), (.0206, .0153, -.0130), (.0194, .0142, -.0118))], 'iron')
    for sg in (1, -1): [ball(s, (dx, sg*(s.hb(z)+.0008), z), r_, 'gold', 9) for dx, z, r_ in ((0, -.096, .0042), (.0012, -.110, .0048), (-.0008, -.124, .0046), (0, -.136, .0034))]
    s.sweep([s.oval(.0206*q, .0154*q, z) for q, z in ((.45, -HL-.0140), (.80, -HL-.0125), (.96, -HL-.0072), (1, -HL), (1, -HL+.024), (1.04, -HL+.0248), (1.04, -HL+.0280), (.98, -HL+.0288))], 'iron')
    KW = [(.0125, -.0085), (.0125, .0085), (.004, .0085), (.0015, .0035), (-.0040, .0035), (-.0085, .0010), (-.0085, -.0060), (-.0030, -.0085)]; window(s, KW, -HL+.010, .0206, .0154, 'same'); s.sweep([s.oval(.0206*k, .0154*k, z) for k, z in ((.98, -HL+.0290), (1.08, -HL+.0300), (1.08, -HL+.0365), (.98, -HL+.0375))], 'ito')
    # 五色の組み紐と房。柄頭から、刃の側へ垂れる
    k_ = -HL+.008; s.tube([(.010+.012*math.cos(t), .0165*math.sin(t), k_+.002*math.sin(2*t)) for t in np.linspace(-PI*.75, PI*.75, 25)], .0026, 'kumi', 8, bend=False)
    P = np.array([(.021, .003, k_), (.034, .005, k_-.003), (.056, .002, k_+.002), (.080, .0, k_-.001), (.098, 0, k_)]); s.tube([tuple(p) for p in np.array([[math.comb(4, i)*(1-a)**(4-i)*a**i for i in range(5)] for a in np.linspace(0, 1, 22)]) @ P], .0042, 'kumi', 10, .8, bend=False)
    for a, r_ in ((.021, .0056), (.099, .0064)): ball(s, (a, .001, k_), r_, 'kumi', 10)
    s.fur(lambda q_: ((.103, 0, k_), (1., 0, 0)), 'tuft', 60, .034, .0034, .12, .0010)
    s.saya('saya', .0232, .0150, .0205, .0130, 36, None, L+.026); s.sweep([s.oval(.0232*k, .0150*k, z, cx=-.001) for k, z in ((1.0, .0105), (1.08, .0110), (1.10, .0130), (1.10, .0230), (1.08, .0250), (1.0, .0255))], 'iron'); E = s.E; s.sweep([s.oval(s.sa(z)*k, s.sb(z)*k, z, cx=-.001) for k, z in ((1.0005, E-.011), (.97, E-.004), (.86, E+.0015), (.55, E+.0045), (.1, E+.0052))], 'saya', v=(.985, 1.))
    return s
#WADACHI>
#MUEN<
def hone(s, P, r, cell='bone', n=6, m=6, ends=(1., 1.), sq=1.):      # 一節の骨：両端が太り、真ん中がくびれる
    a, b = (np.array(p, float) for p in P); s.tube([a+(b-a)*q for q in np.linspace(-.04, 1.04, m)], lambda q: r*(.60+.44*abs(2*q-1)**2.4-(.42 if q < .01 or q > .99 else 0))*(ends[0]+(ends[1]-ends[0])*q), cell, n, sq, bend=False)
def yubi(s, J, r):      # 指の骨。J: 関節の点。最後は尖る
    J = [np.array(j, float) for j in J]; m = len(J)-1
    for i in range(m-1): hone(s, (J[i], J[i+1]), r*(1-.13*i)); ball(s, tuple(J[i+1]), r*.86*(1-.13*i), 'bone', 6)
    a, b = J[-2], J[-1]; d = a-J[-3]; d /= np.linalg.norm(d); c = a+d*np.linalg.norm(b-a)*.45; s.tube([(1-q)**2*a+2*q*(1-q)*c+q*q*b for q in np.linspace(0, 1, 7)], lambda q: r*(1-.13*(m-1))*(.80*(1-q)**.75+.05), 'bone', 6, bend=False)
def sebone(s, z, h, ln, p, lean, xc, k=1.):      # 背骨の一つ。胴と、後ろへ立つ棘突起。xc: 胴の中心
    s.sweep([s.oval(h*.5*g, h*.40*g, z+ln*q, 11, cx=xc) for q, g in ((-.50, .74), (-.44, 1.03), (-.32, 1.02), (0, .72), (.32, 1.0), (.44, 1.01), (.50, .72))], 'bone')
    rr = []
    for q in np.linspace(0, 1, 5): x = xc-h*.30-(h*.18+p)*q; w = ln*(.30-.17*math.sin(q*2.2)+.10*q*q); th = h*(.24-.14*q+.06*(q > .85)); rr.append([(x-(.10*w*math.cos(a) if q > .9 else 0), th*math.sin(a), z+lean*q*q+w*math.cos(a)) for a in (2*PI*i/8 for i in range(8))])
    s.sweep(rr, 'bone')
    for sg in (1, -1) if h > .022 else (): ball(s, (xc-h*.16+s.curve(z), sg*h*.40, z+ln*.08), h*.20, 'bone', 6, (1, 1.1, 1.3))
def nawa(s, a, b, cell, r, z0, z1, n, ph=0., sg=1, cx=0.):      # 楕円の胴へ斜めに掛かる縄
    s.tube([(cx+a*math.cos(t), sg*b*math.sin(t), z0+(z1-z0)*(t-ph)/(2*PI*n)) for t in np.linspace(ph, ph+2*PI*n, int(22*n)+2)], r, cell, 6)
def kamishide(s, x, y, z, sg, n=4, w=.020, h=.0185, o=.0115):      # 紙垂：稲妻の形に、段ごとに横へずれて垂れる
    for i in range(n): a, c = x+h*.80*i, z+(o if i % 2 else 0)+.0025*i; s.sweep([[(a, y+e, c-w/2), (a+.3*h*.4, y+e, c+w/2), (a+h, y+e+sg*.0015, c+w/2), (a+h-.3*h*.4, y+e+sg*.0015, c-w/2)] for e in (i*.0007*sg, i*.0007*sg+.0007)], 'kami', smooth=False)
def muen():      # 無縁。がしゃどくろの大太刀。設計図 art/raw/muen_sword.jpg, muen_sword_parts.jpg
    Z = lambda x: .032+(x-497)*.00096 if x > 497 else .032*(x-430)/67; L = Z(1292); s = Sword(.0345, L); n, f = noise(256, 256, 7, 7, 4), noise(256, 256, 40, 40, 3)
    bn = t_bone(256, 256, 'd6bb86', '5a4426'); s.tex('bone', 0, (bn[0]*(.86+.22*f[..., None]), bn[1]+.4*f, bn[2]+.12, bn[3])); s.tex('iron', 1, t_iron(256, 256, '3f3a36', '7a4428', .34)); s.tex('same', 2, t_bone(256, 256, 'b7a176', '4a3a26')); s.tex('nuno', 3, (lambda t: (t[0], t[1], .92+0*n, t[3]))(t_ito('6e6252', .62))); s.tex('asa', 4, t_rope(256, 256, 'a08458'))
    y, x = yx(256, 256); w = noise(256, 256, 6, 6, 5); q = np.clip(1.25-np.abs(w-.52)*4.2, 0, 1); s.tex('ember', 5, (mix(C('0f8f96')[None, None]*np.ones((256, 256, 1)), C('d9fff4')[None, None], q), q, np.full((256, 256), .5), np.zeros((256, 256)))); s.tex('kami', 6, flat(256, 256, 'd9d0bb', .9, 0., .10, .3))
    B = unroll('muen_sword', ((598, 243), (650, 246), (700, 249), (800, 247), (900, 239), (1000, 226), (1100, 206), (1150, 190), (1200, 166), (1250, 144), (1292, 128)), ((598, 304), (700, 306), (800, 305), (900, 300), (1000, 290), (1100, 270), (1200, 236), (1250, 198), (1275, 166), (1292, 130)), 598, 1291, False)[..., ::-1]/255
    k0 = int(1024*Z(598)/L); c = cv2.resize(B, (1024-k0, 256), interpolation=cv2.INTER_AREA); c = np.concatenate([c[:, 40:40+k0][:, ::-1], c], 1); c[:7] = c[7:8]; c[-7:] = c[-8:-7]
    glow = np.clip((c[..., 2]-c[..., 0]-.16)*3.2, 0, 1); hz = cv2.GaussianBlur(glow, (0, 0), 5); l = c.mean(-1); gr = noise(256, 1024, 60, 14, 3); c = np.clip(c*1.10*(.90+.20*gr[..., None]), 0, 1); c = mix(c, C('5ff2e6')[None, None], np.clip(glow*.7, 0, 1)); c = np.clip(c+C('127a80')*hz[..., None]*.55, 0, 1); ru = np.clip((c[..., 0]-c[..., 2]-.05)*6, 0, 1)
    s.tex('blade', 'blade', (c, (l-cv2.GaussianBlur(l, (0, 0), 7))*1.0-glow*.5+.2*ru*gr, .26+.16*(1-l)+.34*ru, (.80-.55*ru)*(1-glow)))
    ch = lambda z: float(np.interp(z, [Z(v) for v in (545, 595, 700, 900, 1100, 1200, 1292)], (.066, .064, .056, .054, .054, .052, .050)))      # 鋼の幅
    s.blade(.062, .054, .0096, hi=.10, kiss=.150, N=40); s.habaki('iron', .0290, .0100, .040)
    # 背骨：先へ行くほど小さく
    CX = (546, 597, 646, 693, 740, 786, 832, 876, 919, 960, 1000, 1038, 1074, 1108, 1141, 1171)
    def ridge(lift=0., k=1.): [sebone(s, Z(a), .0385*(1-q)**.62*k+.0075, .0415*(1-.50*q), .031*(1-.62*q), .006, -.0345-.006*(1-q)-lift, k) for a, q in ((a, i/(len(CX)-1)*.93) for i, a in enumerate(CX))]
    ridge()
    # 鍔：手の骨が、鉄の輪を握り込む。掌の奥に鬼火
    s.sweep([s.oval(.0600*a, .0450*a, z, 30) for a, z in ((.76, .0275), (.80, .0265), (.985, .0275), (1, .0295), (1, .0365), (.985, .0385), (.80, .0395), (.76, .0385), (.76, .0275))], 'iron', cap=False); s.sweep([s.oval(a, b, z) for a, b, z in ((.0300, .0170, .0255), (.0320, .0190, .0265), (.0320, .0190, .0395), (.0300, .0170, .0405))], 'iron'); [bar(s, (.030*c_, .017*d, .033), (.049*c_, .0375*d, .033), .0060, .0070, 'iron') for c_, d in ((.7, .8), (-.7, .8), (.7, -.8), (-.7, -.8))]
    for sg in (1, -1): [nail(s, .050*math.cos(t), .0372*math.sin(t), .0385, 0, sg, .0001, 'iron') for t in ()]
    ball(s, (0, 0, .013), .031, "ember", 10, (1.05, .85, .50))
    g_ = np.random.default_rng(8)
    for i in range(16): t = 2*PI*i/8+(.4 if i > 7 else 0); r_ = 1. if i < 8 else .80; ball(s, (.0300*r_*math.cos(t), .0235*r_*math.sin(t), -.006 if i < 8 else -.021), .0098*g_.uniform(.88, 1.12), 'bone', 7, (1, 1, 1.15))
    s.sweep([s.oval(a, b, z) for a, b, z in ((.0190, .0150, -.040), (.0235, .0185, -.032), (.0270, .0215, -.018), (.0240, .019, -.003))], 'bone')
    yubi(s, ((-.030, 0, -.008), (-.060, 0, .009), (-.078, 0, .034), (-.076, 0, .060), (-.066, 0, .088)), .0092)
    yubi(s, ((.030, 0, -.008), (.060, 0, .009), (.074, 0, .034), (.066, 0, .058), (.050, 0, .078)), .0092)
    for sg in (1, -1):
        yubi(s, ((-.018, sg*.020, -.008), (-.028, sg*.043, .012), (-.030, sg*.056, .036), (-.027, sg*.040, .072), (-.020, sg*.020, .112)), .0088)
        yubi(s, ((.004, sg*.024, -.008), (.006, sg*.046, .010), (.007, sg*.059, .036), (.009, sg*.043, .076), (.012, sg*.019, .120)), .0092)
        yubi(s, ((.022, sg*.018, -.008), (.036, sg*.036, .012), (.041, sg*.047, .036), (.040, sg*.034, .066), (.036, sg*.016, .098)), .0086)
    # 柄：古い布と縄
    HL = .272; s.grip('same', HL, .0196, .0146); s.ito('nuno', 7, .0115, lift=1.4, z0=-.044, z1=-HL+.012)
    for ph, sg in ((0., 1), (.6, -1)): s.tube([((s.ha(z)+.0042)*math.cos(a), sg*(s.hb(z)+.0042)*math.sin(a), z) for a, z in ((ph+2*PI*2.5*q, -.050-(HL-.070)*q) for q in np.linspace(0, 1, 32))], .0024, 'asa', 6)
    for z, ln, w_ in ((-.232, .052, .011), (-.120, .036, .008)): ribbon(s, [(.018, .010, z), (.030, .012, z-.002), (.030+ln*.55, .009, z-.004), (.030+ln, .006, z+.002)], w_, 'nuno', (0, 1, .1))
    s.tube([(.019*math.cos(0)+.022*math.sin(PI*q), .012, -.120-.050*q) for q in np.linspace(0, 1, 12)], .0022, 'asa', 6)
    # 柄頭：骨の指が、鬼火の玉を掴む
    zb = -HL-.044
    for i in range(7): t = 2*PI*i/7; ball(s, (.0165*math.cos(t), .0140*math.sin(t), -HL-.004), .0085, 'bone', 7)
    ball(s, (0, 0, -HL-.010), .0170, 'bone', 9, (1, .9, .6)); ball(s, (0, 0, zb-.004), .0175, "ember", 10)
    for i in range(5):
        t = PI+2*PI*i/5; c_, s_ = math.cos(t), math.sin(t)*.92; yubi(s, [(a*c_, a*s_, z) for a, z in ((.0150, -HL-.008), (.0320, -HL-.026), (.0345, -HL-.050), (.0215, -HL-.084))], .0070)
    # 鞘：あばら骨の籠。中で刃が光る
    s.to = 'Sheath'; E = L-.040; top = lambda z: -.034; bot = lambda z: float(np.interp(z, (.05, .30, .60, E), (.066, .066, .058, .046))); bul = lambda z: float(np.interp(z, (.05, .30, .60, E), (.0300, .0300, .0260, .0210)))
    N = 26; s.sweep([s.oval((bot(z)-top(z))*.44, bul(z)*.52, z, 20, cx=(bot(z)+top(z))/2-.002) for z in np.linspace(.050, E-.004, N)], 'blade', v=(.05, .80))
    ridge(.004, 1.); rib = lambda t, z: ((bot(z)+top(z))/2-(bot(z)-top(z))/2*math.cos(t), bul(z)*1.04*math.sin(t)**.8, z)
    for i, a in enumerate((560, 606, 672, 718, 765, 812, 858, 905, 942, 985, 1028, 1068, 1104)):
        for sg in (1, -1): s.tube([(v[0], sg*v[1], v[2]+.007*math.sin(t)) for t, v in ((t, rib(t, Z(a))) for t in np.linspace(.05, PI-.05, 9))], lambda q: (.0056 if a < 1000 else .0046)*(1.+.42*abs(2*q-1)**3), 'bone', 6)
    for i, a in enumerate((560, 612, 664, 716, 768, 820, 872, 920, 966, 1010, 1052, 1092)): z = Z(a); d = .024*(1-.02*i); hone(s, ((bot(z)+s.curve(z-d), 0, z-d), (bot(z)+s.curve(z+d), 0, z+d)), .0128-.0004*i, n=8)
    # 縄の十字と、鎖の十字
    h_ = lambda z: (bot(z)-top(z))/2+.0085; b_ = lambda z: bul(z)*1.04+.0075; m_ = lambda z: (bot(z)+top(z))/2
    def cross(za, zb_, r_, fn):      # 前後の面で、それぞれ斜めに渡して十字にする
        for fl in (1, -1): fn([(m_(z)-h_(z)*math.cos(t), b_(z)*math.sin(t), z) for t, z in ((2*PI*q, (za+zb_)/2+fl*(zb_-za)/2*math.cos(2*PI*q)) for q in np.linspace(0, 1, 41))])
    cross(Z(578), Z(660), .003, lambda P: s.tube(P, .0036, 'asa', 7)); cross(Z(978), Z(1050), .003, lambda P: s.tube(P, .0033, 'asa', 7))
    def kusari(P, st_=.0150):      # 鎖：輪を一つおきに起こして繋ぐ
        P = np.array(P, float); P[:, 0] += [s.curve(z) for z in P[:, 2]]; d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; k = max(2, int(d[-1]/st_))
        for i in range(k):
            u0 = d[-1]*(i+.5)/k; c = np.array([np.interp(u0, d, P[:, j]) for j in range(3)]); T_ = np.array([np.interp(min(d[-1], u0+.004), d, P[:, j])-np.interp(max(0, u0-.004), d, P[:, j]) for j in range(3)]); T_ /= np.linalg.norm(T_); o = np.cross(T_, (0, 1, 0) if abs(T_[1]) < .8 else (1, 0, 0)); o /= np.linalg.norm(o); o2 = np.cross(T_, o); o = o if i % 2 else o2
            s.tube([c+T_*math.cos(a)*st_*.78+o*math.sin(a)*st_*.44 for a in np.linspace(0, 2*PI, 7)], .0022, 'iron', 4, bend=False)
    cross(Z(705), Z(815), 0, kusari); cross(Z(815), Z(925), 0, kusari); z = Z(800); kusari([(bot(z)+.012, 0, z), (bot(z)+.034, 0, z+.001), (bot(z)+.058, 0, z)])
    for a in (606, 884, 1088): z = Z(a); [kamishide(s, bot(z)+.002, sg*(bul(z)*.55+.010), z, sg) for sg in (1, -1)]
    # 先：骨の受けと、鉄の帯、角
    s.sweep([s.oval(a, b, z, 20, cx=cx) for a, b, z, cx in ((.030, .016, E-.062, .008), (.041, .0215, E-.040, .007), (.038, .0205, E-.014, .005), (.036, .0200, E+.010, .003))], 'bone', v=(.2, .34))
    s.sweep([s.oval(a, b, z, 28, cx=.002) for a, b, z in ((.0365, .0205, E-.002), (.0405, .0245, E-.001), (.0405, .0245, E+.027), (.0365, .0205, E+.028))], 'iron')
    for sg in (1, -1): [nail(s, .002+dx, sg*.0245*math.sqrt(max(.1, 1-(dx/.0405)**2)), E+.013, dx*.3, sg*.02, .0044, 'iron') for dx in (-.026, 0, .026)]
    P = [(.002, 0, E+.020), (.000, 0, E+.050), (-.012, 0, E+.085), (-.036, 0, E+.118), (-.066, 0, E+.138)]; P = np.array([[math.comb(4, i)*(1-a)**(4-i)*a**i for i in range(5)] for a in np.linspace(0, 1, 16)]) @ np.array(P); s.tube([tuple(p) for p in P], lambda q: .0350*(1-q)**.72*(1+.03*math.sin(q*34))+.0008, 'bone', 14, .58, v=(.1, .5)); s.E = E
    return s
KOSHI = ((795, 307.5), (815, 294), (850, 289), (877, 270), (895, 265), (907, 257), (927, 257), (940, 247))      # 白障：格子の先の、破れた縁（設計図の画素）
def kaku(a, b, z, n=36, p=4.2, cx=0., tilt=0.): return [(lambda c, q: (cx+a*math.copysign(abs(c)**(2/p), c), b*math.copysign(abs(q)**(2/p), q), z+tilt*math.copysign(abs(c)**(2/p), c)))(math.cos(2*PI*i/n), math.sin(2*PI*i/n)) for i in range(n)]      # 角の丸い四角
def shirasawari():      # 白障。手障子の刀。設計図 art/raw/shirasawari_sword.jpg, shirasawari_sword_parts.jpg
    u, v_ = .00094, .00090; Z = lambda x: (x-418)*u; X = lambda y: (y-277)*v_; L = Z(1271); s = Sword(0., L); F_ = 'shirasawari_sword'; n, f = noise(256, 256, 7, 7, 4), noise(256, 256, 40, 40, 3)
    s.tex('iron', 0, (C('34343a')*(.72+.42*n[..., None]+.16*f[..., None]), n*.7+f*.35, .44+.16*f, np.full((256, 256), .75))); s.tex('same', 1, t_same('34363c', '101114')); s.tex('nuno', 2, (lambda t: (t[0]*(1.02-.22*np.abs(np.sin(yx(256, 256)[0]/256*PI*3))[..., None]**6), t[1], t[2], t[3]))(t_cloth(256, 256, 'd6cab0', 'a8997a', False))); s.tex('gold', 3, flat(256, 256, 'a98a55', .38, .9, .2, .35)); s.tex('kuro', 4, t_lac(256, 256, '1b1a1c', '3a342e', .10, .34)); s.tex('aji', 5, flat(256, 256, 'd9cdb2', .9, 0., .14, .4))
    B = unroll(F_, ((430, 246), (940, 247), (1271, 249)), ((430, 307.5), (1190, 305.5), (1215, 300), (1240, 286), (1271, 250)), 431, 1270, False)[..., ::-1]/255; k0 = int(1024*Z(431)/L); c = cv2.resize(B, (1024-k0, 256), interpolation=cv2.INTER_AREA); c = np.concatenate([np.repeat(c[:, 4:5], k0, 1), c], 1); c[:6] = c[6:7]; c[-6:] = c[-7:-6]
    px = np.arange(1024)/1024*L/u+418; l = c.mean(-1); warm = np.clip((c[..., 0]-c[..., 2]-.05)*4, 0, 1)*(px < 945); gr = noise(256, 1024, 60, 12, 3); steel = c*1.10*(.94+.12*gr[..., None]); pap = np.clip(c**.86*np.array([1.16, 1.05, .92]), 0, 1); c = mix(np.clip(steel, 0, 1), pap, warm); s.tex('blade', 'blade', (c, (l-cv2.GaussianBlur(l, (0, 0), 6))*.5*(1-warm), (.17+.16*(1-l))*(1-warm)+.8*warm, .82*(1-warm)))
    w0 = X(307.5)-X(246); s.blade(w0, w0*.97, .0074, hi=.10, kiss=.078, N=60)
    # 刃の根元を挟む、黒鉄の障子。紙と影は刃の絵、桟は立体
    h = .0064; O = [(X(246.5), Z(430)), (X(307.5), Z(430))]+[(X(b), Z(a)) for a, b in KOSHI]
    for sg in (1, -1):
        m = len(O); V = [(a, sg*h, b) for a, b in O]; uv = [((w0/2-a)/w0, b/L) for a, b in O]; T_ = [(0, 1, 2), (0, 2, 3), (0, 3, 4), (0, 4, 5), (0, 5, 6), (0, 6, 7), (0, 7, 8), (0, 8, 9)]; s.add(V, [q if sg < 0 else q[::-1] for q in T_], [[uv[i] for i in (q if sg < 0 else q[::-1])] for q in T_], 'blade', False, False)
        def b2(x0, y0, x1, y1, w=.0026, t=.0022): bar(s, (X(y0), sg*(h+.0006), Z(x0)), (X(y1), sg*(h+.0006), Z(x1)), w, t, 'iron', N=(0, 1, 0))
        for a, y0, y1 in ((457.5, 253, 301), (472.5, 253, 301), (487, 253, 301), (502, 253, 301), (531.5, 253, 301), (607.5, 253, 301), (626, 253, 301), (737.5, 253, 301), (755.5, 253, 301), (823, 253, 293), (838, 253, 291), (853, 253, 287), (867.5, 253, 277), (882.5, 253, 268)): b2(a, y0, a, y1)
        for y0, xs in ((264.5, ((443, 626), (737.5, 893))), (276.5, ((443, 868),)), (289, ((443, 502), (607.5, 626), (737.5, 755.5)))): [b2(a, y0, b, y0) for a, b in xs]
    for (a, b), (c_, d) in zip(KOSHI, KOSHI[1:]): bar(s, (X(b), 0, Z(a)), (X(d), 0, Z(c_)), .0058, 2*h+.0052, 'iron', N=(0, 1, 0)); ball(s, (X(d), 0, Z(c_)), .0029, 'iron', 6, (1, 2.9, 1))
    bar(s, (X(250), 0, Z(428)), (X(250), 0, Z(938)), .0072, 2*h+.0052, 'iron', N=(0, 1, 0)); bar(s, (X(304), 0, Z(428)), (X(304), 0, Z(798)), .0068, 2*h+.0052, 'iron', N=(0, 1, 0))
    s.sweep([kaku(.0295*a, .0104*a, z) for a, z in ((.96, .006), (1, .007), (1, .0215), (.97, .0225))], 'iron'); s.sweep([s.oval(a, b, z) for a, b, z in ((.0330, .0165, .0018), (.0345, .0178, .0024), (.0345, .0178, .0046), (.0330, .0165, .0054))], 'gold')
    # 鍔：四角い組子
    def edge(k=1.):
        q = [(.0620, 0), (.0622, .020), (.0618, .0300), (.0600, .0335), (.0565, .0348), (.0545, .0362), (.0535, .0395), (.0515, .0432), (.0470, .0452), (.030, .0464), (0, .0466)]; q = q+[(-a, b) for a, b in q[-2::-1]]; q = q+[(a, -b) for a, b in q[-2:0:-1]]; return [(a*k, b*k) for a, b in q]
    zc, hh = -.0045, .0042; s.sweep([[(a, b, z) for a, b in edge(k)] for k, z in ((.885, zc-hh+.0008), (.90, zc-hh), (.985, zc-hh), (1, zc-hh+.001), (1, zc+hh-.001), (.985, zc+hh), (.90, zc+hh), (.885, zc+hh-.0008), (.885, zc-hh+.0008))], 'iron', cap=False)
    for a in (-.0465, -.0165, .0165, .0465): e_ = .0430 if abs(a) < .04 else .0410; bar(s, (a, -e_, zc), (a, e_, zc), .0028, 2*hh-.0014, 'iron')
    for b in (-.0325, -.0165, 0, .0165, .0325): e_ = .0585 if abs(b) < .02 else .0560; bar(s, (-e_, b, zc), (e_, b, zc), .0028, 2*hh-.0014, 'iron')
    s.sweep([s.oval(a, b, z) for a, b, z in ((.0310, .0175, zc-hh-.0010), (.0325, .0190, zc-hh), (.0325, .0190, zc+hh), (.0310, .0175, zc+hh+.0010))], 'iron')
    # 柄：生成りの布と、黒い鮫。柄頭の窓に結び、裂けた端が二筋
    HL = .278; s.grip('same', HL, .0218, .0150); s.ito('nuno', 9, .0062, lift=1.5, z0=-.030, z1=-HL+.036)
    s.sweep([s.oval(a, b, z) for a, b, z in ((.0232, .0164, -.0290), (.0246, .0178, -.0280), (.0246, .0178, -.0115), (.0234, .0166, -.0100))], 'iron'); [ball(s, (.003, sg*(s.hb(-.060)+.0030), -.060), .0036, 'gold', 8) for sg in (1, -1)]
    s.sweep([kaku(.0252*q, .0186*q, z, p=3.2) for q, z in ((.55, -HL-.0100), (.90, -HL-.0090), (.99, -HL-.0050), (1, -HL), (1, -HL+.030), (.96, -HL+.0315))], 'iron')
    for sg in (1, -1):
        window(s, [(-.0060, -.0060), (-.0060, .0060), (.0060, .0060), (.0060, -.0060)][::-1], -HL+.012, .0252, .0190, 'same', .0008) if False else None; s.sweep([kaku(.0068, .0002, 0, 4)]*0 or [[(a, sg*(.0190+q), -HL+.012+b) for a, b in ((-.0070*k, -.0070*k), (.0070*k, -.0070*k), (.0070*k, .0070*k), (-.0070*k, .0070*k))] for k, q in ((1.35, -.001), (1.35, .0010), (1.0, .0010), (.96, -.0012))], 'iron', smooth=False)
        ribbon(s, [(-.002, sg*.0200, -HL+.036), (-.001, sg*.0225, -HL+.024), (.004, sg*.0215, -HL+.012), (.016, sg*.0205, -HL+.010), (.027, sg*.0080, -HL+.010)], .0100, 'nuno')
    ball(s, (.0285, 0, -HL+.010), .0080, 'nuno', 10, (1, .9, 1.1))
    for dz, ln, sg in ((-.012, .088, 1), (.010, .070, -1)): ribbon(s, [(.029, sg*.002, -HL+.010), (.046, sg*.005, -HL+.010+dz*.5), (.062, sg*.004, -HL+.010+dz*1.1), (.029+ln, sg*.002, -HL+.010+dz*.9)], .0125, 'nuno', (.1, 1, 0)); ribbon(s, [(.026+ln, sg*.002, -HL+.011+dz*.92), (.040+ln, sg*.003, -HL+.006+dz*1.25)], .0062, 'nuno')
    # 鞘：黒塗りの桟と、破れ障子
    s.to = 'Sheath'; E = L+.022; a0, b0 = .0345, .0178; s.sa = lambda z: a0; s.sb = lambda z: b0; s.E = E; s.sweep([kaku(a0*k, b0*k, z) for k, z in ((.90, .0150), (1, .0160), (1, .12), (1, .40), (1, .66), (1, E-.012), (.9, E-.010))], 'kuro')
    s.sweep([kaku(a0*k, b0*k, z) for k, z in ((1.0, .0135), (1.06, .0140), (1.07, .0155), (1.07, .0300), (1.0, .0310))], 'iron'); s.sweep([kaku(a0*k, b0*k, z) for k, z in ((1.0, E-.047), (1.07, E-.046), (1.08, E-.043), (1.08, E-.004), (1.03, E+.003), (.80, E+.005))], 'iron')
    Zs = lambda x: .0135+(x-418)*(E-.0135)/(1272-418); Xs = lambda y: (y-501.5)*a0*2/77; im = unroll(F_, ((460, 479), (1222, 479)), ((460, 524.5), (1222, 524.5)), 460, 1222, False)[..., ::-1]/255; c = cv2.resize(im, (1024, 256), interpolation=cv2.INTER_AREA); q = (np.arange(1024)/1024*762+460)
    j0, j1 = int((568-460)/762*1024), int((628-460)/762*1024); w_ = j1-j0; c[:, j0:j1] = c[:, j1+110:j1+110+w_]      # 布に隠れた所は、先の紙で埋める
    pap = np.clip(c.mean(-1)*4-.9, 0, 1); s.tex('saya', 'saya', (np.clip(c*np.array([1.12, 1.03, .94]), 0, 1), (c.mean(-1)-cv2.GaussianBlur(c.mean(-1), (0, 0), 6))*.6, .55+.3*pap, np.zeros((256, 1024))))
    x0, x1, y0, y1 = 460, 1222, 479, 524.5
    for sg in (1, -1):
        fy = lambda x: sg*(b0*(1-(abs(x)/a0)**4.2)**(1/4.2)+.0003); G = [y0+(y1-y0)*i/8 for i in range(9)]; V = [(Xs(b), fy(Xs(b)), Zs(a)) for a in (x0, x1) for b in G]; Fq = [(i, i+1, i+10, i+9) for i in range(8)]; s.add(V, [q_ if sg > 0 else q_[::-1] for q_ in Fq], [[((y1-(G[i % 9]))/(y1-y0), i//9) for i in (q_ if sg > 0 else q_[::-1])] for q_ in Fq], 'saya', False, True)
        def b3(xa, ya, xb, yb, w=.0032, t=.0026): bar(s, (Xs(ya), fy(Xs(ya))+sg*.0002, Zs(xa)), (Xs(yb), fy(Xs(yb))+sg*.0002, Zs(xb)), w, t, 'kuro', N=(0, 1, 0))
        for a in (460, 474.5, 488, 502, 552, 621, 639.5, 752, 767.5, 784.5, 836, 887.5, 903, 918.5, 934.5, 1046, 1065, 1130.5, 1180.5, 1194.5, 1208, 1222): b3(a, y0, a, 501.5); b3(a, 501.5, a, y1)
        for yy, xs in ((479, ((460, 1222),)), (524.5, ((460, 1222),)), (501.5, ((460, 1222),)), (490, ((460, 621), (1130.5, 1222))), (513, ((460, 552), (621, 752), (1065, 1222)))): [b3(a, yy, b, yy) for a, b in xs]
    for t_, k in ((.0125, 1.10), (-.0125, 1.16)): zc_ = Zs(600); s.sweep([kaku(a0*q, b0*q, zc_+d, tilt=t_) for q, d in ((1.0, -.0095), (k, -.0088), (k, .0088), (1.0, .0095))], 'nuno', cap=False)
    return s
#MUEN>
#GUREN<
def tsume(s, base, d, ln, r, cell, curl, n=11, flat=.86, m=14):      # 太い爪：根元が太く、曲がって尖る
    P = []; p = np.array(base, float); d = np.array(d, float); d /= np.linalg.norm(d)
    for i in range(m+1): P.append(tuple(p)); d = d+np.array(curl)/m; d /= np.linalg.norm(d); p = p+d*ln/m
    s.tube(P, lambda q: r*max(.02, 1-q**1.35)**.95*(1+.018*math.sin(q*46)*(q < .7)), cell, n, flat, v=(.05, .95)); return P
def guren():      # 紅蓮の刀。設計図 art/raw/guren_sword.jpg, guren_sword_parts.jpg（食い違う所は設計図。目貫は部品図の鬼の爪）
    import guren_mask as GM
    u = .000956; Z = lambda x: (x-345)*u; L = Z(1098); s = Sword(.0165, L); F_ = 'guren_sword'; n, f = noise(256, 256, 7, 7, 4), noise(256, 256, 40, 40, 3)
    s.tex('iron', 0, (C('413e3c')*(.62+.62*n[..., None]+.16*f[..., None]), n*.8+f*.4, .36+.20*f, np.full((256, 256), .80))); s.tex('same', 1, t_same('a02a28', '4a1012')); s.tex('ito', 2, t_ito('2b2826', .75)); s.tex('rope', 3, t_rope(256, 256, '7a6550')); y, x = yx(256, 256); q = np.clip(1.15-np.hypot(x-128, y-128)/118, 0, 1)**1.3; s.tex('ember', 5, (mix(C('3a0905')[None, None]*np.ones((256, 256, 1)), C('ff6a1e')[None, None], q), n*0, n*0+.5, n*0)); s.tex('kuchi', 7, (mix(C('140807')[None, None]*np.ones((256, 256, 1)), C('8a2009')[None, None], q**2*.8), n*0, n*0+.8, n*0)); s.tex('kami', 6, flat(256, 256, 'd8cba8', .9, 0., .16, .3))
    a = GM.source('f').astype(np.float32)[..., ::-1]/255; a = cv2.resize(a, (256, 256), interpolation=cv2.INTER_AREA); l = a.mean(-1); hot = np.clip((a[..., 0]-a[..., 2]-.18)*4, 0, 1); s.tex('men', 4, (np.clip(a*.92, 0, 1), (l-cv2.GaussianBlur(l, (0, 0), 5))*1.2, .38+.2*(1-l), .75*(1-hot)))
    # 刀身：設計図の刃文は、溶けた岩が流れる線
    B = unroll(F_, ((388, 208), (420, 210), (500, 214), (620, 216), (700, 215), (780, 211), (860, 205), (940, 197), (1020, 186), (1060, 179), (1097, 171)), ((388, 249), (460, 252), (540, 254), (660, 253), (740, 249), (820, 244), (900, 235), (980, 225), (1020, 217), (1040, 210.5), (1060, 203), (1080, 190), (1097, 172)), 392, 1096, False)[..., ::-1]/255
    k0 = int(1024*Z(392)/L); c = cv2.resize(B, (1024-k0, 256), interpolation=cv2.INTER_AREA); c = np.concatenate([c[:, 6:6+k0][:, ::-1], c], 1); c[:8] = c[8:9]; c[-9:] = c[-10:-9]
    hot = np.clip((c[..., 0]-c[..., 2]-.14)*3.0, 0, 1); hz = cv2.GaussianBlur(hot, (0, 0), 6); l = c.mean(-1); gr = noise(256, 1024, 60, 14, 3); c = np.clip(c*1.05*(.92+.16*gr[..., None]), 0, 1); c = mix(c, C('ff4a0c')[None, None], hot**1.3*.60); c = np.clip(c+C('9a2406')*hz[..., None]*.42, 0, 1)
    s.tex('blade', 'blade', (c, (l-cv2.GaussianBlur(l, (0, 0), 7))*.8*(1-hot)-.35*hot, .22+.18*(1-l), .86*(1-hot)))
    w0 = (249-208)*u; s.blade(w0, w0*.96, .0082, hi=.10, kiss=.080, N=70); s.habaki('iron', w0*.5+.0032, .0072, Z(389))
    s.sweep([s.oval(.0290, .0135, z) for z in (.0010, .0018, .0040, .0048)], 'iron')
    # 鍔：四つ葉の鉄の板に、鬼の面。口と目の奥が燃える。角は刃の背の側へ立つ
    R0 = .0510; o_ = lambda a: R0*(1-.055*abs(math.sin(2*a))**6); s.ringplate(o_, lambda a: .0150, -.0060, .0005, 'iron', 72); s.ringplate(lambda a: o_(a)+.0008, lambda a: o_(a)-.0050, -.0074, .0026, 'iron', 72)
    k = .000465; put = lambda V: [(-(p[2]-96)*k, p[0]*k, .0010-(p[1]+6)*k*.60) for p in V]
    for nm, V, F, U, mt, dec in GM.build():
        if nm == 'oku': s.add([(-(p[2]-96)*k, p[0]*k*1.1, .0052) for p in V], [tuple(q) for q in F.tolist()], [[(.5, .5)]*len(q) for q in F.tolist()], 'kuchi'); continue
        V = np.array(V, float); F = np.array(F)
        if nm == 'tsuno': b = V[np.argmin(V[:, 2])]; V = V+(V[:, 1:2]+40)*[0, 1.1, 0]      # 角は刃の側へ寄せて曲げる
        U = np.array(U, float); cell = 'men' if nm in ('men', 'mimi') else 'ember' if nm == 'me' else 'kami' if nm == 'ha' else 'iron'; uv = [((266-V[i][2]+.5)/290, (97+V[i][0]+.5)/186) for i in range(len(V))]; ob = s.add(put(V), [tuple(q) for q in F.tolist()], [[uv[i] if cell == 'men' else (.5+(V[i][2]-104)/22, .5+(abs(V[i][0])-31)/40) if cell == 'ember' else (.5+V[i][0]/200, (V[i][2]+10)/240) for i in q] for q in F.tolist()], cell, True)
        rt = 2300/len(F) if nm == 'men' else 380/len(F) if nm == 'mimi' else .45 if nm in ('ha', 'me') else 1
        if rt < 1: d = ob.modifiers.new('d', 'DECIMATE'); d.ratio = rt; bpy.context.view_layer.objects.active = ob; bpy.ops.object.modifier_apply(modifier='d')
    # 柄：赤い鮫皮に、焦げた革の平巻き。鬼の爪の目貫
    HL = .250; s.grip('same', HL, .0192, .0136); s.ito('ito', 9, .0050, lift=1.35, z0=-.036, z1=-HL+.020)
    s.sweep([s.oval(a, b, z) for a, b, z in ((.0205, .0150, -.0310), (.0214, .0158, -.0300), (.0220, .0164, -.0070), (.0210, .0154, -.0060))], 'iron')
    for z in (-.0285, -.0095): s.tube([(.0222*math.cos(t), .0166*math.sin(t), z) for t in np.linspace(0, 2*PI, 33)], .0013, 'iron', 6)
    for sg in (1, -1):
        zc = -.082; hb = s.hb(zc)+.0018; ball(s, (0, sg*(hb+.0008), zc), .0078, 'iron', 9, (1., .50, 1.05)); s.tube([(0, sg*(hb+.0005), zc+.004), (0, sg*(hb+.0008), zc+.012)], .0056, 'iron', 8, .7); s.tube([(.0060*math.cos(t), sg*(hb+.0008+.0036*max(0, math.sin(t))), zc+.0125) for t in np.linspace(-.3, PI+.3, 9)], .0014, 'iron', 5)
        for dx, ln, lean in ((-.0060, .0170, -.0040), (-.0022, .0210, -.0014), (.0022, .0205, .0014), (.0060, .0160, .0045)): p = np.array([dx, sg*(hb+.0016), zc-.004]); s.tube([p, p+[lean*.5, sg*.0030, -ln*.34], p+[lean, sg*.0020, -ln*.68], p+[lean*1.1, -sg*.0012, -ln]], lambda q: .0025*(1-.35*q)*(1 if q < .62 else max(.05, (1-q)/.38)), 'iron', 6)
        p = np.array([.0066, sg*(hb+.001), zc+.002]); s.tube([p, p+[.0050, sg*.001, -.004], p+[.0062, -sg*.0022, -.012]], lambda q: .0026*(1-q)**.7+.0002, 'iron', 6)
        nail(s, 0, sg*(s.hb(-.05)+.0016), -.050, 0, sg, .0030, 'iron')
    # 柄頭：鉄の頭と、刃の側へ曲がる鬼の爪
    s.sweep([s.oval(.0212*q, .0158*q, z) for q, z in ((.55, -HL-.0135), (.88, -HL-.0110), (1.0, -HL-.0045), (1.06, -HL+.004), (1.06, -HL+.018), (1.10, -HL+.0190), (1.10, -HL+.0225), (1.00, -HL+.0232))], 'iron')
    for sg in (1, -1): s.tube([(.0105*math.cos(t)-.001, sg*(.0163*math.sqrt(max(.05, 1-((.0105*math.cos(t)-.001)/.0225)**2))+.0004), -HL+.009+.0080*math.sin(t)) for t in np.linspace(0, 2*PI, 21)], .0015, 'iron', 6); s.tube([(-.004, sg*.0170, -HL+.007), (.002, sg*.0185, -HL+.014), (.003, sg*.0165, -HL+.027)], lambda q: .0034*(1-.35*q), 'ito', 7, .7)
    s.sweep([s.oval(a, b, z, 20, cx=.0105) for a, b, z in ((.0135, .0120, -HL-.0165), (.0142, .0128, -HL-.0125), (.0130, .0118, -HL-.006))], 'iron'); tsume(s, (.0080, 0, -HL-.0080), (.55, 0, -1), .052, .0128, 'iron', (1.45, 0, .05), 12)
    # 鞘：割れた岩肌。ひびの奥を溶岩が流れる
    E = .738; X_ = lambda z: 345+z/u*(1075-345)/(E/u); xs = [(x, a, b) for x, a, b in ((350, 411, 461), (375, 413, 463), (515, 420, 470), (590, 421, 473), (710, 422, 471), (790, 418, 467), (870, 411, 460), (950, 402, 451), (1030, 390, 441), (1052, 387, 437))]
    G_ = unroll(F_, [(x, a+3) for x, a, _ in xs], [(x, b-3) for x, _, b in xs], 350, 1050, True)[..., ::-1]/255; c = cv2.resize(G_, (1024, 256), interpolation=cv2.INTER_AREA); q_ = lambda x: int((x-350)/700*1024)
    for a_, b_, sfrom in ((410, 520, 600), (566, 588, 700), (348, 364, 640), (836, 862, 930)): A_, B_ = max(0, q_(a_)), q_(b_); src = c[:, q_(sfrom):q_(sfrom)+B_-A_].copy(); w = np.minimum(1, np.minimum(np.arange(B_-A_)+1, np.arange(B_-A_)[::-1]+1)/9)[None, :, None]; c[:, A_:B_] = c[:, A_:B_]*(1-w)+src*w      # 縄と輪の下も岩肌で続ける
    hot = np.clip((c[..., 0]-c[..., 2]-.20)*2.8, 0, 1)*(c[..., 0] > .42); l = c.mean(-1); hz = cv2.GaussianBlur(hot, (0, 0), 7); c = np.clip(c*1.06, 0, 1); c = mix(c, C('ff6a1c')[None, None], hot**1.3*.5); c = np.clip(c+C('8a2408')*hz[..., None]*.35, 0, 1); hh = cv2.GaussianBlur(l*(1-hot), (0, 0), 2.); s.tex('saya', 'saya', (c, hh*2.2-.8*hot, .62+.2*(1-l)-.1*hot, .12*(1-hot)))
    lo = cv2.GaussianBlur(np.clip(l*2.2, 0, 1)*(1-cv2.dilate(hot.astype(np.float32), np.ones((5, 5)))), (0, 0), 5); lo = (lo-lo.mean())*2.; pr = lambda t, q: 1+.055*float(np.clip(lo[min(255, int(abs(1-(t % (2*PI))/PI)*0+255*(1-math.cos(t))/2)), min(1023, int(q*1023))], -1, 1))
    s.saya('saya', .0246, .0158, .0238, .0146, 40, prof=pr, end=E, N=100)
    s.sweep([s.oval(.0262*k_, .0174*k_, z, 32, cx=-.001) for k_, z in ((.93, .0060), (1.0, .0072), (1.0, .0215), (.95, .0228))], 'iron'); s.sweep([s.oval(.0205, .0112, z, 24) for z in (.0052, .0064)], 'iron')
    zb = lambda px: (px-345)*u*E/((1075-345)*u)
    for px in (575, 849): s.band(zb(px), .0085, 'iron', 1.12, .0012)
    s.band(zb(462), .0070, 'iron', 1.10, .0012)
    # 縄：二か所の巻きと、背へ渡した結び、ほつれた四つの端
    r = .0040; s.coil(zb(425), 4, r, 'rope', 1.03); s.coil(zb(480), 4, r, 'rope', 1.03); z0, z1 = zb(428), zb(506); xb = lambda z: -(s.sa(z)+.0105)-.001
    s.tube([(xb(z)+.0030*math.cos(t), .0072*math.sin(t), z) for t, z in ((2*PI*9*q, z0+(z1-z0)*q) for q in np.linspace(0, 1, 9*12+1))], r, 'rope', 7); s.tube([(xb(z)+.002, 0, z) for z in np.linspace(z0-.004, z1+.004, 6)], .0058, 'rope', 8)
    for sg in (1, -1): s.tube([(xb(z0)+.004, sg*.004, z0-.002), (-.008, sg*(s.sb(z0)+.0060), z0+.014), (-.004, sg*(s.sb(z0)+.0072), (z0+z1)/2), (-.009, sg*(s.sb(z1)+.0058), z1-.016), (xb(z1)+.004, sg*.004, z1+.002)], r*1.02, 'rope', 8)
    for z, dz, dx, sy in ((z0, -.046, -.024, .0035), (z0, -.047, -.004, -.0045), (z1, .046, -.022, -.0035), (z1, .047, -.003, .0045)):
        P = [(xb(z)+.003, sy*.6, z), (xb(z)+.002+dx*.10, sy*1.2, z+dz*.35), (xb(z)+.002+dx*.45, sy*1.5, z+dz*.70), (xb(z)+.002+dx, sy*1.6, z+dz)]; s.tube(P, .0039, 'rope', 8); d = np.array(P[-1])-np.array(P[-2]); s.fur(lambda q, p=P[-1], d=d: (p, d), 'rope', 26, .0125, .0028, .16, .0008)
    for sg in (1, -1): kamishide(s, .006, s.sb(.1)+.0085, zb(440), 1, 4, .0125, .0110, .0070) if sg > 0 else kamishide(s, .006, -(s.sb(.1)+.0085), zb(440), -1, 4, .0125, .0110, .0070); kamishide(s, .006, sg*(s.sb(.1)+.0085), zb(494), sg, 4, .0125, .0110, .0070)
    # 鐺：鉄の受けと、背へ反る大きな爪
    ze = E-.040; m = 40; tq = lambda t: .012*math.cos(2*t)+.006*math.cos(5*t); s.sweep([[(s.sa(ze)*k_*math.cos(t)-.001, s.sb(ze)*k_*math.sin(t), ze+dz+tq(t)*w) for t in (2*PI*i/m for i in range(m))] for k_, dz, w in ((1.0, 0, 1), (1.13, .0012, 1), (1.15, .016, .5), (1.12, .034, 0), (1.0, .046, 0), (.72, .054, 0))], 'iron')
    for sg in (1, -1): s.tube([(-.004+.0095*math.cos(t), sg*(s.sb(ze)*1.15*math.sqrt(max(.1, 1-((-.004+.0095*math.cos(t))/.028)**2))+.0006), ze+.017+.0085*math.sin(t)) for t in np.linspace(-.6, 1.55*PI, 17)], lambda q: .0022*(1-.5*q), 'iron', 6)
    tsume(s, (.0010, 0, E-.012), (-.35, 0, 1), .078, .0205, 'iron', (-1.05, 0, .10), 14, .74); return s
#GUREN>
#KAERI<
def nuki(f, box, tol=7):      # 設計図から、暗い無地の外側を抜く。返り値は 絵(RGB 0〜1), 形
    i = cv2.imread(f'{ROOT}/art/raw/{f}.jpg'); h, w = i.shape[:2]; m = np.zeros((h+2, w+2), np.uint8); b = cv2.GaussianBlur(i, (3, 3), 0)
    for p in ((3, 3), (w-4, h-4), (3, h-4), (w-4, 3), (w//2, h//2)): cv2.floodFill(b, m, p, 0, (tol,)*3, (tol,)*3, 4 | (255 << 8) | cv2.FLOODFILL_FIXED_RANGE | cv2.FLOODFILL_MASK_ONLY)
    k = (m[1:-1, 1:-1] == 0).astype(np.uint8); x0, y0, x1, y1 = box; q = np.zeros_like(k); q[y0:y1, x0:x1] = k[y0:y1, x0:x1]; return i[..., ::-1].astype(np.float32)/255, q
def bleed(c, k):      # 形の外へ、いちばん近い色を広げる（継ぎ目に背景が出ない）
    _, lb = cv2.distanceTransformWithLabels(1-k, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL); ys, xs = np.nonzero(k); t = np.zeros((lb.max()+1, 2), int); t[lb[ys, xs]] = np.c_[ys, xs]; q = t[lb]; return c[q[..., 0], q[..., 1]]
def kiri(s, k, pos, uv, thick, cell, step=14, eps=.9, inset=2.5, fine=False):      # 形をそのまま切り抜いた、両面の板。thick(x, y): 半分の厚み
    from mathutils.geometry import delaunay_2d_cdt as cdt; from mathutils import Vector
    out_ = lambda m, e: [cv2.approxPolyDP(c, e, True)[:, 0].astype(float) for c in cv2.findContours(m, cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE)[0] if cv2.contourArea(c) > 12]
    if fine: o1 = out_; out_ = lambda m, e: [(c+.5)/4-.5 for c in o1((cv2.GaussianBlur(cv2.resize(m*255, None, fx=4, fy=4, interpolation=cv2.INTER_LINEAR), (0, 0), 3.2) > 118).astype(np.uint8), e*4)]      # 縁のぎざぎざを取り、刃の角を立てる
    P, E_ = [], []; A_ = out_(k, eps); n0 = 0
    for r in A_: b = len(P); P += [tuple(p) for p in r]; E_ += [(b+i, b+(i+1) % len(r)) for i in range(len(r))]
    n0 = len(P); d = cv2.distanceTransform(k, cv2.DIST_L2, 5)
    for r in out_((d > inset).astype(np.uint8), eps): b = len(P); P += [tuple(p) for p in r]; E_ += [(b+i, b+(i+1) % len(r)) for i in range(len(r))]
    P += [(x+(step/2 if j % 2 else 0), y) for j, y in enumerate(range(0, k.shape[0], step)) for x in range(0, k.shape[1]-step, step) if d[y, min(k.shape[1]-1, int(x+(step/2 if j % 2 else 0)))] > inset+step*.45]
    V, _, F, ov, *_ = cdt([Vector(p) for p in P], E_, [], 0, 1e-4); rim = [any(i < n0 for i in o) for o in ov]; F = [f for f in F if k[min(k.shape[0]-1, int(round(sum(V[i].y for i in f)/3))), min(k.shape[1]-1, int(round(sum(V[i].x for i in f)/3)))]]
    n = len(V); h = [0. if rim[i] else thick(v.x, v.y) for i, v in enumerate(V)]; W = [(*pos(v.x, v.y, h[i])[:1], h[i], pos(v.x, v.y, h[i])[1]) for i, v in enumerate(V)]; back = {i: (i if rim[i] else n+i) for i in range(n)}; W += [(a, -b, c) for a, b, c in W]
    FF = [tuple(f) for f in F]+[tuple(back[i] for i in reversed(f)) for f in F]; U = [uv(v.x, v.y) for v in V]*2; used = sorted({i for f in FF for i in f}); ix = {i: j for j, i in enumerate(used)}
    o = s.add([W[i] for i in used], [tuple(ix[i] for i in f) for f in FF], [[U[i] for i in f] for f in FF], cell, False)
    if fine:
        rs = {ix[i] for i in used if i < n and rim[i]}
        for e in o.data.edges: e.use_edge_sharp = e.vertices[0] in rs and e.vertices[1] in rs
    return o
def kaeribi():      # 返り灯。海坊主の刀。設計図 art/raw/kaeribi_sword.jpg, kaeribi_sword_parts.jpg。+x=刃の側、背は砕ける波
    u = .00098; Z = lambda x: (x-440)*u; L = Z(1298); s = Sword(0., L); n, f = noise(256, 256, 7, 7, 4), noise(256, 256, 40, 40, 3); y, x = yx(256, 256)
    a_, b_ = noise(256, 256, 5, 5, 5), noise(256, 256, 22, 22, 4); q = np.clip((a_*.7+b_*.5-.60)*3.0, 0, 1); q2 = np.clip((b_-.60)*5, 0, 1)*q
    s.tex('sabi', 0, (mix(mix(C('625853')[None, None]*(.75+.5*b_[..., None]), C('9a5636')[None, None]*(.7+.6*b_[..., None]), q), C('c47a4a')[None, None], q2*.6), a_*.5+b_*.9, .62+.2*q, .45*(1-q))); s.tex('wood', 1, t_wood(256, 256, 'c9bfae', '7a7064')); s.tex('nawa', 2, t_rope(256, 256, 'c0a478'))
    a_, b_ = noise(256, 256, 4, 4, 5), noise(256, 256, 26, 26, 3); q = np.clip((a_-.45)*2.4, 0, 1); s.tex('cu', 3, (mix(C('6a3626')[None, None]*(.7+.6*b_[..., None]), C('a35a38')[None, None]*(.8+.4*b_[..., None]), q), a_*.4+b_*.6, .42+.2*b_, .60+0*a_)); s.tex('kai', 5, t_bone(256, 256, 'c2b9a2', '5a5344'))
    q = np.clip(1.1-np.hypot(x-128, y-128)/120, 0, 1); s.tex('tama', 6, (mix(C('2c7a4a')[None, None]*np.ones((256, 256, 1)), C('8fd8a0')[None, None], q**1.5*.7), n*.2, n*0+.12, n*0+.1)); s.tex('fune', 7, t_wood(256, 256, '7a664e', '2e251b'))
    pi_ = cv2.imread(f'{ROOT}/art/raw/kaeribi_sword_parts.jpg')[172:300, 1070:1190, ::-1].astype(np.float32)/255; g = cv2.resize(pi_, (256, 256), interpolation=cv2.INTER_CUBIC); g = np.rot90(g, 1); fl = np.clip(.10+1.05*np.exp(-((y-128)/62)**2-((x-105)/85)**2), 0, 1)
    g = mix(mix(C('7a2c08')[None, None]*np.ones((256, 256, 1)), C('ff8a22')[None, None], st(.12, .55, fl*(.75+.5*n))), C('ffd468')[None, None], st(.70, 1.05, fl*(.8+.4*n))); s.tex('ember', 4, (g, n*0, n*0+.25, n*0))
    # 刀身：波ごと、設計図の形に切り抜く
    I, k = nuki('kaeribi_sword', (463, 84, 1301, 312)); nb, lb, sz, _ = cv2.connectedComponentsWithStats(k); k = (lb == 1+int(np.argmax(sz[1:, 4]))).astype(np.uint8)
    top0 = 196; k[:, :530] = 0; k[212:, :566] = 0; X, Y = np.meshgrid(np.arange(I.shape[1]), np.arange(I.shape[0])); wv = lambda a: np.where(a < 530, top0, np.where(a < 548, 197, 206))
    k[(X >= 452) & (X < 567) & (Y > wv(X)) & (Y < np.where(X < 484, 290, np.where(X < 512, 280, 280+24*np.clip((X-512)/30, 0, 1)**1.8)))] = 1; k = cv2.morphologyEx(k, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8)); k = cv2.morphologyEx(k, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)); k[Y > np.interp(X, (440, 540, 700, 880, 1000, 1060, 1120, 1180, 1240, 1300), (305, 305, 304.5, 300, 291, 282, 268, 246, 206, 140))] = 0; ff = k.copy(); cv2.floodFill(ff, np.zeros((k.shape[0]+2, k.shape[1]+2), np.uint8), (0, 0), 1); k = k | (1-ff)
    J = I.copy(); 
    for a in range(450, 566): J[:, a] = I[:, 640]; J[270:312, a] = I[270:312, 580+(a % 40)]
    gl = lambda a: float(np.interp(a, (560, 700, 850, 1000, 1095), (243, 241, 237.5, 228, 214.5)))      # 琥珀の玻璃の、芯の線
    for a in range(450, 566): c_ = J[:, a]; c_[222:266] = np.array([np.interp(np.arange(222, 266), (222, 265), (c_[218, e], c_[268, e])) for e in range(3)]).T
    J[180:274, 450:566] = (C('222838')*np.ones((94, 116, 3), np.float32))*(.90+.20*cv2.resize(noise(94, 116, 20, 5, 3), (116, 94))[..., None]); J[180:200, 450:536] *= 1.35; w_ = np.clip((X[180:216, 532:566]-532)/14, 0, 1)[..., None]*np.clip((216-Y[180:216, 532:566])/7, 0, 1)[..., None]; J[180:216, 532:566] = J[180:216, 532:566]*(1-w_)+I[180:216, 532:566]*w_; x0, x1, y0, y1 = 452, 1300, 86, 308; B = bleed(J, cv2.erode(k, np.ones((3, 3), np.uint8)))[y0:y1, x0:x1]; c = np.clip(cv2.resize(B, (1024, 256), interpolation=cv2.INTER_AREA)*1.12, 0, 1); hot = np.clip((c[..., 0]-c[..., 2]-.22)*3.2, 0, 1); hz = cv2.GaussianBlur(hot, (0, 0), 6); l = c.mean(-1); c = np.clip(mix(c, C('ffa030')[None, None], hot*.40)+C('8a3a08')*hz[..., None]*.30, 0, 1)
    yy = np.linspace(y0, y1, 256)[:, None]*np.ones((1, 1024)); nami = st(212, 190, yy+np.interp(np.linspace(x0, x1, 1024), (900, 1100, 1300), (0, 18, 60))[None]*.6)*(l > .30); s.tex('blade', 'blade', (c, (l-cv2.GaussianBlur(l, (0, 0), 7))*1.1-hot*.3, .20+.16*(1-l)+.25*nami, .72*(1-hot)*(1-.85*nami)))
    pos = lambda a, b, h=0: ((b-241)*u, Z(a)); uv = lambda a, b: ((b-y0)/(y1-y0), (a-x0)/(x1-x0)); d = cv2.distanceTransform(k, cv2.DIST_L2, 5); bot = np.array([np.nonzero(k[:, a])[0].max() if k[:, a].any() else 0 for a in range(k.shape[1])])
    def th(a, b): i = min(k.shape[1]-1, int(a)); r = d[int(b), i]; w = .0066*(1-.45*max(0, (a-900)/400)); lo = max(0, bot[i]-b)/52; hi = min(1, (r/11))**.55; return w*max(.05, min(1., lo if lo < 1 else 1, hi))
    kiri(s, k, pos, uv, th, 'blade', 16)
    # 玻璃：九つに仕切られた琥珀。刃の両面で光る
    sg_ = np.array([564, 607.5, 666, 722, 780, 839, 895.5, 952.5, 1010, 1064]); hw = 12.5
    for a, b in zip(sg_, sg_[1:]):
        for sd in (1, -1):
            V, F, U = [], [], []; m = 5; sec = ((-1, 0), (-.92, .55), (-.5, .95), (0, 1.1), (.5, .95), (.92, .55), (1, 0))
            for i in range(m): p = a+2+(b-a-4)*i/(m-1); e = .55 if i in (0, m-1) else 1; V += [((gl(p)+t*hw-241)*u, sd*(.0058*(1-.45*max(0, (p-900)/400))+.0040*q_*e), Z(p)) for t, q_ in sec]; U += [uv(p, gl(p)+t*(hw-3)) for t, _ in sec]
            for i in range(m-1): F += [(i*7+j, i*7+j+1, i*7+j+8, i*7+j+7) for j in range(6)]
            F += [tuple(range(7))[::-1], tuple((m-1)*7+j for j in range(7))]; s.add(V, F, [[U[i] for i in f_] for f_ in F], 'blade', False)
    fr = lambda p, h=.0060: h*(1-.45*max(0, (p-900)/400))
    for sd in (1, -1):
        for t in (-1, 1): s.tube([((gl(p)+t*(hw+1.6)*(1 if p < 1062 else max(.0, (1098-p)/36))-241)*u, sd*fr(p, .0066), Z(p)) for p in [*np.linspace(560, 1062, 14), 1074, 1086, 1097]], .0021, 'sabi', 6)
        for p in sg_: s.tube([((gl(p)+t*(hw+1)-241)*u, sd*(fr(p, .0058)+.0040*(1-t*t)+.0008), Z(p)) for t in (-1, -.5, 0, .5, 1)], .0019, 'sabi', 5)
    s.nb = len(s.parts['Blade'])
    # 鍔：四つ爪の錨。背と刃の側へ大きな爪、その左右へ小さな爪、刀の両面に矢の爪
    s.sweep([s.oval(a, b, z, 24) for a, b, z in ((.030, .017, -.024), (.034, .021, -.022), (.036, .023, -.002), (.031, .018, .004))], 'sabi'); s.sweep([s.oval(a, b, z, 24) for a, b, z in ((.046, .0125, .002), (.048, .0145, .004), (.048, .0145, .020), (.046, .0125, .022))], 'sabi')
    def tsume_(ph, R_, zt, r, dy=0.):      # 爪：付け根から外へ張り出し、切先の側へ曲がって、矢じりで終わる
        e = np.array([math.cos(ph), math.sin(ph), 0]); a3 = np.array([0, 0, 1.]); P = np.array([e*.022+a3*-.012, e*R_*.55+a3*-.030, e*R_*1.02+a3*-.010, e*R_*1.06+a3*zt*.45, e*R_*.93+a3*zt*.62]); B_ = np.array([[math.comb(4, i)*(1-t)**(4-i)*t**i for i in range(5)] for t in np.linspace(0, 1, 15)]) @ P
        s.tube(B_, lambda q: r*(1.25-.55*q), 'sabi', 6); dr = B_[-1]-B_[-2]; dr /= np.linalg.norm(dr); sd = np.cross(dr, np.cross(e, a3)); w = r*1.9; tip = B_[-1]+dr*r*4.4; N_ = np.cross(dr, sd)
        V = [B_[-1]+dr*r*1.1+N_*r*.75, B_[-1]+dr*r*1.1-N_*r*.75, tip, B_[-1]+sd*w-dr*r*1.2, B_[-1]-sd*w-dr*r*1.2, B_[-1]+dr*r*-.2]; s.add([tuple(v) for v in V], [(0, 2, 3), (0, 4, 2), (1, 3, 2), (1, 2, 4), (0, 3, 5), (1, 5, 3), (0, 5, 4), (1, 4, 5)], [[(.2, .2), (.8, .5), (.5, .9)]]*8, 'sabi', False, False)
    tsume_(0, .128, .082, .0118); tsume_(PI, .128, .082, .0118)
    for a in (.50, -.50, PI-.50, PI+.50): tsume_(a, .096, .082, .0078)
    for sd in (1, -1):
        s.tube([(.001, sd*.021, -.012), (.001, sd*.0235, .010), (.001, sd*.0180, .050), (.001, sd*.0115, .096)], lambda q: .0112*(1-.42*q), 'sabi', 6, bend=False); V = [(0, sd*.0165, .096), (0, sd*.0065, .096), (.0005, sd*.0085, .131), (.019, sd*.0085, .084), (-.019, sd*.0085, .084)]; s.add(V, [(0, 2, 3), (0, 4, 2), (1, 3, 2), (1, 2, 4), (0, 3, 1), (0, 1, 4)], [[(.2, .2), (.8, .5), (.5, .9)]]*6, 'sabi', False, False)
    g_ = np.random.default_rng(4)
    def fuji(p, N_, r):      # フジツボ：口の開いた小さな山
        N_ = np.array(N_, float); N_ /= np.linalg.norm(N_); a = np.cross(N_, (.3, .2, .9)); a /= np.linalg.norm(a); b = np.cross(N_, a); p = np.array(p, float); m = 7; s.sweep([[tuple(p+N_*r*h+(a*math.cos(t)+b*math.sin(t))*r*q) for t in (2*PI*i/m for i in range(m))] for h, q in ((-.4, 1.05), (.25, .92), (.85, .58), (.80, .34), (.30, .22))], 'kai', bend=False)
    for a, r_ in ((.10, .0062), (-.08, .0048)): fuji((-.1215*math.cos(a), .010 if a > 0 else -.009, .028), (-.6, 1 if a > 0 else -1, 0), r_); fuji((.120*math.cos(a), .010 if a > 0 else -.009, .020), (.6, 1 if a > 0 else -1, 0), r_*.8)
    # 柄：白い流木に、船の縄を荒く巻く
    HL = .238; s.grip('wood', HL, .0186, .0150)
    def maki(z0, z1, t, ph=0., sg=1, r=.0032): s.tube([((s.ha(z)+r*.7)*math.cos(a), sg*(s.hb(z)+r*.7)*math.sin(a), z) for a, z in ((ph+2*PI*t*q, z0+(z1-z0)*q) for q in np.linspace(0, 1, int(t*14)+2))], r, 'nawa', 6)
    maki(-.030, -.050, 3); maki(-.050, -.108, 2, .4); maki(-.060, -.112, 1.5, 2.2, -1); maki(-.108, -.128, 3, .2); maki(-.128, -.200, 2.5, .8); maki(-.140, -.205, 1.5, .5, -1); maki(-.204, -.226, 3.3, 0)
    s.tube([(.018, .006, -.046), (.030, .006, -.047), (.046, .004, -.044), (.060, .003, -.046)], .0030, 'nawa', 6); s.tube([(.058, .003, -.046), (.066, .003, -.046), (.072, .003, -.045)], lambda q: .0040*(1-.5*q), 'nawa', 6)
    # 柄頭：海坊主の角灯。赤銅の籠の中で、火が燃える
    z0 = -HL; ro = lambda r, z, nn=24: [(r*math.cos(2*PI*i/nn), r*math.sin(2*PI*i/nn), z0-z) for i in range(nn)]
    s.sweep([ro(*q) for q in ((.021, -.010), (.0235, -.008), (.0235, .004), (.030, .006), (.034, .010), (.034, .016))], 'cu'); s.sweep([ro(*q) for q in ((.034, .014), (.0445, .015), (.046, .017), (.046, .022), (.044, .024), (.034, .024))], 'cu')
    s.sweep([ro(r, z, 20) for r, z in ((.030, .023), (.0345, .025), (.0350, .060), (.0345, .096), (.030, .098))], 'ember'); s.sweep([ro(*q) for q in ((.034, .097), (.046, .098), (.0475, .100), (.0475, .105), (.045, .108), (.034, .120), (.022, .131), (.017, .133), (.017, .139), (.010, .142), (.004, .143))], 'cu')
    for i in range(8): t = 2*PI*(i+.5)/8; s.tube([(.0425*math.cos(t), .0425*math.sin(t), z0-z) for z in (.020, .060, .102)], .0022, 'cu', 5); nail(s, .0466*math.cos(t), .0466*math.sin(t), z0-.0195, math.cos(t), math.sin(t), .0032, 'cu'); nail(s, .0238*math.cos(t), .0238*math.sin(t), z0+.002, math.cos(t), math.sin(t), .0026, 'cu') if i % 2 else None
    for z in (.044, .076): s.tube([(.0440*math.cos(t), .0440*math.sin(t), z0-z) for t in np.linspace(0, 2*PI, 25)], .0021, 'cu', 5)
    s.tube([(.0140*math.cos(t), 0, z0-.1465-.0085*math.sin(t)) for t in np.linspace(0, 2*PI, 17)], .0020, 'cu', 5); ball(s, (0, 0, z0-.146), .0058, 'cu', 8)
    # 鞘：古い小舟。船板の胴、へさき、網、縄、浮き玉
    s.to = 'Sheath'; I2, k2 = nuki('kaeribi_sword', (486, 398, 1303, 690)); Y0 = 556; X0, X1, V0, V1 = 484, 1304, 396, 692; P2 = lambda b: (b-Y0)*u; U2 = lambda a, b: ((b-V0)/(V1-V0), (a-X0)/(X1-X0))
    top = lambda a: float(np.interp(a, (484, 540, 700, 860, 1000, 1060, 1120, 1180, 1220, 1250, 1300), (499, 501, 504, 503, 499, 492, 480, 466, 452, 436, 402))); bot2 = lambda a: float(np.interp(a, (484, 600, 760, 880, 1000, 1080, 1140, 1180, 1215, 1245, 1270, 1285, 1300), (625, 626, 627, 622, 615, 608, 596, 582, 558, 526, 486, 456, 406))); hb = lambda a: float(np.interp(a, (484, 560, 760, 960, 1120, 1220, 1270, 1300), (.026, .029, .031, .029, .023, .015, .0095, .006)))
    kk = cv2.dilate(((cv2.absdiff(cv2.GaussianBlur(I2, (0, 0), 1.), np.zeros_like(I2)).max(-1) > .23)).astype(np.uint8), np.ones((3, 3), np.uint8)) & k2; J2 = I2.copy(); pl = np.zeros(k2.shape, np.uint8)
    for a, b, r in ((615, 495, 25), (930, 608, 34), (970, 580, 24)): cv2.circle(pl, (a, b), r, 1, -1)
    pl[398:492, 560:700] = 1; pl[:, :532] |= ((X[:, :532] < 530) & (np.abs(Y[:, :532]-Y0) < 140)).astype(np.uint8); by = np.array([bot2(a) for a in range(I2.shape[1])]); ty = np.array([top(a) for a in range(I2.shape[1])]); ins = ((Y > ty+1) & (Y < by-1) & (X > 486) & (X < 1302)).astype(np.uint8)
    for a in range(484, 530): J2[:, a] = J2[:, 1040-a+60]      # 爪の下になる所は、先の板を写す
    pl[:, :532] = 0; J2 = cv2.inpaint((np.clip(J2, 0, 1)*255).astype(np.uint8), pl & ins, 5, cv2.INPAINT_TELEA).astype(np.float32)/255; net = (k2 > 0) & (Y >= by-1) & (pl == 0) & (((X > 574) & (X < 735)) | ((X > 985) & (X < 1085))) & (I2.max(-1) > .27); net = net.astype(np.uint8)
    C2 = bleed(J2, ((cv2.erode(ins, np.ones((3, 3), np.uint8)) | net) & (1-pl*(1-ins))).astype(np.uint8)); c = np.clip(cv2.resize(C2[V0:V1, X0:X1], (1024, 256), interpolation=cv2.INTER_AREA)*1.38, 0, 1); l = c.mean(-1); s.tex('saya', 'saya', (c, (l-cv2.GaussianBlur(l, (0, 0), 6))*2.0, .84-.1*l, l*0))
    m = 26; sec = [(math.copysign(abs(math.cos(t))**(2/3.0), math.cos(t)), math.copysign(abs(math.sin(t))**(2/2.4), math.sin(t))) for t in (2*PI*i/m for i in range(m))]; al = np.r_[np.linspace(468, 1180, 35), np.linspace(1195, 1300, 14)]; V, F, U = [], [], []
    for a in al:
        tp, bt = top(a), bot2(a); V += [(P2((tp+bt)/2+(bt-tp)/2*p), hb(a)*q, Z(a)) for p, q in sec]; U += [U2(a, (tp+bt)/2+(bt-tp)/2*p*.97) for p, _ in sec]
    for j in range(len(al)-1): F += [(j*m+i, j*m+(i+1) % m, (j+1)*m+(i+1) % m, (j+1)*m+i) for i in range(m)]
    F += [tuple(range(m))[::-1], tuple((len(al)-1)*m+i for i in range(m))]; s.add(V, F, [[U[i] for i in f_] for f_ in F], 'saya', False)
    obi = lambda a0, a1, k_=1.03, t0=0., t1=2*PI, nn=30, o=.0: [(P2((top(a)+bot2(a))/2)+((bot2(a)-top(a))/2*u*k_+o)*math.copysign(abs(math.cos(t))**(2/3.), math.cos(t)), (hb(a)*k_+o)*math.copysign(abs(math.sin(t))**(2/2.4), math.sin(t)), Z(a)) for t, a in ((t0+(t1-t0)*q, a0+(a1-a0)*q) for q in np.linspace(0, 1, nn))]
    # 口金と、鋲で留めた鉄の帯。舟べりと、水押し（へさきの太い柱）
    s.sweep([obi(a, a, k_, nn=29)[:-1] for a, k_ in ((470, .84), (462, .88), (463, 1.05), (497, 1.05), (499, .98))], 'sabi', bend=False, cap=False); s.sweep([obi(a, a, .87, nn=29)[:-1] for a in (466, 469)], 'blade', bend=False, v=(.02, .03), u=(.55, .56))
    for sd in (1, -1):
        for b in (512, 556, 602): nail(s, P2(b), sd*hb(480)*1.03, Z(480), 0, sd, .0052, 'sabi')
        for a, b in ((797, 538), (825, 540), (848, 560), (793, 585), (822, 588), (888, 528), (1128, 530), (1128, 548), (1032, 520)): nail(s, P2(b), sd*hb(a)*.985, Z(a), 0, sd, .0030, 'sabi')
        s.tube([(P2(top(a)+4), sd*(hb(a)*.62+.001), Z(a)) for a in np.linspace(516, 1262, 26)], .0040, 'fune', 6, 1.1)
    st_ = [(1168, 586), (1200, 566), (1232, 540), (1256, 506), (1274, 470), (1287, 436), (1298, 402)]
    for i_, (w, t) in enumerate(((.0105, .0125),)):
        rr = []
        for i, (a, b) in enumerate(st_): p = np.array([P2(b), Z(a)]); q0, q1 = st_[max(0, i-1)], st_[min(len(st_)-1, i+1)]; d_ = np.array([P2(q1[1])-P2(q0[1]), Z(q1[0])-Z(q0[0])]); d_ /= np.linalg.norm(d_); nn = np.array([d_[1], -d_[0]]); h_ = min(1, .45+.25*i); ww = w*(1+.35*i/6); rr.append([(p[0]+nn[0]*ww*e, t*h_*g__, p[1]+nn[1]*ww*e) for e, g__ in ((1, .7), (.7, 1), (-1, 1), (-1, -1), (.7, -1), (1, -.7))])
        s.sweep(rr, 'fune', bend=False, smooth=False)
    # 縄：三か所。斜めに交わる所もある
    r = .0040
    for a0, a1 in ((541, 548), (550, 556), (559, 566), (568, 560), (530, 574), (740, 746), (748, 754), (898, 906), (909, 916), (920, 926), (888, 942), (944, 890)): s.tube(obi(a0, a1, 1.0, .3, .3+2*PI, 30, r*.8), r, 'nawa', 6, bend=False)
    def lin(L_, r_=.0030): s.tube([(P2(b), y_, Z(a)) for a, b, y_ in L_], r_, 'nawa', 6, bend=False)
    lin([(562, 566, .034), (580, 590, .036), (600, 612, .035), (640, 632, .022), (690, 632, .012), (740, 622, .030)], .0024); lin([(770, 624, .020), (800, 640, .010), (832, 643, .006), (868, 630, .018), (892, 612, .032)], .0026); lin([(935, 520, .034), (931, 555, .037), (929, 582, .038)]); lin([(922, 520, .034), (926, 552, .037), (930, 580, .038)]); lin([(952, 520, .033), (964, 545, .036), (968, 566, .037)]); lin([(604, 499, .008), (590, 505, .024), (565, 520, .033)])
    # 緑の浮き玉。網の紐がかかる
    for a, b, r_, y_ in ((615, 495, 19, .012), (930, 610, 29, .047), (970, 581, 19, .043)):
        o = np.array([P2(b), y_, Z(a)]); R_ = r_*u; ball(s, tuple(o), R_, 'tama', 12)
        for t in (0, PI/3, 2*PI/3): e = np.array([0, math.cos(t), math.sin(t)]); s.tube([o+(np.array([1., 0, 0])*math.cos(q)+e*math.sin(q))*(R_+.0008) for q in np.linspace(0, 2*PI, 19)], .0014, 'nawa', 4, bend=False)
        ball(s, tuple(o-[R_+.002, 0, 0]), .0042, 'nawa', 6)
    # 垂れた網の切れ端（設計図の形のまま）
    net = cv2.morphologyEx(net, cv2.MORPH_OPEN, np.ones((2, 2), np.uint8)); no = kiri(s, net, lambda a, b, h=0: (P2(b), Z(a)), U2, lambda a, b: .0011, 'saya', 12, 1.3, 1.2)
    for v in no.data.vertices: q_ = max(0, v.co.x-.058); v.co.y += .024-q_*.18
    # フジツボ：へさきに、びっしり
    for a, b, r_ in ((1168, 491, 7), (1182, 485, 8), (1192, 477, 6), (1178, 502, 7), (1190, 494, 6), (1183, 517, 6), (1200, 487, 5), (1186, 535, 8), (1202, 531, 9), (1216, 540, 9), (1164, 543, 7), (1175, 553, 8), (1192, 552, 10), (1209, 559, 9), (1160, 566, 7), (1177, 569, 9), (1195, 571, 8), (1146, 577, 7), (1163, 582, 7), (1131, 584, 6), (1147, 592, 6), (1118, 592, 5), (1232, 515, 5), (1238, 498, 4), (1252, 500, 4), (1226, 553, 6), (1103, 588, 4), (527, 588, 6), (522, 598, 4)):
        for sd in (1, -1):
            t = ((b+(g_.uniform(-4, 4) if sd < 0 else 0))-(top(a)+bot2(a))/2)/((bot2(a)-top(a))/2); t = max(-.97, min(.97, t)); fuji((P2((top(a)+bot2(a))/2+(bot2(a)-top(a))/2*t), sd*hb(a)*(1-abs(t)**3.0)**(1/2.4)*.98, Z(a)), (t*abs(t)*.8, sd, 0), r_*u*1.05)
    s.E = Z(1300); return s
#KAERI>
def kumoi():      # 雲居。鵺の刀。設計図 art/raw/kumoi_sword.jpg, kumoi_sword_parts.jpg。+x=刃の側、背は黒い雲。鞘は背の開いた樋で、雲と上の切っ先は外に出たまま納まる
    u = .0013; X0_, AX = 335, 183; Z = lambda a: (a-X0_)*u; s = Sword(0., Z(985)); g_ = np.random.default_rng(8); ip = lambda q: (lambda a: np.interp(a, *zip(*q))); n = noise(256, 256, 7, 7, 4)
    I, k = nuki('kumoi_sword', (388, 60, 996, 250)); nb, lb, sz, _ = cv2.connectedComponentsWithStats(k); k = (lb == 1+int(np.argmax(sz[1:, 4]))).astype(np.uint8); X, Y = np.meshgrid(np.arange(I.shape[1]), np.arange(I.shape[0]))
    ha = ip([(388, 219), (404, 222), (413, 229), (420, 235), (440, 231), (480, 227.5), (560, 227), (640, 229), (700, 230), (760, 228), (820, 222), (880, 209), (930, 187), (960, 165), (986, 140)])      # 刃の線。稲妻のにじみを落とす
    k[Y > ha(X)] = 0; k[(X < 396)] = 0; k[(X >= 346) & (X < 400) & (Y > 152) & (Y < 219)] = 1; k = cv2.morphologyEx(cv2.morphologyEx(k, cv2.MORPH_CLOSE, np.ones((3, 3), np.uint8)), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    kumo = ip([(340, 166), (420, 168), (470, 172), (500, 166), (540, 162), (572, 154), (590, 140), (604, 157), (640, 158), (680, 157), (700, 155), (740, 158), (780, 150), (800, 143), (850, 128), (880, 115), (908, 98), (912, 0)])
    J = I.copy(); J[:, 340:400] = I[:, 404:464][:, ::-1]; ng = noise(64, 76, 14, 4, 3)[..., None]; wj = np.clip((414-np.arange(340, 416))/16, 0, 1)[None, :, None]; J[158:222, 340:416] = J[158:222, 340:416]*(1-wj)+wj*C('34353d')*(.75+.5*ng)*(1.15-.5*np.abs(np.linspace(-1, 1, 64))[:, None, None])      # 根元は、黒い金具
    inz = np.zeros(J.shape[:2], np.float32); cv2.polylines(inz, [np.array([(344, 181), (356, 186), (368, 183), (380, 188), (392, 187), (402, 184), (413, 181)], np.int32)*8], False, 1., 3, cv2.LINE_AA, 3); J = mix(J, C('4a9ce0')[None, None], np.clip(cv2.GaussianBlur(inz, (0, 0), 3.5)*1.8, 0, .8)); J = mix(J, C('dff4ff')[None, None], np.clip(cv2.GaussianBlur(inz, (0, 0), .7)*1.3, 0, 1)).astype(np.float32); x0, x1, y0, y1 = 340, 992, 64, 240; B = bleed(J, cv2.erode(k, np.ones((7, 7), np.uint8)) | (cv2.erode(k, np.ones((3, 3), np.uint8)) & (Y < kumo(X)).astype(np.uint8)))      # 絵の黒いふちどりは写さない
    B = B[y0:y1, x0:x1]; c = np.clip(cv2.resize(B, (1024, 256), interpolation=cv2.INTER_CUBIC)*1.10, 0, 1); l = c.mean(-1)
    px, py = np.meshgrid(np.linspace(x0, x1, 1024), np.linspace(y0, y1, 256)); cl = (py < kumo(px)).astype(np.float32); cl = cv2.GaussianBlur(cl, (0, 0), 2); ao = np.clip((c[..., 2]-c[..., 0]-.16)*3.4, 0, 1)*(l > .42); hi = np.clip((c[..., 0]-c[..., 2]-.22)*3, 0, 1); fu = np.clip(1.3-cv2.resize(cv2.distanceTransform(k, cv2.DIST_L2, 5)[y0:y1, x0:x1], (1024, 256))/8, 0, 1)*(py < ha(px)-14)
    s.tex('blade', 'blade', (c, (l-cv2.GaussianBlur(l, (0, 0), 6))*1.2*(1-ao), .26+.14*(1-l)+.42*cl+.34*fu*(1-cl), .70*(1-cl)*(1-ao)*(1-hi)*(1-.85*fu)))
    # 部品の絵：猿の面・蛇の頭・金具
    P_, kp = nuki('kumoi_sword_parts', (0, 0, 1023, 575))
    def cell_(name, slot, box, r, m, g=1.15):
        a, b, a1, b1 = box; q = np.zeros_like(kp); q[b:b1, a:a1] = kp[b:b1, a:a1]; nb, lb, sz, _ = cv2.connectedComponentsWithStats(q); q = (lb == 1+int(np.argmax(sz[1:, 4]))).astype(np.uint8); e = np.clip(cv2.resize(bleed(P_, cv2.erode(q, np.ones((3, 3), np.uint8)))[b:b1, a:a1], (256, 256), interpolation=cv2.INTER_CUBIC)*g, 0, 1); l = e.mean(-1); s.tex(name, slot, (e, (l-cv2.GaussianBlur(l, (0, 0), 9))*1.3, r-.15*l, l*0+m)); return q
    saru = cell_('saru', 0, (82, 24, 254, 258), .55, .55, 1.25); hebi = cell_('hebi', 1, (724, 52, 903, 202), .46, .5, 1.2)
    s.tex('ito', 2, t_ito('4c8560')); s.tex('same', 3, t_same('d2bf98', '8a7656')); a_, b_ = noise(256, 256, 5, 5, 4), noise(256, 256, 26, 26, 3); s.tex('kane', 4, (mix(C('5c5048')[None, None]*(.7+.6*b_[..., None]), C('a08c78')[None, None]*(.8+.4*b_[..., None]), np.clip((a_-.35)*2, 0, 1)), a_*.5+b_*.6, .42+.2*b_, .7+0*a_))
    s.tex('nawa', 5, t_rope(256, 256, '86b4bc')); s.tex('uchi', 6, t_wood(256, 256, '4a3222', '1c120c'))
    # 刀身
    d = cv2.distanceTransform(k, cv2.DIST_L2, 5); pos = lambda a, b, h=0: ((b-AX)*u, Z(a)); uv = lambda a, b: ((b-y0)/(y1-y0), (a-x0)/(x1-x0)); bot = [np.nonzero(k[:, a])[0].max() if k[:, a].any() else 0 for a in range(k.shape[1])]
    def th(a, b): i = min(k.shape[1]-1, int(a)); return .0062*(1-.45*max(0, (a-820)/170))*max(.05, min(1., max(0, bot[i]-b)/34, (d[min(255, int(b)), i]/9)**.6))
    kb = k.copy(); kb[(Y < kumo(X)-9) & (X < 905)] = 0; kb = cv2.morphologyEx(kb, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)); kiri(s, kb, pos, uv, th, 'blade', 13, .35, 2.2, True)
    # 黒い雲：大小の玉が重なって、もくもくと膨らむ
    kc = k.copy(); kc[Y > kumo(X)] = 0; kc[X > 912] = 0; dc = cv2.distanceTransform(k & (Y < kumo(X)+10).astype(np.uint8), cv2.DIST_L2, 5); lm = cv2.GaussianBlur(I.mean(-1), (0, 0), 1.8); H = np.zeros(k.shape, np.float32); rest = dc.copy(); rest[kc == 0] = 0
    for i in range(90):
        b, a = np.unravel_index(int(np.argmax(rest)), rest.shape); r = float(dc[b, a])*1.12
        if rest[b, a] < 2.2: break
        h = np.sqrt(np.clip(1-((X-a)**2+(Y-b)**2)/r**2, 0, 1))*r*u*(.62 if r > 14 else .80); H = np.maximum(H, h); rest[(X-a)**2+(Y-b)**2 < (r*.62)**2] = 0
    gy, gx = np.gradient(cv2.GaussianBlur(dc, (0, 0), 2.5)); 
    def uk(a, b):      # 雲の横腹は、奥の絵まで使って巻く（上から見て、縞に伸びない）
        i, j = min(1023, int(a)), min(575, int(b)); e = float(dc[j, i]); ln_ = math.hypot(gx[j, i], gy[j, i])+1e-6; mv = 17*(2/PI)*math.acos(1-min(1, e/17))-min(17, e); return uv(a+gx[j, i]/ln_*mv, b+gy[j, i]/ln_*mv)
    H = np.minimum(H, .021)+np.clip(lm-.38, -.18, .3)*.016*np.clip(dc/6, 0, 1); kiri(s, kc, pos, uk, lambda a, b: max(.0062, float(H[min(575, int(b)), min(1023, int(a))])), 'blade', 5, .5, 1.6, True)
    s.nb = len(s.parts['Blade'])
    # 鍔：炎の雲に縁どられた、猿の面。切先の側へ顔が張り出す
    w = u*.933; dg = cv2.distanceTransform(saru, cv2.DIST_L2, 5); lg = cv2.GaussianBlur(P_.mean(-1), (0, 0), 1.3); q = saru.copy(); q[164:190, 148:182] = 1      # 口の中もふさぐ
    def kao(a, b):
        e = max(0, 1-((a-163)/66)**2-((b-150)/84)**2); hana = max(0, 1-((a-163)/24)**2-((b-150)/34)**2); kuchi = max(0, 1-((a-163)/20)**2-((b-179)/16)**2); mayu = max(0, 1-((a-163)/46)**2-((b-129)/12)**2)
        return .0055*min(1, dg[int(b), int(a)]/7+.15)+.043*math.sqrt(e)*(1 if e > 0 else 0)+.010*math.sqrt(hana)+.005*mayu-.016*math.sqrt(kuchi)+.018*(float(lg[int(b), int(a)])-.35)*min(1, dg[int(b), int(a)]/4)
    o = kiri(s, q, lambda a, b, h=0: ((b-146)*w, (a-163)*w), lambda a, b: ((b-24)/234, (a-82)/172), lambda a, b: max(.0015, kao(a, b)), 'saru', 6, .5, 1.6, True)
    for v in o.data.vertices: a, h, y_ = v.co; v.co = (a, y_, -.012+(h if h > 0 else max(h, -.010)*.8))
    # 柄：鮫皮に、深緑の糸。両端に金具
    HL = .262; s.grip('same', HL, .0205, .0152); s.ito('ito', 10, .0060, True, 1.25, -.036, -HL+.012); e_ = lambda z0, z1, k_=1.: s.sweep([s.oval(a*k_, b*k_, z) for a, b, z in ((.0205, .0152, z0), (.0232, .0178, z0+.0012), (.0240, .0186, z0+.004), (.0228, .0174, (z0+z1)/2), (.0240, .0186, z1-.004), (.0232, .0178, z1-.0012), (.0205, .0152, z1))], 'kane')
    e_(-.036, -.014); e_(-HL-.012, -HL+.012); [nail(s, 0, sd*.0155, -.058, 0, sd, .0040, 'kane') for sd in (1, -1)]; [nail(s, .004, sd*.0180, -HL-.010, 0, sd, .0052, 'kane') for sd in (1, -1)]
    # 柄頭：口を開けた蛇
    w2 = .00064; dh = cv2.distanceTransform(hebi, cv2.DIST_L2, 5); R_ = cv2.GaussianBlur(cv2.dilate(dh, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (71, 71))), (0, 0), 7); R_ = np.maximum(R_, dh); lh = cv2.GaussianBlur(P_.mean(-1), (0, 0), 1.2)
    kiri(s, hebi, lambda a, b, h=0: ((b-104)*w2, -HL-.008+(a-899)*w2), lambda a, b: ((b-52)/150, (a-724)/179), lambda a, b: w2*.62*math.sqrt(max(0, dh[int(b), int(a)]*(2*R_[int(b), int(a)]-dh[int(b), int(a)])))+.0020*(float(lh[int(b), int(a)])-.4)*min(1, dh[int(b), int(a)]/5), 'hebi', 7, .4, 1.6, True)
    # 鞘：背の開いた、黒い樋。部品図の寸法を、設計図に重ねる
    s.to = 'Sheath'; u2 = u*.9175; ZP = lambda a: Z(378)+(a-312)*u2; XP = lambda b: (238-AX)*u-(540-b)*u2; V0, V1, U0, U1 = 420, 546, 310, 988; UP = lambda a, b: ((b-V0)/(V1-V0), (a-U0)/(U1-U0))
    top = ip([(312, 440), (364, 440), (370, 462), (380, 480), (392, 487), (580, 488), (660, 485), (740, 480), (800, 473), (850, 464), (890, 455), (908, 442), (940, 435), (984, 424)]); bt = ip([(312, 537), (420, 539), (600, 538), (700, 531), (800, 518), (860, 508), (900, 499), (930, 485), (955, 465), (972, 445), (984, 426)]); bt0 = bt; bt = lambda a: np.maximum(bt0(a), 540-(238-(ha(378+(a-312)*.9175)+np.interp(a, [312, 440, 520, 850, 940, 984], [2., 3., 5., 6., 5., 1.5])))/.9175)      # 刃が、鞘の底から出ないように
    hb = ip([(312, .0195), (366, .0195), (380, .0180), (600, .0180), (800, .0165), (900, .0145), (950, .0090), (984, .0010)])
    TOME = ([(475, 441), (493, 441), (491, 455), (488, 467), (492, 478), (499, 480), (506, 486), (513, 492), (505, 498), (496, 503), (487, 509), (478, 507), (470, 502), (458, 499), (447, 491), (458, 485), (466, 480), (476, 478), (481, 468), (478, 454)],
               [(661, 440), (678, 439), (677, 454), (682, 470), (690, 473), (698, 472), (705, 481), (713, 487), (702, 495), (694, 501), (682, 505), (671, 500), (658, 498), (650, 492), (640, 488), (654, 481), (662, 473), (671, 471), (671, 462), (664, 451)],
               [(797, 432), (815, 430), (816, 443), (824, 458), (832, 459), (838, 464), (848, 468), (840, 475), (832, 481), (824, 488), (813, 486), (803, 481), (788, 478), (796, 470), (803, 463), (810, 462), (805, 449), (798, 441)])
    K_ = P_.copy(); src = np.r_[np.arange(600, 638), np.arange(637, 599, -1)]
    for a in range(384, 446): K_[486:542, a] = P_[486:542, src[(a-384) % 76]]      # 縄の下は、無地の所を写す
    kk = ((Y > top(X)+2) & (Y < bt(X)-1.5) & (X > 313) & (X < 983)).astype(np.uint8); tm = np.zeros_like(kk); [cv2.fillPoly(tm, [np.array(PL, np.int32)], 1) for PL in TOME]; kk = kk | cv2.erode(tm, np.ones((3, 3), np.uint8)); C2 = bleed(K_, kk)[V0:V1, U0:U1]; c = np.clip(cv2.resize(C2, (1024, 256), interpolation=cv2.INTER_CUBIC), 0, 1); l = c.mean(-1); kn = cv2.GaussianBlur(np.clip((l-.20)*7, 0, 1)*np.clip(1-(c.max(-1)-c.min(-1)-.09)*12, 0, 1), (0, 0), 2.5); g1 = c.mean(-1, keepdims=True); c = np.clip((g1+(c-g1)*(1+.7*(1-kn[..., None])))*(.52+1.23*kn[..., None])*np.array([1.0, 1., 1.02]), 0, 1); s.tex('saya', 'saya', (c, (l-cv2.GaussianBlur(l, (0, 0), 6))*1.8, .80-.36*kn, .6*kn))
    m = 13; al = np.r_[np.linspace(312, 364, 5), 370, 380, 392, np.linspace(410, 890, 30), 900, 908, 920, 935, 950, 962, 973, 984]; tt = [PI*i/(m-1) for i in range(m)]; pw = lambda q, e: math.copysign(abs(q)**e, q); rr = []; R1, R2 = [], []; tw = .0036
    for a in al:
        tp, bo, w_ = float(top(a)), float(bt(a)), float(hb(a)); f = float(np.clip((912-a)/14, 0, 1)); D = lambda t: abs(math.sin(t))**.62
        R1.append([(XP(tp+(bo-tp)*D(t)), w_*pw(math.cos(t), .55), ZP(a)) for t in tt]); wi = max(w_-tw, w_*.3); R2.append([(XP(tp+(bo-tp-5.0)*D(t)*f), wi*pw(math.cos(t), .55)*(1 if f > 0 else 1), ZP(a)) for t in tt])
    N = len(al)
    def men(R_l, cell, uvf): V = [p for r in R_l for p in r]; F = [(j*m+i, j*m+i+1, (j+1)*m+i+1, (j+1)*m+i) for j in range(N-1) for i in range(m-1)]; s.add(V, F, [[uvf(i) for i in f] for f in F], cell, False)
    men(R1, 'saya', lambda i: UP(al[i//m], top(al[i//m])+2+(bt(al[i//m])-top(al[i//m])-4)*abs(math.sin(tt[i % m]))**.62)); men(R2, 'uchi', lambda i: ((i % m)/(m-1), al[i//m]/200 % 1))
    V, F = [], []
    for j in range(N): V += [R1[j][0], R2[j][0], R1[j][-1], R2[j][-1]]
    for j in range(N-1): F += [(4*j, 4*j+4, 4*j+5, 4*j+1), (4*j+2, 4*j+3, 4*j+7, 4*j+6)]
    s.add(V, F, [[(.3, al[i//4]/200 % 1) for i in f] for f in F], 'uchi', False); V = R1[0]+R2[0]; s.add(V, [(i, i+1, m+i+1, m+i) for i in range(m-1)], [[(.5, .5)]*4]*(m-1), 'kane', False)
    # 雲の形の留め金。背はまたがず、両側から立つだけ（抜く時、間を雲が通る）
    for PL in TOME:
        q = np.zeros(k.shape, np.uint8); cv2.fillPoly(q, [np.array(PL, np.int32)], 1); dq = cv2.distanceTransform(q, cv2.DIST_L2, 5)
        for sd in (1, -1):
            o = kiri(s, q, lambda a, b, h=0: (XP(b), ZP(a)), UP, lambda a, b: .0022*min(1, dq[int(b), int(a)]/4)+.0045*max(0, float(lh[int(b), int(a)])-.30)*min(1, dq[int(b), int(a)]/4), 'saya', 6, .7, 1.4)
            for v in o.data.vertices: b = 540-((238-AX)*u-v.co.x)/u2; a = 312+(v.co.z-Z(378))/u2; dp = np.clip((b-top(a))/(bt(a)-top(a)), 0, 1); v.co.y = v.co.y+sd*(float(hb(a))*(1-dp**(1/.62*2))**(.275)+.0022+.00016*max(0, float(top(a))-b))
    for a, b in ((331, 450), (338, 489), (329, 526), (926, 461), (891, 490)):
        for sd in (1, -1): dp = np.clip((b-top(a))/(bt(a)-top(a)), 0, 1); nail(s, XP(b), sd*float(hb(a))*(1-dp**3.2)**.275*.98, ZP(a), 0, sd, .0040, 'kane')
    # 浅葱の縄。鞘ごと、背の上まで回して結ぶ
    r = .0074
    def nawa_(L_, q=r):
        L_ = [np.array(p, float) for p in L_]; m_, n_ = len(L_), 8; V, F, UV = [], [], []; up = None; acc = 0
        for i, p in enumerate(L_):
            d_ = L_[min(i+1, m_-1)]-L_[max(i-1, 0)]; d_ /= np.linalg.norm(d_); up = np.cross(d_, (.31, .22, .92)) if up is None else up; a_ = up-d_*np.dot(up, d_); a_ /= np.linalg.norm(a_); up = a_; b_ = np.cross(d_, a_); V += [tuple(p+(a_*math.cos(2*PI*g/n_)+b_*math.sin(2*PI*g/n_))*q) for g in range(n_)]
            if i:
                dl = np.linalg.norm(p-L_[i-1])/.085; v0 = acc % (1/9); acc += dl
                for g in range(n_): h_ = (g+1) % n_; F.append(((i-1)*n_+g, (i-1)*n_+h_, i*n_+h_, i*n_+g)); UV.append([(g/n_, v0), ((g+1)/n_, v0), ((g+1)/n_, v0+dl), (g/n_, v0+dl)])
        s.add(V, F, UV, 'nawa', False)
    def wa(a0, a1, a2, yt=424, o=.0):      # a0: 上、a1: 下、a2: 裏を回って戻る所
        L_ = []
        for t in np.linspace(0, 2*PI, 37): cs, sn = math.cos(t), math.sin(t); b = 487+(539-487)*abs(sn)**.62 if False else (yt+539)/2-(539-yt)/2*pw(cs, .6); q = (1-cs)/2; a = (a0 if sn >= 0 else a2)*(1-q)+a1*q; L_.append((XP(b)+(r*.8+o)*(-cs), (.0180+.0060*(1+cs)/2+r*.8+o)*pw(sn, .45), ZP(a)))
        nawa_(L_)
    wa(404, 394, 404); wa(420, 437, 420, 425); wa(436, 402, 436, 423, .0080)
    for L_ in ([(418, 426, .004), (438, 424, .008), (456, 418, .010), (472, 410, .008), (482, 403, .006)], [(414, 428, -.004), (394, 424, -.008), (376, 416, -.010), (362, 408, -.008), (354, 401, -.006)]):
        Q = [np.array((XP(b)-r*.6, y_, ZP(a))) for a, b, y_ in L_]; nawa_(Q, r*.95); dr = Q[-1]-Q[-2]; dr /= np.linalg.norm(dr); s.fur(lambda t, p=Q[-1], v=dr: (tuple(p-v*.002), tuple(v)), 'nawa', 26, .020, r*.75, .22, .0011)
    ball(s, (XP(425)-r*.6, 0, ZP(416)), r*1.5, 'nawa', 9)
    s.E = ZP(984); return s
#KUMOI>
def yugane():      # 夕鐘。点呼の刀。設計図 art/raw/yugane_sword.jpg, yugane_sword_parts.jpg。+x=刃の側。頁の翼は、納めると鍔の陰に畳まれて見えない（Hilt）
    from scipy.ndimage import median_filter as mf, gaussian_filter1d as g1
    u, X0_, AX = .0013, 335, 217; Z = lambda a: (a-X0_)*u; s = Sword(0., Z(984)); g_ = np.random.default_rng(5); n = noise(256, 256, 7, 7, 4); y, x = yx(256, 256)
    # 刃：設計図の明るい鋼だけを、列ごとに拾う（にじみは写さない）
    I = cv2.imread(f'{ROOT}/art/raw/yugane_sword.jpg')[..., ::-1].astype(np.float32)/255; l = I.mean(-1); tp, bt = np.zeros(1024), np.zeros(1024)
    for a in range(388, 984): q = np.nonzero(l[140:260, a] > .40)[0]; tp[a], bt[a] = (140+q.min(), 140+q.max()) if len(q) else (158, 159)
    for v in (tp, bt): v[388:962] = g1(mf(v[388:962], 21), 3, mode='nearest'); v[:392] = v[394]
    e0 = 944; tp[e0:984] = np.interp(np.arange(e0, 984), (e0, 983), (tp[e0], 158.)); bt[e0:984] = np.interp(np.arange(e0, 984), (e0, 952, 960, 968, 974, 979, 983), (bt[e0], 194.5, 187.6, 179., 171.4, 164.4, 158.4))
    k = np.zeros(l.shape, np.uint8)
    for a in range(346, 984): k[int(round(tp[a])):int(round(bt[a]))+1, a] = 1
    k = cv2.morphologyEx(k, cv2.MORPH_OPEN, np.ones((2, 2), np.uint8)); J = I.copy(); J[:, 340:396] = I[:, 396:452][:, ::-1]; x0, x1, y0, y1 = 340, 990, 148, 248; B = bleed(J, cv2.erode(k, np.ones((4, 4), np.uint8)))[y0:y1, x0:x1]; c = np.clip(cv2.resize(B, (1024, 256), interpolation=cv2.INTER_CUBIC), 0, 1); l = c.mean(-1); px, py = np.meshgrid(np.linspace(x0, x1, 1024), np.linspace(y0, y1, 256)); de = np.interp(px, np.arange(1024), bt)-py; hot = np.exp(-(np.clip(de, 0, 99)/4.2)**2)*np.interp(px, (480, 620, 700, 860, 960), (0, .35, 1, .75, 0)); c = np.clip(mix(c, C('ff9838')[None, None], hot*.75), 0, 1); s.hot = hot
    s.tex('blade', 'blade', (c, (l-cv2.GaussianBlur(l, (0, 0), 6))*.5, .20+.34*(l < .30), .78*(l > .30)*(1-hot))); d = cv2.distanceTransform(k, cv2.DIST_L2, 5)
    def th(a, b): i = min(1023, int(a)); w = .0058*(1-.40*max(0, (a-500)/484)); return w*max(.04, min(1., (bt[i]-b)/26, .55+(b-tp[i])/14))
    kiri(s, k, lambda a, b, h=0: ((b-AX)*u, Z(a)), lambda a, b: ((b-y0)/(y1-y0), (a-x0)/(x1-x0)), th, 'blade', 13, .8, 1.6, True)
    zc = np.linspace(0, Z(960), 60); mid = g1(np.interp(zc/u+X0_, np.arange(1024), (tp+bt)/2)-AX, 4, mode='nearest')*u; mid -= mid[0]; sl = (mid[-1]-mid[-8])/(zc[-1]-zc[-8]); s.curve = lambda z: float(np.interp(z, zc, mid)) if z <= zc[-1] else float(mid[-1]+sl*(z-zc[-1]))
    # 色
    a_, b_ = noise(256, 256, 5, 5, 5), noise(256, 256, 26, 26, 3); s.tex('iron', 0, (mix(C('3e4146')[None, None]*(.72+.6*b_[..., None]), C('6e7278')[None, None]*(.8+.4*b_[..., None]), np.clip((a_-.45)*2.2, 0, 1)), a_*.5+b_*.7, .46+.2*b_, .75+0*a_)); s.tex('himo', 1, t_ito('7a2a34')); s.tex('ito', 2, t_ito('2c4478', .62)); s.tex('same', 3, t_same('e6ddc6', '94876c')); s.tex('gold', 7, (C('b98a48')[None, None]*(.6+.6*b_[..., None]), b_*.6, .34+.2*b_, .85+0*a_))
    P_ = cv2.imread(f'{ROOT}/art/raw/yugane_sword_parts.jpg')[..., ::-1].astype(np.float32)/255; gl = cv2.resize(P_[98:204, 816:904], (256, 256), interpolation=cv2.INTER_CUBIC); gl = np.rot90(gl[::-1], 3)[:, ::1] if False else gl; s.tex('ember', 4, (np.clip(gl*1.05, 0, 1), gl.mean(-1)*.8, n*0+.16, n*0+.05))
    def page(sd, base, tip):      # 焼けた頁：縦=幅、横=根元→先
        n0, n1, n2 = noise(256, 256, 5, 3, 4), noise(256, 256, 60, 6, 3), noise(256, 256, 9, 9, 4); e = np.minimum(y, 255-y)/128; v = x/255; c = C(base)[None, None]*(.84+.22*n0[..., None]+.10*n1[..., None]); fold = np.exp(-((y-128-14*np.sin(x*.02+sd))/3.5)**2)*.14; c = c*(1-fold[..., None]); by = np.clip((v-.52+.30*(n2-.5)+.16*(1-e))*2.6, 0, 1); bk = np.clip((v-.78+.34*(n2-.5)+.26*(1-e)**2)*4.2, 0, 1); rim = np.clip(1-e*9+.7*(n2-.5), 0, 1)*.55
        c = mix(c, C('a8763e')[None, None], by*.80); c = mix(c, C('6a4326')[None, None], rim*.8); c = mix(c, C(tip)[None, None], bk); return np.clip(c, 0, 1), n0*.5+n1*.35-fold*2, .90+0*v, 0*v
    s.tex('page', 5, page(0, 'fff2d2', '1d1612')); s.tex('page2', 6, page(3, 'e6d3a8', '241a14'))
    # 琥珀の玻璃と、金の台
    s.sweep([s.oval(a, b, z, 24) for a, b, z in ((.034, .0165, .0145), (.0365, .0185, .0155), (.0365, .0185, .0195), (.034, .0165, .0205))], 'gold', bend=False)
    H = [(.0285, .0078), (.0245, .0128), (-.0245, .0128), (-.0285, .0078)]; Q = H+[(a, -b) for a, b in H[::-1]]; z0, z1 = .0200, .0655; m = len(Q); V = [(a*k_, b*k_, z) for z, k_ in ((z0, 1.), (z1-.002, .99), (z1, .93)) for a, b in Q]; F, U = [], []
    for j in range(2):
        for i in range(m): e = (i+1) % m; F.append((j*m+i, j*m+e, (j+1)*m+e, (j+1)*m+i)); U.append([(.5+V[t][0]/.060, (V[t][2]-z0)/(z1-z0)) for t in F[-1]])
    F.append(tuple(2*m+i for i in range(m))); U.append([(.5+V[2*m+i][0]/.060, .97) for i in range(m)]); s.add(V, F, U, 'ember', False, False)
    for sd in (1, -1):      # 割れ目の、黒い筋
        for L_ in ([(-.0245, .040), (-.006, .034), (.004, .044), (.0245, .038)], [(-.006, .034), (-.002, .0205)], [(.004, .044), (-.004, .054), (.002, .065)], [(.004, .044), (.014, .052), (.012, .065)]): s.tube([(a, sd*.01295, z) for a, z in L_], .00075, 'iron', 4, bend=False)
    # 鍔：黒鉄の細い輪。四か所で割れて、かすがいで留まる
    el = lambda a, b: (lambda t: 1/math.sqrt((math.cos(t)/a)**2+(math.sin(t)/b)**2)); s.ringplate(el(.0635, .0445), el(.0535, .0350), .000, .0125, 'iron', 60); s.sweep([s.oval(a, b, z, 28) for a, b, z in ((.0300, .0200, -.0010), (.0312, .0212, .0004), (.0312, .0212, .0125), (.0296, .0196, .0140))], 'iron')
    for t0 in (.62, PI-.62, PI+.62, -.62, 0., PI):
        w = .10 if t0 not in (0., PI) else .05; s.sweep([[(r*math.cos(t), r*math.sin(t), z) for r, z in ((el(.0525, .0340)(t), -.0014), (el(.0655, .0463)(t), -.0014), (el(.0655, .0463)(t), .0140), (el(.0525, .0340)(t), .0140))] for t in np.linspace(t0-w, t0+w, 4)], 'iron', smooth=False, bend=False)
    for t0 in (0., PI): s.sweep([[(r*math.cos(t0)+0, b*q, z) for b, z in ((-1, .003), (1, .003), (1, .0095), (-1, .0095))] for r, q in ((.029, .007), (.056, .009))], 'iron', smooth=False, bend=False)
    # 柄
    HL = .285; s.grip('same', HL, .0250, .0176); s.ito('ito', 12, .0050, True, 1.35, -.040, -HL+.018); e_ = lambda a0, a1, k_=1.: s.sweep([s.oval(a*1.08, b*1.08, z) for a, b, z in ((.0235, .0168, a0), (.0258, .0192, a0+.0015), (.0264, .0198, a0+.004), (.0256, .0190, (a0+a1)/2), (.0264, .0198, a1-.004), (.0258, .0192, a1-.0015), (.0235, .0168, a1))], 'iron'); e_(-.036, -.001); e_(-HL-.026, -HL+.014)
    s.sweep([s.oval(.0279*q, .0207*q, z) for q, z in ((.97, -HL-.024), (.90, -HL-.030), (.60, -HL-.0335), (.2, -HL-.0345))], 'iron')
    for sd in (1, -1):
        for i in range(4): ball(s, (.0004, sd*.0182, -.075-.0152*i), .0052, 'iron', 8, (1, .55, 1))
        s.sweep([[(.010*q*math.cos(t), sd*(.0207+h), -HL-.006+.0125*q*math.sin(t)) for t in (2*PI*i/14 for i in range(14))][::-sd] for q, h in ((1.1, -.002), (1.1, .0012), (.75, .0014), (.70, -.0004))], 'iron', bend=False)      # 柄頭の透かし
    # 組紐・黒い鈴・房
    pz = -HL-.006; s.tube([(.004*math.cos(t), .021*math.sin(t), pz) for t in np.linspace(0, 2*PI, 15)], .0026, 'himo', 6, bend=False); ball(s, (.026, 0, pz), .0062, 'himo', 8)
    for sd in (1, -1): s.tube([(.026, sd*.002, pz), (.045, sd*.007, pz-.002), (.072, sd*.0065, pz-.001), (.092, sd*.002, pz+.002)], .0027, 'himo', 6, bend=False)
    ball(s, (.094, 0, pz+.002), .0058, 'himo', 8); s.tube([(.094, 0, pz+.002), (.104, .004, pz+.010), (.110, .004, pz+.016)], .0022, 'himo', 5, bend=False); o = np.array([.122, .004, pz+.021]); ball(s, tuple(o), .0118, 'iron', 14); s.tube([tuple(o+np.array([0, math.cos(t), math.sin(t)])*.0121) for t in np.linspace(0, 2*PI, 21)], .0010, 'iron', 4, bend=False); s.tube([tuple(o+np.array([math.cos(t)*.6+.6, math.sin(t)*.95, 0])*.0110) for t in np.linspace(-1.2, 1.2, 7)], .0013, 'iron', 4, bend=False)
    s.sweep([s_ for s_ in ([(z, r*math.cos(t), pz+.002+r*math.sin(t)) for t in (2*PI*i/9 for i in range(9))] for z, r in ((.098, .003), (.104, .0062), (.108, .0056), (.128, .0085), (.142, .0060), (.150, .0015)))], 'himo', bend=False)
    # 頁の翼：四つの束。鍔の裏から、柄の側へ吹き流される
    s.nb = len(s.parts['Blade'])
    def hira(p, d, N, ln, w, cell, curl):      # 一枚：破れた縁の薄い紙（両面）
        d = np.array(d, float); d /= np.linalg.norm(d); N = np.array(N, float); N -= d*(N@d); N /= np.linalg.norm(N); t = np.cross(d, N); m = 13; V = []; UU = []; js = [g_.uniform(0, 1, m)*(g_.uniform(0, 1, m) > .28) for _ in range(2)]
        for i in range(m):
            q = i/(m-1); wd = w*(.30+.70*st(0, .32, q))*(1-st(.34, 1.05, q))**.80; l_, r_ = (wd*(1-.80*js[e][i]*(q > .16)*(.50+.5*q)) for e in (0, 1)); mdx = w*.18*math.sin(q*5+curl*9); c0 = np.array(p)+d*ln*q+N*(curl*ln*q*q)+t*mdx*q
            for a in (-1, -.36, .36, 1): ww = (l_ if a < 0 else r_); h = .07*w*math.sin(a*2.0+q*4+curl*20)*q; V.append(c0+t*a*ww+N*h-d*ln*.075*abs(a)*js[int(a > 0)][i]*q); UU.append((.5+a*.5, q))
        nv = len(V); V = [tuple(v+N*.00045) for v in V]+[tuple(v-N*.00045) for v in V]; F = []
        for i in range(m-1):
            for j in range(3): a, b, c_, e = i*4+j, i*4+j+1, i*4+j+5, i*4+j+4; F += [(a, b, c_, e), (nv+a, nv+e, nv+c_, nv+b)]
            for j in (0, 3): a, b = i*4+j, i*4+j+4; F.append((a, b, nv+b, nv+a) if j == 0 else (a, nv+a, nv+b, b))
        s.add(V, F, [[UU[i % nv] for i in f] for f in F], cell, False, True)
    for sx in (-1, 1):
        for sy in (1, -1):
            for i, (ph, ln, w) in enumerate(((12, .115, .034), (24, .175, .040), (33, .230, .040), (41, .175, .044), (49, .265, .042), (57, .205, .044), (64, .295, .040), (71, .190, .038))):
                f = math.radians(ph+g_.uniform(-3, 3)); ln *= (.92 if sx > 0 else 1.)*g_.uniform(.93, 1.05); d = (sx*math.cos(f), sy*(.36+.10*g_.uniform(-1, 1)), -math.sin(f)); hira((sx*(.012+.016*math.cos(f)), sy*(.026+.0016*(i % 3)), -.0035-.0012*i), d, (0, sy, .75), ln, w, 'page2' if i % 3 == 0 else 'page', g_.uniform(-.10, .16))
    s.ne = len(s.parts['Blade'])
    # 鞘：濃い藍の漆に、消えていく白墨の一筋
    yy, xx = yx(256, 1024); n4 = noise(256, 1024, 4, 9, 4); c = C('1c2440')[None, None]*(.80+.35*n4[..., None]); ln_ = np.abs(yy-(138+10*np.sin(xx*.006+.6)+5*np.sin(xx*.021))); hk = np.exp(-(ln_/2.6)**2)*np.interp(xx, (20, 60, 330, 640, 860), (0, 1, .85, .7, 0))*np.clip(noise(256, 1024, 30, 60, 2)*1.9-.35, 0, 1); hi = np.exp(-((yy-150)/9.)**2)*.10; c = mix(c+hi[..., None], C('d9dfe6')[None, None], np.clip(hk, 0, 1)); s.tex('saya', 'saya', (c, hk*.4, .16+.5*hk+.05*n4, 0*n4))
    s.saya('saya', .0360, .0180, .0305, .0148, 32, lambda t, q: 1., s.L+.016, 44); s.band(.024, .012, 'iron', 1.075); s.sweep([s.oval(s.sa(z)*k_, s.sb(z)*k_, z, cx=-.001) for z, k_ in ((.0125, .80), (.0112, .84), (.0112, 1.06), (.0140, 1.075))], 'iron')
    E = s.E; s.sweep([s.oval(s.sa(z)*k_, s.sb(z)*k_, z, cx=-.001) for z, k_ in ((E-.058, 1.0), (E-.0575, 1.055), (E-.010, 1.055), (E-.003, 1.02), (E+.001, .90), (E+.002, .4))], 'iron')
    for sd in (1, -1):      # 石突きの雲形
        for a, z, r in ((-.010, E-.060, .0085), (.004, E-.066, .0075), (.016, E-.060, .0085)): s.sweep([[(a+r*k_*math.cos(t), sd*(s.sb(z)*math.sqrt(max(.05, 1-((a+r*k_*math.cos(t)+.001)/s.sa(z))**2))+h), z+r*k_*math.sin(t)) for t in (2*PI*i/12 for i in range(12))][::-sd] for k_, h in ((1.05, -.002), (1., .0012), (.1, .0016))], 'iron')
    bow(s, 'himo', (.086, .101, .172, .187), .0066, .137); return s
#YUGANE>
def e_fu(a, k=1.):      # 写真寄りの絵を、ほかの刀と同じ筆の絵へそろえる：細かいざらつきを平らにし、際に墨の線を入れる
    b = (np.clip(a, 0, 1)*255).astype(np.uint8)
    for _ in range(3): b = cv2.bilateralFilter(b, 7, 26, 5)
    c = b.astype(np.float32)/255; l = c.mean(-1); ln = np.clip((cv2.GaussianBlur(l, (0, 0), 2.6)-cv2.GaussianBlur(l, (0, 0), .9)-.012)*9, 0, 1)*k; g = l[..., None]; return np.clip((g+(c-g)*1.14)*(1-.55*ln[..., None]), 0, 1)
def kitsune_men(h=256, w=256):      # 狐の面。縦=額→顎、横=左→右。白地に朱
    y, x = np.mgrid[0:h, 0:w].astype(np.float32); u, v = x/(w-1)*2-1, y/(h-1); n = noise(h, w, 5, 5, 4); c = C('f1ebe0')[None, None]*(.90+.12*n[..., None]); a = np.zeros((h, w), np.uint8); r = np.zeros((h, w), np.uint8); q = lambda L: [(np.array(L)*[w/2, h]+[w/2, 0]).astype(np.int32)]
    for sg in (1, -1):
        cv2.fillPoly(r, q([(sg*.50, .10), (sg*.84, .02), (sg*.80, .27), (sg*.52, .27)]), 255, cv2.LINE_AA)      # 耳の内
        cv2.fillPoly(a, q([(sg*.16, .575), (sg*.36, .535), (sg*.66, .470), (sg*.52, .575), (sg*.32, .605)]), 255, cv2.LINE_AA)      # 細い目
        cv2.fillPoly(r, q([(sg*.10, .60), (sg*.36, .505), (sg*.80, .400), (sg*.70, .490), (sg*.40, .560)]), 255, cv2.LINE_AA)      # 目の上の朱
        cv2.fillPoly(r, q([(sg*.30, .64), (sg*.56, .590), (sg*.74, .550), (sg*.58, .630)]), 255, cv2.LINE_AA)
        for k in range(3): cv2.polylines(r, q([(sg*(.34+.03*k), .70+.045*k), (sg*(.60-.03*k), .685+.055*k), (sg*(.78-.07*k), .655+.065*k)]), False, 255, 4, cv2.LINE_AA)      # ひげ
        cv2.polylines(a, q([(0, .905), (sg*.13, .925), (sg*.30, .890)]), False, 255, 3, cv2.LINE_AA)
    cv2.fillPoly(r, q([(0, .20), (.10, .34), (0, .47), (-.10, .34)]), 255, cv2.LINE_AA); [cv2.fillPoly(r, q([(sg*.15, .27), (sg*.23, .36), (sg*.13, .44)]), 255, cv2.LINE_AA) for sg in (1, -1)]; cv2.ellipse(a, (w//2, int(h*.835)), (int(w*.060), int(h*.022)), 0, 0, 360, 255, -1, cv2.LINE_AA)
    r, a = (cv2.GaussianBlur(z, (0, 0), .8).astype(np.float32)/255 for z in (r, a)); c = mix(mix(c, C('b3261c')[None, None], r*(.80+.2*n)), C('1a0f0d')[None, None], a); c = c*(1-.32*np.clip((np.abs(u)-.55)/.45, 0, 1)**2)[..., None]; return c, n*.2+r*.2-a*.4, .34+.1*n, 0*n
def mukaebi():      # 迎え火。狐火の衣装の刀。設計図 art/raw/mukaebi_sword.jpg, mukaebi_sword_parts.jpg。+x=刃の側
    from scipy.ndimage import median_filter as mf, gaussian_filter1d as g1
    u, X0_, AX = .0013, 325, 224; Z = lambda a: (a-X0_)*u; s = Sword(0., Z(967)); y, x = yx(256, 256); a_, b_ = noise(256, 256, 5, 5, 5), noise(256, 256, 26, 26, 3)
    im = lambda f: cv2.imread(f'{ROOT}/art/raw/{f}.jpg')[..., ::-1].astype(np.float32)/255; I, P_ = im('mukaebi_sword'), im('mukaebi_sword_parts')
    # 刃：設計図の鋼を、列ごとに拾う
    l = I.mean(-1); tp, bt = np.zeros(1024), np.zeros(1024)
    for a in range(366, 967): q = np.nonzero(l[150:275, a] > .235)[0]; tp[a], bt[a] = (150+q.min(), 150+q.max()) if len(q) else (178, 179)
    for v in (tp, bt): v[366:944] = g1(mf(v[366:944], 21), 3, mode='nearest'); v[:372] = v[374]
    e0 = 936; tp[e0:967] = np.interp(np.arange(e0, 967), (e0, 966), (tp[e0], 178.2)); bt[e0:967] = np.interp(np.arange(e0, 967), (e0, 942, 948, 954, 960, 966), (bt[e0], 204.4, 199.6, 193.4, 186.2, 178.8))
    k = np.zeros(l.shape, np.uint8)
    for a in range(334, 967): k[int(round(tp[a])):int(round(bt[a]))+1, a] = 1
    x0, x1 = 328, 972; X_ = np.linspace(x0, x1, 1024); Xs = np.where(X_ < 368, 736-X_, X_); ix = np.arange(1024); t_, b__ = np.interp(Xs, ix, g1(tp, 2)), np.interp(Xs, ix, g1(bt, 2)); q = np.linspace(.05, .94, 256)[:, None]; B = np.clip(cv2.remap(I, np.tile(Xs, (256, 1)).astype(np.float32), (b__+(t_-b__)*q).astype(np.float32), cv2.INTER_CUBIC), 0, 1)      # 刃を真っすぐに伸ばして写す（背の線がぎざぎざにならない）
    c = e_fu(B, .35); red = np.clip((c[..., 0]-c[..., 2]-.07)*4.2, 0, 1); c = mix(c*1.10, C('ff5a30')[None, None], red*.16); l = c.mean(-1); s.hot = red
    s.tex('blade', 'blade', (np.clip(c, 0, 1), (l-cv2.GaussianBlur(l, (0, 0), 6))*.5*(1-red), .20+.10*red, .80*(1-red)))
    N_ = 96; A_ = np.r_[np.linspace(334, 930, N_-24), np.linspace(932, 966, 24)]; sd = [(0, 0), (.16, .30), (.42, .80), (.62, 1), (.70, .80), (.82, .78), (.93, .86), (1., .55)]; sec = sd+[(q, -h_) for q, h_ in sd[-1:0:-1]]; V, F, U = [], [], []
    for a in A_:
        t_, b__ = np.interp(a, ix, tp), np.interp(a, ix, bt); w = .0054*(1-.40*max(0, (a-480)/487))*min(1, (b__-t_)/20)**.7
        for q, h_ in sec: b = b__+(t_-b__)*q; V.append(((b-AX)*u, h_*w, Z(a))); U.append((q, (a-x0)/(x1-x0)))
    m = len(sec); F = [(i*m+j, i*m+(j+1) % m, (i+1)*m+(j+1) % m, (i+1)*m+j) for i in range(N_-1) for j in range(m)]+[tuple(range(m))[::-1], tuple((N_-1)*m+j for j in range(m))]; s.add(V, F, [[U[i] for i in f] for f in F], 'blade', False)
    zc = np.linspace(0, Z(944), 60); mid = g1(np.interp(zc/u+X0_, np.arange(1024), (tp+bt)/2)-AX, 4, mode='nearest')*u; mid -= mid[0]*np.clip(1-zc/.06, 0, 1); sl = (mid[-1]-mid[-8])/(zc[-1]-zc[-8]); hz, hx = [Z(a) for a in (60, 100, 190, 280, 325)], [(b-AX)*u for b in (190, 197, 210.5, 221.5, 224)]
    s.curve = lambda z: float(np.interp(z, hz, hx)) if z < 0 else float(np.interp(z, zc, mid)) if z <= zc[-1] else float(mid[-1]+sl*(z-zc[-1])); W = lambda a, b, w=0.: ((b-AX)*u, w, Z(a))      # 絵の点 → 模型の点
    # 色
    s.tex('iron', 0, (mix(C('35343a')[None, None]*(.72+.6*b_[..., None]), C('66646a')[None, None]*(.8+.4*b_[..., None]), np.clip((a_-.45)*2.2, 0, 1)), a_*.5+b_*.7, .42+.2*b_, .75+0*a_)); s.tex('ito', 2, t_ito('d0303a', .72)); s.tex('same', 3, t_same('ecdcb4', '9c8456')); s.tex('gold', 7, (C('b4913f')[None, None]*(.6+.6*b_[..., None]), b_*.6, .34+.2*b_, .85+0*a_))
    q = np.mod((x/256+y/256)*2, 1); f_ = np.abs(q-.5)*2; cr = np.mod(np.floor((x/256+y/256)*2), 2); fz = noise(256, 256, 40, 12, 3); c = mix(C('b02a30')[None, None]*np.ones((256, 256, 1)), C('ead9c6')[None, None], cr)*(.50+.50*(1-f_**3))[..., None]*(.86+.25*fz[..., None]); s.tex('himo', 1, (c, (1-f_**2)*1.1+.2*fz, .80+0*x, 0*x))
    c = e_fu(cv2.resize(P_[114:182, 735:794], (256, 256), interpolation=cv2.INTER_CUBIC), .6); red = np.clip((c[..., 0]-c[..., 2]-.12)*4, 0, 1); c = mix(c*1.25, C('d8371c')[None, None], red*.55); s.tex('haba', 4, (np.clip(c, 0, 1), red*.8+.2*b_, .40+0*x, .6*(1-red))); s.men = red
    c = e_fu(cv2.resize(P_[54:234, 58:234], (256, 256), interpolation=cv2.INTER_CUBIC), .8); l = c.mean(-1); s.tex('tsuba', 5, (np.clip(c*1.45, 0, 1), l*1.6, .40+.1*b_, .72+0*x)); s.tex('men', 6, kitsune_men())
    # はばき：黒鉄に朱の炎
    zA, zB = Z(329), Z(361); H = [(.0232, .0062), (.0195, .0094), (-.0205, .0094), (-.0238, .0062)]; Q = H+[(a, -b) for a, b in H[::-1]]; m = len(Q); V = [(a*k_, b*k_, z) for z, k_ in ((zA, 1.), (zB-.0016, 1.), (zB, .955)) for a, b in Q]; F, U = [], []
    for j in range(2):
        for i in range(m): e = (i+1) % m; F.append((j*m+i, j*m+e, (j+1)*m+e, (j+1)*m+i)); U.append([(.5+V[t][0]/.0486, (V[t][2]-zA)/(zB-zA)) for t in F[-1]])
    F.append(tuple(2*m+i for i in range(m))); U.append([(.5+V[2*m+i][0]/.0486, .97) for i in range(m)]); s.add(V, F, U, 'haba', True, False)
    # 鍔：部品図の透かし（炎）を、そのまま切り抜く。x=絵の下、y=絵の左
    g = cv2.resize(P_[54:234, 58:234].mean(-1), (704, 720), interpolation=cv2.INTER_CUBIC); g = cv2.GaussianBlur(g, (0, 0), 2.2); k = ((g-cv2.GaussianBlur(g, (0, 0), 60)*.25) > .115).astype(np.uint8); n_, lab, sts, _ = cv2.connectedComponentsWithStats(k); k = (lab == 1+np.argmax(sts[1:, 4])).astype(np.uint8); cv2.ellipse(k, (344, 366), (92, 168), 0, 0, 360, 1, -1); n_, lab, sts, _ = cv2.connectedComponentsWithStats(1-k)
    for i in range(1, n_): k[(lab == i) & (sts[i, 4] < 500)] = 1
    ks = .133/690; o = kiri(s, k, lambda a, b, h=0: ((b-366)*ks, (344-a)*ks), lambda a, b: (b/720, a/704), lambda a, b: .0052 if (a-344)**2/92**2+(b-366)**2/168**2 < 1.05 or (a-344)**2/322**2+(b-366)**2/330**2 > .86 else .0038, 'tsuba', 40, 1.6, 4., True)
    for v in o.data.vertices: cx, cy, cz = v.co; v.co = (cx, cz, cy+.0040)
    s.sweep([s.oval(a, b, z, 28) for a, b, z in ((.0252, .0135, .0085), (.0260, .0142, .0094), (.0260, .0142, .0112), (.0250, .0132, .0120))], 'gold')
    # 柄
    HL = .286; s.grip('same', HL, .0246, .0176); s.ito('ito', 12, .0054, True, 1.05, -.036, -HL+.012, hiro=1.05); e_ = lambda a0, a1: s.sweep([s.oval(a*1.05, b*1.08, z) for a, b, z in ((.0240, .0170, a0), (.0258, .0190, a0+.0015), (.0262, .0194, a0+.004), (.0255, .0188, (a0+a1)/2), (.0262, .0194, a1-.004), (.0258, .0190, a1-.0015), (.0240, .0170, a1))], 'iron'); e_(-.031, -.001); e_(-HL-.008, -HL+.006)
    s.sweep([s.oval(.0222*q, .0156*q, z) for q, z in ((1.02, -HL-.006), (.98, -HL-.022), (.86, -HL-.031), (.60, -HL-.0365), (.2, -HL-.038))], 'same')
    # 柄頭：狐の尾。背の側を流れて、先が跳ね上がる
    P = np.array([W(104, 184), W(92, 177.5), W(80, 174), W(69, 176), W(60, 181.5), W(52, 185), W(46, 183.5), W(41, 177)]); t = np.linspace(0, 1, len(P)); from scipy.interpolate import CubicSpline as CS; P = CS(t, P)(np.linspace(0, 1, 22)); rt = lambda q: float(np.interp(q, (0, .15, .42, .62, .80, .93, 1), (.0085, .0122, .0142, .0118, .0072, .0036, .0004)))
    s.tube([tuple(p) for p in P], rt, 'iron', 12, 1.15, bend=False); d_ = np.gradient(P, axis=0); d_ /= np.linalg.norm(d_, axis=1)[:, None]
    for sg in (1, -1):      # 毛の流れの筋
        for h in (-.55, .05, .62): s.tube([tuple(P[i]+np.array([-d_[i][2], 0, d_[i][0]])*rt(i/21)*math.sin(h)*.98+np.array([0, sg*rt(i/21)*1.12*math.cos(h), 0])) for i in range(1, 21)], lambda q: .0017*math.sin(PI*min(1, q*.96+.02))**.6+.0002, 'iron', 5, bend=False)
    s.tube([W(96, 213), W(84, 214.5), W(73, 210), W(66, 201), W(66, 191), W(72, 184)], lambda q: .0074*(1-.30*q), 'iron', 9, 1.7, bend=False)
    for sg in (1, -1):
        s.tube([(W(73.5, 193.5)[0]+.0072*math.cos(t), sg*.0150, W(73.5, 193.5)[2]+.0072*math.sin(t)) for t in np.linspace(0, 2*PI, 17)], .0024, 'iron', 6, bend=False); s.sweep([[(.0075*math.cos(t)*k_, sg*(.0188+h), -HL+.0125+.0150*math.sin(t)*k_) for t in (2*PI*i/14 for i in range(14))][::-sg] for k_, h in ((1.05, -.003), (1., .0034), (.6, .0046), (.1, .0050))], 'ito')      # 紐の留め
        for i in range(3): ball(s, (0, sg*(s.hb(-.0890)+.0016), -.0890-.0178*i), .0068, 'iron', 9, (1.25, .55, .95))      # 目貫
        ball(s, (0, sg*(s.hb(-.07)+.0010), -.0712), .0042, 'gold', 9, (1, .7, 1)); ball(s, (0, sg*(s.hb(-.14)+.0008), -.1420), .0034, 'iron', 8, (1, .7, 1))
        # 狐の面：縁と鍔にまたがる。額は背の側（-x）
        M_, N_ = 17, 15; V, F, U = [], [], []; hw, hh = .0138, .0212
        def wd(v): return float(np.interp(v, (0, .12, .27, .33, .45, .60, .75, .88, 1), (.86, .84, .90, .98, 1., .97, .84, .60, .26)))
        for i in range(M_):
            v = i/(M_-1)
            for j in range(N_):
                w_ = -1+2*j/(N_-1); ear = float(np.interp(abs(w_), (0, .34, .50, .82, 1), (.27, .25, .10, .0, .13))); v2 = ear+(1-ear)*v; ww = wd(v2)*w_; dm = max(0, 1-(ww*.98)**2)**.5*(1-.55*abs(v2*2-1.1)**2.4); nose = math.exp(-((v2-.80)/.10)**2-(ww/.26)**2)*.0042+math.exp(-((v2-.62)/.17)**2-(ww/.14)**2)*.0018; V.append((-hh+2*hh*v2, sg*(.0196+.0074*max(0, dm)+nose-(.0028 if min(i, j, M_-1-i, N_-1-j) == 0 else 0)), -.0150+hw*ww)); U.append((v2, .5+.5*ww))
        F = [(i*N_+j, i*N_+j+1, (i+1)*N_+j+1, (i+1)*N_+j) for i in range(M_-1) for j in range(N_-1)]; s.add(V, F, [[U[t] for t in f] for f in F], 'men')
    # 紅白の撚り紐。縞は、面ごとに一撚りずつ回す
    def yori(P, r, bend=False, pit=.026, n=8):
        P = np.array(P, float); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; N = max(4, int(round(L[-1]/pit))*4); q = np.linspace(0, L[-1], N+1); P = np.c_[[np.interp(q, L, P[:, i]) for i in range(3)]].T; V, F, UV = [], [], []; a = np.array([.31, .22, .92])
        for i in range(N+1):
            t = P[min(N, i+1)]-P[max(0, i-1)]; t /= np.linalg.norm(t)+1e-9; a = a-t*(a@t); a /= np.linalg.norm(a)+1e-9; b = np.cross(t, a); V += [tuple(P[i]+(a*math.cos(2*PI*j/n)+b*math.sin(2*PI*j/n))*r) for j in range(n)]
        for i in range(N):
            for j in range(n): e = (j+1) % n; F.append((i*n+j, i*n+e, (i+1)*n+e, (i+1)*n+j)); v0 = i % 4/4; UV.append([(j/n, v0), ((j+1)/n, v0), ((j+1)/n, v0+.25), (j/n, v0+.25)])
        F += [tuple(range(n))[::-1], tuple(N*n+j for j in range(n))]; UV += [[(.2, .2)]*n]*2; return s.add(V, F, UV, 'himo', bend)
    yori([W(74, 192, .020), W(71, 191, 0), W(74, 192, -.020)], .0040); yori([W(72, 193, .018), W(72, 204, .014), W(72.5, 214, .004), W(72.5, 232, .001), W(73, 252, 0)], .0046); yori([W(72, 193, -.018), W(72, 204, -.014), W(72.5, 214, -.004)], .0040)
    for b, r in ((216, .0082), (253, .0084)): ball(s, W(72.7, b, 0), r, 'himo', 10, (.82, 1, 1))
    s.sweep([[(W(0, b)[0], r*math.cos(t)*(1+.10*math.cos(6*t)), W(73+(b-256)*.03, 0)[2]+r*math.sin(t)*(1+.10*math.cos(6*t))) for t in (2*PI*i/18 for i in range(18))] for b, r in ((255, .0050), (260, .0072), (266, .0074), (278, .0104), (289, .0122), (290.5, .0112))], 'ito', bend=False)
    s.sweep([[(W(0, b)[0], -.0065+r*math.cos(t), W(70.5, 0)[2]+r*math.sin(t)) for t in (2*PI*i/8 for i in range(8))] for b, r in ((258, .0030), (270, .0052), (287, .0060), (288, .0054))], 'himo', bend=False)
    # 鞘：罅の入った白漆に、墨と朱の炎
    tpS = ((232, 454.5), (469, 460.8), (592, 458.6), (718, 448.6), (813, 436.8), (908, 423.4), (933, 419), (971, 413.5)); btS = ((232, 506.5), (469, 513.2), (592, 510.2), (718, 501.4), (813, 487.4), (908, 472.4), (933, 467.4), (971, 457.4))
    c = unroll('mukaebi_sword_parts', tpS, btS, 224, 972, True)[..., ::-1]/255; c = cv2.resize(c, (1024, 256), interpolation=cv2.INTER_AREA); col = lambda a: int((a-224)/748*1024); a, b = col(288), col(446); w_ = col(596)-b; src = c[:, b:b+w_]; f = src[:, ::-1]; f = np.concatenate([f, src, f], 1)[:, w_-(b-a)%w_ if 0 else 0:][:, :b-a]; f = f[:, ::1]; c[:, a:b] = f; bl = np.linspace(0, 1, 14)[None, :, None]; c[:, a-14:a] = c[:, a-14:a]*(1-bl)+c[:, a:a+14][:, ::-1]*bl
    crm = c[:, col(470):col(585)].mean((1, 2)); g_ = np.clip(crm[90:170].mean()/np.maximum(crm, .05), .85, 3.2); keep = np.interp(np.arange(1024), (col(700), col(900)), (1, .25)); c = c*(1+(g_[:, None]-1)*keep[None])[..., None]; c = e_fu(np.clip(c*1.02, 0, 1), .55); l = c.mean(-1); s.tex('saya', 'saya', (c, (l-cv2.GaussianBlur(l, (0, 0), 3))*1.2, .26+.08*noise(256, 1024, 5, 20, 4), np.interp(np.arange(1024), (col(918), col(924)), (0, .6))[None]+0*l))
    s.saya('saya', .0368, .0184, .0300, .0150, 32, lambda t, q: 1., s.L+.020, 48); s.sweep([s.oval(s.sa(z)*k_, s.sb(z)*k_, z, cx=-.001) for z, k_ in ((.0120, .80), (.0108, .86), (.0106, 1.05), (.0125, 1.07), (.0225, 1.07), (.0235, 1.04))], 'iron')
    E = s.E; s.sweep([s.oval(s.sa(z)*k_, s.sb(z)*k_, z, 32, cx=-.001) for z, k_ in ((E-.0585, 1.0), (E-.0575, 1.055), (E-.030, 1.058), (E-.012, 1.055), (E-.004, 1.03), (E+.001, .92), (E+.003, .5))], 'saya', v=(1-.0585/E, 1))      # 石突き：絵の雲形の透かしを、そのまま写す
    # 下げ緒：紅白の縄を三巻きずつ、前で斜めに交わし、背で蝶に結ぶ
    zm = .140; r = .0052; on_ = lambda t, z, h=0.: ((s.sa(z)+r*.8+h)*math.cos(t)-.001, (s.sb(z)+r*.8+h)*math.sin(t), z)
    for i in range(3):
        for sg in (1, -1): z0 = zm+sg*(.0195+.0112*i); yori([on_(t, z0+sg*.004*math.cos(t)) for t in np.linspace(0, 2*PI, 25)], r, True, .024)
    for sd in (1, -1):
        for z0, z1 in ((zm-.036, zm+.020), (zm+.036, zm-.020)): yori([on_(t, z0+(z1-z0)*q, .0065) for q, t in zip(np.linspace(0, 1, 11), np.linspace(PI*.96, PI*.40, 11)*sd)], r*.95, True, .024)
        s.sweep([[(.012+.0085*math.cos(t)*k_, sd*(s.sb(zm)*.86+h), zm+.0125*math.sin(t)*k_) for t in (2*PI*i/16 for i in range(16))][::-sd] for k_, h in ((1.05, 0), (1.05, .0052), (.62, .0072), (.1, .0074))], 'iron')      # 栗形
    xb = -s.sa(zm)-.006; B5 = lambda P, n=30: np.array([[math.comb(len(P)-1, i)*(1-t)**(len(P)-1-i)*t**i for i in range(len(P))] for t in np.linspace(0, 1, n)]) @ np.array(P, float)
    for sg in (1, -1):
        yori(B5([(xb, .002, zm+sg*.004), (xb-.012, .003, zm+sg*.030), (xb-.050, .005, zm+sg*.072), (xb-.052, .006, zm+sg*.132), (xb+.004, .005, zm+sg*.122), (xb+.002, .003, zm+sg*.040), (xb+.001, .001, zm+sg*.006)]), r*.92, True, .024)
        for i in range(2): yori([(xb+.003+.0070*math.cos(t), .0125*math.sin(t), zm+sg*(.006+.0098*i)) for t in np.linspace(0, 2*PI, 15)], r*.95, True, .024)
    P = B5([(xb, .004, zm+.008), (xb-.006, .012, zm+.050), (xb+.012, .013, zm+.090), (xb+.010, .014, zm+.128)]); yori(P, r*.9, True, .024); s.sweep([[(P[-1][0]+q*math.cos(t), P[-1][1]+q*math.sin(t), P[-1][2]+dz) for t in (2*PI*i/10 for i in range(10))] for q, dz in ((.0044, -.002), (.0060, .002), (.0075, .012), (.0066, .0125))], 'ito'); return s
#MUKAEBI>
JU_PK = [(431, 194.5), (473.5, 195.5), (515.5, 195), (557.5, 195), (599.5, 193.5), (641.5, 192.5), (683, 189.5), (725, 186.5), (767, 182.5), (808.5, 177.5), (850, 171.5), (891.5, 165.5)]      # 十二の段の角（設計図の px）。十三段目は切先まで
JU_TL = [(385, 199.5), (433, 201.5), (475, 201.5), (517, 202.5), (559, 201.5), (601, 202), (643, 201), (684.5, 198.5), (726, 195.5), (768, 191.5), (810, 185.5), (851.5, 180.5), (892.5, 174.5)]
JU_BR = [(421, 217.5), (462.5, 218.5), (505.5, 218.5), (547, 218.5), (590, 218), (632.5, 216.5), (674.5, 214), (716.5, 211), (758.5, 207), (800, 202.5), (842, 198), (883.5, 191)]
JU_Z = lambda a: (a-342)*.0013; JU_X = lambda b: (b-217)*.0013
def ita(h, w, sd):      # 古い床板：長い木目と、細い割れ
    y, x = yx(h, w); a = noise(h, w, 22, 1.5*w/h, 4); b = noise(h, w, 7, 1.2*w/h, 3); f = noise(h, w, 70, 5*w/h, 3); g = .5+.5*np.sin(b*30+y*.10); c = mix(C('5c412c')[None, None], C('a27b55')[None, None], np.clip(.20+.45*g+.55*(a-.5)+.35*(f-.5), 0, 1)); m = np.zeros((h, w), np.uint8); r = np.random.default_rng(sd)
    for _ in range(int(16*w/h)): x0, y0, L = r.uniform(0, w), r.uniform(6, h-6), r.uniform(30, 120); cv2.polylines(m, [np.array([(x0+L*q, y0+5*math.sin(q*5+x0)+r.uniform(-1, 1)) for q in np.linspace(0, 1, 9)], np.int32)], False, int(r.uniform(90, 230)), 1, cv2.LINE_AA)
    k = m/255.; return mix(c, C('20140d')[None, None], k*.85), g*.3+f*.3-k, .80-.1*g, np.zeros((h, w), np.float32)
def jusanya():      # 十三夜。段数えの刀「段の刃」。設計図 art/raw/jusanya_sword.jpg。+x=刃の側。峰の側が十三の段になり、段のすき間が月の色に光る
    from scipy.interpolate import PchipInterpolator as PC
    u = .0013; Z, X = JU_Z, JU_X; s = Sword(0., Z(983.5)); s.curve = lambda z: 0.; I = cv2.imread(f'{ROOT}/art/raw/jusanya_sword.jpg')[..., ::-1].astype(np.float32)/255; n = noise(256, 256, 7, 7, 4); a_, b_ = noise(256, 256, 5, 5, 5), noise(256, 256, 26, 26, 3)
    BOT = [(385, 239.5), (450, 241), (500, 241.5), (560, 241), (600, 240), (640, 238.5), (700, 234.5), (760, 229), (800, 224), (840, 217), (880, 209.5), (910, 203), (925, 199.5), (940, 193.5), (955, 184.5), (968, 173.5), (978, 161.5), (983.5, 155)]
    top = [JU_TL[0]]+[q for i in range(12) for q in (JU_PK[i], JU_TL[i+1])]+[(956, 162), (983.5, 155)]; bt = PC(*zip(*BOT)); BL = [(385, 218)]+JU_BR+[(921, 185)]; bl = lambda a: float(np.interp(a, *zip(*BL)))
    # 刃：設計図の絵を、そのまま貼る。外の暗い色は、いちばん近い鋼の色で埋める
    k = np.zeros(I.shape[:2], np.uint8); cv2.fillPoly(k, [(np.array([(343, 199.5)]+top+BOT[::-1]+[(343, 239.5)])*16).astype(np.int32)], 1, 8, 4); J = I.copy(); J[:, 343:388] = I[:, 390:435][:, ::-1]; x0, x1, y0, y1 = 343, 987, 150, 246; B = bleed(J, cv2.erode(k, np.ones((5, 5), np.uint8)))[y0:y1, x0:x1]; c = np.clip(cv2.resize(B, (1024, 256), interpolation=cv2.INTER_CUBIC), 0, 1); l = c.mean(-1)
    s.hot = np.clip((c[..., 2]-c[..., 0]-.09)*4.5, 0, 1)*np.clip((l-.36)*3.2, 0, 1)*np.interp(np.linspace(x0, x1, 1024), (838, 850), (1, .34))[None]; k_ = np.interp(np.linspace(x0, x1, 1024), (838, 850, 930, 950), (0, 1, 1, 0))[None, :, None]*(np.linspace(y0, y1, 256)[:, None] < np.interp(np.linspace(x0, x1, 1024), *zip(*BL))[None])[..., None]; c = np.clip(c*1.18+.02, 0, 1)*(1-k_)+k_*np.clip(c, 0, 1)**1.5*np.array([.78, .91, .98]); s.tex('blade', 'blade', (c, (l-cv2.GaussianBlur(l, (0, 0), 6))*.5, .36-.18*np.clip(l*1.4, 0, 1), .80*(1-.8*s.hot))); uv = lambda a, b: ((b-y0)/(y1-y0), (a-x0)/(x1-x0))
    def th(a, b): w = .0064*(1-.42*max(0, (a-560)/424)); base = bl(a); return w*max(.04, min(1., (float(bt(min(983, max(385, a))))-b)/max(6., float(bt(min(983, max(385, a))))-base))) if b > base else w*(.42 if a < 921 else max(.15, .9-(base-b)/40))
    kb = np.zeros((98*3, 648*3), np.uint8); q_ = lambda a, b: ((a-341)*3, (b-149)*3); bk = [(343, 201.)]+[(a-(.8 if i % 2 else 0), b+1.3) for i, (a, b) in enumerate(top[:-2])]+[(956, 162), (983.5, 155)]; cv2.fillPoly(kb, [(np.array([q_(*e) for e in bk+[(float(a), float(bt(a))) for a in np.linspace(983.4, 385, 130)]+[(343, 239.5)]])*16).astype(np.int32)], 1, 8, 4); f_ = lambda a, b: (a/3+341, b/3+149)      # 芯の板は、段の板より少し内側。三倍の細かさで切る
    kiri(s, kb, lambda a, b, h=0: (X(f_(a, b)[1]), Z(f_(a, b)[0])), lambda a, b: uv(*f_(a, b)), lambda a, b: th(*f_(a, b)), 'blade', 39, 1.0, 4.5, True)
    def slab(P, hs, e=.9, cell='blade', uv=uv, pos=lambda a, b: (X(b), Z(a)), smooth=False, fuchi=None):      # 角ごとに厚みの違う板。縁を小さく落とす。fuchi: 縁だけ別の絵
        m = len(P); g = np.mean(P, 0); q = [np.array(p)+(g-np.array(p))*min(.4, e*1.6/np.linalg.norm(g-np.array(p))) for p in P]; V, U = [], []
        for sd, L_ in ((1, q), (1, P), (-1, P), (-1, q)):
            for i, p in enumerate(L_): h = hs[i]-(.0011 if L_ is P else 0); xx, zz = pos(*p); V.append((xx, sd*h, zz)); U.append(uv(*q[i]))
        F = [tuple(range(m)), tuple(reversed(range(3*m, 4*m)))]+[(j*m+i, (j+1)*m+i, (j+1)*m+(i+1) % m, j*m+(i+1) % m) for j in range(3) for i in range(m)]
        if fuchi: s.add(V, F[2:], [[(.3, .3)]*4 for f in F[2:]], fuchi, False, smooth); F = F[:2]; W_ = sorted({i for f in F for i in f}); F = [tuple(W_.index(i) for i in f) for f in F]; V = [V[i] for i in W_]; U = [U[i] for i in W_]
        return s.add(V, F, [[U[i] for i in f] for f in F], cell, False, smooth)
    for i in range(13):      # 段：切先の側の角がいちばん厚く、次の段へ一段落ちる
        bl_ = (385, 218) if i == 0 else (JU_BR[i-1][0]+4, bl(JU_BR[i-1][0]+4)); w = .0064*(1-.42*max(0, (bl_[0]-560)/424))
        slab([bl_, JU_BR[i], JU_PK[i], JU_TL[i]] if i < 12 else [bl_, (918, 185.4), (948, 165.2), JU_TL[12]], [w*1.02, w*1.22, w*1.06, w*.72] if i < 12 else [w*1.02, w*1.02, w*.55, w*.72])
    # 色
    s.tex('iron', 0, (mix(C('4a4644')[None, None]*(.72+.6*b_[..., None]), C('7a4a34')[None, None]*(.75+.5*b_[..., None]), np.clip((a_-.42)*2.4, 0, 1)), a_*.5+b_*.7, .50+.25*b_, .62-.3*a_)); s.tex('ito', 1, t_ito('5e5a4c', .58)); s.tex('same', 2, (C('b4946a')[None, None]*(.70+.5*b_[..., None]), b_*.5, n*0+.8, n*0)); s.tex('nawa', 3, t_rope(256, 256, '9c8f7c'))
    w_ = ita(256, 256, 3); s.tex('wood', 4, w_); s.tex('brass', 5, (C('a98a4c')[None, None]*(.55+.6*b_[..., None]), b_*.6, .34+.2*b_, .85+0*a_))
    def crop(name, slot, x0, y0, x1, y1, metal):      # 設計図の金具を、そのまま貼る
        q = cv2.resize(I[y0:y1, x0:x1], (256, 256), interpolation=cv2.INTER_CUBIC); q = np.clip(q*1.12+.01, 0, 1); ok = (q.max(-1) > .17).astype(np.uint8); ok = cv2.morphologyEx(cv2.morphologyEx(ok, cv2.MORPH_CLOSE, np.ones((25, 25), np.uint8)), cv2.MORPH_OPEN, np.ones((25, 25), np.uint8)); q = bleed(q, cv2.erode(ok, np.ones((9, 9), np.uint8), borderValue=1)); l = q.mean(-1); s.tex(name, slot, (q, (l-cv2.GaussianBlur(l, (0, 0), 7))*.9, n*0+.42, n*0+metal)); return lambda a, b: ((b-y0)/(y1-y0), (a-x0)/(x1-x0))
    ca = crop('kojiri', 6, 931, 365, 985, 423, .25); ha = crop('haba', 7, 349, 198, 384, 239, .75)
    # はばき・真鍮の輪
    box = lambda a, y0, y1, hy, m=24, p=5: [(x, y, Z(a)) for x, y, _ in kaku((X(y1)-X(y0))/2, hy, 0, m, p, (X(y0)+X(y1))/2)]
    def plan(rings, cell, uv, px):      # 横から見た絵を貼る筒。rings: (a, 上, 下, 厚み)
        R_ = [box(a, *q) for a, *q in rings]; m = len(R_[0]); V = [p for r in R_ for p in r]; U = [uv(px(p[2]), p[0]/u+217) for p in V]; F = [(j*m+i, j*m+(i+1) % m, (j+1)*m+(i+1) % m, (j+1)*m+i) for j in range(len(R_)-1) for i in range(m)]+[tuple(reversed(range(m))), tuple((len(R_)-1)*m+i for i in range(m))]; s.add(V, F, [[U[i] for i in f] for f in F], cell, False, False)
    pz = lambda z: z/u+342
    plan([(347, 197, 240, .0098), (372, 196.5, 240, .0098), (373, 197.5, 239.5, .0088), (384, 198, 239.5, .0084), (385.5, 200, 238.5, .0060)], 'haba', ha, pz)
    s.sweep([[(X(217.5)+.0425*q*math.cos(t), .0265*q*math.sin(t), Z(346)+d) for t in (2*PI*i/32 for i in range(32))] for q, d in ((.84, -.004), (1, -.003), (1.02, .001), (.97, .0045), (.84, .0052), (.72, .0030))], 'brass')
    # 鍔：折れた床板を、釘で留めて重ねた物
    g_ = np.random.default_rng(13)
    def board(y, w, zc, t, b0, b1, sd):      # 一枚の板。両端は、ささくれて折れている
        g = np.random.default_rng(sd); m = 5; rr = []; js = [g.uniform(0, 1, m) for _ in range(2)]
        xs = [X(b0), X(b0)+.027]+list(np.linspace(X(b0)+.044, X(b1)-.044, 4))+[X(b1)-.027, X(b1)]; xs = xs if b1-b0 > 60 else list(np.linspace(X(b0), X(b1), 8)); V, F, U = [], [], []; N_ = len(xs); ja = min(.022, .7*(xs[1]-xs[0]))
        for j, x in enumerate(xs):
            for i in range(m):
                v = i/(m-1)*2-1; e = (js[0][i]*ja if j == 0 else -js[1][i]*ja if j == N_-1 else 0); k_ = (.72 if j in (0, N_-1) else 1); dz = .0005*math.sin(x*70+sd)+.0007*math.sin(i*2.4+sd); V += [(x+e, y+v*w/2, Z(zc)+t/2*k_+dz), (x+e, y+v*w/2, Z(zc)-t/2*k_+dz)]
        q = lambda j, i, k_, d=0, e=0: (j*m+i)*2+k_; uu = lambda j, i, k_, d=0, e=0: (lambda a, b: (a, b+.06*e))(d*.11*(1 if i < 2 else -1)+(.08+.84*i/(m-1))*.5+(sd % 2)*.5, .02+.96*j/(N_-1))
        for j in range(N_-1):
            for i in range(m-1): F += [[(j, i, 0), (j+1, i, 0), (j+1, i+1, 0), (j, i+1, 0)], [(j, i, 1), (j, i+1, 1), (j+1, i+1, 1), (j+1, i, 1)]]
            F += [[(j, 0, 0), (j, 0, 1, 2), (j+1, 0, 1, 2), (j+1, 0, 0)], [(j, m-1, 0), (j+1, m-1, 0), (j+1, m-1, 1, 2), (j, m-1, 1, 2)]]
        for i in range(m-1): F += [[(0, i, 0), (0, i+1, 0), (0, i+1, 1, 0, 1), (0, i, 1, 0, 1)], [(N_-1, i, 0), (N_-1, i, 1, 0, -1), (N_-1, i+1, 1, 0, -1), (N_-1, i+1, 0)]]
        s.add(V, [tuple(q(*e) for e in f) for f in F], [[uu(*e) for e in f] for f in F], 'wood', False, False)
    for y, w, zc, t, b0, b1, sd in ((.050, .020, 331, .0150, 163, 272, 1), (.0335, .019, 341, .0165, 142, 292, 2), (.0165, .021, 336, .0150, 148, 300, 3), (-.001, .020, 345, .0160, 133, 297, 4), (-.018, .020, 335, .0150, 139, 286, 5), (-.0345, .019, 343, .0165, 147, 301, 6), (-.050, .018, 334, .0150, 168, 266, 7)): board(y, w, zc, t, b0, b1, sd)
    for sd in (1, -1):      # 裏から留める桟と、曲がった釘
        board(0, .108, 339+sd*9, .0070, 205 if sd < 0 else 168, 236 if sd < 0 else 199, 8+sd)
        for (a0, b0), (a1, b1), y in (((330, 180), (316, 173), .030*sd), ((352, 180), (368, 168), .034*sd), ((328, 254), (313, 260), .030*sd), ((350, 255), (363, 264), .034*sd)):
            p, q = np.array([X(b0), y, Z(a0)]), np.array([X(b1), y*1.08, Z(a1)]); d = (q-p)/np.linalg.norm(q-p); s.tube([tuple(p), tuple((p+q)/2+np.array([.0012, 0, 0])), tuple(q)], .0021, 'iron', 6); t1 = np.cross(d, [0, 1., 0]); t2 = np.cross(d, t1); s.sweep([[tuple(q+d*h+(t1*math.cos(t)+t2*math.sin(t))*r_) for t in (2*PI*i/9 for i in range(9))] for h, r_ in ((-.0012, .0022), (-.0004, .0060), (.0012, .0058), (.0020, .0030))], 'iron')
    # 柄：設計図のゆるい反り
    cy = PC((40, 60, 100, 150, 200, 250, 300, 322, 346, 400), (193, 195.5, 199.5, 204, 208.5, 212.5, 215.3, 216.3, 217, 217)); s.curve = lambda z: X(float(cy(min(399, max(41, pz(z)))))) if z < .003 else 0.
    HL = -Z(80); s.grip('same', HL, .0262, .0180); s.ito('ito', 11, .0056, True, 1.5, Z(302), Z(86), hiro=.22); s.sweep([s.oval(s.ha(z)+d, s.hb(z)+d, z) for z, d in ((Z(299), .0006), (Z(300), .0026), (Z(310), .0030), (Z(312), .0010))], 'ito')
    kin = lambda L_, cell='iron': s.sweep([s.oval(a, b, Z(z)) for z, a, b in L_], cell); kin([(310, .0270, .0190), (311, .0300, .0214), (314, .0312, .0224), (322, .0306, .0220), (326, .0290, .0205)])
    kin([(40, .012, .008), (42, .0215, .0140), (46, .0262, .0182), (54, .0284, .0200), (74, .0288, .0204), (75, .0306, .0222), (80, .0308, .0224), (82, .0296, .0212)])
    for sd in (1, -1):      # 柄頭の透かし（暗い窓）と、そこへ結んだ紐
        s.sweep([[(-.002+.0135*q*math.cos(t), sd*(.0196+h), Z(60)+.0105*q*math.sin(t)) for t in (2*PI*i/16 for i in range(16))][::-sd] for q, h in ((1.12, -.004), (1.12, .0014), (.84, .0014), (.78, -.0010), (.1, -.0012))], 'iron', smooth=False)
        for dx in (-.0035, .0035): s.tube([(dx, sd*.0185, Z(60)), (dx, sd*.0248, Z(68)), (dx*.9, sd*.0250, Z(78)), (dx*.8, sd*.0215, Z(92))], .0040, 'nawa', 7)
        ball(s, (.003+X(212), sd*.0198, Z(282)), .0042, 'iron', 8, (1, .6, 1))
    P = [(X(189)-s.curve(Z(57))+0, .0225, Z(57)), (.016, .0240, Z(56)), (.030, .0225, Z(58)), (.040, .0215, Z(60))]; s.tube(P, .0030, 'iron', 7); s.sweep([[(.040+h, .0215+r_*math.cos(t), Z(60)+r_*math.sin(t)) for t in (2*PI*i/10 for i in range(10))] for h, r_ in ((-.001, .003), (0, .0088), (.003, .0084), (.0042, .004))], 'iron')
    # 柄の途中：切れた紐を、縄で巻き直した所
    ov = lambda t, z, d: ((s.ha(z)+d)*math.cos(t), (s.hb(z)+d)*math.sin(t), z); loop = lambda a0, a1, ph=0., d=.0052, r=.0034: s.tube([ov(ph+2*PI*i/24, Z(a0+(a1-a0)*(.5-.5*math.cos(2*PI*i/24))), d) for i in range(25)], r, 'nawa', 6)
    for a0, a1, ph in ((226, 233, PI), (243, 253, PI), (262, 247, PI), (266, 281, PI), (288, 297, PI), (229, 222, 0)): loop(a0, a1, ph)
    s.tube([ov(.9, Z(247), .0058), ov(.35, Z(245), .0062), (.040, .010, Z(243)), (.052, .011, Z(244)), (.060, .010, Z(243))], lambda q: .0034-.0012*q, 'nawa', 6)
    for i in range(6): d = g_.uniform(-1, 1, 3); s.tube([(.057, .010, Z(243.5)), (.063+.004*d[0], .010+.003*d[1], Z(243)+.004*d[2]), (.069+.006*d[0], .010+.005*d[1], Z(243)+.007*d[2])], lambda q: .0011*(1-q)+.0002, 'nawa', 3)
    s.curve = lambda z: 0.
    # 鞘：床板を張り合わせた箱。後ろ半分は、刃と同じ段になっている
    s.to = 'Sheath'; wd = ita(256, 1024, 5); yy, xx = yx(256, 1024); ln = np.exp(-((yy-132-3*np.sin(xx*.013))/2.6)**2); s.tex('saya', 'saya', (wd[0]*(1-.75*ln[..., None]), wd[1]-1.5*ln, wd[2], wd[3]))
    o9 = 209; tp_ = lambda a: float(np.interp(a, (343, 450, 546, 560, 585, 635, 676, 718, 760, 818, 860, 886, 890, 900, 930, 985), (189, 190.5, 189, 189, 190, 189, 187, 184, 180.5, 175, 169, 165, 166, 165, 158.6, 152))); bo_ = lambda a: float(np.interp(a, (343, 450, 550, 640, 700, 760, 828, 900, 935, 985), (250.5, 254, 254.5, 251.5, 247.5, 242, 234.5, 225.5, 219.5, 211)))
    line = lambda a: float(np.interp(a, (558, 585, 635, 676, 760, 818, 860, 890), (218.5, 218, 216, 214, 208, 203, 196, 190.5))); HY = lambda a: .0200-.0035*(a-343)/642
    sec = lambda a, t_, b_, hy, d=0.: box(a, t_-d, b_+d, hy+d*u, 32, 4.2); V1 = lambda a: (a-343)/642
    def body(A_, t_, cell='saya', k_=0.): s.sweep([sec(a, t_(a), bo_(a), HY(a)+k_) for a in A_], cell, bend=False, v=(V1(A_[0]), V1(A_[-1])))
    body([343, 380, 420, 460, 500, 545, 556], tp_); body([552, 585, 635, 676, 718, 760, 800, 826], lambda a: line(a)-3); body([826.1, 860, 889], lambda a: line(a)-3, k_=-.0007); body([884, 900, 930, 960, 978], lambda a: tp_(a)+(0 if a < 940 else 1.5), k_=-.0004)
    PK = [(598, 185.5), (639.5, 184.5), (682, 182), (725, 179.5), (767, 176), (809, 171), (850, 165), (892, 158.5)]; TL = [(557, 191), (600, 190.5), (641, 189.5), (684, 187.5), (727, 184), (769, 180.5), (811, 175.5), (852, 169.5)]; s.sweep([sec(a, b_+.6, line(max(558, a))+3, HY(a)-.0048) for a, b_ in TL+[(889, 164.5)]], 'iron', bend=False)
    for i in range(8):
        a0, a1 = TL[i][0]-5, PK[i][0]-9; h = HY(a0)-.0006; slab([(max(556, a0), line(max(558, a0))+1), (a1, line(a1)+1), PK[i], TL[i]], [h-.0004, h+.0030, h+.0026, h-.0030], 1.5, 'wood', lambda a, b, i=i, a0=a0: (.04+.5*((i*.37) % 1)+(b-155)/70*.42, .1+.3*((i*.61) % 1)+(a-a0)/50*.42), fuchi='iron')
    def riv(a, b, sd, r=.0036, lift=0.): ball(s, (X(b), sd*(HY(a)+.0008+lift), Z(a)), r, 'iron', 8, (1, .55, 1))
    def band(a0, a1, d=1.9): s.sweep([sec(a, tp_(a), bo_(a), HY(a), q) for a, q in ((a0, .3), (a0+.4, d), (a1-.4, d), (a1, .3))], 'iron', smooth=False, bend=False)
    band(343, 358, 1.7); band(540.5, 557, 1.7)
    for sd in (1, -1):
        for a, b in ((347, 200), (346, 232), (549, 205), (548, 238)): riv(a, b, sd, .0038, .0020)
        for a, b in ((584, 203), (569, 232), (670, 199), (800, 188), (815, 216), (836, 213), (882, 177)): riv(a, b, sd, .0034, .0010)
    plan([(930.5, tp_(930)+1, bo_(930)-1, HY(930)), (931, tp_(930)-2, bo_(930)+2, HY(930)+.0026), (956, 152.5, 217.5, HY(956)+.0026), (975, 150, 212.5, HY(975)+.0022), (982, 151.5, 206, HY(980)), (987, 155, 198, .0100)], 'kojiri', lambda a, b: ca(min(a, 982), b+o9), pz)
    # 縄：前半分の二重巻き・背の蝶結び・後ろ半分の×巻き
    def sp(t, a, d=.0030): y0, y1 = tp_(a), bo_(a); c_, q = math.cos(t), math.sin(t); p = 2/4.2; return ((X(y0)+X(y1))/2+((X(y1)-X(y0))/2+d)*math.copysign(abs(c_)**p, c_), (HY(a)+d)*math.copysign(abs(q)**p, q), Z(a))
    def nw(f, n_=33, r=.0036): s.tube([f(i/(n_-1)) for i in range(n_)], r, 'nawa', 7, bend=False)
    for a in (404.5, 415.5, 469.5, 480.5): nw(lambda q: sp(2*PI*q, a), 29, .0060)
    for a0, a1 in ((702, 738), (738, 702), (854, 882), (878, 860)): nw(lambda q: sp(PI+2*PI*q, a0+(a1-a0)*(.5-.5*math.cos(2*PI*q)), .0040 if a0 < a1 else .0052), 33, .0040)
    for a, sg in ((716, 1), (882, 1)): xb = X(bo_(a)); s.tube([(xb-.006, .016, Z(a)), (xb+.008, .012, Z(a+1)), (xb+.022, .009, Z(a-1))], lambda q: .0040-.0022*q, 'nawa', 6, bend=False)
    B5 = lambda P, n_=18: [tuple(p) for p in np.array([[math.comb(len(P)-1, i)*(1-t)**(len(P)-1-i)*t**i for i in range(len(P))] for t in np.linspace(0, 1, n_)]) @ np.array(P, float)]; xb = X(188)
    for i in range(7): a = 415+i*9.2; s.tube([(xb-.004+.0075*math.cos(t), .0125*math.sin(t), Z(a)+.0006*math.cos(t)) for t in np.linspace(0, 2*PI, 15)], .0052, 'nawa', 7, bend=False)
    for sd in (1, -1):
        nw(lambda q: (X(189+13*math.sin(PI*q)), sd*(HY(440)+.0052), Z(408+68*q)), 15, .0050); nw(lambda q: (X(203-16*abs(2*q-1)**1.5), sd*(HY(440)+.0098), Z(428+28*q)), 13, .0046)
        s.tube([(X(197)+.012*math.cos(t)*0+X(0)*0+.0125*(1-math.cos(t)), sd*(HY(440)+.0100+.0040*math.sin(t)), Z(441)+.0085*math.sin(t)) for t in np.linspace(0, 2*PI, 17)], .0042, 'nawa', 7, bend=False); s.sweep([[(X(212+28*q_), sd*(HY(440)+.0060)+r_*.75*math.sin(t), Z(441)+r_*math.cos(t)) for t in (2*PI*i/10 for i in range(10))] for q_, r_ in ((0, .003), (.04, .0075), (.5, .0085), (.92, .0080), (1, .003))], 'iron', bend=False)
    for sg, y in ((1, .006), (-1, -.006)):
        c0 = 445+sg*30; s.tube(B5([(xb-.002, y*.3, Z(c0-sg*4)), (X(172), y, Z(c0+sg*14)), (X(150), y*1.4, Z(c0+sg*44)), (X(170), y*1.6, Z(c0+sg*56)), (X(196), y*1.2, Z(c0+sg*28)), (xb-.002, y*.6, Z(c0-sg*2))], 24), .0046, 'nawa', 7, bend=False)
        P = B5([(xb-.003, y*1.6, Z(c0)), (X(182), y*2.6, Z(c0+sg*18)), (X(192), y*3.2, Z(c0+sg*34)), (X(203), y*3.4, Z(c0+sg*46))], 12); s.tube(P, .0046, 'nawa', 7, bend=False)
        for i in range(7): d = g_.uniform(-1, 1, 3); p = np.array(P[-1]); s.tube([tuple(p+np.array([-.001, 0, -sg*.003])), tuple(p+np.array([.002+.004*d[0], .003*d[1], sg*(.006+.002*d[2])])), tuple(p+np.array([.004+.008*d[0], .005*d[1], sg*(.013+.004*d[2])]))], lambda q: .0016*(1-q)+.0002, 'nawa', 3, bend=False)
    s.to = 'Blade'; return s
#JUSANYA>
def meigen():      # 鳴弦。夜鳴きの刀。設計図 art/raw/meigen_sword.jpg。+x=刃の側。峰は音の波が固まった山、刀身は音叉のように二つに割れ、間に光の弦が張る。鞘は雲居と同じ、背の開いた樋
    u = .001; AX = 251; Z = lambda a: (a-430)*u; X = lambda b: (b-AX)*u; s = Sword(0., Z(1290)); ip = lambda q: (lambda a: np.interp(a, *zip(*q))); g_ = np.random.default_rng(3); s.curve = lambda z: -.13*z*z if z < 0 else 0.
    I, k = nuki('meigen_sword', (508, 100, 1296, 318)); H_, W_ = k.shape; XX, YY = np.meshgrid(np.arange(W_), np.arange(H_)); k = cv2.morphologyEx(k, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8)); nb, lb, sz, _ = cv2.connectedComponentsWithStats(k); k = (lb == 1+int(np.argmax(sz[1:, 4]))).astype(np.uint8); ff = np.zeros((H_+2, W_+2), np.uint8); q = k.copy(); cv2.floodFill(q, ff, (0, 0), 1); k |= (q == 0).astype(np.uint8)
    US = [(552, 253), (558, 247), (568, 242.5), (580, 241), (700, 240.5), (800, 239), (880, 234.5), (950, 228), (1000, 222.5), (1050, 216), (1100, 208), (1150, 199), (1200, 187), (1240, 173), (1262, 160), (1290, 139)]; LS = [(552, 253), (560, 259), (570, 264.5), (580, 266.5), (700, 266), (800, 262.5), (880, 260.5), (950, 255), (1000, 250.5), (1050, 245), (1100, 238), (1150, 230), (1200, 220.5), (1250, 206), (1290, 188)]
    k[:, :512] = 0; k[222:281, 442:514] = 1; cv2.fillPoly(k, [np.array([(x*8, y*8) for x, y in US+LS[::-1]], np.int32)], 0, 8, 3); BS = [(430, 281), (480, 281), (505, 280), (520, 283), (532, 290), (541, 299), (546, 308.5), (560, 304), (600, 301), (700, 300), (800, 297.5), (880, 292), (1000, 281), (1100, 267), (1200, 246), (1250, 220.5), (1290, 190)]; TS = [(968, 200), (985, 198), (1000, 196.5), (1050, 190), (1100, 181.5), (1150, 172.5), (1200, 162), (1240, 152.5), (1283, 141)]
    K3 = (cv2.GaussianBlur(cv2.resize(k*255, None, fx=3, fy=3, interpolation=cv2.INTER_LINEAR), (0, 0), 2.6) > 124).astype(np.uint8)      # 刃と背の線は、絵のにじみを使わず、線で切る
    for KK, sc in ((k, 1), (K3, 3)): h3 = KK.shape[0]; [cv2.fillPoly(KK, [np.array([(x*sc*8, y*sc*8) for x, y in PL], np.int32)], v, 8, 3) for PL, v in ((TS+US[:-9:-1]+[(968, 226)], 1), (LS[2:]+BS[:6:-1], 1), (TS+[(1343, 126), (1343, 60), (968, 60)], 0), (BS+[(1343, 150), (1343, 400), (430, 400)], 0), (US+LS[::-1], 0), ([(1284, 0), (1343, 0), (1343, 160), (1284, 160)], 0))]
    k = cv2.morphologyEx(k, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)); d = cv2.distanceTransform(k, cv2.DIST_L2, 5)
    up, lo = ip(US), ip(LS); bot = np.array([np.nonzero(k[:, a])[0].max() if k[:, a].any() else 0 for a in range(W_)]); top0 = np.array([np.nonzero(k[:, a])[0].min() if k[:, a].any() else 999 for a in range(W_)])
    x0, x1, y0, y1 = 436, 1292, 100, 316; J = I.copy(); J[:, 440:512] = I[:, 512:584][:, ::-1]; J[200:300, 440:512] = J[200:300, 440:512]*.35+.65*C('40454e'); e5 = (cv2.erode(k, np.ones((5, 5), np.uint8)) | (cv2.erode(k, np.ones((3, 3), np.uint8)) & (XX > 1230).astype(np.uint8)))
    B = bleed(J, e5)[y0:y1, x0:x1]; c = np.clip(cv2.resize(B, (1024, 256), interpolation=cv2.INTER_CUBIC), 0, 1); l = c.mean(-1, keepdims=True); ao = np.clip((c[..., 2:]-c[..., :1]-.10)*3, 0, 1); c = l+(c-l)*(1-.55*ao); c = np.clip(c*1.16, 0, 1); l = c.mean(-1)      # 光の弦が刃へ落とす青は、控えめに残す
    px, py = np.meshgrid(np.linspace(x0, x1, 1024), np.linspace(y0, y1, 256))
    bo2, to2 = ip(BS), ip(TS); q = px; ns = noise(256, 1024, 30, 5, 3)[..., None]; L_ = lambda a, b, w: 1/(1+np.exp(-(a-b)/w)); dz = lambda c_: C(c_)[None, None]*(.93+.14*ns)      # 二つの刃は、絵の光のにじみを使わず、面ごとに塗る
    v = (py-lo(q))/(bo2(q)-lo(q)); hm = .70+.05*np.sin(q/21+np.sin(q/57)*1.5)+.02*np.sin(q/9); P2 = mix(dz('a9b1ba'), dz('666d77'), L_(v, .335, .012)); P2 = mix(P2, C('2c3038')[None, None], np.exp(-((v-.345)/.022)**2)*.75); P2 = mix(P2, dz('a3acb6'), L_(v, hm, .018)*.9); P2 = mix(P2, C('e6ecf2')[None, None], np.exp(-((v-hm)/.018)**2)*.35+np.exp(-((v-1)/.05)**2)*.8+np.exp(-((v-.03)/.05)**2)*.5)
    o_ = up(q)-py; P1 = mix(dz('7d858f'), dz('9aa2ac'), L_(o_, 11, .7)); P1 = mix(P1, C('262a31')[None, None], np.exp(-((o_-11)/1.1)**2)*.8); v = (py-to2(q))/(up(q)-to2(q)); P3 = mix(dz('bcc4cd'), dz('727a85'), L_(v, .56, .016)); P3 = mix(P3, C('eef3f8')[None, None], np.exp(-((v-.55)/.025)**2)*.6+np.exp(-((v-1)/.05)**2)*.6+np.exp(-(v/.04)**2)*.4); w3 = np.clip((q-945)/60, 0, 1)
    wl = np.clip((q-556)/26, 0, 1)*(py > (up(q)+lo(q))/2); c = mix(c, P2, wl); wu = np.clip((q-570)/40, 0, 1)*(py <= (up(q)+lo(q))/2); wu = wu*np.maximum(np.clip((18-o_)/5, 0, 1), w3); c = mix(c, mix(P1, P3, w3), wu).astype(np.float32); l = c.mean(-1); yama = ip([(436, 222), (540, 232), (560, 229), (700, 230), (800, 227), (880, 222), (990, 205), (1000, 0)]); cr = cv2.GaussianBlur((py < yama(px)).astype(np.float32), (0, 0), 2)
    s.tex('blade', 'blade', (c, (l-cv2.GaussianBlur(l, (0, 0), 6))*1.3, .24+.14*(1-l)+.12*cr, .78-.1*cr))
    a_, b_ = noise(256, 256, 5, 5, 4), noise(256, 256, 26, 26, 3); met = lambda lo_, hi_, r=.36: (mix(C(lo_)[None, None]*(.8+.4*b_[..., None]), C(hi_)[None, None]*(.85+.3*b_[..., None]), np.clip((a_-.3)*1.8, 0, 1)), a_*.4+b_*.4, r+.16*b_, .85+0*a_)
    s.tex('gen', 0, met('2e3036', '4c5058', .30)); s.tex('kane', 1, met('7a5f34', 'b8935a')); s.tex('ito', 2, t_ito('23252b')); s.tex('same', 3, t_same('dccfae', '8a7a5c')); s.tex('himo', 4, t_rope(256, 256, '39618c')); s.tex('uchi', 5, flat(256, 256, '17161a', .8)); s.tex('tetsu', 6, met('3c3f46', '6e737c', .34)); s.tex('oto', 7, (np.ones((256, 256, 3), np.float32)*C('9fdcff'), a_*0, .3+a_*0, a_*0))
    # 刀身
    pos = lambda a, b, h=0: (X(b), Z(a)); uv = lambda a, b: ((b-y0)/(y1-y0), (a-x0)/(x1-x0)); lm = cv2.GaussianBlur(I.mean(-1), (0, 0), 1.2)
    def th(a, b):
        i, j = min(W_-1, int(a)), min(H_-1, int(b)); e = float(d[j, i]); t = .0068*(1-.45*max(0, (a-1100)/190))*min(1., (e/11)**.65)
        if b > lo(a) and a > 545: t = min(t, .0068*max(.04, (bot[i]-b)/24))      # 刃は薄く
        if b < yama(a) and a > 500: t = .0036+.0052*min(1, e/16)+.016*(float(lm[j, i])-.42)*min(1, e/5)      # 固まった波は、明るい筋が盛り上がる
        return max(.0012, t)
    kiri(s, K3, lambda a, b, h=0: pos(a/3, b/3), lambda a, b: uv(a/3, b/3), lambda a, b: th(a/3, b/3), 'blade', 31, 1.3, 6.5)
    # 光の弦：五本の波が、二つの刃のあいだで重なり合う
    mid = lambda a: (float(up(a))+float(lo(a)))/2; s.nb = len(s.parts['Blade'])
    for i in range(5):
        P = []
        for a in np.linspace(551, 1120-26*i, 84): w = min(1, (a-551)/90)*min(1, max(0, (1150-26*i-a)/150)); P.append((X(mid(a)+(-1)**0*w*(4.0+3.4*i)*math.sin((a-640)/103*2*PI+(i-2)*.10)*(1-.25*abs(math.sin((a-551)/205*PI)))), .0011*math.sin(a/31+i*1.3), Z(a)))
        s.tube(P, lambda q: .00105*(1-.5*q), 'oto', 5, bend=False)
    # 鍔：丸い鉄の輪と、刃のまわりを巡る四本の弦。弦には音符の玉
    s.sweep([s.oval(a, b, z, 36) for a, b, z in ((.030, .022, -.0016), (.0590, .0390, -.0016), (.0600, .0400, -.0040), (.0655, .0455, -.0042), (.068, .048, -.0024), (.068, .048, .0024), (.0655, .0455, .0042), (.0600, .0400, .0040), (.0590, .0390, .0016), (.030, .022, .0016))], 'gen', bend=False)
    GS = lambda i, t: (X(251-(113-3.2*i)*math.cos(t)+5*i*.0), .0530*math.copysign(abs(math.sin(t))**.9, math.sin(t)), Z(433+12.5*i+14*math.cos(t)+33*math.sin(2*t)))
    for i in range(4): s.tube([GS(i, t) for t in np.linspace(0, 2*PI, 45)], .0021, 'gen', 6, bend=False)
    for i, t, sg in ((2, .80, 1), (2, 1.30, 1), (1, 1.62, 0), (1, 2.30, 1), (2, 3.98, 0), (1, 5.75, 0), (1, 4.55, 1)):
        p = np.array(GS(i, t)); q = np.array(GS(i, t+.05))-p; ball(s, tuple(p), .0092, 'gen', 9, (1.0, .62, .78))
        if sg: s.tube([tuple(p+np.array([-.004, .004*np.sign(p[1]), -.004])), tuple(p+np.array([-.0015, .005*np.sign(p[1]), -.036]))], .0013, 'gen', 5, bend=False)
    for i in range(3): s.tube(Q3([GS(i, 5.55), (X(196+6*i), -.030+.006*i, Z(428+4*i)), (X(215+5*i), -.0200+.002*i, Z(410)), (X(224+6*i), -.0192, Z(404))]), lambda q: .0019*(1-.4*q), 'gen', 6, bend=False)      # 弦の端は、縁の金具へ
    # 柄
    HL = .335; s.grip('same', HL, .0218, .0158); s.ito('ito', 12, .0056, True, 1.25, -.034, -HL+.014); e_ = lambda z0, z1, cell, k_=1.: s.sweep([s.oval(a*k_, b*k_, z) for a, b, z in ((.0205, .0150, z0), (.0238, .0178, z0+.0012), (.0248, .0188, z0+.004), (.0240, .0180, (z0+z1)/2), (.0248, .0188, z1-.004), (.0238, .0178, z1-.0012), (.0205, .0150, z1))], cell)
    e_(-.034, -.0036, 'tetsu', 1.02); [s.sweep([[(X(251+dx*10)+r_*math.cos(t), sd*(.0186+h_), -.019+r_*math.sin(t)) for t in (2*PI*i/4 for i in range(4))] for r_, h_ in ((.0052, -.002), (.0052, .0004), (.0034, .0012), (.0008, .0006))], 'tetsu') for sd in (1, -1) for dx in (-.9, 0, .9)]
    s.sweep([s.oval(a, b, z) for a, b, z in ((.0200, .0150, -HL+.012), (.0250, .0190, -HL+.011), (.0256, .0196, -HL+.004), (.0254, .0194, -HL-.014), (.0238, .0178, -HL-.024), (.0190, .0136, -HL-.031), (.0100, .0070, -HL-.034))], 'tetsu'); s.sweep([s.oval(a, b, z) for a, b, z in ((.0240, .0180, -HL+.010), (.0268, .0208, -HL+.012), (.0268, .0208, -HL+.016), (.0240, .0180, -HL+.018))], 'kane')
    for sd in (1, -1):
        s.sweep([[(.0150*q_*math.cos(t), sd*(.0192+h_-.0045*(q_*math.cos(t))**2), -HL-.007+.0125*q_*math.sin(t)) for t in (2*PI*i/20 for i in range(20))] for q_, h_ in ((1., -.003), (1., .0008), (.35, .0016))], 'same'); s.sweep([[(r_*math.cos(t), sd*(.0200+h_), -HL-.010+r_*math.sin(t)) for t in (2*PI*i/14 for i in range(14))] for r_, h_ in ((.0068, -.002), (.0068, .0018), (.0044, .0022), (.0040, -.002))], 'gen'); nail(s, 0, sd*.0176, -.125, 0, sd, .0040, 'kane')
    # 柄頭の紐と、メトロノームの鐘
    zk = -HL-.010; cu = s.curve(zk); s.tube([(cu+.0, .0205, zk), (cu+.010, .0235, zk), (cu+.024, .0225, zk-.001), (cu+.036, .012, zk-.001), (cu+.042, .003, zk)], .0044, 'himo', 8, bend=False); s.tube([(cu+.0, -.0205, zk), (cu+.010, -.0235, zk), (cu+.024, -.0225, zk-.001), (cu+.036, -.012, zk-.001), (cu+.042, -.003, zk)], .0044, 'himo', 8, bend=False)
    ball(s, (cu+.044, 0, zk), .0078, 'himo', 10, (.8, 1, 1)); s.tube([(cu+.044, 0, zk), (cu+.066, 0, zk+.001), (cu+.090, 0, zk)], .0050, 'himo', 8, bend=False)
    sq = lambda x_, a, b: [(cu+x_, a*sx, zk+b*sy) for sx, sy in ((1, 1), (1, -1), (-1, -1), (-1, 1))]; kx = .086
    s.sweep([sq(kx, .004, .004), sq(kx+.0005, .0062, .0062), sq(kx+.006, .0066, .0066), sq(kx+.0065, .0050, .0050)], 'kane', smooth=False, bend=False); s.sweep([sq(kx+.006, .0044, .0044), sq(kx+.034, .0098, .0098)], 'gen', smooth=False, bend=False); s.sweep([sq(kx+.033, .0110, .0110), sq(kx+.034, .0118, .0118), sq(kx+.049, .0145, .0145), sq(kx+.051, .0130, .0130)], 'kane', smooth=False, bend=False)
    for sx, sy in ((1, 1), (1, -1), (-1, -1), (-1, 1)): s.tube([(cu+kx+.005, sx*.0056, zk+sy*.0056), (cu+kx+.035, sx*.0110, zk+sy*.0110)], .0013, 'kane', 5, bend=False)
    for sd in (1, -1): s.tube([(cu+kx+.007, sd*.0056, zk), (cu+kx+.033, sd*.0108, zk)], .0008, 'kane', 5, bend=False); s.sweep([[(cu+kx+.016, sd*(.0080+h_)+.0, zk-w_), (cu+kx+.016, sd*(.0080+h_), zk+w_), (cu+kx+.027, sd*(.0102+h_), zk+w_*.45), (cu+kx+.027, sd*(.0102+h_), zk-w_*.45)] for w_, h_ in ((.0034, -.001), (.0034, .0012))], 'kane', smooth=False, bend=False)
    ball(s, (cu+kx+.052, 0, zk), .0062, 'kane', 10, (.7, 1, 1))
    # 鞘：背の開いた樋。設計図の幅では刃が入らないので、刃の側と先だけ広げる
    s.to = 'Sheath'; OY = 323.5; tp_d = ip([(440, 531), (508, 531), (520, 543.5), (560, 543.5), (575, 563), (652, 563), (672, 546), (760, 544), (860, 541), (885, 536), (900, 526), (940, 525), (1000, 518), (1100, 506), (1200, 488), (1270, 469), (1282, 480), (1290, 497), (1310, 497)]); bt_d = ip([(440, 606), (600, 608), (800, 605), (900, 601), (1000, 589), (1100, 575), (1200, 558), (1230, 549), (1277, 534), (1290, 524), (1310, 524)])
    bb = ip([(436, 282), (466, 283), (490, 287), (520, 298), (546, 307), (570, 305), (600, 301.5), (700, 300.5), (800, 298.5), (880, 293), (1000, 281.5), (1100, 267.5), (1200, 246), (1250, 221), (1291, 189), (1310, 184)]); bt_ = ip([(880, 222), (896, 206), (908, 199), (940, 197), (1000, 194.5), (1100, 179), (1200, 162), (1250, 150), (1284, 139), (1310, 136)])      # 刃の下と上のきわ
    AL = np.r_[440, 448, 466, 490, 506, 512, np.linspace(520, 560, 4), 566, 575, np.linspace(590, 640, 4), 652, 662, 672, np.linspace(700, 860, 10), 875, 885, 893, 900, 908, np.linspace(925, 1230, 18), 1250, 1268, 1282, 1292, 1299, 1303]; md = lambda a: float(ip([(466, 1), (1282, 1), (1292, .90), (1299, .66), (1303, .30), (1310, .30)])(a))
    def span(a): t, b = float(tp_d(a))-OY, float(bt_d(a))-OY; t = min(t, float(bt_(a))-6) if a > 878 else t; b = max(b, float(bb(a))+6); m = (t+b)/2; h = (b-t)/2; return m-h*md(a), m+h*md(a)
    HB = lambda a: float(ip([(466, .0185), (900, .0175), (1200, .0145), (1282, .0125), (1292, .0112), (1299, .0080), (1303, .0035), (1310, .0035)])(a))
    def YM(a, b):      # 設計図の高さ → 広げた鞘の高さ。口の側は下の方だけ、先の側は全体を広げる
        t, q = span(a); bd = float(bt_d(a)); y = b-OY; A_ = y+min(1.15, max(0, (b-562)/(bd-562)))*(q-(bd-OY)); td = float(tp_d(a)); B_ = t+(b-td)/(bd-td)*(q-t); w = float(np.clip((a-875)/90, 0, 1)); return A_*(1-w)+B_*w
    # 漆：黒に、銀の五線。線は設計図から写す
    G = [[(440, 556), (545, 560), (680, 560), (720, 562), (760, 568.5), (800, 573), (840, 574.5), (880, 573.5), (920, 567), (945, 556), (956, 546), (955, 538), (949, 536), (943, 540)], [(440, 566), (620, 567), (700, 568), (760, 577), (820, 582), (880, 580), (920, 573), (960, 560), (1000, 542), (1030, 525), (1046, 517)], [(440, 574), (700, 575), (760, 585), (820, 590), (880, 588), (920, 582), (960, 569), (1000, 549), (1050, 526), (1090, 511), (1112, 508)], [(440, 581), (700, 583), (760, 592), (830, 597.5), (880, 594), (920, 590), (960, 577), (1000, 558), (1050, 537), (1080, 531), (1110, 531), (1140, 537.5), (1170, 540), (1190, 534), (1202, 522), (1200, 511), (1192, 508), (1186, 514)], [(1036, 531), (1060, 530), (1078, 536), (1087, 545), (1084, 553), (1076, 553), (1070, 546)]]
    def nd(a, b): t, q = span(a); return (min(1, max(0, (YM(a, b)-t)/(q-t))), (a-440)/(1304-440))
    mi = lambda L: (lambda P: [tuple(P[0]+(P[-1]-P[0])*0)]+[tuple(x+(y-x)*h) for x, y in zip(P, P[1:]) for h in np.linspace(0, 1, max(2, int(np.hypot(*(y-x))/4)+1))[1:]])([np.array(p, float) for p in L])
    def smo(L, n=9): L = [L[0]]+L+[L[-1]]; o = []; [o.append(tuple(.5*(2*b+(c_-a)*t+(2*a-5*b+4*c_-e)*t*t+(-a+3*b-3*c_+e)*t**3) for a, b, c_, e in zip(*L[i:i+4]))) for i in range(len(L)-3) for t in np.linspace(0, 1, n, endpoint=False)]; return o+[L[-1]]
    ln = lines(256, 1024, [[nd(*p)[::-1] for p in mi(smo(L))] for L in G], 2.6); hb_ = lines(256, 1024, [[nd(*p)[::-1] for p in L] for L in ([(520, 568), (531, 585), (536, 592), (545, 598)], [(853, 551), (832, 560), (800, 571), (775, 583)], [(1060, 545), (1050, 562), (1035, 573), (1012, 588)], [(1152, 515), (1150, 530), (1140, 545), (1129, 564)])], .9)
    n1 = noise(256, 1024, 5, 20, 5); yy = np.linspace(0, 1, 256)[:, None]; gl = np.exp(-((yy-.16)/.07)**2)*.10+np.exp(-((yy-.93)/.05)**2)*.06; cc = C('1b1a1f')[None, None]*(.85+.3*n1[..., None])+gl[..., None]; cc = mix(cc, C('6d6252')[None, None], hb_*.55); cc = mix(cc, C('c9ced6')[None, None]*(.85+.3*n1[..., None]), ln); s.tex('saya', 'saya', (cc.astype(np.float32), ln*.8-hb_*.4, .26+.12*n1, ln*.85))
    m = 15; tt = [PI*i/(m-1) for i in range(m)]; pw = lambda q, e: math.copysign(abs(q)**e, q); DD = lambda t: abs(math.sin(t))**.62; N = len(AL); iO = list(AL).index(900); R1, R2, R3 = [], [], []
    for a in AL:
        t, b = span(a); w = HB(a); R1.append([(X(t+(b-t)*DD(q)), w*pw(math.cos(q), .55), Z(a)) for q in tt]); wi = max(w-.0032, .0005); f = float(np.clip((906-a)/8, 0, 1)); R2.append([(X(t+(b-t-5)*DD(q)*f), wi*pw(math.cos(q), .55), Z(a)) for q in tt]); R3.append([(X(t-min(5, (b-t)*.1)*math.sin(q)), w*pw(math.cos(q), .8), Z(a)) for q in tt])
    def men(R_, js, cell, uvf): V = [p for j in js for p in R_[j]]; s.add(V, [(j*m+i, j*m+i+1, (j+1)*m+i+1, (j+1)*m+i) for j in range(len(js)-1) for i in range(m-1)], [[uvf(js[g//m], g % m) for g in (j*m+i, j*m+i+1, (j+1)*m+i+1, (j+1)*m+i)] for j in range(len(js)-1) for i in range(m-1)], cell, False)
    va = lambda j: (AL[j]-440)/(1304-440); men(R1, range(N), 'saya', lambda j, i: (DD(tt[i]), va(j))); men(R2, range(iO+2), 'uchi', lambda j, i: (i/(m-1), .5)); men(R3, range(iO+1, N), 'saya', lambda j, i: (.985-.01*math.sin(tt[i]), va(j)))
    V = [p for j in range(iO+2) for p in (R1[j][0], R2[j][0], R1[j][-1], R2[j][-1])]; F = [f for j in range(iO+1) for f in ((4*j, 4*j+4, 4*j+5, 4*j+1), (4*j+2, 4*j+3, 4*j+7, 4*j+6))]; s.add(V, F, [[(.5, .5)]*4]*len(F), 'kane', False)
    s.add(R1[0]+R2[0], [(i, i+1, m+i+1, m+i) for i in range(m-1)], [[(.5, .5)]*4]*(m-1), 'kane', False); s.add(R1[iO+1]+R3[iO+1], [(i, i+1, m+i+1, m+i) for i in range(m-1)], [[(.5, .5)]*4]*(m-1), 'kane', False)
    V = R1[-1]+R3[-1]; s.add(V, [(i, m+i, m+i+1, i+1) for i in range(m-1)], [[(.5, .5)]*4]*(m-1), 'kane', False)
    # 真鍮の縁・口金・先の金具：絵の形のまま切り抜いて、両側に貼る
    def hug(a, b): t, q = span(a); dp = float(np.clip((b-t)/(q-t), 0, 1)); return HB(a)*max(0, 1-dp**(2/.62))**.275
    def hari(PL, hole=(), lift=.0017, step=7):
        sc = 2; q = np.zeros((680*sc, 1344*sc), np.uint8); cv2.fillPoly(q, [(np.array(PL)*sc*8).astype(np.int32)], 1, 8, 3); [cv2.fillPoly(q, [(np.array(h)*sc*8).astype(np.int32)], 0, 8, 3) for h in hole]; dq = cv2.distanceTransform(q, cv2.DIST_L2, 5)
        for sd in (1, -1):
            o = kiri(s, q, lambda a, b, h=0: (X(YM(a/sc, b/sc)), Z(a/sc)), lambda a, b: ((b/sc*3 % 250)/256*.9+.04, (a/sc*3 % 250)/256*.9+.04) if False else (.1+.8*(b/sc-465)/145, .1+.8*((a/sc-466)/840)), lambda a, b: lift*min(1, (float(dq[int(b), int(a)])/5)**.6), 'kane', step*sc, .9, 2.4)
            for v in o.data.vertices: a = v.co.z/u+430; b = v.co.x/u+AX; v.co.y = v.co.y+sd*(hug(a, b)+.0006)
    FU = [(487, 531), (508, 531), (510, 538), (520, 543.5), (560, 543.5), (566, 551), (574, 562.5), (600, 563.5), (652, 563.5), (662, 553), (672, 546.5), (760, 544.5), (860, 541.5), (885, 536.5), (900, 527), (940, 525.5), (930, 533), (918, 541), (905, 543), (895, 553), (885, 559), (875, 558), (870, 549), (860, 547.5), (760, 551), (682, 554), (681, 561), (673, 567), (663, 564), (652, 570), (640, 572.5), (600, 573.5), (575, 572.5), (566, 566), (556, 566), (550, 558), (545, 554), (530, 556), (522, 562), (512, 561), (503, 552), (492, 545)]; hari(FU)
    for cx_, cy_, r_ in ((519, 552.5, 7), (556, 559.5, 5), (671, 559, 5), (880, 551, 7)):      # 渦
        for sd in (1, -1): s.tube([(X(YM(cx_+r_*q*math.cos(t), cy_+r_*q*math.sin(t))), sd*(hug(cx_, YM(cx_, cy_))+.0024), Z(cx_+r_*q*math.cos(t))) for t, q in ((h*.5, 1-h/26) for h in range(22))], .0011, 'kane', 5, bend=False)
    hari([(440, 531.5), (456, 531.5), (456, 605), (440, 605)], lift=.0024)
    KO = [(1210, 486.3), (1269, 470.5), (1281, 482), (1289, 500), (1289, 524), (1277, 532.5), (1232, 547.5), (1225, 548.5), (1233, 540), (1240, 524), (1250, 515), (1258, 518), (1253, 524), (1249, 528), (1252, 532), (1259, 532), (1264, 524), (1262, 518), (1270, 524), (1278, 520), (1279, 510), (1273, 505), (1265, 503), (1273, 498), (1274, 490), (1268, 484), (1260, 485), (1256, 491), (1250, 485), (1241, 486), (1237, 492), (1240, 498), (1247, 497), (1247, 501), (1240, 503), (1232, 500), (1226, 491)]; hari(KO, step=5)
    # 縹の紐：口の両側から鞘の下を回る二重巻き。前で交わって、蝶に結ぶ
    r = .0050; Ub = lambda a, o=.0: [(X(t+(b-t)*DD(q)+4*math.sin(q)), (HB(a)+r*.9+o)*pw(math.cos(q), .5), Z(a)) for (t, b), q in ((span(a), h) for h in np.linspace(.10, PI-.10, 23))]
    for a in (579, 592, 633, 646): L_ = Ub(a); t0 = span(a)[0]; L_ = [(X(t0-4), HB(a)-.004, Z(a)), (X(t0-6), HB(a)+.0035, Z(a))]+L_+[(X(t0-6), -HB(a)-.0035, Z(a)), (X(t0-4), -HB(a)+.004, Z(a))]; s.tube(L_, r, 'himo', 8, bend=False)
    def nm(L, o, r_=r, n=8): s.tube([(X(YM(a, b)), sd*(max(hug(a, YM(a, b)), .012)+o+dz), Z(a)) for a, b, dz in smo([(*p, 0) if len(p) == 2 else p for p in L], 6)], r_, 'himo', n, bend=False)
    for sd in (1, -1):
        nm([(590, 574), (604, 582), (622, 594), (636, 600)], .0125); nm([(636, 574), (622, 582), (604, 594), (588, 600)], .0165)
        for cx_ in (585.5, 639.5): nm([(cx_-13, 585, -.006), (cx_-7, 584, .001), (cx_+7, 587, .001), (cx_+13, 590, -.006)], .0150, .0056)
        for sg, cx_ in ((-1, 580), (1, 645)):
            nm([(cx_, 596), (cx_+sg*18, 597), (cx_+sg*38, 600), (cx_+sg*50, 608), (cx_+sg*48, 617), (cx_+sg*34, 619), (cx_+sg*16, 609), (cx_, 600)], .0110, .0042); nm([(cx_, 600), (cx_+sg*14, 612), (cx_+sg*27, 624), (cx_+sg*34, 634)], .0140, .0044)
            p = np.array((X(YM(cx_+sg*34, 634)), sd*(.012+.0140), Z(cx_+sg*34)))
            for i in range(9): h = g_.uniform(-1, 1, 3); s.tube([tuple(p), tuple(p+np.array([.006, .002*h[1], sg*.002+.004*h[2]])), tuple(p+np.array([.016+.003*h[0], .004*h[1], sg*.004+.008*h[2]]))], lambda q: .0017*(1-q*.7), 'himo', 4, bend=False)
    s.to = 'Blade'; s.E = Z(1304); return s
def Q3(L, n=12): return [tuple(p) for p in np.array([[math.comb(len(L)-1, i)*(1-t)**(len(L)-1-i)*t**i for i in range(len(L))] for t in np.linspace(0, 1, n)]) @ np.array(L, float)]
#MEIGEN>
# ---- 書き出しと絵
SHIN = ('kaminari', 'naraku', 'namidaame', 'ieji')      # 百灯の塔の、伝説の刀。形は shin_swords.py
CLEAN = dict(kaminari=.05, naraku=.15, namidaame=.05, ieji=.08, meigen=.05, jusanya=.06, mukaebi=.05, yugane=.06, kumoi=.10, kaeribi=.14, guren=.10, muen=.25, shirasawari=.12, yatsuka=.20, wadachi=.30, yuibi=.14, hyoka=.08, kyubi=.12, hatsuhi=.16, hataori=.18, shiranagashi=.55, nureba=.1, mizukagami=.35)      # 汚しを控える刀
def out(n):
    reset(); s = globals()[n](); M = {k: np.zeros((T, T, 3) if k in 'cn' else (T, T), np.float32) for k in 'cnrm'}; M['n'][:] = (.5, .5, 1)
    for k, (c, h, r, m) in s.atlas.items():
        x, y, w, hh = s.cells[k]; gy, gx = np.gradient(np.asarray(h, np.float32)); nn = np.dstack([-gx*3.2, gy*3.2, np.ones_like(gx)]); nn /= np.linalg.norm(nn, axis=2, keepdims=True); sl = np.s_[y:y+hh, x:x+w]
        if k not in ('eye', 'washi', 'ember'):
            c = np.clip(c, 0, 1); me = np.clip(np.asarray(m, np.float32), 0, 1)[..., None]*np.ones((hh, w, 1), np.float32); l = (c @ np.array([.3, .59, .11]))[..., None]; g = noise(hh, w, 3, 3*w/hh, 5); H = np.asarray(h, np.float32); cav = np.clip((cv2.GaussianBlur(H, (0, 0), 5)-H)*2.2, 0, 1)[..., None]; dirt = np.clip((g-.40)*2.4, 0, 1)[..., None]
            c = (l+(c-l)*(.9 if n in CLEAN else .72))*(.80+.12*me); c = c*(1-dirt*(.50-.30*me)*(CLEAN.get(n, 1)))*(1-.55*cav); c = c+C('2a1f16')*dirt*.10*(1-me)*CLEAN.get(n, 1); r = np.clip(r, 0, 1)+.16*dirt[..., 0]
        M['c'][sl] = np.clip(c, 0, 1); M['n'][sl] = nn*.5+.5; M['r'][sl] = np.clip(r, .05, 1); M['m'][sl] = np.clip(m, 0, 1)
    if n == 'mukaebi':      # 刃の赤は、血に見えないよう、火で熱した鋼の色（橙 → 黄 → 白）にする
        x, y, w, hh = s.cells['blade']; q = M['c'][y:y+hh, x:x+w]; k_ = np.clip((q[..., 0]-q[..., 1]-.05)*4.5, 0, 1); k_ = np.maximum(cv2.GaussianBlur(k_, (0, 0), 1.2), np.clip(s.hot, 0, 1)*.9); l = q @ np.array([.3, .59, .11]); v = np.clip(.30+.75*np.clip(s.hot, 0, 1)*np.clip(l*1.6, .35, 1)+.25*l, 0, 1)
        o = np.dstack([np.interp(v, (0, .35, .65, 1), z) for z in ((.90, 1., 1., 1.), (.36, .47, .62, .86), (.10, .10, .16, .46))]); M['c'][y:y+hh, x:x+w] = q*(1-k_[..., None])+o*k_[..., None]
    for k, f in (('c', 'color'), ('n', 'normal'), ('r', 'rough'), ('m', 'metal')): a = (np.clip(M[k], 0, 1)*255+.5).astype(np.uint8); cv2.imwrite(f'{A}/sw_{n}_{f}.png', a[..., ::-1] if a.ndim == 3 else a)
    if n in FIT and 'Hilt' not in s.parts and n not in ('hatsuhi', 'kumoi', 'jusanya', 'meigen'):      # 鞘より幅の広い刃は、納めると隠す。柄と鍔だけの写しを作っておく
        s.parts['Hilt'] = []
        for i_, o in enumerate(s.parts['Blade']):
            z = [v.co.z for v in o.data.vertices]
            if n == 'yugane' and (i_ == 0 or s.nb <= i_ < s.ne): continue      # 刃と、頁の翼は隠す
            if n == 'yugane' or (i_ >= s.nb) if n in ('kaeribi', 'yugane') else max(z) < (.3 if n == 'yatsuka' else .13 if min(z) < -.015 else .035): c = o.copy(); c.data = o.data.copy(); bpy.context.collection.objects.link(c); s.parts['Hilt'].append(c)
    if n == 'hatsuhi': mane(s)
    if n == 'kumoi':      # 稲妻は強く、虎の縞はほのかに光る
        c = M['c']; h = np.zeros((T, T), np.float32); q = c[:512]; h[:512] = np.clip(np.clip((q[..., 2]-q[..., 0]-.20)*3.2, 0, 1)*(q[..., 2] > .55)+.42*np.clip((q[..., 0]-q[..., 2]-.30)*2.6, 0, 1)*(q[..., 0] > .5)*(np.arange(512)[:, None] < 256), 0, 1); cv2.imwrite(f'{A}/sw_{n}_glow.png', (cv2.GaussianBlur(h, (0, 0), .8)*255).astype(np.uint8))
    if n in ('guren', 'kaeribi'):      # 光る所（溶岩・鬼の目）だけを抜き出す
        c = M['c']; h = np.clip((c[..., 0]-c[..., 2]-.30)*2.4, 0, 1)*(M['m'] < .6)*(c[..., 0] > .5); x, y, w, hh = s.cells['same' if n == 'guren' else 'cu']; h[y:y+hh, x:x+w] = 0; cv2.imwrite(f'{A}/sw_{n}_glow.png', (cv2.GaussianBlur(h.astype(np.float32), (0, 0), .8)*255).astype(np.uint8))
    if n == 'yugane':      # 玻璃の灯りと、刃の縁の夕焼けだけが光る
        h = np.zeros((T, T), np.float32); x, y, w, hh = s.cells['blade']; h[y:y+hh, x:x+w] = np.clip(s.hot*1.1, 0, 1); x, y, w, hh = s.cells['ember']; q = M['c'][y:y+hh, x:x+w]; h[y:y+hh, x:x+w] = np.clip((q[..., 0]-q[..., 2]-.12)*1.7, 0, 1)*(q[..., 0] > .45); cv2.imwrite(f'{A}/sw_{n}_glow.png', (cv2.GaussianBlur(h, (0, 0), .8)*255).astype(np.uint8))
    if n == 'jusanya':      # 段のすき間と、切先の近くの段が、月の色に光る
        h = np.zeros((T, T), np.float32); x, y, w, hh = s.cells['blade']; h[y:y+hh, x:x+w] = s.hot; cv2.imwrite(f'{A}/sw_{n}_glow.png', (cv2.GaussianBlur(h, (0, 0), .8)*255).astype(np.uint8))
    if n == 'meigen':      # 光るのは、刃のあいだの弦だけ
        h = np.zeros((T, T), np.float32); x, y, w, hh = s.cells['oto']; h[y:y+hh, x:x+w] = 1; cv2.imwrite(f'{A}/sw_{n}_glow.png', (h*255).astype(np.uint8))
    if n in SHIN:      # 光る所：刃の芯（hot）と、光る升（glow = { 升: 強さ }）
        h = np.zeros((T, T), np.float32); x, y, w, hh = s.cells['blade']; h[y:y+hh, x:x+w] = s.hot
        for k, v in getattr(s, 'glow', {'aka': 1., 'hana': .7}).items(): x, y, w, hh = s.cells[k]; h[y:y+hh, x:x+w] = v
        if hasattr(s, 'sayahot'): x, y, w, hh = s.cells['saya']; h[y:y+hh, x:x+w] = s.sayahot
        cv2.imwrite(f'{A}/sw_{n}_glow.png', (cv2.GaussianBlur(h, (0, 0), .8)*255).astype(np.uint8))
    if n == 'mukaebi':      # 刃文と切先の狐火が光る。はばきの炎は、ほのかに
        h = np.zeros((T, T), np.float32); x, y, w, hh = s.cells['blade']; h[y:y+hh, x:x+w] = s.hot; x, y, w, hh = s.cells['haba']; h[y:y+hh, x:x+w] = s.men*.45; cv2.imwrite(f'{A}/sw_{n}_glow.png', (cv2.GaussianBlur(h, (0, 0), .8)*255).astype(np.uint8))
    O = {}
    for k, ps in s.parts.items():
        if n in SHIN:      # 一つの部品は 1万7千面まで。細かい飾りから間引き、刃と鞘（先頭）は残す
            z_ = [sum(len(f.vertices)-2 for f in p.data.polygons) for p in ps]; q_ = (16800-z_[0])/max(1, sum(z_)-z_[0])
            for p in [p for p, z in zip(ps[1:], z_[1:]) if z > 48] if q_ < 1 else (): d_ = p.modifiers.new('d', 'DECIMATE'); d_.ratio = q_; bpy.context.view_layer.objects.active = p; bpy.ops.object.modifier_apply(modifier='d')
        bpy.ops.object.select_all(action='DESELECT'); [p.select_set(True) for p in ps]; bpy.context.view_layer.objects.active = ps[0]; bpy.ops.object.join(); o = ps[0]; o.name = o.data.name = k; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode='OBJECT'); o.data.calc_loop_triangles(); V = np.array([v.co for v in o.data.vertices]); print(n, k, 'tris', len(o.data.loop_triangles), V.min(0).round(3), V.max(0).round(3), flush=True); O[k] = o
    bpy.ops.object.select_all(action='SELECT')
    if 'Hair' in O: O['Hair'].select_set(False)      # 髪は、絵だけ
    bpy.ops.export_scene.gltf(filepath=f'{A}/sw_{n}.glb', use_selection=True, export_materials='NONE', export_tangents=False)
    if 'Hilt' in O: bpy.data.objects.remove(O.pop('Hilt'))
    return O
YAW = 24; FIT = dict(kaminari=(1.72, .20, -.18), naraku=(1.72, .20, -.18), namidaame=(1.72, .20, -.18), ieji=(1.72, .20, -.18), meigen=(1.66, .17, -.16), jusanya=(1.60, .17, -.16), mukaebi=(1.72, .20, -.16), yugane=(1.80, .125, -.24), kumoi=(1.60, .19, -.15), kaeribi=(1.72, .20, -.16), guren=(1.56, .15, -.15), muen=(1.60, .19, -.13), shirasawari=(1.52, .13, -.17), yatsuka=(1.56, .17, -.13), wadachi=(1.50, .13, -.17), yuibi=(1.46, .13, -.17), hyoka=(1.52, .13, -.17), hatsuhi=(1.46, .20, .04), nureba=(1.42, .13, -.16), yamaoroshi=(1.50, .13, -.17), mizukagami=(1.34, .10, -.13), yonaki=(1.44, .06, -.20), hataori=(1.42, .12, -.17))      # 絵の幅、刀と鞘の高さ
def draw(n, O, w=1000, h=400, scale=1.30, at=(0, 0), f=None, spp=40):
    m = bpy.data.materials.new('w'); m.use_nodes = True; t = m.node_tree; b = t.nodes['Principled BSDF']
    for k, i in (('color', 'Base Color'), ('rough', 'Roughness'), ('metal', 'Metallic'), *((('normal', None),) if n != 'mumei' else ())):
        q = t.nodes.new('ShaderNodeTexImage'); q.image = bpy.data.images.load(f'{A}/{"hero_weapon" if n == "mumei" else "sw_"+n}_{k}.png'); q.image.colorspace_settings.name = 'sRGB' if k == 'color' else 'Non-Color'
        if i: t.links.new(q.outputs[0], b.inputs[i])
        else: nm = t.nodes.new('ShaderNodeNormalMap'); t.links.new(q.outputs[0], nm.inputs['Color']); t.links.new(nm.outputs[0], b.inputs['Normal'])
    for k, o in O.items(): o.data.materials.clear(); o.data.materials.append(m); o.rotation_euler = (PI, math.radians(-94), math.radians(YAW)); o.location = (-.22, 0, FIT.get(n, (0, .10, 0))[1]) if k in ('Blade', 'Hair') else (-.12 if n == 'hatsuhi' else -.30, -.1, FIT.get(n, (0, 0, -.125))[2])
    light('AREA', (0, -1.0, 1.4), (0, 0, 0), 17, (1, .95, .88), 1.4); light('AREA', (-.9, -.9, -.3), (-.2, 0, 0), 5, (1, .62, .36), .6); light('AREA', (.2, -2.4, -.5), (0, 0, 0), 15, (.86, .93, 1), 1.6); light('AREA', (.8, .9, .8), (0, 0, 0), 34, (.7, .85, 1), .8)
    s = bpy.context.scene; s.render.engine = 'CYCLES'; s.cycles.samples = spp; s.cycles.use_denoising = True; s.render.film_transparent = True; s.render.image_settings.file_format = 'PNG'; s.render.image_settings.color_mode = 'RGBA'; w_ = bpy.data.worlds.new('w'); s.world = w_; w_.use_nodes = True; w_.node_tree.nodes['Background'].inputs[0].default_value = (.10, .11, .12, 1)
    c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); bpy.context.collection.objects.link(c); s.camera = c; c.data.type = 'ORTHO'; c.rotation_euler = (PI/2, 0, 0)
    for (ww, hh, sc, x, z, fn) in ((w, h, FIT.get(n, (scale,))[0], .02, 0, f'{A}/ui/sword_{n}.png'), (800, 640, .30, -.20, FIT.get(n, (0, .10))[1], f'{os.environ["WORK"]}/sw_{n}_z.png')): [setattr(o, 'rotation_euler', (PI, math.radians(-94), math.radians(YAW if sc > 1 else -52))) for o in O.values()]; O['Sheath'].hide_render = sc < 1; s.render.resolution_x, s.render.resolution_y = ww, hh; c.data.ortho_scale = sc; c.location = (x, -2, z); s.render.filepath = fn; bpy.ops.render.render(write_still=True); lift(fn); fn.startswith(A) and __import__('subprocess').run([sys.executable, f'{os.path.dirname(os.path.abspath(__file__))}/sword_close.py', n], env={**os.environ, 'S': os.environ['WORK']})
def mumei():      # 無銘は主人公の模型の刀。絵だけを描く
    reset(); bpy.ops.import_scene.gltf(filepath=f'{A}/hero.glb'); O = {}
    for o in list(bpy.data.objects):
        if o.name in ('M_Weapon', 'M_Saya'): o.parent = None; o.modifiers.clear(); o.rotation_mode = 'XYZ'; O['Blade' if o.name == 'M_Weapon' else 'Sheath'] = o
        elif o.type != 'ARMATURE': bpy.data.objects.remove(o)
    return O
def lift(fn):      # 暗い画面の上でも刃と拵えが読めるように、暗部を持ち上げる
    import cv2; a = cv2.imread(fn, -1); c = a[..., :3].astype(np.float32)/255; a[..., :3] = np.clip(c**.72*1.12, 0, 1)*255; cv2.imwrite(fn, a)
def table():      # 部品の中心と大きさを、ゲームへ渡す
    import glob, json, struct; L = []; YOSE = dict(muen=.026, wadachi=.011, yamaoroshi=.008)      # 鍔まで、鞘を寄せる量
    for f in sorted(glob.glob(f'{A}/sw_*.glb')):
        b = open(f, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; g = json.loads(b[20:20+n]); q = []
        for o in g['nodes']:
            if 'mesh' in o: a = g['accessors'][g['meshes'][o['mesh']]['primitives'][0]['attributes']['POSITION']]; lo, hi = a['min'], a['max']; c = [(p+r)/2 for p, r in zip(lo, hi)]; z = [r-p for p, r in zip(lo, hi)]; c[1] -= YOSE.get(os.path.basename(f)[3:-4], 0) if o['name'] == 'Sheath' else 0; q.append('%s = { %s }' % (o['name'], ', '.join('%.4f' % v for v in (c[0], -c[2], c[1], z[0], z[2], z[1]))))
        L.append('\t%s = { %s },' % (os.path.basename(f)[3:-4], ', '.join(q)))
    open(f'{ROOT}/rbx/src/shared/Swords.luau', 'w').write('-- tools/swords.py table が書く。部品 = 中心 x y z, 大きさ x y z（制作時の座標、m）\nreturn {\n'+'\n'.join(L)+'\n} :: { [string]: { [string]: { number } } }\n')
if __name__ == '__main__':
    if sys.argv[1:] == ['table']: table(); sys.exit()
    if set(sys.argv[1:]) & set(SHIN): import shin_swords as q; globals().update({k: getattr(q, k) for k in SHIN if hasattr(q, k)})
    for n in sys.argv[1:]: draw(n, mumei() if n == 'mumei' else out(n))
