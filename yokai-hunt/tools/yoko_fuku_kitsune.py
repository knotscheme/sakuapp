"""陽子の衣装「妖狐・狐火」：白い小袖（広い袖）・緋の袴・ねじり紐・腰の狐の面・足袋と草履。設計図は art/raw/yoko_wear_kitsune{1,2}.jpg"""
import numpy as np, cv2, yoko_shape as M
from yoko_fuku import A, nz, ss, J, UD, UW, ude, K, ROOT, noise
from scipy.interpolate import PchipInterpolator as PC
from scipy.ndimage import map_coordinates as mc
R1, R2 = [cv2.imread(f'{ROOT}/art/raw/yoko_wear_kitsune{i}.jpg').astype(np.float32) for i in (1, 2)]
SHIRO, HI, HIMO = A([212., 219, 225]), A([33., 43, 150]), A([34., 36, 140]); L = np.linalg.norm(J['Forearm']-J['UpperArm'])+np.linalg.norm(J['Hand']-J['Forearm'])
def en(im, x0, x1, y0, y1):      # 狐火の絵柄：白い布から、赤い所だけを抜く
    q = im[y0:y1, x0:x1]; a = np.clip((q[..., 2]-q[..., 1]-22)/62, 0, 1); q = cv2.resize(np.dstack([q, a*255]), None, fx=4, fy=4, interpolation=cv2.INTER_CUBIC); n, lab, st, _ = cv2.connectedComponentsWithStats((q[..., 3] > 60).astype(np.uint8)); big = [i for i in range(1, n) if st[i, 4] > 5000]; m = cv2.GaussianBlur(np.isin(lab, big).astype(np.float32), (0, 0), 2); return np.dstack([q[..., :3], np.clip(q[..., 3]/255, 0, 1)*np.clip(m*1.6, 0, 1)])
EN = dict(o=en(R1, 1046, 1146, 512, 712), k=en(R1, 1166, 1236, 520, 652), s=en(R1, 780, 834, 536, 706))
def oku(c, e, u, v, k=1., col=None):      # 絵柄を置く。u, v: 0〜1（v=0 が炎の先）
    im = EN[e]; h, w = im.shape[:2]; i = (np.abs(u-.5) < .5) & (np.abs(v-.5) < .5); q = np.stack([mc(im[..., j], [v[i]*(h-1), u[i]*(w-1)], order=1) for j in range(4)], 1); a = q[:, 3:]*(k if np.ndim(k) == 0 else k[i][:, None]); c[i] = c[i]*(1-a)+(q[:, :3]*.94 if col is None else A(col)*(q[:, :3].mean(1, keepdims=True)/140))*a; return c
def wari(V, F):      # 前と後ろに分けて開く
    n = np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]]); c = V[F].mean(1); b = (n[:, 1] > 0).astype(int); u, iv = np.unique(np.c_[F.ravel(), np.repeat(b, 3)], axis=0, return_inverse=True); return V[u[:, 0]], iv.reshape(-1, 3), u[:, 1]
def men():
    """狐の面：正面 -y、真ん中が原点。半幅32・高さ100"""
    m, n = 17, 41; th = np.linspace(0, 2*np.pi, n); G = []
    rx = lambda s: np.where(s > 0, 31., PC([-1, -.75, -.45, 0], [7, 17, 26, 31])(np.clip(s, -1, 0)))      # 顎へ細く
    for r in np.r_[0, np.linspace(.08, 1, m-2), 1.]:
        x0, z0 = np.sin(th), np.cos(th); z = r*np.where(z0 > 0, 31*z0, 43*z0); x = r*x0*np.where(z0 < 0, rx(np.maximum(z0, -1))/np.maximum(np.sqrt(1-np.minimum(z0**2, .9999)), .12)*np.maximum(np.sqrt(1-np.minimum(z0**2, .9999)), .12), 31); x = np.where(z0 < 0, r*np.sign(x0)*np.abs(x0)**.9*(31-6*np.clip(-z0, 0, 1)), x)
        y = -17*np.sqrt(np.maximum(1-r**2.4, 0))-19*np.exp(-(x/9.5)**2-((z+17)/11.5)**2)-3*np.exp(-(x/5.)**2)*np.exp(-((z-2)/14)**2)+2.6*(np.exp(-((np.abs(x)-14)/7)**2-((z-2)/5)**2)); G.append(np.stack([x, y, z], 1))
    G[-1] = G[-1]*[.93, 1, .93]+[0, 3, 0]; mimi = []
    for sg in (-1, 1):
        E = []
        for t in (0, .2, .4, .6, .78, .92, 1.): w = 13*(1-t**1.6)+.5; c = A([sg*(13.5+9*t), 1-5*t, 14+42*t]); a = np.linspace(0, 2*np.pi, 13); E.append(np.stack([c[0]+w*np.sin(a)*(1 if t < 1 else .1), c[1]-(4.5*(1-t)+.8)*np.cos(a)*(1 if t < 1 else .1)+3*(1-t)*np.exp(-(np.sin(a)/.6)**2)*(np.cos(a) > 0), c[2]+0*a], 1))
        mimi.append(A(E))
    return A(G), mimi
