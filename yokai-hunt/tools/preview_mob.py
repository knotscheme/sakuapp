"""小さな敵の動きを描く。python tools/preview_mob.py 名前 [--sheet [動き...]] / --reel（4体続けて動画に）"""
import sys, os, subprocess
os.environ.setdefault('OMP_NUM_THREADS', '1')
import cv2; cv2.setNumThreads(1)
from concurrent.futures import ProcessPoolExecutor
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import raster, normals, ndi
from mob_rig import *
WK = os.environ['WORK']; ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); JA = dict(onpumushi=1150, yopiano=1650, uwabaki=1150, tobibako=1650, dankazoe=2000, oboro_hito=1350, otama=1300, nadakichi=1300, namie=1300, umibozu=1250, isonade=1250, funayurei=1350, bakegani=1000, mamedanuki=1150, nekomata=900, nunobito=1350, teshoji=1350, yanushi=1350, gashadokuro=1250, airobo=1250, banto=1660, shishi=1500, katashiro=1300, kitsune=1150, gaki=1150, karakasa=1560, kamaitachi=980, tomori=1250, rokurota=1300, hatsu=1300, karasu=1400, mokugyo=1100, datara=1500, tengu=1750, kappa=1350, dorotabo=1250, gama=1100, momen=1400, ningyo=1250, tsuchigumo=1000, jorogumo=950, ushioni=1200, enkei=1300, ryonen=1350, otaki=1350, sayo=1300); from collections import defaultdict; JA = defaultdict(lambda: 1300, JA); C_ = {}


def load(n):
    if n not in C_:
        d = np.load(f'{WK}/{n}_rig.npz'); P = d['P'].astype(float); N = normals(P, d['F']); key = np.unique(np.round(P, 1), axis=0, return_inverse=True)[1].ravel()
        if n != 'karakasa': a = np.zeros((key.max()+1, 3)); np.add.at(a, key, N); N = a[key]; N /= np.linalg.norm(N, axis=1, keepdims=True)+1e-9
        U = d['U'].astype(float); im = [cv2.imread(f'{ROOT}/art/tex/{n}_{k}') for k in ('color.jpg', 'normal.png')]
        if n in EXTRA:      # 二枚目の絵は、右隣に並べる
            im = [np.hstack([q, cv2.resize(cv2.imread(f'{ROOT}/art/tex/{EXTRA[n]}_{k}'), q.shape[:2], interpolation=cv2.INTER_AREA)]) for q, k in zip(im, ('color.jpg', 'normal.png'))]; U[:, 0] = (U[:, 0]+(d['X'] > 0))*.5
        C_[n] = P, N, d['F'], U, d['W'], im[0].astype(np.float32), (im[1].astype(np.float32)/127.5-1)[..., ::-1], dict(np.load(f'{WK}/{n}_anim.npz')), A([v[1] for v in skel(n)[0].values()])
    return C_[n]


def CFG_H(n): from mob_shape import CFG; return CFG[n]['H']


def posed(n, c, i):
    P, N, F, U, W, tex, nm, an, J = load(n); R, T = an[c+'_R'][i], an[c+'_T'][i]; V = np.zeros_like(P); M = np.zeros_like(P)
    for b in range(len(J)):
        k = W[:, b] > 0
        if k.any(): V[k] += W[k, b, None]*((P[k]-J[b]) @ R[b].T+T[b]); M[k] += W[k, b, None]*(N[k] @ R[b].T)
    return V, M


T_z = lambda n, c, i: load(n)[7][c+'_T'][i][1, 2]


BG = [(62, 60, 54)]      # 背景の色。二つ入れると、地面の線を引かない（切り抜き用）


