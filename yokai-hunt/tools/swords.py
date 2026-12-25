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
def t_cloth(h, w, c='26344c', d='6a7078'):
    y, x = yx(h, w); wv = .5+.25*np.sin(x*1.3)+.25*np.sin(y*1.3); n = noise(h, w, 5, 5); col = mix(C(c)[None, None], C(d)[None, None], np.clip((n-.55)*2.2, 0, .8))*(.75+.4*wv[..., None]); H = wv*.3
    for a, b, k in ((.05, .5, '32425e'), (.55, .95, '1e273a'), (.3, .8, '4a4138')):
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
# ---- 書き出しと絵
def out(n):
    reset(); s = globals()[n](); M = {k: np.zeros((T, T, 3) if k in 'cn' else (T, T), np.float32) for k in 'cnrm'}; M['n'][:] = (.5, .5, 1)
    for k, (c, h, r, m) in s.atlas.items():
        x, y, w, hh = s.cells[k]; gy, gx = np.gradient(np.asarray(h, np.float32)); nn = np.dstack([-gx*3.2, gy*3.2, np.ones_like(gx)]); nn /= np.linalg.norm(nn, axis=2, keepdims=True); sl = np.s_[y:y+hh, x:x+w]
        if k != 'eye':
            c = np.clip(c, 0, 1); me = np.clip(np.asarray(m, np.float32), 0, 1)[..., None]*np.ones((hh, w, 1), np.float32); l = (c @ np.array([.3, .59, .11]))[..., None]; g = noise(hh, w, 3, 3*w/hh, 5); H = np.asarray(h, np.float32); cav = np.clip((cv2.GaussianBlur(H, (0, 0), 5)-H)*2.2, 0, 1)[..., None]; dirt = np.clip((g-.40)*2.4, 0, 1)[..., None]
            c = (l+(c-l)*(.72 if n != 'shiranagashi' else .9))*(.80+.12*me); c = c*(1-dirt*(.50-.30*me)*(.55 if n == 'shiranagashi' else 1))*(1-.55*cav); c = c+C('2a1f16')*dirt*.10*(1-me); r = np.clip(r, 0, 1)+.16*dirt[..., 0]
        M['c'][sl] = np.clip(c, 0, 1); M['n'][sl] = nn*.5+.5; M['r'][sl] = np.clip(r, .05, 1); M['m'][sl] = np.clip(m, 0, 1)
    for k, f in (('c', 'color'), ('n', 'normal'), ('r', 'rough'), ('m', 'metal')): a = (np.clip(M[k], 0, 1)*255+.5).astype(np.uint8); cv2.imwrite(f'{A}/sw_{n}_{f}.png', a[..., ::-1] if a.ndim == 3 else a)
    O = {}
    for k, ps in s.parts.items():
        bpy.ops.object.select_all(action='DESELECT'); [p.select_set(True) for p in ps]; bpy.context.view_layer.objects.active = ps[0]; bpy.ops.object.join(); o = ps[0]; o.name = o.data.name = k; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode='OBJECT'); o.data.calc_loop_triangles(); V = np.array([v.co for v in o.data.vertices]); print(n, k, 'tris', len(o.data.loop_triangles), V.min(0).round(3), V.max(0).round(3), flush=True); O[k] = o
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath=f'{A}/sw_{n}.glb', use_selection=True, export_materials='NONE', export_tangents=False); return O
YAW = 24
def draw(n, O, w=1000, h=400, scale=1.30, at=(0, 0), f=None, spp=40):
    m = bpy.data.materials.new('w'); m.use_nodes = True; t = m.node_tree; b = t.nodes['Principled BSDF']
    for k, i in (('color', 'Base Color'), ('rough', 'Roughness'), ('metal', 'Metallic'), *((('normal', None),) if n != 'mumei' else ())):
        q = t.nodes.new('ShaderNodeTexImage'); q.image = bpy.data.images.load(f'{A}/{"hero_weapon" if n == "mumei" else "sw_"+n}_{k}.png'); q.image.colorspace_settings.name = 'sRGB' if k == 'color' else 'Non-Color'
        if i: t.links.new(q.outputs[0], b.inputs[i])
        else: nm = t.nodes.new('ShaderNodeNormalMap'); t.links.new(q.outputs[0], nm.inputs['Color']); t.links.new(nm.outputs[0], b.inputs['Normal'])
    for k, o in O.items(): o.data.materials.clear(); o.data.materials.append(m); o.rotation_euler = (PI, math.radians(-94), math.radians(YAW)); o.location = (-.22, 0, .10) if k == 'Blade' else (-.30, -.1, -.125)
    light('AREA', (0, -1.0, 1.4), (0, 0, 0), 17, (1, .95, .88), 1.4); light('AREA', (-.9, -.9, -.3), (-.2, 0, 0), 5, (1, .62, .36), .6); light('AREA', (.2, -2.4, -.5), (0, 0, 0), 15, (.86, .93, 1), 1.6); light('AREA', (.8, .9, .8), (0, 0, 0), 34, (.7, .85, 1), .8)
    s = bpy.context.scene; s.render.engine = 'CYCLES'; s.cycles.samples = spp; s.cycles.use_denoising = True; s.render.film_transparent = True; s.render.image_settings.file_format = 'PNG'; s.render.image_settings.color_mode = 'RGBA'; w_ = bpy.data.worlds.new('w'); s.world = w_; w_.use_nodes = True; w_.node_tree.nodes['Background'].inputs[0].default_value = (.10, .11, .12, 1)
    c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); bpy.context.collection.objects.link(c); s.camera = c; c.data.type = 'ORTHO'; c.rotation_euler = (PI/2, 0, 0)
    for (ww, hh, sc, x, z, fn) in ((w, h, scale, .02, 0, f'{A}/ui/sword_{n}.png'), (800, 640, .30, -.20, .10, f'{os.environ["WORK"]}/sw_{n}_z.png')): [setattr(o, 'rotation_euler', (PI, math.radians(-94), math.radians(YAW if sc > 1 else -52))) for o in O.values()]; O['Sheath'].hide_render = sc < 1; s.render.resolution_x, s.render.resolution_y = ww, hh; c.data.ortho_scale = sc; c.location = (x, -2, z); s.render.filepath = fn; bpy.ops.render.render(write_still=True); lift(fn)