def build(f):
    global FUKU; FUKU = f
    M.PARTS.clear()
    # 肩の山は、KATA で設計図の高さまで上げる
    # ── 胴：制服の上着の形を写し、少しふくらませる
    V, F = f.moto('torso'); n = np.zeros_like(V); fn = np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]]); [np.add.at(n, F[:, j], fn) for j in range(3)]; _, iv = np.unique(V.round(2), axis=0, return_inverse=True); iv = iv.ravel(); s = np.zeros((iv.max()+1, 3)); np.add.at(s, iv, n); n = nz(s)[iv]
    z = V[:, 2]; V = V+n*(1.6+3.4*np.exp(-((z-624)/14)**2))[:, None]*[1, 1, .3]; KATA = lambda P: np.c_[P[:, :2], P[:, 2]+7.5*np.exp(-((np.abs(P[:, 0])-62)/17)**2)*ss(P[:, 2], 690, 728)]; V = KATA(V); F = F[V[F][:, :, 2].min(1) > 548]; W, G, b = wari(V, F); U = np.c_[(W[:, 0]*np.where(b, -1, 1)+92)/184*.5+b*.5, (764-W[:, 2])/220]; do = f.raw('torso', W, G, U, 'kosode', (430, 260)); so = M.Solid([do])
    # ── 襟：緋の半襟、白い掛け襟。本人の左が上
    torsoV, tF = do['V'], do['F']; q_ = torsoV[tF].mean(1); do['F'] = tF[~((q_[:, 1] < -10) & (q_[:, 2] > 677+np.abs(q_[:, 0])*.9) & (np.abs(q_[:, 0]) < 40)) & ~((torsoV[tF][:, :, 2].mean(1) > 739) & (torsoV[tF][:, :, 1].mean(1) < 12) & (np.abs(torsoV[tF][:, :, 0]).mean(1) < 44))]
    m_ = (q_[:, 1] > -8) & (q_[:, 2] > 640); f.raw('seura', torsoV-n*[1.4, 1.4, 1.4] if len(n) == len(torsoV) else torsoV*[.98, .98, 1]+[0, 0, -1.2], tF[m_][:, ::-1], do['UV'], 'eriura', (60, 40))      # 背中の裏地：襟の奥から向こうが見えないように
    def eri(nm, I, O, off, mat, sg, wh=(40, 260), n=48):
        I, O = [M.spline(A(q, float)*[sg, 1, 1], n) for q in (I, O)]; u = np.linspace(0, 1, 8); G = I[:, None]+(O-I)[:, None]*u[None, :, None]; of = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(off)), off)[:, None]+.5*(1-np.abs(2*u-1)[None]**4)*np.interp(np.linspace(0, 1, n), (0, .8, 1), (1, 1, .3))[:, None]; of = of*(1-.7*ss(u, .72, 1)); 
        for _ in range(6):      # 外の縁は、布に沿わせる（浮かせない）
            d, j = so.t.query(G.reshape(-1, 3), k=5); n_ = nz(so.n[j].mean(1)); h = ((G.reshape(-1, 3)-so.c[j].mean(1))*n_).sum(1); G = G-(n_*(np.maximum(h-of.ravel(), 0)*np.tile(ss(u, .3, 1.), n))[:, None]).reshape(G.shape)
        G = so.push(G, of, 3); nn = nz(np.cross(np.gradient(G, axis=0), np.gradient(G, axis=1))); nn *= np.sign((nn*(G-A([0, 4, 690]))).sum()); G = np.concatenate([G[:, :1]-nn[:, :1]*1.5, G, G[:, -1:]-nn[:, -1:]*2.4], 1)      # 縁は薄く折る（丸めない）
        q = f.put(nm, G, mat, wh, w='collar'); c = G.reshape(-1, 3)[q['F']]; nn = np.cross(c[:, 1]-c[:, 0], c[:, 2]-c[:, 0]); q['F'] = q['F'][:, ::-1] if (nn*(c.mean(1)-[0, 4, 690])).sum() < 0 else q['F']; g2 = G-nz(np.cross(np.gradient(G, axis=0), np.gradient(G, axis=1)))*0; f.put('ura'+nm, g2[:26], 'eriura', (20, 60), w='collar'); q2 = f.P[-1]; q2['F'] = q['F'][(q['F'] < 26*10).all(1)][:, ::-1]; return q
    # 襟は首に沿わせる（首は、高さ755で半幅24〜30・うなじ y=33）
    I = [(0, 41, 755), (17, 39, 755), (29, 30, 754), (35.5, 13, 749), (36, -6, 736), (29.5, -29, 716), (15, -49, 699), (0, -59, 680), (-20, -64, 646), (-37, -62, 612), (-44, -58, 590)]; O = [(0, 52, 735), (23, 49, 735), (43, 34, 738), (52, 12, 737), (53, -12, 723), (47, -36, 700), (36, -54, 672), (20, -63, 648), (4, -66, 624), (-9, -64, 604), (-17, -60, 588)]
    eri('eri_R', [*I[:8], (-9, -62, 664)], [*O[:7], (28, -60, 658), (18, -64, 640)], [1.2, 1.2, 1, .8], 'eri', -1); eri('eri_L', I, O, [1.4, 1.8, 2.6, 2.6, 1.2, .4], 'eri', 1)
    HI_ = [(0, 37, 757), (15, 35, 757), (25.5, 27, 756), (31, 13, 752), (31, -4, 741), (24, -24, 729), (11, -38, 720), (-1, -48, 711), (-15, -55, 700)]; HO = [(0, 43, 746), (18, 41, 746), (31, 31, 745), (39, 14, 741), (40, -6, 729), (34, -29, 711), (22, -47, 694), (10, -56, 681), (-4, -62, 668)]
    eri('haneri_R', [*HI_[:7], (-8, -55, 698)], [*HO[:7], (2, -61, 666)], [.2, .2, -.8], 'haneri', -1, (30, 200)); eri('haneri_L', HI_, HO, [.6, .8, 1.9], 'haneri', 1, (30, 200))
    for sg, q in ((1, 'L'), (-1, 'R')):      # 半襟の内側：首と胸の肌まで布を続ける（すき間から奥が見えないように）
        e_ = [p for p in f.P if p['name'] == 'haneri_'+q][0]['V'].reshape(48, 10, 3)[:, 1]; c = np.stack([e_[:, 0]*.6, e_[:, 1]*.6+7, e_[:, 2]-15], 1); G = e_[:, None]+(c-e_)[:, None]*np.linspace(0, 1, 4)[None, :, None]; p = f.put('uchi_'+q, G, 'uchi', (20, 90), w='collar'); t = p['V'][p['F']]; nn = np.cross(t[:, 1]-t[:, 0], t[:, 2]-t[:, 0]); d = A([0, 8, 760])-t.mean(1); p['F'] = p['F'] if (nn*d).sum() > 0 else p['F'][:, ::-1]
    # 胸元の奥の内布：前へかがんだ時に、肌の下の端と襟の間から中が見えないように（ふだんは襟の合わせ目の下）
    xs, zs = np.linspace(-30, 30, 13), np.linspace(738, 668, 11); G = A([[[x, np.interp(z, [668, 700, 714, 722, 738], [-57, -36, -27, -17, 0])+(x/30)**2*9, z] for z in zs] for x in xs]); p = f.put('uchi_mae', G, 'uchi', (20, 90), w='collar'); t = p['V'][p['F']]; nn = np.cross(t[:, 1]-t[:, 0], t[:, 2]-t[:, 0]); p['F'] = p['F'] if nn[:, 1].sum() < 0 else p['F'][:, ::-1]
    # ── 袖：腕を通す筒の、後ろと下が袋になって垂れる。袖口が最後の行
    ph = np.linspace(-np.pi, np.pi, 37)+.6; f0 = -2.25; g = np.clip(np.cos(ph-f0), 0, 1)**1.7; ts = A([-.10, -.02, .08, .2, .32, .44, .56, .67, .77, .86, .93]); o1, o2 = A([-UD[2], 0, UD[0]]), A([-UW[2], 0, UW[0]])
    TB = lambda x, y: PC(x, A(y, float), axis=0)
    ro, ri, rf, rb = TB((-.1, .15, .5, .8, 1), (19, 25, 28, 34, 41)), TB((-.1, .15, .5, .8, 1), (21, 25, 27, 31, 36)), TB((-.1, .15, .5, .8, 1), (23, 27, 29, 32, 37)), TB((-.1, .15, .5, .8, 1), (25, 29, 33, 36, 38)); bg = TB((-.1, .28, .46, .62, .80, .92, 1), [(0, 0, 0), (0, 0, 0), (0, 14, -14), (-2, 42, -44), (-5, 72, -84), (-4, 58, -128), (-3, 34, -168)])
    def loop(t, off=0.):
        k = float(ss(A([t]), .35, .6)[0]); o = nz(o1*(1-k)+o2*k); c = ude(t); q = np.cos(ph), np.sin(ph); R = lambda a, b, v: np.where(v > 0, a, b)*np.sign(v)*np.abs(v)**.92; sib = 1.6*np.sin(ph*5+t*4)*ss(A([t]), .1, .5)[0]*(1-g); return c+(R(ro(t)+sib-off, ri(t)+sib-off, q[0]))[:, None]*o+(R(rf(t)+sib-off, rb(t)-off, q[1]))[:, None]*A([0, -1., 0])*(1-.45*g)[:, None]+g[:, None]*bg(t)
    G = [loop(t) for t in ts]; E = loop(1.); Vm, Fm = f.moto('sleeve_L'); Vt, Ft = f.moto('torso'); sm = M.Solid([dict(V=KATA(Vm), F=Fm), dict(V=KATA(Vt), F=Ft)])
    for i, t in enumerate(ts[:5]):      # 肩：上着の肩の線にそろえる
        for _ in range(4): d, j = sm.t.query(G[i], k=10); n_ = nz(sm.n[j].mean(1)); h = ((G[i]-sm.c[j].mean(1))*n_).sum(1); G[i] = G[i]-n_*(np.maximum(h-(-2.5+2.3*i), 0)*(1-ss(A([t]), .1, .36)[0]))[:, None]
        G[i][:, 0] = np.maximum(G[i][:, 0], 44)
    for i, t in enumerate(ts): G[i] = G[i]+(np.clip(np.cos(ph), 0, 1)*(4.6*np.exp(-((t-.27)/.12)**2)-2.6*np.exp(-((t-.03)/.06)**2)))[:, None]*o1      # 肩先を丸く
    for d in (15, 7.5, 0): v = G[len(ts)-1]-E; G.append(E+nz(v)*np.minimum(d, .8*np.linalg.norm(v, axis=1))[:, None]+[0, 0, 0])
    G = A(G); v_ = np.r_[np.linspace(0, .88, len(ts)), .92, .96, 1.]; arc = np.r_[0, np.cumsum(np.linalg.norm(np.diff(E, axis=0), axis=1))]; UV = np.stack([np.tile(np.linspace(0, 1, 37), (len(G), 1)), np.tile(v_[:, None], (1, 37))], 2)
    p = f.put('sleeve_L', G, 'sode', (330, 420), w='sleeve'); p['UV'] = UV.reshape(-1, 2); p['arc'] = arc; f.mirror(p); H_ = G[5:].copy(); ctr = H_.mean(1, keepdims=True); H_[:-1] += nz(ctr[:-1]-H_[:-1])*1.6; f.put('sodeura_L', H_, 'sodeura', (120, 150), face='in', w='sleeve', mir=True)
    V, F = f.moto('sleeve_L'); F = F[V[F][:, :, 2].mean(1) < 560]; l_ = (V-J['Forearm']) @ UW; c_ = J['Forearm']+UW*l_[:, None]; V = c_+(V-c_)*.86; f.raw('juban_L', V, F, np.c_[(np.arctan2(V[:, 1]-8, V[:, 0]-150)/6.284+.5), (640-V[:, 2])/160], 'juban', (60, 60), w='sleeve', mir=True)
    # ── 袴：深いひだ。裾は足首の上
    T = M.table([(548, 75, -52, 48), (520, 80, -60, 60), (490, 88, -69, 73), (440, 97, -78, 82), (380, 104, -84, 90), (300, 111, -89, 98), (200, 120, -95, 108), (78, 131, -102, 118)]); NH = 16; pa = A([0, .05, .35, .7, .95]); a = ((np.arange(NH)[:, None]+pa)/NH*2*np.pi).ravel(); a = np.r_[a, 2*np.pi]; sw = np.r_[np.tile(A([-1., 1., .5, 0, -.6]), NH), -1.]; sw = np.where(a > np.pi, np.r_[np.tile(A([-1., -.0, .25, .6, 1.]), NH), -1.], sw); a = a-np.pi
    zs = A([548, 532, 515, 496, 476, 455, 435, 415, 395, 374, 352, 330, 308, 286, 264, 242, 220, 198, 172, 142, 110, 78]); G = []
    for z in zs: w, y0, y1 = T(z); am = np.interp(z, (78, 300, 480, 548), (8.5, 6, 2.8, .5)); x, y = M.ring(a, w+am*sw, y0-am*sw, y1+am*sw, 2.15); G.append(np.stack([x, y, z+(sw*.9 if z == 78 else 0*x)], 1))
    p = f.put('skirt', A(G), 'hakama', (900, 460), w='skirt'); p['ori'] = 38; G2 = A(G)[6:]*[.985, .985, 1]; f.put('skirt_in', G2[:, ::1], 'hakaura', (200, 110), face='in', w='skirt')
    # ── 帯：上の帯と、袴の腰紐
    def obi(nm, z0, z1, off, mat, wh, tilt=0.):
        a = np.linspace(-np.pi, np.pi, 41); g_ = []
        for u in (0, .04, .3, .7, .96, 1.): z = z1+(z0-z1)*u; w, y0, y1 = OB(z); q = T(min(z, 548)); w, y0, y1 = max(w, q[0]+1) if z < 553 else w, min(y0, q[1]-1) if z < 553 else y0, max(y1, q[2]+1) if z < 553 else y1; e = off-(2.5 if u in (0, 1.) else 0); x, y = M.ring(a, w+e, y0-e, y1+e, 2.15); g_.append(np.stack([x, y, z+tilt*np.sin(a)*x/70], 1))
        return f.put(nm, A(g_), mat, wh)
    ZW = so.c; bb = []
    for z in np.arange(520, 610, 10): q = do['V'][np.abs(do['V'][:, 2]-max(z, 556)) < 9]; bb.append((z, np.abs(q[:, 0]).max(), q[:, 1].min(), q[:, 1].max()))
    OB = M.table(bb); obi('obi', 547, 594, 4.6, 'obi', (420, 60)); obi('koshi', 511, 552, 5.5, 'obi', (420, 60)); f.obi = OB
    a = np.linspace(-np.pi, np.pi, 61); w, y0, y1 = OB(560); x, y = M.ring(a, w+9.5, y0-9.5, y1+9.5, 2.15); f.tube('nawa', np.stack([x, y, 560+1.5*np.cos(2*a)], 1), 4., 'nawa', 8, (16, 420), cap=False); fy = y0-14
    f.tube('nawa_m', [(-7, fy+2, 566), (-2, fy-5, 562), (5, fy-5, 558), (8, fy+2, 554)], [3, 5, 5, 3], 'nawa', 8, (16, 40), sp=7); f.tube('nawa_n', [(7, fy+2, 567), (1, fy-4, 563), (-5, fy-3, 557), (-7, fy+2, 552)], [3, 5, 5, 3], 'nawa', 8, (16, 40), sp=7)
    f.tube('nawa_a', [(2, fy, 561), (18, fy-3, 554), (38, fy+1, 541), (48, fy+3, 526), (40, fy-1, 518), (26, fy-4, 528), (12, fy-4, 546), (2, fy-1, 559)], 3.6, 'nawa', 8, (16, 180), sp=26); f.tube('nawa_b', [(-2, fy, 561), (-16, fy-3, 555), (-32, fy, 545), (-38, fy+1, 533), (-30, fy-2, 528), (-16, fy-4, 540), (-2, fy-1, 559)], 3.6, 'nawa', 8, (16, 150), sp=22)
    for nm, sg, x1 in (('sage_kL', 1, 29), ('sage_kR', -1, -27)):
        hy = lambda z: float(T(z)[1])-9; f.tube('nawa_'+nm, [(sg*2, fy-2, 558), (sg*9, fy-6, 540), (sg*17, min(hy(505), fy-3), 505), (x1*.86, hy(465), 465), (x1, hy(430), 430)], 3.5, 'nawa', 8, (16, 170), sp=20, w='skirt'); q = A([x1, hy(430), 430]); f.tube('fusa_'+nm, [q+[0, 0, 5], q+[0, 0, 1], q+[0, 0, -3], q+[0, 0, -7], q+[0, 0, -20], q+[0, -1, -33]], A([3, 4.8, 3.6, 5.4, 6.6, 8.]), 'fusa' if sg > 0 else 'fusaw', 10, (50, 60), w='skirt')
    # ── 胸の飾り紐
    hp = lambda P, o: so.push(M.spline(P, 24), o)
    for sg, q in ((1, 'L'), (-1, 'R')):
        f.tube('himo_'+q, hp([(sg*35, -50, 676), (sg*26, -60, 660), (sg*13, -66, 646), (0, -68, 638)], 9.4), 2.5, 'himo', 7, (14, 100))
        for i, (dx, dz) in enumerate(((-7, 9), (4, 12))): c = A([sg*36, -50, 676]); d = A([sg*-dx, 0, dz]); e = A([d[2], 0, -d[0]])*.42; P = so.push(M.spline([c, c+d*.6+e, c+d*1.15, c+d*.6-e, c], 14), 8.4); f.tube(f'wa{i}_{q}', P, 1.9, 'himo', 6, (12, 60))
        f.tube('tyo_'+q, so.push(M.spline([(0, -68, 639), (sg*9, -68, 645), (sg*17, -66, 640), (sg*15, -66, 631), (sg*6, -68, 634), (0, -68, 638)], 18), 10.), 2.2, 'himo', 7, (14, 80)); f.tube('ashi_'+q, so.push(M.spline([(0, -68, 638), (sg*4, -68, 625), (sg*7, -64, 608), (sg*8, -60, 594)], 14), 9.5), 2.1, 'himo', 7, (14, 70))
    f.tube('musu', so.push(M.spline([(-5, -68, 638), (0, -70, 638.5), (5, -68, 638)], 6), 11.), [3, 4.2, 3], 'himo', 8, (20, 20))
    # ── 袖の先の房
    tip = G_tip = E[int(np.argmax(g))]
    for i, dx in enumerate((-3, 3)): f.tube(f'sodefusa{i}_L', [tip+[0, 0, 4], tip+[dx*.4, 0, -8], tip+[dx, dx*.5, -26], tip+[dx*1.3, dx*.4, -54]], [1.6, 1.5, 1.6, 2.6], 'himo', 6, (12, 60), sp=9, w='sleeve', mir=True)
    f.tube('sodewa_L', [tip+[0, 0, -9], tip+[0, 7, -15], tip+[0, 5, -22], tip+[0, 0, -12], tip+[0, -6, -21], tip+[0, -7, -14], tip+[0, 0, -9]], 1.4, 'himo', 6, (12, 60), sp=20, w='sleeve', mir=True)
    # ── 狐の面：右の腰
    G, E_ = men(); r = np.radians(-38); R = A([[np.cos(r), -np.sin(r), 0], [np.sin(r), np.cos(r), 0], [0, 0, 1]]); t = np.radians(7); R = R @ A([[np.cos(t), 0, np.sin(t)], [0, 1, 0], [-np.sin(t), 0, np.cos(t)]]); O = A([-70, -66, 518]); mv = lambda X: X*1.16 @ R.T+O
    p = f.put('men', mv(G), 'men', (300, 330), face=tuple(R @ [0, -1, 0])); p['loc'] = G.reshape(-1, 3); p['UV'] = np.c_[(G[..., 0].ravel()+34)/68, (34-G[..., 2].ravel())/80]; [f.put(f'mimi{i}', mv(e), 'mimi', (90, 70)) for i, e in enumerate(E_)]
    # ── 足：制服のタイツと靴の形を、足袋と草履に
    V, F = f.moto('leg_L'); F = F[(V[F][:, :, 2].mean(1) < 330) & (V[F][:, :, 2].min(1) > 150)]; g_ = ss(-V[:, 2], -214, -172)[:, None]*.03; V = V+(A([[37., 18., 0]])-V)*[1, 1, 0]*g_; f.raw('leg_L', V, F, np.c_[np.arctan2(V[:, 1]-18, V[:, 0]-37)/6.284+.5, (340-V[:, 2])/200], 'ashi', (60, 60), w='leg', mir=True)
    # 輪の並び（すね→足首→甲→つま先）：前の点 y z、後ろの点 y z、半幅、中心の x
    TA = A([(-14, 180, 50.5, 180, 28.5, 37), (-13, 154, 48.5, 154, 27.3, 36), (-9.5, 130, 43, 129, 23, 35), (-6.5, 110, 36.5, 106, 19, 34), (-7, 94, 37.5, 84, 18.6, 33), (-11, 81, 42, 61, 19.6, 32.2), (-18, 70, 46.5, 40, 21, 31.6), (-26, 61.5, 47.5, 23, 21.8, 31), (-34, 54.5, 39, 11, 22, 30.5), (-42, 48.5, 10, 9.8, 22.8, 30), (-50, 43, -22, 9.8, 24.2, 29.5), (-58, 38, -44, 9.8, 25, 29), (-66, 34, -58, 9.8, 24.6, 28.5), (-73.5, 32, -69, 10, 23.2, 27.8), (-80, 29.5, -78, 10.5, 20, 27), (-84, 25, -83, 12.5, 14, 26.2), (-85.3, 18.6, -85.3, 18.4, .05, 25.8)]); t = np.linspace(0, 1, len(TA)); TA = PC(t, TA)(np.linspace(0, 1, 40)); a = np.linspace(0, 2*np.pi, 33); G = []
    for yf, zf, yb, zb, w, cx in TA:
        c, d = A([cx, (yf+yb)/2, (zf+zb)/2]), A([0, yf-yb, zf-zb])/2; k = float(ss(A([-yb]), -30, 40)[0]); q = np.cos(a); x = np.sign(np.sin(a))*np.abs(np.sin(a))**(1-.25*k); P = c+(w*x)[:, None]*A([1., 0, 0])+q[:, None]*d
        g_ = np.exp(-((P[:, 0]-(cx-6))/2.6)**2)*ss(-P[:, 1], 46, 66)*(P[:, 2] > 12); P[:, 2] -= 2.2*g_*(P[:, 2] > 20); wr = 1.1*np.sin(P[:, 2]*.36+.5*np.sin(a*2))*ss(A([zf]), 84, 104)[0]*(1-ss(A([zf]), 150, 172)[0]); P[:, 0] += wr*np.sin(a); P[:, 1] -= wr*q; P[:, 2] = np.maximum(P[:, 2], 9.6); G.append(P)
    tb = f.put('tabi_L', A(G), 'tabi', (150, 200), w='foot'); tb['UV'] = .012+.976*tb['UV']; f.mirror(tb); st = M.Solid([tb])
    b = np.linspace(0, 2*np.pi, 41); wz = PC([-91, -84, -66, -40, 0, 34, 52, 58], [0, 15, 27, 27.5, 24, 25, 17, 0]); yy = -16.5-74.5*np.cos(b); zx = 29.5-1.5*ss(-yy, 30, 90)+np.sign(np.sin(b))*wz(yy); ol = lambda e, z: np.stack([28+(zx-28)*e, -16.5+(yy+16.5)*(1-(1-e)*.45), 0*b+z], 1)
    p = f.put('zori_L', A([ol(.02, 0)*[0, 1, 1]+[28, 0, 0], ol(.92, 0), ol(.98, 1), ol(1., 3.4), ol(1., 7.6), ol(.97, 9.4), ol(.90, 9.8), ol(.02, 9.8)*[0, 1, 1]+[28, 0, 0]]), 'zori', (170, 130), w='foot', mir=True)
    for i, P in enumerate(([(22.5, -59, 37), (17, -52, 39.5), (9, -40, 30), (5, -26, 18), (4.5, -16, 9)], [(22.5, -59, 37), (31, -52.5, 41.5), (43, -40, 38), (53, -24, 24), (55, -12, 9)])): P = M.spline(P, 18); P[:-3] = st.push(P[:-3], 1.6); f.tube(f'hanao{i}_L', P, [2.6, 3.4, 3.7, 3.4, 2.8], 'hanao', 8, (16, 60), w='foot', mir=True, ell=(1, 1))
    f.tube('hanao2_L', A([(22.7, -57, 40.5), (22.6, -61.5, 38.5), (22.5, -65, 33.5), (22.4, -66.5, 24)]), [3.2, 3., 2.6, 2.2], 'hanao', 7, (14, 24), w='foot', mir=True)
