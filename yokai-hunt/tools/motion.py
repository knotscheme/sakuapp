"""動きの中身。全身は実測（mocap.py）、歩きと走りは歩行研究の関節角度、刀は体の回転に乗せて走らせ、
顔布・髪・よろめきは揺れの計算で付ける。座標は px（前=-y, 上=z, 本人の左=+x）、30コマ/秒。"""
from anim import *
import mocap as M
from mocap import I, Ro, gs
from scipy.interpolate import PchipInterpolator
FPS = 30; X, Y, Z = np.eye(3)
VEC = ('hip', 'fL', 'fR', 'kL', 'kR', 'uL', 'aL', 'uR', 'aR', 'grip', 'dir'); ROT = ('Rh', 'Rs', 'Rc', 'Rn', 'Rk', 'FL', 'FR'); NUM = (*REST, 'curl', 'curl2')
rv = lambda m: Ro.from_matrix(m).as_rotvec()
mr = lambda v: Ro.from_rotvec(v).as_matrix()
mix = lambda a, b, t: a @ mr(rv(a.T @ b)*t)


def track(keys, ts):
    """[(秒, 値)...] を滑らかにつなぐ"""
    keys = keys if len(keys) > 1 else [keys[0], (keys[0][0]+1,)+tuple(keys[0][1:])]; T = [k[0] for k in keys]; V = np.array([np.atleast_1d(np.array(k[1], float)) for k in keys]); return PchipInterpolator(T, V, axis=0)(np.clip(ts, T[0], T[-1]))


class Body:
    def __init__(s, who):
        s.R = Rig(who); s.who = who; j = s.R.j; s.k = sum(s.R.len['ThighL'])/.825; s.mid = (j['ThighL']+j['ThighR'])/2-j['Hips']; s.ank = j['FootL'][2]
        s.sho = (j['UpperArmL']+j['UpperArmR'])/2-j['Chest']; s.main = 'R' if who == 'hero' else 'L'

    def take(s, f, a, b, warp=None, sec=None, lean=0, **kw):
        """実測の切り出し → 姿勢の列。warp: [(再生秒, 元のコマ)] で速さに緩急を付ける"""
        P, D = M.clip(f, a, b, **kw); n = len(P); warp = warp or [(0, a), (sec or (b-a)/FPS, b)]; ts = np.arange(int(round(warp[-1][0]*FPS))+1)/FPS
        u = np.clip(track([(t, q-a) for t, q in warp], ts)[:, 0], 0, n-1); out = []
        for t in u:
            i = min(int(t), n-2); r = t-i; p = P[i]*(1-r)+P[i+1]*r; d = lambda b: mix(D[i, I[b]], D[i+1, I[b]], r); q = {}
            q['Rh'], q['Rs'], q['Rc'], q['Rn'], q['Rk'] = d('Hips'), d('Spine1'), d('Spine2'), d('Neck'), d('Head')
            if lean: L = M.rz(M.yaw_of(q['Rc'] @ -Y)) @ eul((lean, 0, 0)) @ M.rz(-M.yaw_of(q['Rc'] @ -Y)); q['Rs'] = mix(np.eye(3), L, .5) @ q['Rs']; q['Rc'] = L @ q['Rc']; q['Rn'] = mix(np.eye(3), L, .6) @ q['Rn']
            m = (p[I['LeftUpLeg']]+p[I['RightUpLeg']])/2; g = lambda v: np.array([v[0]*s.k, v[1]*s.k, s.ank+(v[2]-.05)*s.k]); q['hip'] = g(m)-q['Rh'] @ s.mid
            for sd, N in (('L', 'Left'), ('R', 'Right')):
                H, K, F = p[I[N+'UpLeg']], p[I[N+'Leg']], p[I[N+'Foot']]; q['f'+sd] = g(F); q['F'+sd] = d(N+'Foot'); v = K-(H+F)/2; ax = nz(F-H); v = v-ax*(v@ax); q['k'+sd] = nz(v)+.25*(q['Rh'] @ -Y)
                q['u'+sd] = nz(p[I[N+'ForeArm']]-p[I[N+'Arm']])+.12*(q['Rc'] @ X)*(1 if sd == 'L' else -1); q['a'+sd] = nz(p[I[N+'Hand']]-p[I[N+'ForeArm']])
            q.update(REST, curl=78. if s.who == 'hero' else 70., curl2=30.); out.append(q)
        return out

    def chest(s, q):
        """肩の中心と、胸の向きの座標"""
        j = s.R.j; p = q['hip']+q['Rh'] @ (j['Spine']-j['Hips']); p = p+q['Rs'] @ (j['Chest']-j['Spine']); return p+q['Rc'] @ s.sho

    def arm(s, S, keys, follow=.8):
        """武器の軌道。胸の向きに follow だけ乗せる。値: (握りの位置, 向き, 添え手)"""
        ts = np.arange(len(S))/FPS; g = track([(k[0], k[1]) for k in keys], ts); d = track([(k[0], nz(np.array(k[2], float))) for k in keys], ts); w = track([(k[0], k[3]) for k in keys], ts)[:, 0]
        for q, a, b, c in zip(S, g, d, w): F = M.rz(M.yaw_of(q['Rc'] @ -Y)*follow); q['grip'] = s.chest(q)+F @ a; q['dir'] = nz(F @ b); q['two'] = float(np.clip(c, 0, 1))
        return S


def shift(S, v):
    for q in S:
        for k in ('hip', 'fL', 'fR', 'grip'):
            if k in q: q[k] = q[k]+v
    return S


def stitch(prev, S, sec=.16):
    """前の動きの終わりから、ずれを減衰させながらつなぐ。足は滑らせず、持ち上げて運ぶ"""
    e = prev[-1]; S = shift([dict(q) for q in S], (e['hip']-S[0]['hip'])*[1, 1, 0]); f = S[0]; dv = {k: e[k]-f[k] for k in VEC}; dr = {k: rv(e[k] @ f[k].T) for k in ROT}; dn = {k: e[k]-f[k] for k in NUM}; m = max(2, int(sec*FPS))
    for i, q in enumerate(S[:m*2]):
        u = min(1, i/(m*1.6)); w = 1-u*u*u*(u*(6*u-15)+10)
        for k in VEC: q[k] = q[k]+dv[k]*w
        for k in ROT: q[k] = mr(dr[k]*w) @ q[k]
        for k in NUM: q[k] = q[k]+dn[k]*w
        for k in 'LR': c = np.linalg.norm(dv['f'+k][:2]); q['f'+k] = q['f'+k]+Z*min(34, c*.4+np.linalg.norm(dr['F'+k])*26)*4*w*(1-w)
    return S


def turn(S, deg):
    R = M.rz(np.radians(deg)); o = S[0]['hip']*[1, 1, 0]
    for q in S:
        for k in ('hip', 'fL', 'fR', 'grip'): q[k] = R @ (q[k]-o)+o
        for k in ('kL', 'kR', 'uL', 'aL', 'uR', 'aR', 'dir'): q[k] = R @ q[k]
        for k in ROT: q[k] = R @ q[k]
    return S


def bend(S, keys, delay=.05):
    """上体への重ね掛け：(秒, (前傾, 横, ひねり))。腰→背→胸→頭の順に遅れて伝わる"""
    ts = np.arange(len(S))/FPS; tr = {k: track(keys, ts-d) for k, d in (('Rs', 0), ('Rc', delay), ('Rn', delay*1.6), ('Rk', delay*2.2))}
    for i, q in enumerate(S):
        F = M.rz(M.yaw_of(q['Rh'] @ -Y))
        for k, w in (('Rs', .45), ('Rc', 1.), ('Rn', .8), ('Rk', .55)): q[k] = F @ eul(tr[k][i]*w) @ F.T @ q[k]
    return S


def sway(B, sec, amp=1., breath=1., seed=0):
    """実測の立ち姿の揺れ（135_01 の構え 110コマ）を、つなぎ目なしの輪にする"""
    P, D = M.clip('135_01', 0, 112, 60); n = int(sec*FPS); L = min(n, 84); src = np.linspace(0, 84, n, endpoint=False); f = 26; out = []
    a = np.concatenate([P[:, 0]*B.k, *[np.array([rv(D[i, I[b]] @ D[56, I[b]].T) for i in range(113)]) for b in ('Hips', 'Spine2', 'Head')]], 1); a = gs(a, 2, axis=0); a -= gs(a, 24, axis=0); a[:, :3] *= 5./(a[:, :3].std()+1e-6); a[:, 3:] *= .017/(a[:, 3:].std()+1e-6)
    for i, u in enumerate(src):
        g = lambda t: np.array([np.interp(t, range(113), a[:, c]) for c in range(a.shape[1])]); w = np.clip(1-u/f, 0, 1); w = w*w*(3-2*w); v = g(u)*(1-w)+g(u+84)*w; out.append(v*amp)
    b = np.sin(2*np.pi*np.arange(n)/n*max(1, round(sec/3.4))); return np.array(out), b*breath


def hold(B, q, sec, amp=1.6, breath=1.):
    """止まった姿勢に、揺れと呼吸を与える。足は地面に付けたまま"""
    v, b = sway(B, sec, amp); out = []
    for i in range(len(v)):
        c = {k: (x.copy() if hasattr(x, 'copy') else x) for k, x in q.items()}; c['hip'] = c['hip']+v[i, :3]+Z*b[i]*2*breath
        c['Rh'] = mr(v[i, 3:6]) @ c['Rh']; br = M.rz(M.yaw_of(c['Rc'] @ -Y)); br = br @ eul((-2.2*b[i]*breath, 0, 0)) @ br.T; c['Rs'] = mr(v[i, 6:9]*.5) @ c['Rs']; c['Rc'] = br @ mr(v[i, 6:9]) @ c['Rc']; c['Rn'] = mr(v[i, 6:9]) @ c['Rn']; c['Rk'] = mr(v[i, 9:12]) @ c['Rk']
        if 'grip' in c: c['grip'] = c['grip']+v[i, :3]+Z*b[i-3]*5*breath; c['dir'] = nz(c['dir']+np.array([v[i, 7]*.4, 0, b[i-5]*.02]))
        for k in 'LR': c['u'+k] = c['u'+k]+(c['Rc'] @ X)*(1 if k == 'L' else -1)*.02*b[i-2]
        out.append(c)
    return out


