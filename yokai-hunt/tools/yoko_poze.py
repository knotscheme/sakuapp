"""陽子に動きをつける：骨 → 指 → 髪・スカート・スカーフ → 肌と服。
python tools/yoko_poze.py nigiri                       指の握りを解く → art/base/yoko_grips.json
python tools/yoko_poze.py e 出力.jpg 動き:秒[:向き] …    一コマずつの絵
python tools/yoko_poze.py mp4 出力.mp4 動き 秒 [向き]     動画"""
import os, sys, json, pickle, subprocess, numpy as np, cv2
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import yoko_sk; yoko_sk.shiage()
import body_base as B, yoko_rig as R, yoko_view as VW
from yoko_nuno import Nuno
from yoko_kami import Kami
from anim import Rig
A = np.array; nz = VW.nz; WORK = os.environ['WORK']; ROOT = B.ROOT; GR = ROOT+'/art/base/yoko_grips.json'; FPS = 30


def katana_kata():
    """本物の無銘の刀と鞘（art/src/hero_blade.glb）。返り値：名前 → (点, 向き, 面, 色の升)。座標は 刃・横・切っ先 の順"""
    import struct
    b = open(ROOT+'/art/src/hero_blade.glb', 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; g = json.loads(b[20:20+n]); bn = b[28+n:]; o = {}
    def acc(i): a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]; c = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]; return np.frombuffer(bn, {5126: 'f4', 5123: 'u2', 5125: 'u4', 5121: 'u1'}[a['componentType']], a['count']*c, v.get('byteOffset', 0)+a.get('byteOffset', 0)).reshape(-1, c)
    for m in g['meshes']:
        w = 'Weapon' if 'Weapon' in m['name'] else 'Saya' if 'Saya' in m['name'] else None
        if w: p = m['primitives'][0]; t = lambda x: np.c_[x[:, 0], -x[:, 2], x[:, 1]].astype(float); V = t(acc(p['attributes']['POSITION']))*905/1.70; F = acc(p['indices']).reshape(-1, 3).astype(int); z = V[F][..., 2].mean(1); o[w] = V, t(acc(p['attributes']['NORMAL'])), F, np.where(z > 30, 0, np.where(z > 12, 1, 2)) if w == 'Weapon' else np.full(len(F), 3)
    return o


