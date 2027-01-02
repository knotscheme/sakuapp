"""動きを質感付きで描いて動画にする。python tools/preview_anim.py hero|oni [名前...] [--sheet]"""
import sys, os
os.environ.setdefault('OMP_NUM_THREADS', '1'); os.environ.setdefault('OPENBLAS_NUM_THREADS', '1')
import cv2, subprocess; cv2.setNumThreads(1)
from concurrent.futures import ProcessPoolExecutor
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import raster, normals, ndi
from motion import *
WK = os.environ['WORK']; ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
who = sys.argv[1]; WP, HP = 640, 640
R = Rig(who); d = np.load(f'{WK}/{who}_rig.npz'); P, F, U, Wt = d['P'].astype(float), d['F'], d['U'].astype(float), d['W']; assert list(d['names']) == R.names
N0 = normals(P, F)
arm_ = Wt[:, [i for i, n in enumerate(R.names) if n.startswith(('UpperArm', 'UTw', 'Elbow', 'Forearm', 'FTw'))]].sum(1) > .5; key = np.unique(np.c_[np.round(P, 1), arm_], axis=0, return_inverse=True)[1].ravel(); acc = np.zeros((key.max()+1, 3)); np.add.at(acc, key, N0); N0 = acc[key]; N0 /= np.linalg.norm(N0, axis=1, keepdims=True)+1e-9
tex = cv2.imread(f'{ROOT}/art/tex/{who}_color.jpg').astype(np.float32); nmap = (cv2.imread(f'{ROOT}/art/tex/{who}_normal.png').astype(np.float32)/127.5-1)[..., ::-1]
ht = cv2.resize(cv2.imread(f'{ROOT}/art/tex/{who}_hand_color.jpg'), (2048, 2048)).astype(np.float32); tex = np.hstack([tex, ht]); nmap = np.hstack([nmap, np.zeros_like(ht)+[0, 0, 1]])      # 右半分が手
w = np.load(f'{WK}/{"katana" if who == "hero" else "kanabo"}_np.npz'); PX = 1/SK[who]['H']; WV, WF, WC = w['V']*PX, w['F'], w['C'][:, ::-1].copy()
if who == 'hero': WV = WV+[0, 0, .066*PX]


sy = np.load(f'{WK}/saya_np.npz') if who == 'hero' else None; SV = sy['V']*PX if sy else None; NW = len(WV)
if sy: WF, WC = np.r_[WF, sy['F']+NW], np.r_[WC, sy['C'][:, ::-1]]


def pose_mesh(p):
    D, Q = R.solve(p); V = np.zeros_like(P); N = np.zeros_like(P)
    for i, n in enumerate(R.names):
        k = Wt[:, i] > 0
        if k.any(): V[k] += Wt[k, i, None]*((P[k]-R.j[n]) @ D[n].T+Q[n]); N[k] += Wt[k, i, None]*(N0[k] @ D[n].T)
    d, e, g = R.d, R.f, R.G; B = np.stack([e, np.cross(d, e), d], 1); X = WV @ B.T+g
    if sy: O, Bs = R.saya(p); X = np.r_[X, SV @ Bs.T+O]
    return V, N, X, normals(X, WF)