# 歩行と走行の関節角度（1周期を10%刻み、踵が着く時=0。度）
GAIT = {'walk': dict(hip=(22, 18, 9, -1, -11, -17, -9, 8, 21, 27, 24), knee=(5, 16, 14, 7, 6, 14, 38, 60, 54, 20, 4), ank=(0, -6, 3, 7, 10, 3, -17, -7, 0, 1, 0), st=.62, lift=0),
        'brisk': dict(hip=(29, 24, 12, -2, -15, -23, -14, 9, 28, 35, 31), knee=(6, 21, 18, 8, 6, 17, 46, 70, 62, 25, 5), ank=(3, -5, 3, 8, 11, 0, -20, -8, 1, 4, 3), st=.55, lift=0),      # 早歩き。歩幅を広げ、すぐ次の足を出す
        'run': dict(hip=(30, 25, 10, -8, -22, -20, -2, 24, 44, 43, 33), knee=(17, 38, 41, 28, 20, 48, 84, 101, 82, 38, 17), ank=(3, 14, 21, 8, -18, -20, -10, 0, 4, 5, 3), st=.37, lift=1),
        'sprint': dict(hip=(38, 30, 10, -14, -31, -30, -6, 32, 62, 63, 49), knee=(20, 40, 41, 26, 20, 58, 104, 120, 98, 52, 24), ank=(4, 16, 23, 6, -24, -24, -12, 0, 6, 7, 4), st=.32, lift=1)}      # 大股で、膝を高く上げて駆ける


def gait(B, kind, sec, amp=1., lean=3, yaw=6, drop=4, lat=9, width=30, arms=(20, 18, 30), crouch=0, chest=1.2, out=(.20, .20)):
    G = GAIT[kind]; n = int(round(sec*FPS)); N = 240; g = np.linspace(0, 1, 11); j = B.R.j; Lt, Ls = B.R.len['ThighL']; fr = lambda k: PchipInterpolator(np.r_[g-1, g[1:], g[1:]+1], np.r_[G[k], G[k][1:], G[k][1:]]); c = {k: fr(k) for k in ('hip', 'knee', 'ank')}
    ph = np.arange(N)/N; legs = {}
    for k, o in (('L', 0), ('R', .5)):
        q = (ph+o) % 1; th = np.radians(c['hip'](q)*amp+crouch*.5); kn = np.radians(c['knee'](q)*(.6+.4*amp)+crouch); an = np.radians(c['ank'](q)+crouch*.5); sh = th-kn; ft = sh+an
        y = -(Lt*np.sin(th)+Ls*np.sin(sh)); z = -(Lt*np.cos(th)+Ls*np.cos(sh)); f = lambda py, pz: (y+py*np.cos(ft)+pz*np.sin(ft), z+pz*np.cos(ft)-py*np.sin(ft))      # 足裏の点
        legs[k] = dict(y=y, z=z, ft=ft, pts=[f(26., -B.ank+6), f(-30., -B.ank+6), f(-84. if B.who == 'hero' else -88., -B.ank+6)])
    zs = np.stack([p[1] for k in 'LR' for p in legs[k]['pts']]); ys = np.stack([p[0] for k in 'LR' for p in legs[k]['pts']]); low = zs.argmin(0); h = -zs.min(0); vy = np.array([(np.roll(ys[l], -1)[i]-np.roll(ys[l], 1)[i])/2*N/sec for i, l in enumerate(low)])
    if G['lift']:      # 宙に浮く間は放物線
        st = np.zeros(N, bool)
        for o in (0, .5): st |= ((ph+o) % 1) < G['st']
        T = (.5-G['st'])*sec; h2 = h.copy();
        for o in (0, .5):
            i0 = int((1-o+G['st'])*N) % N; m = int((.5-G['st'])*N); a, b = h[i0-1], h[(i0+m) % N]
            for i in range(m): u = i/m; h2[(i0+i) % N] = a*(1-u)+b*u+980/8*T*T*4*u*(1-u)*B.R.len['ThighL'][0]/40
        h = h2; vy = np.where(st, vy, np.nan); vy = np.where(np.isnan(vy), np.nanmean(vy), vy)
    h = gs(h, N*.022, mode='wrap'); v = gs(vy, N*.03, mode='wrap'); sp = v.mean(); dy = -np.cumsum(v-sp)*sec/N; dy -= dy.mean(); wide = dict(L=out[0], R=out[1]); out = []
    for i in range(n):
        u = i/n; t = int(round(u*N)) % N; w = 2*np.pi*u; q = {}; s1, c1 = np.sin(w), np.cos(w)
        # 左足の着地が u=0。骨盤は前に出る足の側が前へ、浮く足の側が下がる
        hl = np.array([np.sin(w+.25)*lat, dy[t], h[t]]); Rh = eul((lean*.5, 0, 0)) @ eul((0, drop*np.sin(w+.15)*1., -yaw*c1)); q['Rh'] = Rh; q['hip'] = hl-Rh @ B.mid
        cy = yaw*chest*np.cos(w-.25); q['Rs'] = eul((lean*.8, -drop*.3*np.sin(w), cy*.3)); q['Rc'] = eul((lean+1.6*np.cos(2*w-.6), -drop*.55*np.sin(w-.1), cy)); q['Rn'] = eul((lean*.6, 0, cy*.45)); q['Rk'] = eul((lean*.25-1.2*np.cos(2*w-1.), -drop*.2*np.sin(w-.3), cy*.12))
        for k, sg in (('L', 1), ('R', -1)):
            l = legs[k]; q['f'+k] = np.array([sg*width, l['y'][t]+hl[1], max(l['z'][t]+hl[2], 0)]); q['F'+k] = eul((-np.degrees(l['ft'][t]), 0, sg*4)); q['k'+k] = np.array([sg*.10, -1, .1])
            sw = -sg*np.cos(w-.12)      # 腕は反対の足と一緒に前へ
            f, e0, e1 = arms; th = np.radians(-4+f*sw); el = np.radians(e0+e1*(.5+.5*sw)); wd = wide[k]+(.10 if kind in ('run', 'sprint') else .04)*max(0, -sw); q['u'+k] = np.array([sg*wd, -np.sin(th), -np.cos(th)]); q['a'+k] = np.array([sg*(wd*.5-(.42 if kind in ('run', 'sprint') else .16)*max(0, sw)), -np.sin(th+el), -np.cos(th+el)])
        q.update(REST, curl=78. if B.who == 'hero' else 70., curl2=34. if kind == 'walk' else 58.); out.append(q)
    return out, float(sp)


def carry(B, S, off, d, swing=.5, pend=.05):
    """武器を片手で提げる。手は腕の振りに従い、重い先端は遅れて揺れる"""
    k = B.main; l = B.R.len['UpperArm'+k]; j = B.R.j; n = len(S); g = []
    for q in S: sh = B.chest(q)+q['Rc'] @ (j['UpperArm'+k]-j['Chest']-B.sho); g.append(sh+nz(q['u'+k])*l[0]+nz(q['a'+k])*l[1]+q['Rc'] @ A(off, float))
    g = np.array(g); m = g.mean(0); g = m+(g-m)*swing; a = np.roll(g, 3, axis=0)-m
    for i, q in enumerate(S): q['grip'] = g[i]; q['dir'] = nz(A(d, float)+a[i]*[pend*.3, pend, pend*.6]*.12)
    return S


def drag(B, S, off=(26, 92, -.90), yaw=9, v=0., loop=False, swing=.45):
    """重い武器を片手で引きずる。腕は後ろへ伸び切り、先端は手に引かれて地面を付いてくる"""
    k = B.main; r = B.R; j = r.j; l = sum(r.len['UpperArm'+k]); sg = 1 if k == 'L' else -1; n = len(S); g = []
    for q in S: F = M.rz(M.yaw_of(q['Rc'] @ -Y)); g.append(B.chest(q)+q['Rc'] @ (j['UpperArm'+k]-j['Chest']-B.sho)+F @ A([sg*off[0], off[1], off[2]*l]))
    g = np.array(g); g = g.mean(0)+(g-g.mean(0))*swing; T = None; hist = []; rt = M.rz(np.radians(-sg*yaw))
    for i in range(n*(6 if loop else 1)):
        h = g[i % n]-Y*v*i/FPS; L = np.sqrt(r.wlen**2-(g[i % n][2]-r.wr)**2); h2 = h*[1, 1, 0]; T = h2+(nz(T-h2) if T is not None else Y)*L; hist.append(nz(T-h2))
    for i, q in enumerate(S): q['grip'] = g[i]; q['dir'] = rt @ hist[len(hist)-n+i]; q['drag'] = 1.; q['bump'] = 0. if not v else 9*max(0, np.sin(2*np.pi*3*i/n))*max(0, np.sin(2*np.pi*(5*i/n+.2))); r.ground(q)
    return S


def rest_on(B, S, q0):
    """立ち止まっている間、先端は置いた場所から動かない"""
    T = (q0['grip']+nz(q0['dir'])*B.R.wlen)*[1, 1, 0]
    for q in S: q['dir'] = nz((T-q['grip'])*[1, 1, 0]); q['drag'] = 1.; q['plant'] = 1.; B.R.ground(q)
    return S