class Ningyo:
    def __init__(s):
        s.npz = f'{WORK}/yoko_{R.FUKU}.npz'; s.sc = VW.Scene(s.npz); k = np.load(WORK+('/yoko_rig.npz' if R.FUKU == 'final' else f'/yoko_{R.FUKU}_rig.npz')); s.W = k['W']; s.names = [str(n) for n in k['names']]; s.pt = np.load(s.npz)['part']; s.nm = A(s.sc.names)[s.pt]; s.rig = Rig('hero'); _, s.H = R.hand5(); s.sk = B.Skin(s.sc.V, None, s.H, None); s.G = json.load(open(GR if os.path.exists(GR) else ROOT+'/art/base/grips.json')); s.G['relax'] = B.RELAX
        s.kt = katana_kata(); R.FUKU != 'final' and s.sc.kigae(R.FUKU); s.nz_ = [np.flatnonzero(s.W[:, i] > 0) for i in range(len(s.names))]; s.reset()

    def reset(s): s.nu = Nuno(s.sc.V, s.nm); s.ka = Kami(s.npz); s.Jr = {**B.J}; s.rest = [s.nu.rest(n) if n[:4] in ('Suso', 'Suka') else s.ka.a[n] if n in s.ka.a else s.sk.rest(n) for n in s.names]

    def pose(s, q, dt=1/FPS, v=0., only=None):
        D, P = s.rig.solve(q); s.sk.extra(D, P, *B.hands_for(q, s.G)); J = s.Jr; f = nz(q['Rh'] @ A([0, -1., 0])*[1, 1, 0]); vel = f*v; s.nu.step(D, P, J, dt, vel)
        T = s.ka.step(dt, D['Chest'].T @ D['Neck'], D['Neck'].T @ D['Head'], P['Chest']-D['Chest'] @ J['Chest'], D['Chest'], vel/532.)
        for n in s.ka.hair: D[n], P[n] = T[n]
        s.D, s.P = D, P; return s.skin(only)

    def skin(s, only=None):
        """only: この点だけ動かす（検査を速くする）"""
        V, N = s.sc.V, s.sc.N; X, M = np.zeros_like(V), np.zeros_like(N)
        for i, n in enumerate(s.names):
            k = s.nz_[i] if only is None else s.nz_[i][only[s.nz_[i]]]
            if len(k): w = s.W[k, i, None]; X[k] += w*((V[k]-s.rest[i]) @ s.D[n].T+s.P[n]); M[k] += w*(N[k] @ s.D[n].T)
        return X, nz(M)

    def run(s, S, t0, t1, lp, v, only=None):
        """t0 秒から t1 秒まで。始める前に、揺れる物を落ち着かせる"""
        s.reset(); n = len(S); g = lambda i: S[i % n] if lp else S[min(max(i, 0), n-1)]; a, b = int(round(t0*FPS)), int(round(t1*FPS)); c = min(a, 25) if not lp else 40
        for _ in range(0 if lp else 25): s.pose(g(a-c), only=np.zeros(len(s.W), bool))
        for i in range(a-c, b+1):
            r = s.pose(g(i), v=v, only=only if i >= a else np.zeros(len(s.W), bool))
            if i >= a: yield i, g(i), r

    def draw(s, X, N, q, yaw, k=.62, w=420, h=640, cz=None, at=None, aa=2, blade=True):
        c = A([q['hip'][0], q['hip'][1], 0]) if at is None else A(at, float); X = X-c*[1, 1, 0]; sc = s.sc; old = sc.F, sc.fp, sc.ft, sc.uv
        if blade:      # 刀と鞘を、ゲームと同じ場所に
            r = s.rig; fr = dict(Weapon=(r.G, np.stack([r.f, np.cross(r.d, r.f), r.d], 1)), Saya=r.saya(q))
            for w_, (V_, N_, F_, i_) in s.kt.items():
                O, M_ = fr[w_]; n0 = len(X); X = np.vstack([X, V_ @ M_.T+O-c*[1, 1, 0]]); N = np.vstack([N, N_ @ M_.T]); sc.F = np.vstack([sc.F, F_+n0]); sc.fp = np.r_[sc.fp, np.full(len(F_), sc.fp[0])]; sc.ft = np.r_[sc.ft.astype('U8'), [f'kat{x}' for x in i_]]; sc.uv = np.vstack([sc.uv, np.full((len(V_), 2), .5)]).astype(sc.uv.dtype)
            for i, x in enumerate(((196, 192, 186), (52, 70, 84), (46, 40, 40), (30, 28, 34))): sc.im[f'kat{i}'] = np.full((8, 8, 4), (*x, 255), np.float32); sc.nm[f'kat{i}'] = np.full((8, 8, 3), (255, 128, 128), sc.nm['body'].dtype)
        for g, d in q.get('bachi', {}).values():      # 太鼓のばち：太さ3cm、長さ40cm。握りから先へ33cm
            e1 = nz(np.cross(d, [.3, .5, .81])); e2 = np.cross(d, e1); t = np.arange(12)*np.pi/6; ri = np.cos(t)[:, None]*e1+np.sin(t)[:, None]*e2; n0 = len(X); X = np.vstack([X, g+d*176+ri*8-c*[1, 1, 0], g-d*37+ri*8-c*[1, 1, 0]]); N = np.vstack([N, ri, ri]); i_ = np.arange(12); j_ = (i_+1) % 12; F_ = np.vstack([np.c_[i_, i_+12, j_], np.c_[j_, i_+12, j_+12], np.c_[i_, j_, i_*0], np.c_[j_+12, i_+12, i_*0+12]])
            sc.F = np.vstack([sc.F, F_+n0]); sc.fp = np.r_[sc.fp, np.full(len(F_), sc.fp[0])]; sc.ft = np.r_[sc.ft.astype('U8'), ['bachi']*len(F_)]; sc.uv = np.vstack([sc.uv, np.full((24, 2), .5)]).astype(sc.uv.dtype); sc.im['bachi'] = np.full((8, 8, 4), (104, 158, 196, 255), np.float32); sc.nm['bachi'] = np.full((8, 8, 3), (255, 128, 128), sc.nm['body'].dtype)
        im = sc.shot(yaw, k, w, h, 440 if cz is None else cz, V=X, N=N, aa=aa); sc.F, sc.fp, sc.ft, sc.uv = old; return im