def draw(a):
    n, c, i, az, W, H, go, at = a; P, N, F, U, Wt, tex, nm, an, J = load(n); TS = tex.shape[0]; V, M = posed(n, c, i); t = np.radians(az); el = np.radians(8); C = A([[1, 0, 0], [0, np.cos(el), -np.sin(el)], [0, np.sin(el), np.cos(el)]]) @ A([[np.cos(t), -np.sin(t), 0], [np.sin(t), np.cos(t), 0], [0, 0, 1]]); s = H/JA[n]; cz = JA[n]*.40+max(0, float(T_z(n, c, i))-JA[n]*.45)*(os.environ.get('FOLLOW') is not None); dist = 3600.
    if len(at) == 4: cz, s = at[2], H/at[3]      # 寄り：(x, y, 高さ, 写る幅)
    def cam(X): q = (X-[at[0], at[1], cz]) @ C.T; f = dist/(dist+q[:, 1]); return np.stack([W/2+q[:, 0]*s*f, H*.52-q[:, 2]*s*f], 1), q[:, 1]
    L = nz(A([-.45, -.65, .75])); y = np.mgrid[0:H, 0:W][0]; im = np.full((H, W, 3), BG[0], np.float32)*(1.15-.5*np.abs(y/H-.45))[..., None]; g = JA[n]*.28; x0 = round(at[0]/g)*g
    for k in range(-6, 7) if len(BG) == 1 else ():
        yy = at[1]+k*g+((go-at[1]) % g)
        for q in ([[x0+k*g, at[1]-6*g, 0], [x0+k*g, at[1]+6*g, 0]], [[x0-6*g, yy, 0], [x0+6*g, yy, 0]]): l, _ = cam(A(q, float)); cv2.line(im, tuple(int(v) for v in l[0]), tuple(int(v) for v in l[1]), (84, 82, 74), 1, cv2.LINE_AA)
    sh, _ = cam(V-np.outer(V[:, 2]/L[2], L)); f = raster(sh, np.zeros(len(sh)), F, np.zeros((len(sh), 1)), W, H)[2]; im *= (1-.55*cv2.GaussianBlur((f >= 0).astype(np.float32), (0, 0), 5))[..., None]
    uv, z = cam(V); _, o, f = raster(uv, z, F, np.c_[U, M], W, H); m = f >= 0; o = o[m]; tc = [(1-o[:, 1])*TS-.5, o[:, 0]*tex.shape[1]-.5]; col = np.stack([ndi.map_coordinates(tex[..., k], tc, order=1, mode='nearest') for k in range(3)], 1); de = [ndi.map_coordinates(nm[..., k], tc, order=1, mode='nearest') for k in range(2)]; q = o[:, 2:]/(np.linalg.norm(o[:, 2:], axis=1, keepdims=True)+1e-9); cv = C.T @ A([0, -1., 0])
    if n == 'karakasa': q = np.where((q @ cv)[:, None] < 0, -q, q)
    lam = np.clip(q @ L, 0, 1); rim = np.clip(q @ nz(C.T @ A([.8, .75, .5])), 0, 1)**2; im[m] = col*((.34+.16*q[:, 2]+1.05*lam)*(1+de[0]*-.35+de[1]*.45))[:, None]+(rim*55)[:, None]*A([1.05, 1, .85])+(np.clip(q @ nz(L+cv), 0, 1)**30*(4 if n == 'kamaitachi' else 14))[:, None]; return np.clip(im, 0, 255).astype(np.uint8)


def info(n, c): a = load(n)[7]; T = a[c+'_T']; return len(T), a[c+'_info'], T[:, 1, :2]


if __name__ == '__main__':
    if '--reel' in sys.argv:
        J, lab, HW = [], [], 640
        for n in ('katashiro', 'gaki', 'karakasa', 'kamaitachi'):
            cl = [str(c) for c in load(n)[7]['clips']]; go = 0.; loc = {'walk': 3, 'run': 6, 'hop': 4, 'eat': 2}
            for c in cl:
                N_, (lp, v), rt = info(n, c); rep = loc.get(c, 1) if lp else 1
                for r in range(rep):
                    for i in range(N_): go += v/30; J.append((n, c, i, -50 if n != 'kamaitachi' else -58, HW, HW, go, (0, 0) if lp else tuple(rt[max(i-3, 0):i+4].mean(0)-rt[0]))); lab.append(f'{n} {c}')
                if not lp: J += [J[-1]]*(12 if c != 'die' else 24); lab += [lab[-1]]*(12 if c != 'die' else 24)
        with ProcessPoolExecutor(4) as e:
            ims = e.map(draw, J, chunksize=6); import imageio_ffmpeg; out = f'{ROOT}/art/preview/mobs_motion.mp4'
            q = subprocess.Popen([imageio_ffmpeg.get_ffmpeg_exe(), '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'bgr24', '-s', f'{HW}x{HW}', '-r', '30', '-i', '-', '-c:v', 'libx264', '-pix_fmt', 'yuv420p', '-crf', '21', '-movflags', '+faststart', out+'.part.mp4'], stdin=subprocess.PIPE)
            for im, l in zip(ims, lab): cv2.putText(im, l, (16, 34), 0, .9, (235, 235, 235), 2, cv2.LINE_AA); q.stdin.write(im.tobytes())
            q.stdin.close(); q.wait(); assert q.returncode == 0; os.replace(out+'.part.mp4', out); print(out, len(J), 'frames')
    else:
        n = sys.argv[1]; cl = [a for a in sys.argv[3:]] or [str(c) for c in load(n)[7]['clips']]; rows = []; S = 270
        with ProcessPoolExecutor(4) as e:
            for c in cl:
                N_, (lp, v), rt = info(n, c); idx = np.linspace(0, N_-1, 8).astype(int); r = np.hstack(list(e.map(draw, [(n, c, i, -50, S, S, 0, (0, 0) if lp else tuple(rt[i]-rt[0])) for i in idx]))); cv2.putText(r, c, (8, 24), 0, .8, (255, 255, 255), 2); rows.append(r)
        cv2.imwrite(f'{WK}/mobsheet_{n}.jpg', np.vstack(rows))