def _fix(q, so):      # 面の向きを、布の外へそろえる
    c = q['V'][q['F']]; n = np.cross(c[:, 1]-c[:, 0], c[:, 2]-c[:, 0]); _, i = so.t.query(c.mean(1)); q['F'] = q['F'][:, ::-1] if (n*so.n[i]).sum() < 0 else q['F']
def nuno(V, N, nz_, hw, on, a=.03):      # 布：ごく細い織りと、ゆるい皺
    h, w = hw; k = a*nz_(h, w, .7)+a*.8*nz_(h, w, 6, 22); return k[on]
ori = lambda d, w: np.where(d > 0, np.exp(-np.maximum(d, 0)/w), np.exp(-(np.minimum(d, 0)/(w*.16))**2))      # 折り皺：片側だけ、すっと切れる影
def paint(p, V, N, U, hw, on, nz_):
    m = p['mat']; x, y, z = V.T; e = nuno(V, N, nz_, hw, on, .018); u, v = U.T; H = e*18; R = .9; line = lambda d, w: np.exp(-(d/w)**2)
    if m in ('kosode', 'sode', 'eri', 'haneri', 'eriura', 'juban', 'ashi', 'tabi', 'sodeura'):
        c = SHIRO*(1+e)[:, None]; sh = 0*z
        if m == 'kosode':
            ax, t = np.abs(x), np.clip((z-594)/90, 0, 1)      # 帯から上へ広がる皺
            for x0, dx, h_, w, k in ((20, 6, .55, 5, .16), (34, 15, .85, 6, .20), (49, 17, .7, 6, .20), (62, 13, 1., 7, .22), (72, 6, .8, 6, .18)): sh = sh+k*ori((ax-x0-dx*t**1.3)*np.where(N[:, 1] < 0, 1, -1), w)*(1-ss(t, h_*.55, h_))
            sh = sh+.16*line(z-595, 4)+.16*ss(ax, 70, 88)*(1-ss(z, 660, 712))+.10*ori(z-690+.55*(ax-60), 8)*ss(ax, 52, 70)*(N[:, 1] < 0); H = H-sh*8; c = c*(1-sh[:, None]*A([1.02, .95, .88])); fr = N[:, 1] < 0
            for sg in (1, -1): q = np.where(fr, 1., 0)*ss(-N[:, 1], .1, .35); c = oku(c, 'o', (x*sg-64)/36*.5*2+.5, (712-z)/70, q); c = oku(c, 'o', (x*sg-66)/36+.5, (716-z)/70, np.where(fr, 0, 1.)*ss(N[:, 1], .1, .35))
        if m == 'sode':
            S_ = J['UpperArm']; l = (V-S_) @ UW/L; o = A([-UW[2], 0, UW[0]]); s_ = np.abs(N @ o); c0 = ude(np.clip(l, 0, 1)); py = y-c0[:, 1]; px = (V-c0) @ o; q = ss(s_, .5, .62); r = 1-q
            sh = 0*z
            for u0, du, l0, l1, k in ((.10, .05, .15, .8, .15), (.24, -.05, .3, 1., .20), (.38, .06, .1, .9, .17), (.52, -.04, .4, 1.1, .20), (.66, .05, .2, .95, .18), (.80, -.05, .35, 1.1, .20), (.92, .04, .1, .7, .15)): sh = sh+k*ori(u-u0-du*l, .035)*ss(l, l0, l0+.15)*(1-ss(l, l1-.25, l1))
            for l0, a_ in ((.40, .5), (.47, -.4)): sh = sh+.08*ori((l-l0)*L+a_*py*.4, 7)*ss(-px, -2, 14)      # ひじの内の折れ
            H = H-sh*8; c = c*(1-sh[:, None]*A([1.02, .95, .88])); D = lambda c, e_, p0, l0, w, h, k: oku(c, e_, (p0-0)/w+.5, (l-l0)*L/h+.5, k)
            c = D(c, 'k', py+2, .16, 34, 58, q*.95)
            for e_, p0, l0, w, h in (('o', -4, .62, 46, 92), ('s', -31, .74, 22, 60), ('s', 30, .74, 24, 64)): c = D(c, e_, py-p0, l0, w, h, q)
            c = D(c, 'o', px-4, .64, 40, 84, r*(np.abs(py) < 60)); c = oku(c, 'o', (y-86)/36+.5, (474-z)/70, .55*q)
            ed = ss(v, .905, .912)*(1-ss(v, .948, .955)); ar = np.interp(u, np.linspace(0, 1, 37), p['arc'])/20.; d = ((ar % 1) < .66).astype(float); k = (ed*d)[:, None]; c = c*(1-k)+HIMO*A([1, 1, 1.12])*k; k = (ss(v, .985, .995))[:, None]; c = c*(1-.25*k); H = H+ed*d*3
        if m == 'eri': sh = .22*line(u-.12, .018)+.40*line(u-.90, .022)+.10*ori(u-.45-.05*np.sin(v*9), .10); c = c*(1.02-sh)[:, None]; H = H-sh*6
        if m == 'haneri': sh = .3*line(u-.12, .02)+.2*line(u-.9, .03); c = A([34., 40, 146])*(1+e-sh)[:, None]; H = H-sh*6
        if m == 'eriura': c = c*.7
        if m == 'juban': c = c*.62
        if m == 'sodeura': c = c*(.78-.22*(1-v))[:, None]
        if m == 'ashi': c = c*(.93-.10*line(np.sin(z*.22+x*.1), .3)*ss(-z, -150, -60))[:, None]
        if m == 'tabi': c = c*(1-.34*line(x-22.5, 1.1)*ss(-y, 54, 64)*(z > 12)-.14*ss(-z, -22, -10)-.12*line(np.sin(z*.36), .3)*ss(z, 84, 104)-.13*line(x-31, .8)*ss(-y, -4, 14)*ss(z, 34, 44)*(1-ss(z, 96, 120)))[:, None]
        return c, H, R
    if m in ('hakama', 'hakaura'):
        a = np.arctan2(x, -(y-8)); NH = 16; f_ = (u*NH) % 1; mae = (u > 0) if True else 0; edge = np.minimum(f_, 1-f_); c = HI*(1+e*1.4)[:, None]
        if m == 'hakaura': return c*.42, H, .95
        k = .5*line(np.where(u < .5, f_, 1-f_), .16)*ss(v, .02, .15)+.3*line(edge, .04)*ss(v, .04, .2)+.12*line(f_-.5, .18)*0; k = k+.16*ss(-v, -.12, 0)+.10*ss(v, .55, 1)+.05*np.sin(u*NH*6.283+v*3); c = c*(1-k)[:, None]*(1+.10*line(f_-.28, .12))[:, None]; H = H-k*10
        r = np.random.default_rng(3)
        for i in range(11): u0 = (i+.5+r.uniform(-.2, .2))/11; h = r.uniform(.24, .36); c = oku(c, 'os'[i % 2], (u-u0)/(.062 if i % 2 == 0 else .042)*(1 if r.random() < .5 else -1)+.5, (v-(.97-h))/h, .34*(1-.5*ss(v, .9, 1)), (46, 92, 205))
        s = ss(v, .90, 1.)[:, None]; return c*(1-.28*s), H, .88
    if m == 'obi': sh = .30*line(v-.0, .06)+.34*line(v-1, .08)+.20*line(v-.40-.10*np.sin(u*6.283+1), .022)+.05*ss(v, .4, .43); return HI*A([1, .94, .96])*(1+e*1.5-sh)[:, None], H-sh*6, .8
    if m == 'nawa':
        ln = max(1, round(p['wh'][1]/13)); q = (u*1.+v*ln) % 1; k = ss(np.abs(q-.5), .22, .28)[:, None]; g = 1-.45*line(np.abs(q-.5)-.25, .05); return (A([196., 200, 214])*k+A([56., 52, 168])*(1-k))*(g*(1+e))[:, None], H+g*4, .8
    if m == 'himo': q = np.abs(((u*2+v*p['wh'][1]/7) % 1)-.5); return HIMO*(1.12-.42*line(q-.5, .16)+e)[:, None], H-line(q-.5, .16)*3, .8
    if m in ('fusa', 'fusaw'): q = .5+.5*np.sin(u*6.283*17); k = np.where(v > .42, .74+.36*q, 1.); return (A([188., 192, 200]) if m == 'fusaw' else A([40., 42, 158]))*(k*(1-.25*line(v-.4, .05)))[:, None], H+q*2, .9
    if m == 'uchi': return A([30., 34, 118])*(1+e)[:, None]*(1-.3*u)[:, None], H, .9
    if m == 'hanao': return A([38., 42, 152])*(1.1-.4*line(np.sin(u*6.283), .3)+e)[:, None], H, .7
    if m == 'zori': up = (z > 8.8) & (N[:, 2] > .3); return np.where(up[:, None], A([150., 190, 205])*(1+.06*np.sign(np.sin(y*1.6)))[:, None], A([62., 104, 138]))*(1+e)[:, None], H, .85
    if m == 'mimi': a = np.abs(((u+.5) % 1)-.5); k = (1-ss(np.abs(u-.5), .17, .22) if False else (1-ss(np.minimum(u, 1-u), .13, .17)))*(1-ss(v, .72, .84))*ss(v, .02, .08); c = A([214., 222, 228])*(1+e*.4)[:, None]; return c*(1-k[:, None])+A([52., 54, 158])*k[:, None], H, .45
    # 面：線と目は、升の上で描く
    X, Z = u*68-34, 34-v*80; h, w = 1280, 1088; I = np.full((h, w, 3), (216, 223, 228), np.float32); T_ = lambda P: np.round(np.c_[(A(P)[:, 0]+34)*16, (34-A(P)[:, 1])*16]).astype(np.int32); AK, KU = (48, 46, 158), (22, 20, 30)
    def fude(P, r, col):      # 入りと抜きの細い筆
        Q = M.spline(np.c_[A(P, float), np.zeros(len(P))], 60)[:, :2]; t = np.linspace(0, 1, 60); [cv2.circle(I, tuple(int(q) for q in T_([a])[0]), max(1, int(16*r*np.sin(np.pi*(.08+.86*s))**.8)), col, -1, cv2.LINE_AA) for a, s in zip(Q, t)]
    for s in (-1, 1):
        q = [(s*5.5, -4), (s*10, 1.5), (s*17, 5.2), (s*25.5, 7.2), (s*20, 1.2), (s*13, -3.2)]; cv2.fillPoly(I, [T_([(a*1.0+s*(.9 if a*s > 14 else -.9), b+(.9 if b > 0 else -1.1)) for a, b in q])], AK, cv2.LINE_AA); cv2.fillPoly(I, [T_([(s*7.5, -3), (s*11, .8), (s*17, 3.8), (s*22.5, 5.4), (s*18, 1), (s*13, -1.9)])], KU, cv2.LINE_AA)
        fude([(s*2.6, 10), (s*4, 17), (s*7.6, 24)], .75, AK); fude([(s*7.5, 11), (s*10, 17), (s*14.5, 22)], .7, AK); fude([(s*13, 12.5), (s*16, 16), (s*20, 18.5)], .55, AK); fude([(s*13, -9), (s*19, -7.8), (s*25, -4.6)], .6, AK); fude([(s*13, -13.5), (s*18.5, -13), (s*24, -11)], .6, AK); fude([(s*.6, -23.5), (s*6, -26), (s*11, -25.2), (s*15.5, -21.5)], 1., AK)
    fude([(0, 9), (0, 16), (0, 25)], .7, AK); cv2.fillPoly(I, [T_([(-3.2, -15.5), (3.2, -15.5), (1.6, -19), (0, -20), (-1.6, -19)])], (44, 40, 130), cv2.LINE_AA); fude([(0, -19), (0, -21.5), (0, -24)], .4, AK); I = cv2.GaussianBlur(I, (0, 0), 3)
    return np.stack([mc(I[..., i], [(34-Z)*16, (X+34)*16], order=1, mode='nearest') for i in range(3)], 1)*(1+e*.5)[:, None], H*.3, .35

def kao(V, nm):      # 胸元の肌は、襟の中へ引っこめる（肩の所で襟の外へ出ていた）
    m = nm == 'mune'; k = ss(np.abs(V[:, 0]), 14, 34)*m; k = np.maximum(k, ss(V[:, 1], -6, 10)*m); k = k*(1-ss(V[:, 2], 728, 742)); V[:, 0] *= 1-.16*k; V[:, 2] -= 9*k; V[:, 1] -= (V[:, 1]-6)*.14*k
    q = [p for p in FUKU.P if p['name'] in ('torso', 'eri_L', 'eri_R')]; so = M.Solid(q); m = np.array([a[:4] == 'fuda' for a in nm]) & (V[:, 2] < 772) & (V[:, 1] < 30) & (np.abs(V[:, 0]) > 20); r_ = np.random.default_rng(2); V[m] = so.push(V[m][:, None], 3.2+1.5*r_.random((m.sum(), 1)))[:, 0]; return V      # 前の毛先は、服の上へ載せる