def nigiri():
    H = R.hand5()[1]; BV, W = B.rig()[0], B.rig()[4]; c = B.J['HandL']; m = W[:, [B.N_(n+'L') for n in B.FING+['Hand']]].sum(1) > .5; V = np.where(m[:, None], c+(BV-c)*yoko_sk.TE, 1e4); W = W*m[:, None]; loc = lambda x: (x-B.CEN) @ B.M; hd = W[:, B.N_('HandL')] > .5; print('手のひらと柄のすき間', B.edist(loc(V[hd]), 7., 9.4).min().round(2))
    G = dict(relax=B.RELAX, flat=B.FLAT)
    for nm, a, b, want, th in (('main', 7., 9.4, dict(Index=(2, .9), Middle=(1, .1), Ring=(0, -.2), Pinky=(0, -.3)), ((12.5, -3, 13), 4)), ('sup', 7., 9.4, dict(Index=(2, .5), Middle=(1, 0), Ring=(0, -.2), Pinky=(0, -.3)), ((12.5, -3, 12), 4)), ('saya', 6.8, 10.4, dict(Index=(2, .5), Middle=(1, .2), Ring=(0, .1), Pinky=(0, .1)), ((4, -12, 28), 5))): print('──', nm); G[nm] = B.solve(V, W, H, a, b, want, th, B.SEED)
    json.dump(G, open(GR, 'w'))


def ken(s, S, lp, v, nm, step=1, e=None):
    """全コマで、脚の点がスカートの外へ出ていないか（近い布の点の、外向きの側にあるか）"""
    from scipy.spatial import cKDTree
    V = s.sc.V; lg = np.flatnonzero(np.isin(s.nm, ('leg_L', 'leg_R')) & (V[:, 2] > 215)); o = []; T = (len(S)-1)/FPS; n = s.nu.X.shape[0]; ia = np.arange(n*6)/6.; ja = np.arange(0, 3.001, .125); i0, fi = np.floor(ia).astype(int) % n, ia % 1; j0 = np.minimum(ja.astype(int), 2); fj = ja-j0
    G = A([A(q['grip'], float)+nz(A(q['dir'], float))*330 for q in S]); hi = int(np.linalg.norm(np.diff(G, axis=0), axis=1)[:int(1.6*FPS)].argmax()); im, bad = [None, None], -1; bt = 0
    for i, q, (X, N) in s.run(S, 0, T if not lp else min(T, 1.2), lp, v, np.isin(np.arange(len(V)), lg)):
        if i % step: continue
        K = np.concatenate([s.nu.p[:, None], s.nu.x], 1); Q = K[i0]*(1-fi)[:, None, None]+K[(i0+1) % n]*fi[:, None, None]; Q = Q[:, j0]*(1-fj)[None, :, None]+Q[:, np.minimum(j0+1, 3)]*fj[None, :, None]      # 布の大きな面を細かい点に
        nr = nz(np.cross(np.roll(Q, -1, 0)-np.roll(Q, 1, 0), np.gradient(Q, axis=1))); nr = nr*np.sign((nr*(Q-Q.mean(0, keepdims=True))).sum(2).mean()); d, j = cKDTree(Q.reshape(-1, 3)).query(X[lg]); t = ((X[lg]-Q.reshape(-1, 3)[j])*nr.reshape(-1, 3)[j]).sum(1); ok = (j % len(ja) > 0) & (j % len(ja) < len(ja)-1); t = np.where(ok, t, -9.); o.append((i, int((t > 3.).sum()), float(t.max())))
        if e is not None and i == hi: im[0] = s.draw(*s.skin(), q, 25, .4, 270, 400, 400)
        if e is not None and (o[-1][1], o[-1][2]) > (bad, bt) and (o[-1][1] > 0 or i == 0): bad, bt = o[-1][1:]; im[1] = s.draw(*s.skin(), q, 25, .4, 270, 400, 400); im[1][:3] = (60, 60, 200) if bad > 0 else 228
    if e is not None:
        for k, x in enumerate(im): cv2.putText(x, f'{nm} {(hi, int(A(o)[:, 1].argmax()))[k]/FPS:.2f}'+(f' {max(bad, 0)}' if k else ''), (4, 14), 0, .42, (60, 60, 60), 1, cv2.LINE_AA)
        e += im
    o = A(o); w = o[o[:, 1].argmax()]; print(f'{nm:10} コマ{len(o):4} 出たコマ {int((o[:, 1] > 0).sum()):4}  最も多い {int(w[1]):4}点（{w[0]/FPS:.2f}秒） 最も深い {o[:, 2].max():.1f}u', flush=True)