def draw(p, az=35, W=WP, H=HP, at=(0, 0), go=0., trail=None, mark=None):
    """at: カメラが追う地面の位置、go: 進んだ距離（床の目盛りを流す）"""
    V, N, WV2, WN = pose_mesh(p); a = np.radians(az); Rz = A([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1]]); el = np.radians(8); Rx = A([[1, 0, 0], [0, np.cos(el), -np.sin(el)], [0, np.sin(el), np.cos(el)]]); C = Rx @ Rz
    s = H/(1180 if who == 'hero' else 1560); cz = 400 if who == 'hero' else 590; dist = 3600.
    def cam(X): q = (X-[at[0], at[1], cz]) @ C.T; f = dist/(dist+q[:, 1]); return np.stack([W/2+q[:, 0]*s*f, H*.52-q[:, 2]*s*f], 1), q[:, 1]
    L = nz(A([-.45, -.65, .75])); y, x = np.mgrid[0:H, 0:W]; im = np.full((H, W, 3), (62, 60, 54), np.float32)*(1.15-.5*np.abs(y/H-.45))[..., None]
    for a in range(-9, 10):      # 床の目盛り（50cm）
        g = .5*PX; x0 = round(at[0]/g)*g
        for q in ([[x0+a*g, at[1]-5*g, 0], [x0+a*g, at[1]+5*g, 0]], [[x0-5*g, at[1]+a*g-g+(go % g)-(at[1] % g), 0], [x0+5*g, at[1]+a*g-g+(go % g)-(at[1] % g), 0]]):
            if abs(a) <= 5: l, _ = cam(np.array(q, float)); cv2.line(im, tuple(int(v) for v in l[0]), tuple(int(v) for v in l[1]), (84, 82, 74), 1, cv2.LINE_AA)
    if mark is not None:      # 引きずった跡：地面に残る溝
        for a, b, w_ in mark: l, _ = cam(np.array([[*a, 0], [*b, 0]])); cv2.line(im, tuple(int(v*8) for v in l[0]), tuple(int(v*8) for v in l[1]), (34*w_+62*(1-w_), 34*w_+60*(1-w_), 32*w_+54*(1-w_)), max(1, int(H/90)), cv2.LINE_AA, 3)
    sh = V-np.outer(V[:, 2]/L[2], L); g, _ = cam(np.r_[sh, WV2-np.outer(WV2[:, 2]/L[2], L)]); _, _, f = raster(g, np.zeros(len(g)), np.r_[F, WF+len(V)].astype(np.int32), np.zeros((len(g), 1)), W, H); im *= (1-.55*cv2.GaussianBlur((f >= 0).astype(np.float32), (0, 0), 5))[..., None]
    uv, z = cam(V); zb, o, f = raster(uv, z, F, np.c_[U, N], W, H); m = f >= 0
    u2, z2 = cam(WV2); zw, ow, fw = raster(u2, z2, WF, np.c_[WC, WN], W, H); k = (fw >= 0) & (zw < zb); m |= k; k = k[m]; o = o[m]; ow = ow[m]      # ここから先は、人物のある画素だけ計算する
    tc = [(1-o[:, 1])*2048-.5, o[:, 0]*2048-.5]; c = np.stack([ndi.map_coordinates(tex[..., i], tc, order=1, mode='nearest') for i in range(3)], 1); det = [ndi.map_coordinates(nmap[..., i], tc, order=1, mode='nearest') for i in range(2)]; n = o[:, 2:]; n = n/(np.linalg.norm(n, axis=1, keepdims=True)+1e-9); c[k] = ow[k, :3]; n[k] = ow[k, 3:]
    cv = C.T @ A([0, -1., 0]); lam = np.clip(n @ L, 0, 1); rim = np.clip(n @ nz(C.T @ A([.8, .75, .5])), 0, 1)**2; amb = .34+.16*n[:, 2]; sp = np.clip(n @ nz(L+cv), 0, 1)**30*np.where(k, .9, .12); dt = 1+np.where(k, 0, det[0]*-.35+det[1]*.45)
    im[m] = c*((amb+1.05*lam)*dt)[:, None]+(rim*70)[:, None]*A([1.05, 1, .85])+(sp*170)[:, None]
    if trail is not None and len(trail) > 1:      # 太刀筋：刃が通った跡を、古いほど薄く
        n_ = len(trail); a_ = cam(trail[:, 0])[0]; b_ = cam(trail[:, 1])[0]; t_ = np.zeros((H, W), np.float32)
        for i in range(n_-1): q_ = np.array([a_[i], b_[i], b_[i+1], a_[i+1]]); l_ = np.zeros((H, W), np.float32); cv2.fillConvexPoly(l_, (q_*16).astype(np.int32), 1., cv2.LINE_AA, 4); t_ = np.maximum(t_, l_*((i+1)/n_)**1.6)
        t_ = cv2.GaussianBlur(t_, (0, 0), H/500)[..., None]*.42; im = im*(1-t_)+A([255, 246, 235])*t_
    return np.clip(im, 0, 255).astype(np.uint8)


def trails(rl):
    """刃が速く動いている間だけ、直前の3コマ分の跡を残す"""
    L = (110, 352) if who == 'hero' else (330, 620); E = []
    for q, *_ in rl: R.solve(q); E.append((R.G.copy(), R.d.copy(), q.get('pin', 0)))
    sp = [0]+[np.linalg.norm(b[0]+b[1]*L[1]-a[0]-a[1]*L[1]) if b[2] < .5 else 0 for a, b in zip(E, E[1:])]; out = []; th = 75 if who == 'hero' else 95
    for i in range(len(E)):
        k = i
        while k > 0 and i-k < 3 and sp[k] > th: k -= 1
        if k == i: out.append(None); continue
        pt = []
        for m in range(k, i):
            for u in np.linspace(0, 1, 7)[:-1]: g = E[m][0]*(1-u)+E[m+1][0]*u; d = nz(E[m][1]*(1-u)+E[m+1][1]*u); pt.append((g+d*L[0], g+d*L[1]))
        pt.append((E[i][0]+E[i][1]*L[0], E[i][0]+E[i][1]*L[1])); out.append(np.array(pt))
    return out


def marks(rl):
    """先端を引きずった跡。床と一緒に後ろへ流れ、4秒で消える"""
    T = []; out = []
    for q, _, go, _ in rl: R.solve(q); T.append((*(R.G+R.d*R.wlen)[:2], go, q.get('drag', 0) > .9 and q.get('bump', 0) < 5))
    for i in range(len(rl)): out.append([((T[j][0], T[j][1]+T[i][2]-T[j][2]), (T[j+1][0], T[j+1][1]+T[i][2]-T[j+1][2]), min(1, (120-i+j)/50)) for j in range(max(0, i-119), i) if T[j][3] and T[j+1][3] and abs(T[j+1][0]-T[j][0])+abs(T[j+1][1]-T[j][1])+T[j+1][2]-T[j][2] > 3])
    return out