def weigh(S, keys):
    """地面に預ける割合：(秒, 0〜1)"""
    for q, w in zip(S, track(keys, np.arange(len(S))/FPS)[:, 0]): q['drag'] = float(np.clip(w, 0, 1))
    return S


SHEATHED = dict(REST, pin=1., hold=0., lw=1.)


def sheathed(B, S, lw=1.):
    """刀は腰の鞘。左手を鯉口に添え、右手は空ける"""
    for q in S: q.update(SHEATHED, lw=lw); q['grip'], q['dir'], _ = B.R.sword(q); q['curl2'] = 34.
    return S


def blade(B, S, **tr):
    """刀の出し入れ。tr: two pin u rdy hold lw の (秒, 値) の並び。鞘から出た後は、もとの軌道へなめらかに移る"""
    ts = np.arange(len(S))/FPS; v = {k: track(a, ts)[:, 0] for k, a in tr.items()}
    for i, q in enumerate(S):
        q.update({k: float(np.clip(a[i], 0, 1)) for k, a in v.items()}); w = q['pin']
        if w > 0: g, d, _ = B.R.sword(dict(q, rdy=1.) if w < 1 else q); q['grip'] = mixv(q['grip'], g, w); q['dir'] = nz(mixv(nz(q['dir']), d, w))
    return S


def yaw(S, keys, hip=.7):
    """腰から胸を左右に切る（+ が左）"""
    ts = np.arange(len(S))/FPS
    for q, a in zip(S, track(keys, ts)[:, 0]):
        for k, w in (('Rh', hip), ('Rs', .85), ('Rc', 1.), ('Rn', .5), ('Rk', .1)): q[k] = M.rz(np.radians(a*w)) @ q[k]
    return S


def simulate(B, S, loop=False, wind=(0, 0, 0)):
    """顔布と髪。頭の動きに引かれる振り子として揺らす"""
    if B.who != 'hero': return S
    r = B.R; j = r.j; seq = S*3 if loop else [S[0]]*30+S; L = dict(Cloth=(j['Cloth2']-j['Cloth']), Cloth2=A(r.B['Cloth2'][2])-j['Cloth2'], Hair=A(r.B['Hair'][2])-j['Hair']); heads = []
    for q in seq: D, P = r.solve(q); heads.append((D['Head'], P['Head']))
    res = [dict() for _ in seq]; g = A([0, 0, -9.8*532/2.2]); drag = dict(Cloth=11., Cloth2=9., Hair=5.5); sub = 8; dt = 1/FPS/sub; x = {}; v = {}; tip = {}
    for t, (R, p) in enumerate(heads):
        R0, p0 = heads[max(0, t-1)]
        for s_ in range(sub):
            u = (s_+1)/sub; Rh = mix(R0, R, u); ph = p0*(1-u)+p*u; top = None; sp = np.linalg.norm(p-p0)*FPS*2.2/532; ph_ = 2*np.pi*(t+u)/len(S); m1, m2 = [max(1, round(f*len(S)/FPS)) for f in (3.3, 5.1)]; fl = .07+.93*min(1, sp/4.5)      # 速く動くほど、布が細かくはためく
            for n in ('Cloth', 'Cloth2', 'Hair'):
                an = ph+Rh @ (j[n]-j['Head']) if n != 'Cloth2' else x['Cloth']; l = np.linalg.norm(L[n])
                if n not in x: x[n] = an+Rh @ L[n]; v[n] = np.zeros(3)
                v[n] = (v[n]+(g+A(wind, float)+(Rh @ A([np.sin(ph_*m1+(n == 'Cloth2')*1.4), -.55-.75*np.sin(ph_*m2+(n == 'Cloth2')*1.9), 0.])*fl*(1500 if n == 'Cloth' else 2600) if n != 'Hair' else 0))*dt)*np.exp(-drag[n]*dt); y = x[n]+v[n]*dt; y = an+nz(y-an)*l; q = Rh.T @ (y-an); d0 = nz(L[n])
                if n == 'Hair': q[1] = max(q[1], 8.); lim = 1.15
                else: q[1] = min(q[1], 0. if n == 'Cloth' else 3.); lim = .24 if n == 'Cloth' else .42      # 顔にはめり込まない。めくれ上がって顔が見えることもない
                q[0] *= .55 if n == 'Hair' else .8; q = nz(q); a = np.arccos(np.clip(q@d0, -1, 1))
                if a > lim: q = nz(d0*np.sin(a-lim)+q*np.sin(lim))
                y2 = an+Rh @ (q*l); v[n] = (y2-x[n])/dt if t+s_ else v[n]; x[n] = y2
        for n in ('Cloth', 'Cloth2', 'Hair'):
            an = p+R @ (j[n]-j['Head']) if n != 'Cloth2' else x['Cloth']; a, b = nz(R @ L[n]), nz(x[n]-an); c = np.cross(a, b); si = np.linalg.norm(c); res[t][n] = (mr(c/si*np.arctan2(si, a@b)) if si > 1e-5 else np.eye(3)) @ R
    k = len(S) if loop else 30
    for i, q in enumerate(S): q.update(res[k+i])
    return S


def drape(B, S, loop=False, v=0.):
    """袴の布と鞘尻。ばねで脚と腰につながれた重りとして、動きに遅れて揺れ、行き過ぎて戻る"""
    if B.who != 'hero': return S
    from skeleton import HK
    r = B.R; j = r.j; seq = S*3 if loop else [S[0]]*20+S; T = []; sub = 6; dt = 1/FPS/sub; res = []; fr = [[r.solve(dict(q, hk={}, sw=np.zeros(3))), r.saya(dict(q, sw=np.zeros(3)))] for q in seq]; x = {}; w = {}
    def mass(n, a, o, k, c, air):
        """a: つなぎ目の前と今の位置, o: 落ち着く先のずれ"""
        if n not in x: x[n] = a[1]+o; w[n] = np.zeros(3)
        va = (a[1]-a[0])*FPS
        for i in range(sub): t = a[0]+(a[1]-a[0])*(i+1)/sub+o; w[n] = w[n]+((t-x[n])*k-c*(w[n]-va*.6)+A([0, v*air, 0]))*dt; x[n] = x[n]+w[n]*dt
        return x[n]-a[1]
    for i, ((D, P), (O, F)) in enumerate(fr):
        (D0, P0), (O0, F0) = fr[max(0, i-1)]; hk = {}
        for n in r.hk:
            th = r.par[n]; R = D[th]; at = [Pp[th]+Dd[th] @ (j[n]-j[th]) for Dd, Pp in ((D0, P0), (D, P))]; t = R @ nz(j['Shin'+n[-1]]-j[th]); o = R @ nz(A([HK[n[2]][0]*(1 if n[-1] == 'L' else -1), HK[n[2]][1], 0.])); s_ = np.cross(t, o); g = -Z-t*(-Z@t); sg = 30*g; sg = sg-o*min(0, sg@o+7) if sg@o < -7 else sg
            e = mass(n, at, sg, 210., 9., 5.); e = np.clip(e@o, -9, 28)*o+np.clip(e@s_, -17, 17)*s_+np.clip(e@t, -13, 13)*t; hk[n] = e; x[n] = at[1]+e
        e = mass('saya', [O0+F0[:, 2]*380, O+F[:, 2]*380], np.zeros(3), 340., 9., 0.); m = np.linalg.norm(e); e = e*min(1, 55/(m+1e-6)); x['saya'] = O+F[:, 2]*380+e; res.append(dict(hk=hk, sw=e/380))
    k = len(S) if loop else 20
    for i, q in enumerate(S): q.update(res[k+i])
    return S