def mumei():      # 無銘は主人公の模型の刀。絵だけを描く
    reset(); bpy.ops.import_scene.gltf(filepath=f'{A}/hero.glb'); O = {}
    for o in list(bpy.data.objects):
        if o.name in ('M_Weapon', 'M_Saya'): o.parent = None; o.modifiers.clear(); o.rotation_mode = 'XYZ'; O['Blade' if o.name == 'M_Weapon' else 'Sheath'] = o
        elif o.type != 'ARMATURE': bpy.data.objects.remove(o)
    return O
def lift(fn):      # 暗い画面の上でも刃と拵えが読めるように、暗部を持ち上げる
    import cv2; a = cv2.imread(fn, -1); c = a[..., :3].astype(np.float32)/255; a[..., :3] = np.clip(c**.72*1.12, 0, 1)*255; cv2.imwrite(fn, a)
def table():      # 部品の中心と大きさを、ゲームへ渡す
    import glob, json, struct; L = []
    for f in sorted(glob.glob(f'{A}/sw_*.glb')):
        b = open(f, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; g = json.loads(b[20:20+n]); q = []
        for o in g['nodes']:
            if 'mesh' in o: a = g['accessors'][g['meshes'][o['mesh']]['primitives'][0]['attributes']['POSITION']]; lo, hi = a['min'], a['max']; c = [(p+r)/2 for p, r in zip(lo, hi)]; z = [r-p for p, r in zip(lo, hi)]; q.append('%s = { %s }' % (o['name'], ', '.join('%.4f' % v for v in (c[0], -c[2], c[1], z[0], z[2], z[1]))))
        L.append('\t%s = { %s },' % (os.path.basename(f)[3:-4], ', '.join(q)))
    open(f'{ROOT}/rbx/src/shared/Swords.luau', 'w').write('-- tools/swords.py table が書く。部品 = 中心 x y z, 大きさ x y z（制作時の座標、m）\nreturn {\n'+'\n'.join(L)+'\n} :: { [string]: { [string]: { number } } }\n')
if __name__ == '__main__':
    if sys.argv[1:] == ['table']: table(); sys.exit()
    for n in sys.argv[1:]: draw(n, mumei() if n == 'mumei' else out(n))