def one(a): return draw(*a)


SHOW = {'hero': [('idle', 1), ('walk', 4), ('run', 6), ('idle', .3), ('draw', 1), ('guard', .6), ('slash1', .5), ('slash2', .5), ('slash3', 1), ('guard', .4), ('slash1', 1), ('guard', .3), ('heavy', 1), ('guard', .4), ('parry', 1), ('dodge', 1), ('guard', .3), ('hurt', 1), ('guard', .4), ('sheathe', 1), ('idle', .3), ('walk', 2), ('idle', .2), ('lift_cloth', 1)],
        'oni': [('idle', 1), ('walk', 5), ('idle', .3), ('sweep', 1), ('slam', 1), ('idle', .3), ('roar', 1), ('stagger', 1), ('idle', .3), ('kneel', 1), ('release', 1)]}


def reel(st):
    """場面を順につなぐ（つなぎ目は、ゲームと同じく短く混ぜる）"""
    out = []; pr = None; go = 0.
    for n, r in SHOW[who]:
        S, lp, v = st[n]; S = [dict(q) for q in S]*int(max(1, r)) if r >= 1 else S[:int(CANCEL[n]*FPS)+1 if n in CANCEL else int(len(S)*r)]
        if pr: S = stitch(pr, S, .05 if n in ('slash2', 'slash3') else .22)
        for q in S: go += v/FPS; out.append((q, n, go))
        pr = S
    R.bake([q for q, _, _ in out], sig=1.3 if who == 'hero' else 2.6); drape(Body(who), [q for q, _, _ in out]); c = gs(np.array([q['hip'][:2] for q, _, _ in out]), 9, axis=0, mode='nearest'); return [(q, n, g, c[i]) for i, (q, n, g) in enumerate(out)]


if __name__ == '__main__':
    st = ALL[who](); names = [a for a in sys.argv[2:] if a in st] or list(st); ex = ProcessPoolExecutor(4)
    if '--look' in sys.argv:
        a = sys.argv[sys.argv.index('--look')+1:]; az = int(a[3]) if len(a) > 3 else 42; rl = reel(st); tl = trails(rl); mk = marks(rl); print(len(rl), 'frames', {n: [i for i, r in enumerate(rl) if r[1] == n][0] for n in dict.fromkeys(r[1] for r in rl)})
        idx = list(range(int(a[0]), min(int(a[1]), len(rl)), int(a[2]))); im = list(ex.map(one, [(rl[i][0], az, 280, 300, rl[i][3], rl[i][2], tl[i], mk[i]) for i in idx], chunksize=4))
        for i, m in zip(idx, im): cv2.putText(m, f'{i} {rl[i][1]}', (6, 20), 0, .55, (160, 255, 160), 1, cv2.LINE_AA)
        while len(im) % 8: im.append(im[0]*0)
        cv2.imwrite(f'{WK}/look_{who}_{az}.jpg', np.vstack([np.hstack(im[i:i+8]) for i in range(0, len(im), 8)]))
    elif '--sheet' in sys.argv:
        rows = []
        for n in names:
            fr, _, v = st[n]; idx = np.linspace(0, len(fr)-1, 12).astype(int); row = np.hstack(list(ex.map(one, [(fr[i], 40, 300, 330, fr[i]['hip'][:2], i*v/30) for i in idx]))); cv2.putText(row, n, (8, 24), 0, .8, (255, 255, 255), 2); rows.append(row)
        cv2.imwrite(f'{WK}/sheet_{who}.jpg', np.vstack(rows))
    else:
        rl = reel(st); side = [-38 if who == 'hero' and n in ('idle', 'walk', 'run', 'draw', 'sheathe', 'lift_cloth') else -62 if who == 'oni' and n not in ('sweep', 'slam') else 42 for _, n, _, _ in rl]; az = gs(np.array(side, float), 9 if who == 'hero' else 13, mode='nearest'); jobs = [(q, a, WP, HP, c, g, t, m) for (q, n, g, c), a, t, m in zip(rl, az, trails(rl), marks(rl))]; lab = [r[1] for r in rl]      # 鞘が見える側から撮り、戦いでは反対側へ回る
        ims = ex.map(one, jobs, chunksize=6)      # ffmpeg より先に子を起こす（後だと入力口を子が握り、書き出しが終わらない）
        import imageio_ffmpeg; out = f'{ROOT}/art/preview/{who}_motion.mp4'
        q = subprocess.Popen([imageio_ffmpeg.get_ffmpeg_exe(), '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'bgr24', '-s', f'{WP}x{HP}', '-r', '30', '-i', '-', '-c:v', 'libx264', '-pix_fmt', 'yuv420p', '-crf', '21', '-movflags', '+faststart', out+'.part.mp4'], stdin=subprocess.PIPE)
        for im, n in zip(ims, lab): cv2.putText(im, n, (16, 34), 0, .9, (235, 235, 235), 2, cv2.LINE_AA); q.stdin.write(im.tobytes())
        q.stdin.close(); q.wait(); assert q.returncode == 0; os.replace(out+'.part.mp4', out); print(out, len(jobs), 'frames')