def stride(S, f, keys):
    """歩幅を f 倍にし、腰を (秒, (前へ, 下へ)) だけ送る。踏み込みを深くする"""
    o = S[0]['hip']*[1, 1, 0]; ts = np.arange(len(S))/FPS; t = track(keys, ts); F = M.rz(M.yaw_of(S[len(S)//2]['Rh'] @ -Y)) @ -Y
    for q, a in zip(S, t):
        for k in ('hip', 'fL', 'fR'): q[k] = o+(q[k]-o)*[f, f, 1]
        q['hip'] = q['hip']+F*a[0]-Z*a[1]
    return S


def finish(B, S, g0, sec=.55, blend=.42):
    """残心のあと、足を寄せて構えへ戻る"""
    return S[:-1]+stitch(S, hold(B, g0, sec, 1.2), blend)


CANCEL = dict(slash1=.60, slash2=.58)      # この秒を過ぎたら、次の太刀へつなげる


def react(B, q, sec, push=58, down=34, rot=(-28, 7, 20), step=70):
    """攻撃を受けた反動。腰が押され、胸と頭が遅れて振られ、後ろ足を引いて踏みとどまる"""
    n = int(sec*FPS); S = [dict(q) for _ in range(n)]; f = lambda t, w, c, d=0: np.exp(-c*max(0, t-d))*np.sin(w*max(0, t-d)); bk = max('LR', key=lambda k: q['f'+k][1]); F = M.rz(M.yaw_of(q['Rh'] @ -Y)); x0 = nz(-F @ Y*-1)
    for i, c in enumerate(S):
        t = i/FPS; e = 1-np.exp(-9*t); k = np.clip((t-.10)/.20, 0, 1); k = k*k*(3-2*k); c['hip'] = q['hip']+x0*push*e+x0*step*.35*k-Z*down*(1.5*f(t, 7, 4.5, .06)+.35*k); c['f'+bk] = q['f'+bk]+x0*step*k+Z*26*np.sin(np.pi*np.clip((t-.10)/.20, 0, 1))
        for n_, a, d in (('Rh', .35, 0), ('Rs', .7, .02), ('Rc', 1.1, .04), ('Rn', 1.2, .07), ('Rk', 1.4, .09)): c[n_] = F @ eul(A(rot)*a*(1.55*f(t, 10, 5.2, d))) @ F.T @ q[n_]
        c['grip'] = B.chest(c)+mr(rv(c['Rc'] @ q['Rc'].T)*.8) @ (q['grip']-B.chest(q))+Z*30*f(t, 9, 5, .05); c['dir'] = nz(mr(rv(c['Rc'] @ q['Rc'].T)*1.5) @ q['dir']+Z*.25*f(t, 9, 5, .07))
        for k2, sg in (('L', 1), ('R', -1)): c['u'+k2] = nz(q['u'+k2])+F @ A([sg*.5, -.35, .25])*f(t, 8, 4, .05); c['a'+k2] = nz(q['a'+k2])+F @ A([sg*.5, -.3, .5])*f(t, 8, 4, .08)
    return S


def dash(B, S):
    """刀を差した者の駆け方。左手で鞘を押さえ、上体を低く倒し、右手は後ろへ流す。腕は振り回さず、歩みに合わせて揺れるだけ"""
    n = len(S)
    for i, q in enumerate(S):
        w = 2*np.pi*i/n; s = np.sin(w-.5); q['uR'] = nz(A([-.40-.05*s, .80+.16*s, -.52+.10*s])); q['aR'] = nz(A([-.22, .86+.10*s, -.36-.22*s]))
        q['Rk'] = eul((-16, 0, 0)) @ q['Rk']
    sheathed(B, S)
    for q in S: q['curl2'] = 66.
    return S


# 跳ぶ動きの区切り（秒）。.10 まで沈んで蹴る → .66 まで宙（画面の側が、上がる速さに合わせて進める）→ 着いて受ける。Climb.luau の T0, T1 と同じ
JT0, JT1 = .10, .66


def leap(B, i0, sec=1.10):
    """その場で跳ぶ。腰を落とし、両足で真上へ蹴り、宙で膝を軽くたたみ、両足をそろえて着いて、膝で受ける"""
    ts = np.arange(int(sec*FPS)+1)/FPS; T = lambda *k: track(list(k), ts); o = (0, 0, 0)
    hip = T((0, o), (.10, (0, 16, -104)), (.18, (0, -8, 10)), (.34, (0, -6, 4)), (.54, (0, 0, 0)), (.66, (0, 4, -26)), (.77, (0, 20, -118)), (.90, (0, 8, -52)), (sec, o))
    fL = T((0, o), (.10, (4, -4, 0)), (.18, (4, 4, 34)), (.34, (12, -46, 150)), (.52, (10, -34, 44)), (.66, (8, -22, 2)), (.86, (6, -18, 0)), (sec, o)); fR = T((0, o), (.10, (-4, 4, 0)), (.18, (-4, 16, 40)), (.34, (-10, 14, 112)), (.52, (-10, 18, 30)), (.66, (-8, 12, 0)), (.86, (-6, 8, 0)), (sec, o))
    pL = T((0, 0), (.10, 0), (.18, 44), (.34, 26), (.54, 22), (.66, 2), (sec, 0)); pR = T((0, 0), (.10, 0), (.18, 48), (.34, 40), (.54, 26), (.66, 4), (sec, 0))
    ln = T((0, 0), (.10, 24), (.20, 2), (.36, 11), (.54, 7), (.66, 12), (.77, 27), (.92, 11), (sec, 0)); hd = T((0, 0), (.10, -14), (.20, -8), (.54, 7), (.77, -15), (sec, 0)); u0, a0 = nz(i0['uR']), nz(i0['aR'])
    u = T((0, u0), (.10, (-.26, .58, -.78)), (.20, (-.40, -.28, -.87)), (.36, (-.58, -.16, -.76)), (.54, (-.70, .06, -.66)), (.66, (-.60, .16, -.76)), (.78, (-.40, .30, -.86)), (sec, u0)); a = T((0, a0), (.10, (-.10, .34, -.93)), (.20, (-.18, -.80, -.56)), (.36, (-.46, -.70, -.40)), (.54, (-.58, -.40, -.60)), (.66, (-.38, -.34, -.86)), (.78, (-.18, -.20, -.95)), (sec, a0)); S = []
    for i in range(len(ts)):
        q = {k: (v.copy() if hasattr(v, 'copy') else v) for k, v in i0.items()}; q['hip'] = q['hip']+hip[i]; q['fL'] = q['fL']+fL[i]; q['fR'] = q['fR']+fR[i]; l = ln[i, 0]
        q['FL'] = eul((pL[i, 0], 0, 0)) @ q['FL']; q['FR'] = eul((pR[i, 0], 0, 0)) @ q['FR']; q['Rh'] = eul((l*.6, 0, 0)) @ q['Rh']; q['Rs'] = eul((l*.8, 0, 0)) @ q['Rs']; q['Rc'] = eul((l, 0, 0)) @ q['Rc']; q['Rn'] = eul((l*.4, 0, 0)) @ q['Rn']; q['Rk'] = eul((l*.2+hd[i, 0], 0, 0)) @ q['Rk']; q['uR'], q['aR'] = nz(u[i]), nz(a[i]); S.append(q)
    return sheathed(B, S)


def bound(B, R_, k):
    """駆けながら跳ぶ。走りの、宙に浮く一瞬を引き伸ばした姿。k の足で蹴り、反対の足で着く。終わりは走りの着地のコマと同じなので、そのまま駆け続けられる"""
    n = len(R_); sg = 1 if k == 'R' else -1; h = 'L' if k == 'R' else 'R'; m = int(.76*FPS); S = []; end = n if k == 'R' else n//2
    for i in range(m+1):
        t = i/FPS; u = np.clip((t-JT0)/(JT1-JT0), 0, 1); f = end-n*(.27-.09*np.clip(t/JT0, 0, 1)-.18*u); i0 = int(np.floor(f)); w = f-i0; A_, C_ = R_[i0 % n], R_[(i0+1) % n]; q = {}
        for key, v in A_.items():
            if hasattr(v, 'shape') and v.shape == (3, 3): x, _, y = np.linalg.svd(v*(1-w)+C_[key]*w); q[key] = x @ y
            elif hasattr(v, 'shape'): q[key] = v*(1-w)+C_[key]*w
            else: q[key] = v
        e = np.sin(np.pi*u**.85); q['hip'] = q['hip']+A([0, -6*e, 8*e-30*np.clip(1-abs(t-JT0)/.08, 0, 1)*(t < JT0)])
        q['f'+h] = q['f'+h]+A([0, -52*e, 92*e]); q['f'+k] = q['f'+k]+A([0, 44*e, 66*e]); q['F'+h] = eul((14*e, 0, 0)) @ q['F'+h]; q['F'+k] = eul((20*e, 0, 0)) @ q['F'+k]
        q['Rs'] = eul((-5*e, 0, 0)) @ q['Rs']; q['Rc'] = eul((-4*e, 0, sg*7*e)) @ q['Rc']; q['uR'] = nz(q['uR']+A([-.34, -.05, .20])*e); q['aR'] = nz(q['aR']+A([-.30, -.05, .16])*e); S.append(q)
    return S


WALL, REACH_ = 172., 620.      # 登る面までの間（px）と、一巡りで登る高さ（px。Climb.luau の STEP と同じ）


def reach(B, q, k, p, hint=(.55, .45, -.75)):
    """手首を p へ届かせる"""
    sg = 1 if k == 'L' else -1; r = B.R; s = B.chest(q)+q['Rc'] @ (r.j['UpperArm'+k]-r.j['Chest']-B.sho); L = r.len['UpperArm'+k]; d = p-s; m = sum(L)*.985; n = np.linalg.norm(d)
    if n > m: p = s+d/n*m
    E, W = ik(s, p, *L, A([sg*hint[0], hint[1], hint[2]])); q['u'+k], q['a'+k] = nz(E-s), nz(W-E)


def climb(B, i0, sec=1.0):
    """面に取り付いて登る。対角の手足を組にして、交互に掛け替える。毛でも、はしごでも、岩でも使う"""
    n = int(sec*FPS); S = []; x0 = i0['hip'][0]
    for i in range(n):
        u = i/n; q = {k: (v.copy() if hasattr(v, 'copy') else v) for k, v in i0.items()}; w = 2*np.pi*u
        def lane(o, lo):      # 掛けている間は、体が登る分だけ下がる。離したら、面から浮かせて素早く上へ
            p = (u+o) % 1; st = .60
            if p < st: return lo+REACH_*(st-p), 0.
            v = (p-st)/(1-st); e = v*v*(3-2*v); return lo+REACH_*st*e, np.sin(np.pi*v)
        q['hip'] = A([x0+13*np.sin(w), -8, 452+9*np.cos(2*w)]); r = 7*np.sin(w); q['Rh'] = eul((5, r*.7, -r)); q['Rs'] = eul((5, 0, 0)); q['Rc'] = eul((3, -r*1.1, r*1.3)); q['Rn'] = eul((-9, 0, r*.5)); q['Rk'] = eul((-21, 0, -r*.5))
        for k, sg, o in (('L', 1, .5), ('R', -1, 0.)):
            z, a = lane(o, 548); reach(B, q, k, A([sg*(104-8*a), -WALL+28+62*a, z]), (.75, .35, -.7))
            z, a = lane(o+.5, 34); q['f'+k] = A([sg*(62+8*a), -WALL+92+70*a, z]); q['F'+k] = eul((-16+30*a, 0, sg*14)); q['k'+k] = A([sg*.75, -1, .35])
        q.update(curl2=62.); S.append(q)
    return sheathed(B, S, 0.)


def cling(B, i0):
    """振り落とされまいと、低く伏せて毛をつかむ"""
    q = {k: (v.copy() if hasattr(v, 'copy') else v) for k, v in i0.items()}; q['hip'] = A([i0['hip'][0], 70, 222]); q['Rh'] = eul((50, 0, 0)); q['Rs'] = eul((66, 0, 0)); q['Rc'] = eul((74, 0, 0)); q['Rn'] = eul((38, 0, 0)); q['Rk'] = eul((8, 0, 0))
    q['fL'] = A([70, -58, 52]); q['fR'] = A([-66, 150, 66]); q['FL'] = eul((0, 0, 14)); q['FR'] = eul((38, 0, -8)); q['kL'], q['kR'] = A([.6, -1, .3]), A([-.7, -1, -.1])
    q = sheathed(B, [q], 0.)[0]; q['curl2'] = 74.
    for k, sg in (('L', 1), ('R', -1)): reach(B, q, k, A([sg*112, -206, 44]), (.9, .5, .3))
    return q


def mantle(B, i0, sec=.8):
    """縁へ這い上がる。根元の移り（Climb.luau）：0〜.45 で縁の高さへ、.25〜.70 で前へ。手は縁に残る"""
    ts = np.arange(int(sec*FPS)+1)/FPS; T = lambda *k: track(list(k), ts); c0 = climb(B, i0)[0]; S = []; h = i0['hip']
    hip = T((0, c0['hip']), (.22, (0, -26, 420)), (.40, (0, -44, 330)), (.56, (0, -20, 372)), (.8, h)); ln = T((0, 5), (.22, 26), (.42, 48), (.58, 26), (.8, 0)); hz = T((0, 860), (.22, 610), (.42, 210), (.52, 190), (.8, 300)); hy = T((0, -WALL+28), (.22, -WALL), (.42, -150), (.55, -110), (.8, -60)); g = T((0, 1), (.46, 1), (.66, 0), (.8, 0))
    fL = T((0, c0['fL']), (.2, (74, -20, 150)), (.38, (70, -84, 96)), (.48, (62, -70, i0['fL'][2])), (.8, i0['fL'])); fR = T((0, c0['fR']), (.25, (-66, 40, 60)), (.46, (-60, 96, 110)), (.64, (-50, 20, 84)), (.76, i0['fR']), (.8, i0['fR'])); pi = T((0, -16), (.3, 10), (.5, 0), (.8, 0)); pr = T((0, -16), (.3, 34), (.55, 30), (.76, 0), (.8, 0))
    for i in range(len(ts)):
        q = {k: (v.copy() if hasattr(v, 'copy') else v) for k, v in i0.items()}; l = ln[i, 0]; q['hip'] = hip[i]; q['fL'], q['fR'] = fL[i], fR[i]; q['FL'] = eul((pi[i, 0], 0, 0)) @ q['FL']; q['FR'] = eul((pr[i, 0], 0, 0)) @ q['FR']; q['kL'], q['kR'] = A([.45, -1, .3]), A([-.4, -1, .2])
        q['Rh'] = eul((l*.7, 0, 0)); q['Rs'] = eul((l, 0, 0)); q['Rc'] = eul((l*1.1, 0, 0)); q['Rn'] = eul((l*.5, 0, 0)); q['Rk'] = eul((l*.1-6, 0, 0)); w = g[i, 0]
        for k, sg in (('L', 1), ('R', -1)):
            a, b = nz(q['u'+k]), nz(q['a'+k]); reach(B, q, k, A([sg*106, hy[i, 0], hz[i, 0]]), (.85, .5, -.2)); q['u'+k] = nz(q['u'+k]*w+a*(1-w)); q['a'+k] = nz(q['a'+k]*w+b*(1-w))
        S.append(q)
    sheathed(B, S, 0.)
    for q, w in zip(S, g[:, 0]): q['curl2'] = 34+30*w; q['lw'] = float(np.clip(1-w*1.4, 0, 1))
    return S


def hero():
    B = Body('hero'); C = {}; tk = B.take
    # 構え：右足前の自然な立ち（実測の左右反転）、刀は正眼
    g0 = B.arm(tk('135_02', 984, 994, ref=990, mirror=True), [(0, (-6, -118, -152), (.02, -.76, .62), 1)], .35)[-1]; g0 = B.R.rest_pose(g0); C['guard'] = hold(B, g0, 3.4, 1.8), True, 0
    i0 = tk('135_02', 8, 14, ref=8)[0]
    for k, sg in (('L', 1), ('R', -1)): i0['f'+k] = i0['f'+k]+A([sg*8, 0, 0])
    i0 = sheathed(B, [i0])[0]; i0 = B.R.rest_pose(i0); C['idle'] = hold(B, i0, 5.0, 1.5), True, 0
    S, v = gait(B, 'walk', 1.04, 1., 4, 9, 5, 12, 30, (24, 14, 26), 0, 1.25, (.56, .22)); C['walk'] = sheathed(B, S, 0.), True, v
    S, v = gait(B, 'brisk', .80, 1., 9, 12, 5, 9, 24, (36, 34, 34), 0, 1.35, (.46, .22)); C['brisk'] = sheathed(B, S, 0.), True, v
    S, v = gait(B, 'sprint', .60, 1.0, 43, 12, 5, 5, 14, (56, 78, 34), 9, .9, (.36, .26)); C['run'] = dash(B, S), True, v
    # 抜刀：右手を柄に掛け、鞘を寝かせ、腰を切って抜く。抜けた刀はそのまま正眼へ
    s = stitch([i0], hold(B, g0, 1.5, 1.2), .62); yaw(s, [(0, 0), (.22, 4), (.60, -17), (.74, -15), (1.1, 0), (1.5, 0)]); bend(s, [(0, (0, 0, 0)), (.3, (7, 0, 0)), (.62, (3, 0, 0)), (1.05, (0, 0, 0)), (1.5, (0, 0, 0))])
    C['draw'] = blade(B, s, hold=[(0, 0), (.08, 0), (.31, 1), (1.5, 1)], rdy=[(0, 0), (.02, 0), (.20, 1), (.86, 1), (1.15, 0), (1.5, 0)], u=[(0, 0), (.33, 0), (.46, .28), (.62, 1), (1.5, 1)], pin=[(0, 1), (.62, 1), (.88, 0), (1.5, 0)], lw=[(0, 1), (.72, 1), (.88, 0), (1.5, 0)], two=[(0, 0), (.90, 0), (1.12, 1), (1.5, 1)]), False, 0
    # 納刀：血振りをして、左手で鯉口を握り、切っ先を導いて静かに納める
    s = hold(B, g0, 1.45, 1.2); B.arm(s, [(0, (-6, -118, -152), (.02, -.76, .62), 1), (.16, (-60, -110, -70), (-.10, -.60, .79), 0), (.34, (-150, -120, -150), (-.52, -.62, -.58), 0), (.52, (-150, -122, -150), (-.50, -.66, -.55), 0), (.72, (-136, -140, -96), (.25, -.95, -.18), 0), (.92, (-142, -128, -74), (.84, -.45, -.33), 0), (1.45, (-150, -110, -70), (.85, -.40, -.33), 0)], .5)
    s = s[:-1]+stitch(s, hold(B, i0, 1.35, 1.2), .5); yaw(s, [(0, 0), (.6, 0), (1.05, -17), (1.2, -16), (1.65, 2), (2.0, 0), (2.8, 0)]); bend(s, [(0, (0, 0, 0)), (.34, (4, 0, 0)), (1.1, (9, 0, 0)), (1.7, (9, 0, 0)), (2.3, (0, 0, 0)), (2.8, (0, 0, 0))])
    C['sheathe'] = blade(B, s, two=[(0, 1), (.14, 0), (2.8, 0)], lw=[(0, 0), (.42, 0), (.70, 1), (2.8, 1)], rdy=[(0, 0), (.45, 0), (.80, 1), (1.86, 1), (2.2, 0), (2.8, 0)], pin=[(0, 0), (.80, 0), (1.10, 1), (2.8, 1)], u=[(0, 1), (1.10, 1), (1.35, .45), (1.68, 0), (2.8, 0)], hold=[(0, 1), (1.70, 1), (1.95, 0), (2.8, 0)]), False, 0
    # 一の太刀：右上から左下へ。腰が先に回り、刀は遅れて走る
    s1 = tk('135_02', 243, 270, ref=258, warp=[(0, 243), (.20, 251.5), (.30, 254.6), (.40, 258.5), (.52, 262.5), (.85, 268)], lean=6)
    stride(s1, 1.22, [(0, (0, 0)), (.20, (-12, 6)), (.42, (26, 26)), (.60, (30, 30)), (.85, (24, 24))]); yaw(s1, [(0, 0), (.20, -20), (.31, -8), (.44, 22), (.56, 26), (.85, 18)], .5); bend(s1, [(0, (0, 0, 0)), (.20, (-9, 0, 0)), (.42, (13, 0, 0)), (.56, (10, 0, 0)), (.85, (5, 0, 0))], .03)
    B.arm(s1, [(0, (-10, -112, -120), (.02, -.55, .83), 1), (.14, (-70, -52, 36), (-.22, .30, .93), 1), (.23, (-82, -34, 66), (-.30, .72, .62), 1), (.30, (-52, -104, 46), (-.34, .10, .93), 1), (.345, (-14, -160, -16), (-.20, -.86, .46), 1), (.385, (22, -166, -92), (.16, -.93, -.33), 1), (.43, (32, -146, -192), (.16, -.74, -.65), 1), (.50, (42, -118, -226), (.34, -.40, -.85), 1), (.62, (38, -124, -218), (.24, -.54, -.80), 1), (.85, (32, -130, -208), (.12, -.68, -.72), 1)])
    S1 = stitch([g0], s1[:23], .12); C['slash1'] = finish(B, S1, g0), False, 0; S1 = S1[:int(CANCEL['slash1']*FPS)+1]
    # 二の太刀：反対の足で踏み込み、左下から右上へ返す
    s2 = tk('135_02', 246, 270, ref=258, mirror=True, warp=[(0, 246), (.16, 251.5), (.26, 254.6), (.36, 258.5), (.48, 262.5), (.80, 268)], lean=2)
    stride(s2, 1.20, [(0, (0, 0)), (.18, (-8, 26)), (.40, (24, 4)), (.55, (28, -2)), (.80, (22, 6))]); yaw(s2, [(0, 0), (.18, 18), (.28, 8), (.42, -20), (.54, -24), (.80, -16)], .5); bend(s2, [(0, (4, 0, 0)), (.18, (10, 0, 0)), (.42, (-9, 0, 0)), (.54, (-8, 0, 0)), (.80, (-3, 0, 0))], .03)
    B.arm(s2, [(0, (30, -130, -214), (.10, -.68, -.72), 1), (.14, (52, -128, -214), (.34, -.55, -.76), 1), (.20, (52, -136, -196), (.38, -.62, -.68), 1), (.28, (32, -156, -150), (.32, -.84, -.42), 1), (.35, (-6, -166, -60), (.0, -.98, .20), 1), (.42, (-46, -138, 10), (-.42, -.56, .72), 1), (.50, (-88, -66, 56), (-.62, .34, .70), 1), (.62, (-82, -76, 50), (-.60, .18, .78), 1), (.80, (-78, -84, 40), (-.52, .06, .85), 1)])
    S2 = stitch(S1, s2[:22], .12); C['slash2'] = finish(B, S2, g0), False, 0; S2 = S2[:int(CANCEL['slash2']*FPS)+1]
    # 三の太刀：膝を上げて飛び込み、真上から落とす
    s3 = tk('135_01', 144, 176, ref=170, warp=[(0, 144), (.22, 150), (.36, 154), (.46, 157.5), (.56, 161), (.70, 165), (1.15, 175)], lean=10)
    stride(s3, 1.18, [(0, (0, 0)), (.30, (-6, -4)), (.54, (30, 16)), (.72, (34, 26)), (1.15, (24, 14))])
    B.arm(s3, [(0, (-70, -80, 60), (-.4, .2, .9), 1), (.13, (-40, -112, 128), (-.24, .10, .97), 1), (.24, (-10, -96, 176), (0, .62, .78), 1), (.38, (-4, -88, 188), (0, .86, .51), 1), (.44, (-2, -122, 150), (0, .20, .98), 1), (.48, (0, -150, 40), (0, -.62, .78), 1), (.52, (2, -172, -50), (.02, -.99, .05), 1), (.56, (4, -146, -132), (.04, -.86, -.50), 1), (.62, (6, -116, -176), (.05, -.60, -.80), 1), (.74, (6, -122, -166), (.05, -.76, -.65), 1), (1.15, (4, -124, -156), (.04, -.82, -.56), 1)], .45)
    bend(s3, [(0, (0, 0, 0)), (.36, (-17, 0, 0)), (.56, (20, 0, 0)), (.75, (11, 0, 0)), (1.15, (5, 0, 0))], .02); S3 = stitch(S2, s3[:29], .14); C['slash3'] = finish(B, S3, g0, .65, .5), False, 0
    # 居合の溜め斬り：低く沈んで溜め、右足を大きく出して横一文字
    s4 = tk('135_02', 166, 196, ref=189, turn=-26, warp=[(0, 166), (.55, 172), (.80, 179), (.90, 182.5), (.98, 186), (1.06, 189), (1.25, 190.5), (1.75, 191.5)], lean=12)
    B.arm(s4, [(0, (-6, -118, -152), (.02, -.76, .62), 1), (.20, (-60, -130, -120), (.3, -.8, .5), 0), (.96, (-60, -190, -110), (.80, -.58, -.04), 0), (1.02, (-86, -180, -100), (.10, -.99, .02), 0), (1.10, (-146, -124, -104), (-.86, -.50, .04), 0), (1.22, (-184, -66, -112), (-.99, .06, .06), 0), (1.36, (-184, -60, -120), (-.97, .16, .02), 0), (1.75, (-176, -66, -132), (-.95, .14, -.12), 0)], .75)
    for i, q in enumerate(s4): u = np.clip((i/FPS-.84)/.2, 0, 1); q['hip'] = q['hip']-Y*34*u*u*(3-2*u)
    s4 = stitch([g0], s4, .22); yaw(s4, [(0, 0), (.30, -14), (.52, 0), (.78, 0), (.93, -14), (1.12, 0), (1.75, 0)]); blade(B, s4, two=[(0, 1), (.10, 0), (1.75, 0)], lw=[(0, 0), (.04, 0), (.22, 1), (1.75, 1)], rdy=[(0, 0), (.04, 0), (.26, 1), (1.08, 1), (1.40, 0), (1.75, 0)], pin=[(0, 0), (.04, 0), (.33, 1), (.95, 1), (1.12, 0), (1.75, 0)], u=[(0, 1), (.33, 1), (.52, 0), (.83, 0), (.95, 1), (1.75, 1)], hold=[(0, 1), (1.75, 1)])
    C['heavy'] = finish(B, s4[:48], g0, .75, .55), False, 0
    # 見切り：前足を踏み、刀の腹で受け流す
    s5 = tk('135_01', 1081, 1100, ref=1089, warp=[(0, 1081), (.12, 1085), (.24, 1089), (.70, 1098)])
    B.arm(s5, [(0, (-20, -110, -110), (.2, -.6, .77), 1), (.09, (-58, -122, 30), (.80, -.30, .52), 1), (.15, (-52, -138, 52), (.93, -.30, .10), 1), (.20, (-60, -112, 40), (.90, .02, .28), 1), (.30, (-54, -122, 34), (.88, -.14, .30), 1), (.70, (-40, -118, -20), (.70, -.42, .55), 1)], .4); C['parry'] = stitch([g0], s5, .10), False, 0
    # 回避：低く跳んで沈む
    s6 = tk('135_02', 283, 312, ref=300, warp=[(0, 283), (.12, 288), (.30, 296), (.42, 301), (.62, 308)], lean=10); B.arm(s6, [(0, (-6, -118, -152), (.02, -.76, .62), 1), (.14, (-20, -112, -120), (-.30, -.42, .85), 1), (.42, (-18, -116, -130), (-.26, -.50, .82), 1), (.62, (-10, -120, -146), (-.05, -.70, .70), 1)], .6)
    import styles; C.update(styles.styles(B, g0))      # 刀ごとの型
    C['dodge'] = stitch([g0], s6, .10), False, 0
    C['hurt'] = stitch([g0], react(B, g0, .75), .03), False, 0
    # 倒れる：膝が抜け、刀を地に突いて、うなだれる
    kw = dict(by='Hips', ref=152, lean=8); dn = tk('135_02', 134, 153, warp=[(0, 134), (.30, 143), (.62, 152.5), (2.4, 153)], **kw)
    B.arm(dn, [(0, (-6, -118, -152), (.02, -.76, .62), 1), (.30, (-40, -130, -150), (-.10, -.92, .1), 0), (.62, (-60, -150, -170), (-.12, -.70, -.62), 0), (2.4, (-60, -150, -190), (-.12, -.74, -.60), 0)], 1.)
    bend(dn, [(0, (0, 0, 0)), (.4, (10, 0, 0)), (.8, (24, 0, -4)), (2.4, (34, 0, -6))], .08); C['down'] = stitch([g0], dn, .16), False, 0
    # 倒れていた所から、膝をついて身を起こす。刀は鞘のまま、左手は膝、右手は地へ垂れる（始まりの映像と、挿絵）
    q = {k: (v.copy() if hasattr(v, 'copy') else v) for k, v in dn[int(2.2*FPS)].items()}; q.update(SHEATHED, lw=0.); q['curl2'] = 10.; q['grip'], q['dir'], _ = B.R.sword(q); De, P_ = B.R.solve(q); fw = q['Rh'] @ -Y; fw[2] = 0; fw = nz(fw); sd = np.cross(Z, fw)
    for k, sg, a, b, h in (('R', -1, 150, 95, 26), ('L', 1, 60, 60, 200)):
        s0 = P_['UpperArm'+k]; E, W = ik(s0, A([*(P_['Hips'][:2]+fw[:2]*(a+60)+sd[:2]*sg*b), h]), *B.R.len['UpperArm'+k], De['Chest'] @ A([sg*.6, .5, -.2])); q['u'+k], q['a'+k] = nz(E-s0), nz(W-E)
    C['fallen'] = hold(B, q, 4.0, 1.2, 1.6), True, 0
    # うずくまる（八章の、名札の無い部屋）：同じ膝つきから、背を丸め、両手で前の膝を抱えて、顔を伏せる
    q = {k: (v.copy() if hasattr(v, 'copy') else v) for k, v in q.items()}; bend([q], [(0, (20, 0, 0))]); De, P_ = B.R.solve(q); kn, ft = P_['ShinL'], P_['FootL']; fw = q['Rh'] @ -Y; fw[2] = 0; fw = nz(fw); sd = np.cross(Z, fw); q['curl2'] = 26.
    for k, sg, up, o in (('R', -1, 40, 62), ('L', 1, 96, 78)):      # 左の手が上、右の手が下。袖の上で重なる
        s0 = P_['UpperArm'+k]; E, W = ik(s0, kn+(ft-kn)*.30+fw*(o)+sd*sg*22+Z*(up-40), *B.R.len['UpperArm'+k], De['Chest'] @ A([sg*.9, .1, -.4])); q['u'+k], q['a'+k] = nz(E-s0), nz(W-E)
    C['uzuku'] = hold(B, q, 4.0, 1.2, 2.4), True, 0
    # 顔布をめくる
    q = [dict(x) for x in hold(B, i0, 3.4, 1.4)]; hd = lambda t: track([(0, 0), (.35, 0), (.85, 1), (1.05, 1), (1.45, 1.), (2.35, 1), (2.85, 0), (3.4, 0)], [t])[0, 0]
    for i, c in enumerate(q):
        t = i/FPS; w = hd(t); r = B.R; up = track([(0, 0), (.95, 0), (1.45, 1), (2.35, 1), (2.7, 0), (3.4, 0)], [t])[0, 0]; hp = B.chest(c)+c['Rc'] @ (r.j['Head']-r.j['Chest']-B.sho); tg = hp+c['Rk'] @ A([26, -118, -14+66*up]); sh = B.chest(c)+c['Rc'] @ (r.j['UpperArmL']-r.j['Chest']-B.sho)
        E, W = ik(sh, tg, *r.len['UpperArmL'], c['Rc'] @ A([.75, .1, -.7])); u0, a0 = nz(c['uL']), nz(c['aL']); c['uL'] = nz(u0*(1-w)+nz(E-sh)*w+A([.15, -.35, 0])*w*(1-w)); c['aL'] = nz(a0*(1-w)+nz(W-E)*w+A([.1, -.5, .2])*w*(1-w)); c['curl2'] = 30+45*min(1, w*1.2); c['up'] = up; c['lw'] = float(1-np.clip(w*2.2, 0, 1)); c['hold'] = 0.
    bend(q, [(0, (0, 0, 0)), (.8, (5, 0, 4)), (1.5, (-3, 0, -2)), (2.0, (-4, 2, 6)), (2.4, (-3, 0, 0)), (3.4, (0, 0, 0))]); C['lift_cloth'] = q, False, 0
    # 太鼓を叩く（里の祭り場）：両手にばちを握る。片手を頭の上まで振りかぶり、肩から落とす。もう片手は胸の前で待つ。値: (ばちを握る所, ばちの先の向き)。x は体の外側が +
    for hit, o in (('R', 'L'), ('L', 'R')):
        q = [dict(x) for x in hold(B, i0, .8, .6)]; sg = -1 if hit == 'R' else 1; ts = np.arange(len(q))/FPS; r = B.R; r.mem = {}
        bend(q, [(0, (0, 0, 0)), (.15, (-5, 0, sg*7)), (.28, (7, 0, -sg*7)), (.42, (4, 0, -sg*3)), (.8, (0, 0, 0))])
        wg, wd = (104, -172, -84), (-.30, -.70, .62); kg = {hit: [(0, wg), (.15, (146, -52, 168)), (.19, (142, -50, 176)), (.285, (80, -216, -2)), (.36, (88, -196, 24)), (.8, wg)], o: [(0, wg), (.2, (106, -164, -90)), (.4, (104, -178, -74)), (.8, wg)]}
        kd = {hit: [(0, wd), (.15, (-.12, .30, .94)), (.19, (-.12, .34, .93)), (.285, (-.20, -.93, .30)), (.36, (-.22, -.80, .56)), (.8, wd)], o: [(0, wd), (.8, wd)]}
        for i, c in enumerate(q):
            F = M.rz(M.yaw_of(c['Rc'] @ -Y)); c.update(lw=0., hold=1., two=1., curl2=74.); c['bachi'] = {}
            for k in 'LR':
                m_ = A([1 if k == 'L' else -1, 1, 1]); g = B.chest(c)+F @ (track(kg[k], ts[i:i+1])[0]*m_); d = nz(F @ (track(kd[k], ts[i:i+1])[0]*m_)); U = B.chest(c)+c['Rc'] @ (r.j['UpperArm'+k]-r.j['Chest']-B.sho)
                f, el, _ = r.search(k, U, g, d, c['Rc'], B.chest(c)-c['Rc'] @ B.sho, r.mem.get(k)); r.mem[k] = (f, el); Rw = r.hand(k, d, f); c['ov'+k] = (g+Rw @ r.wl, Rw @ r.M[k].T, el, 1.); c['bachi'][k] = (g, d)
        r.mem = {}; C['taiko'+hit] = q, False, 0
    C['jump'] = leap(B, i0), False, 0; C['boundR'] = bound(B, C['run'][0], 'R'), False, 0; C['boundL'] = bound(B, C['run'][0], 'L'), False, 0
    C['climb'] = climb(B, i0), True, 0; C['mantle'] = mantle(B, i0), False, 0; C['cling'] = hold(B, cling(B, i0), 2.0, 2.2, 2.), True, 0
    if os.environ.get('STY', 'none') != 'none': C = {n: c for n, c in C.items() if n.startswith(tuple(os.environ['STY'].split(',')))}
    for n, (S, lp, v) in C.items():
        B.R.cut = n not in ('draw', 'sheathe', 'down', 'parry'); B.R.bake(S, lp); simulate(B, S, lp, (0, v*2.2, 0) if v else (0, 0, 0)); drape(B, S, lp, v)
        if n == 'lift_cloth':
            for c in S:
                Rk, u = c['Rk'], c.pop('up'); k = min(1, max(0, u)); c['Cloth'] = mix(c['Cloth'], Rk @ eul((-20*u, 0, 0)), k); c['Cloth2'] = mix(c['Cloth2'], Rk @ eul((-62*u, 0, 0)), k)      # 布は裾だけをつまみ上げて飲む。顔は見せない
    return C


def oni():
    B = Body('oni'); C = {}; tk = B.take
    i0 = tk('135_02', 8, 14, ref=8, lean=9)[0]; i0['hip'] = i0['hip']+A([10, 6, -30])
    for k, sg in (('L', 1), ('R', -1)): i0['f'+k] = i0['f'+k]+A([sg*22, -26 if k == 'R' else 24, 0]); i0['F'+k] = eul((0, 0, sg*12)); i0['u'+k] = nz(i0['u'+k])+A([sg*.10, .02, 0])
    bend([i0], [(0, (0, 3, 14)), (1, (0, 3, 14))], 0.); i0 = drag(B, [i0], (40, 96, -1.12), 40)[0]; i0 = B.R.rest_pose(i0); i0['dir'] = M.rz(np.radians(-11)) @ i0['dir']; C['idle'] = rest_on(B, hold(B, i0, 5.4, 2.2, 2.2), i0), True, 0
    # 歩き：左腕は後ろへ引かれ、体を右前へ傾けて、金棒の重さを引いていく
    S, v = gait(B, 'walk', 1.95, .80, 15, 7, 8, 28, 74, (20, 16, 22), 13, 1.1); bend(S, [(0, (3, 4, 11)), (4, (3, 4, 11))], 0.); C['walk'] = drag(B, S, (30, 104, -1.12), 43, v, True), True, v
    back = lambda s: s[:-1]+stitch(s, rest_on(B, hold(B, i0, 1.5, 1.8, 2.), i0), .75)      # 振ったあと、金棒を引きずって後ろへ戻す（大きな隙）
    # 薙ぎ払い：左腕で溜め、右足を踏み込んで振り抜く。金棒の重さで体が持っていかれる
    s = tk('135_02', 240, 272, ref=258, mirror=True, warp=[(0, 240), (.55, 250.5), (.85, 252), (1.00, 254.6), (1.14, 258.5), (1.34, 262.5), (1.75, 266), (2.2, 268), (3.0, 271)], lean=12)
    B.arm(s, [(0, (190, 40, -250), (0.64, 0.62, -0.45), 0), (.26, (206, 40, -214), (0.8, 0.56, -0.1), 0), (.52, (214, 40, -120), (0.55, 0.82, -0.05), 0), (.86, (222, 60, -80), (0.42, 0.9, 0.14), 0), (1.00, (214, -50, -146), (0.94, 0.3, -0.70), 0), (1.07, (170, -160, -170), (0.92, -0.38, -0.74), 0), (1.14, (84, -214, -180), (0.42, -0.9, -0.74), 0), (1.23, (-6, -196, -180), (-0.34, -0.93, -0.74), 0), (1.38, (-70, -130, -162), (-0.9, -0.42, -0.66), 0), (1.70, (-26, -160, -154), (-0.7, -0.68, -0.18), 0), (2.15, (62, -160, -186), (0.16, -0.9, -0.4), 0), (2.6, (130, -140, -210), (0.35, -0.84, -0.42), 0), (3.0, (200, -50, -230), (0.9, 0.05, -0.4), 0)]); weigh(s, [(0, 1), (.08, 1), (.42, 0), (1.95, 0), (2.6, 1), (3, 1)])
    bend(s, [(0, (0, 0, 0)), (.8, (-4, -3, 10)), (1.15, (8, 3, -8)), (1.45, (14, 4, -14)), (2.2, (10, 0, -4)), (3.0, (8, 0, 6))], .05); sw_ = stitch([i0], s, .3); C['sweep'] = back(sw_), False, 0
    # 叩きつけ：足を上げて踏み込み、全体重で落とす
    s = tk('135_01', 142, 178, ref=170, mirror=True, warp=[(0, 142), (.55, 149), (.95, 153), (1.12, 156), (1.24, 159), (1.38, 163), (1.8, 170), (2.4, 175), (3.0, 178)], lean=14)
    B.arm(s, [(0, (190, 40, -230), (.64, .62, -.45), 0), (.24, (204, 20, -196), (.90, .40, .10), 0), (.38, (248, -66, -44), (.62, .66, .42), 0), (.52, (216, -112, 84), (.12, .62, .78), 0), (.92, (146, -40, 176), (-.02, .80, .60), 0), (1.00, (126, -100, 176), (-.04, .40, .92), 0), (1.10, (80, -190, 70), (-.04, -.55, .84), 0), (1.20, (62, -226, -90), (-.04, -1., .0), 0), (1.31, (58, -170, -356), (-.04, -.42, -.91), 0), (1.42, (58, -168, -336), (-.04, -.47, -.88), 0), (1.8, (60, -166, -330), (-.04, -.47, -.88), 0), (2.4, (110, -140, -240), (.30, -.84, -.45), 0), (3.0, (200, -50, -230), (.90, .05, -.40), 0)], .5); weigh(s, [(0, 1), (.05, 1), (.3, 0), (1.25, 0), (1.4, 1), (3., 1)])
    bend(s, [(0, (0, 0, 0)), (.90, (-20, 0, 6)), (1.24, (26, 0, -6)), (1.42, (24, 0, -4)), (1.8, (24, 0, -4)), (2.4, (12, 0, 0)), (3.0, (8, 0, 6))], .03)
    for i, q in enumerate(s): t = i/FPS; e = np.clip((t-1.05)/.22, 0, 1)*np.clip((2.4-t)/.5, 0, 1); q['hip'] = q['hip']-Z*76*e*e*(3-2*e)
    C['slam'] = back(stitch([i0], s, .3)), False, 0
    # 咆哮：息を吸って沈み、足を踏ん張り、両の拳を腰の脇で握り締めて、前へ吠える
    s = hold(B, i0, 2.8, 1.5, .4); ts = np.arange(len(s))/FPS; o = track([(0, 0), (.60, -1), (.72, -1), (1.02, 1.06), (1.2, 1), (2.05, 1), (2.8, 0)], ts)[:, 0]; w = track([(0, 0), (.45, 0), (.72, 1), (2.1, 1), (2.7, 0), (2.8, 0)], ts)[:, 0]; sh = np.where((ts > .92) & (ts < 2.05), 1, 0)*np.sin(ts*58)
    for q, a, r, k in zip(s, o, gs(sh.astype(float), .8), w):
        u = max(0, a); d = max(0, -a); q['hip'] = q['hip']+A([0, 20*d-26*u, -58*d-52*u]); q['fR'] = q['fR']+A([-34, -20, 0])*k+Z*26*4*k*(1-k)
        q['uR'] = nz(q['uR'])+A([-1.15, .75, .35])*u+A([.3, -.7, .1])*d; q['aR'] = nz(q['aR'])+A([-.30, -1.05, .10])*u+A([.6, -.6, .5])*d; q['curl2'] = 30+48*u+22*d; q['Rk'] = q['Rk'] @ eul((1.5*r, 0, 3.0*r)); q['Rc'] = q['Rc'] @ eul((0, 0, 1.2*r))
        q['grip'] = q['grip']+A([78, 34, 70])*u+A([-30, -26, 0])*d
        F = M.rz(M.yaw_of(q['Rh'] @ -Y)); q['Rn'] = F @ eul((-20*u, 0, 0)) @ F.T @ q['Rn']; q['Rk'] = F @ eul((-34*u, 0, 0)) @ F.T @ q['Rk']      # 胸は前へ、あごは上へ
    bend(s, [(0, (0, 0, 0)), (.60, (26, 0, 0)), (.98, (6, 0, -8)), (1.25, (10, 0, -8)), (2.0, (8, 0, -8)), (2.8, (0, 0, 0))], .04); C['roar'] = rest_on(B, s, i0), False, 0
    C['stagger'] = stitch([i0], react(B, i0, 1.25, 84, 52, (-30, 9, -26), 110), .03), False, 0
    # 片膝をつく（実測）→ 肩で息をする → 立つ
    kw = dict(by='Hips', ref=152, lean=8); dn = tk('135_02', 134, 153, warp=[(0, 134), (.36, 143), (.80, 152.5), (.9, 153)], **kw)
    B.arm(dn, [(0, (190, 30, -250), (.64, .62, -.45), 0), (.8, (196, -10, -220), (.60, .72, -.35), 0), (.9, (196, -10, -220), (.60, .72, -.35), 0)], 1); weigh(dn, [(0, 1), (.9, 1)]); dn = stitch([i0], dn, .24)
    kn = dict(dn[-1]); kn['grip'] = B.chest(kn)+M.rz(M.yaw_of(kn['Rc'] @ -Y)) @ A([196, -10, -226]); kn['dir'] = nz(A([.62, .72, -.30])); kn['drag'] = 1.; kn = B.R.rest_pose(kn); up = stitch([kn], hold(B, i0, 1.5, 1.2, 2.), .62); kn = up[0]; ts = np.arange(len(up))/FPS; f = track([(0, 0), (.35, 1), (.9, 0), (1.5, 0)], ts)[:, 0]
    for q, u in zip(up, f): q['hip'] = q['hip']+A([0, -34, -26])*u      # 前の足に体重を移してから立つ
    n = int(1.05*FPS); dn = stitch([i0], [dict(q) for q in up[:n][::-1]], .12); hd = stitch(dn, hold(B, kn, 1.8, 1.4, 4.), .12); up = stitch(hd, up, .1)
    K = dn+hd+up; bend(K, [(0, (0, 0, 0)), (.35, (6, 0, 4)), (.95, (24, 0, 4)), (1.2, (18, 0, 4)), (2.7, (20, 0, 2)), (3.2, (28, 0, 0)), (3.9, (0, 0, 0)), (4.4, (0, 0, 0))]); C['kneel'] = K, False, 0
    # 祓われる最期：膝をついたまま、金棒が手から離れるように下がり、空を見て、うなだれる
    s = hold(B, kn, 6.0, 1.3, 2.6); ts = np.arange(len(s))/FPS; dr = track([(0, 0), (.6, 0), (1.6, 1), (6, 1)], ts)[:, 0]; rs = track([(0, 0), (1.6, 0), (2.8, 1), (3.6, 1), (4.8, 0), (6, 0)], ts)[:, 0]
    for q, a, r in zip(s, dr, rs): q['grip'] = q['grip']+A([24, -6, -40])*a; q['dir'] = nz(q['dir']*(1-a)+A([.80, .55, -.20])*a); q['uR'] = nz(q['uR'])+A([.15, -.7, .4])*r; q['aR'] = nz(q['aR'])+A([.3, -.6, .9])*r; q['curl2'] = 30-22*r
    bend(s, [(0, (18, 0, 4)), (1.2, (12, 0, 0)), (2.8, (-16, 0, 0)), (3.7, (-14, 0, 5)), (5.0, (30, 0, 0)), (6.0, (34, 0, 0))], .12); C['release'] = s, False, 0
    # 返し振り：薙ぎ払いの行き過ぎた所から、体を起こす勢いで左へ振り戻す
    w = [dict(q) for q in sw_[:int(1.62*FPS)]]; s = hold(B, w[-1], 1.75, .8, 1.5); m0 = dict(w[-1])
    B.arm(s, [(0, (-70, -130, -130), (-0.9, -0.42, 0.04), 0), (.34, (-96, -112, -96), (-0.94, -0.2, 0.26), 0), (.50, (-70, -150, -144), (-0.86, -0.5, -0.70), 0), (.60, (10, -206, -172), (-0.36, -0.93, -0.76), 0), (.70, (110, -196, -180), (0.42, -0.9, -0.76), 0), (.80, (196, -96, -172), (0.93, -0.34, -0.72), 0), (.95, (226, 0, -130), (0.9, 0.42, -0.02), 0), (1.25, (214, 40, -190), (0.7, 0.66, -0.26), 0), (1.75, (190, 40, -250), (0.64, 0.62, -0.45), 0)], .7)
    yaw(s, [(0, 0), (.34, -20), (.50, -14), (.72, 28), (.90, 44), (1.25, 34), (1.75, 22)], .6); bend(s, [(0, (0, 0, 0)), (.34, (4, 0, -4)), (.70, (0, 0, 6)), (1.0, (-6, 0, 10)), (1.75, (0, 0, 6))], .05)
    C['backhand'] = back(stitch(w, s, .12)), False, 0
    # 踏み鳴らし：右足を高く上げ、地面を踏み抜く
    s = hold(B, i0, 2.3, .8, 1.); ts = np.arange(len(s))/FPS; up = track([(0, 0), (.30, .12), (.78, 1), (.92, 1), (1.04, 0), (2.3, 0)], ts)[:, 0]; ld = track([(0, 0), (.35, 1), (.92, 1), (1.05, .3), (1.5, .2), (2.1, 0), (2.3, 0)], ts)[:, 0]; hit = np.where(ts > 1.03, np.exp(-5.5*np.clip(ts-1.03, 0, 9))*np.sin(np.clip(ts-1.03, 0, 9)*9), 0)
    for q, u, l, h in zip(s, up, ld, hit): q['hip'] = q['hip']+A([44*l, 0, 16*u-62*h-10*l]); q['fR'] = q['fR']+A([6*u, -46*u, 210*u]); q['FR'] = q['FR'] @ eul((14*u, 0, 0)); q['kR'] = nz(A([-.45, -1, .35*u])); q['uR'] = nz(q['uR'])+A([-.75, -.1, .7])*u; q['aR'] = nz(q['aR'])+A([-.2, -.5, .9])*u
    bend(s, [(0, (0, 0, 0)), (.75, (-14, 4, 6)), (.92, (-12, 4, 6)), (1.08, (26, 0, 0)), (1.5, (14, 0, 0)), (2.3, (0, 0, 0))], .04); C['stomp'] = rest_on(B, s, i0), False, 0
    # 突進：右肩を前に出し、金棒を引きずって走る
    S, v = gait(B, 'run', .90, .74, 30, 9, 5, 14, 40, (34, 56, 26), 8, 1.2); bend(S, [(0, (6, 0, 16)), (4, (6, 0, 16))], 0.); C['charge'] = drag(B, S, (34, 108, -1.06), 30, v, True), True, v
    for S, lp, _ in C.values(): B.R.bake(S, lp, 2.6)
    return C


ALL = {'hero': hero, 'oni': oni}