if __name__ == '__main__':
    if sys.argv[1] == 'nigiri': nigiri(); sys.exit()
    mo = pickle.load(open(os.environ.get('UGOKI', WORK+'/yoko_ugoki.pkl'), 'rb')); s = Ningyo(); out = sys.argv[2]; K, CZ = float(os.environ.get('KK', .62)), float(os.environ.get('CZ', 400))
    if sys.argv[1] == 'ken':
        for n in sys.argv[2:]: S, lp, v = mo[n]; ken(s, S, lp, v, n)
    elif sys.argv[1] == 'hyo':      # 一つの型につき、振りの最中と、一番脚が出たコマ（赤い線）を並べる：hyo 出力.jpg 名前の先頭…
        o = []; [ken(s, *mo[n], n, 1, o) for n in mo if n.startswith(tuple(sys.argv[3:]))]; o += [np.full_like(o[0], 228)]*(-len(o) % 10); cv2.imwrite(out, np.vstack([np.hstack(o[i:i+10]) for i in range(0, len(o), 10)]))
    elif sys.argv[1] == 'e':
        o = []
        for a in sys.argv[3:]:
            a = a.split(':'); S, lp, v = mo[a[0]]; t = float(a[1]); *_, (i, q, (X, N)) = s.run(S, t, t, lp, v); im = s.draw(X, N, q, float(a[2]) if len(a) > 2 else 20, K, cz=CZ); cv2.putText(im, ':'.join(a), (6, 18), 0, .5, (60, 60, 60), 1, cv2.LINE_AA); o.append(im)
        c = int(os.environ.get('COLS', 4)); o += [np.full_like(o[0], 228)]*(-len(o) % c); cv2.imwrite(out, np.vstack([np.hstack(o[i:i+c]) for i in range(0, len(o), c)]))
    else:
        S, lp, v = mo[sys.argv[3]]; T = float(sys.argv[4]); yw = float(sys.argv[5]) if len(sys.argv) > 5 else 25; pr = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'bgr24', '-s', '420x640', '-r', '30', '-i', '-', '-c:v', 'libx264', '-crf', '19', '-pix_fmt', 'yuv420p', out], stdin=subprocess.PIPE)
        for i, q, (X, N) in s.run(S, 0, T, lp, v): pr.stdin.write(s.draw(X, N, q, yw, K, cz=CZ).tobytes())
        pr.stdin.close(); pr.wait()
