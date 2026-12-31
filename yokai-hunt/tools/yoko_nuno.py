"""陽子の布：スカート（ぐるり 16 列 × 3 節）とスカーフ（左右 × 2 節）の揺れ。
スカートは輪の布として解く：①腰から吊られて垂れる ②脚に押されて開く（脚が布を突き抜けない）③となりの列と、休みの幅より広がらない・詰まり過ぎない
休みの形は、もう重力で垂れた形なので、重力は「腰が傾いた分だけ、戻る先を真下へ回す」形で効かせる（髪と同じ考え）"""
import os
import numpy as np
A = np.array; nz = lambda v: v/(np.linalg.norm(v, axis=-1, keepdims=True)+1e-9); ss = lambda x, a, b: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1)); M = 532.
RETSU, TAKASA = 16, (518., 418., 312., 197.)      # 列の数、節の高さ
MODORI, TEIKOU = (150., 62., 40.), (11., 8., 6.5)      # 戻る強さ・空気の抵抗（上の節→下の節）
TARE = (.35, .7, .9)      # 腰が傾いた時に、真下へ垂れる割合
ASHI = [('Thigh', 'Shin', 47., 52.), ('Shin', 'Foot', 52., 26.)]      # 脚の太さ＋布の厚み。膝は、深く曲げると皿が前へ出る分だけ太く
FU = (1., .66, .33); WIND = 1.6
HIROGARI = (1.6, 2.4, 3.)      # となりの列との幅の上限（休みの何倍まで）。ひだが開く分、裾ほど広がる
KAGIRI = (84., 68., 36.)      # 真下からの傾きの限り（度）。裾が上へ返らないように
JI = 5.      # 床に置いた布の高さ
SHIAGE = True
SUNE = .35      # すねは膝のすぐ下だけ当てる（裾は膝下まで）
HINERI = (.95, .85, .72)      # 腰のひねりに、布が付いて回る割合（上の節→裾）。無いと、素早く振り向いた時に前の布が横へ残り、脚だけが前に出る
SUKA = {'SukaL': ('tail_L', 'tailb_L'), 'SukaR': ('tail_R', 'tailb_R')}
# 着せ替え：丈・すねに当てる割合・腕から下がる袂（親の骨、付け根・先。左だけ。右は裏返し）。同じ名の骨 Suka を使う
MARU = (26, 26)      # 節の継ぎ目を丸くつなぐ幅（片側）
KUTSU = None      # 長い裾を足先で押す：左足の、かかと側・つま先側の点と太さ
SODE = None; FUKU = os.environ.get('FUKU', 'final'); TATE = .85; FURE = (np.cos(np.radians(50)), np.sin(np.radians(50))); MI = (82., 66., .10, .115, 505.)      # 袂が真下へ戻る割合、袂を入れない体の楕円（横・前後の半径、下への広がり、測る高さ）
if FUKU == "kitsune": MARU = (66, 84); TAKASA = (522., 410., 250., 80.); SUNE = 1.01; KUTSU = ((32., 30., 40.), (28., -62., 24.), 46., 34.); SODE = ('Forearm', (150., 27., 505.), (195., 38., 318.), (.51, -.077, -.857), (-.745, .45, -.48))


def frame(d, t): d = nz(d); t = nz(t-d*(t*d).sum(-1, keepdims=True)); return np.stack([d, t, np.cross(d, t)], -1)
def rotv(a, b):
    """向き a を b へ回す（並び）"""
    c = np.cross(a, b); d = (a*b).sum(-1)[..., None, None]; K = np.zeros(c.shape+(3,)); K[..., 0, 1], K[..., 0, 2], K[..., 1, 0], K[..., 1, 2], K[..., 2, 0], K[..., 2, 1] = -c[..., 2], c[..., 1], c[..., 2], -c[..., 0], -c[..., 1], c[..., 0]; return np.eye(3)+K+K @ K/(1+np.maximum(d, -.98))


def omote(b, cl, cr):
    """袴の内に入った点を、その向きの表面へ出す。b: 腰から見た点、cl・cr: 列×節の、腰から見た位置と半径"""
    a = np.arctan2(b[0], -(b[1]-16)) % (2*np.pi)/(2*np.pi/RETSU); i = int(a) % RETSU; f = a-int(a); R = 0.
    for c, w in ((i, 1-f), ((i+1) % RETSU, f)):
        z = cl[c, :, 2]; r = 0.
        for j in range(3):
            if z[j+1] <= b[2] <= z[j]: r = cr[c, j]+(cr[c, j+1]-cr[c, j])*(z[j]-b[2])/(z[j]-z[j+1]+1e-6); break
        R += r*w
    r = np.hypot(b[0], b[1]-16)
    if r >= R: return b, False
    return A([b[0]*R/(r+1e-6), 16+(b[1]-16)*R/(r+1e-6), b[2]]), True


class Nuno:
    def __init__(s, V, nm):
        s.th = np.arange(RETSU)*2*np.pi/RETSU; v = V[nm == 'skirt']; s.c = A([0, 8.]); a = np.arctan2(v[:, 0], -(v[:, 1]-s.c[1])); r = np.hypot(v[:, 0], v[:, 1]-s.c[1]); X = np.zeros((RETSU, 4, 3))      # 角度 0=前, +=本人の左
        for i, t in enumerate(s.th):
            for j, z in enumerate(TAKASA): d = np.abs((a-t+np.pi) % (2*np.pi)-np.pi); w = np.exp(-(d/.16)**2-((v[:, 2]-z)/14)**2)+1e-9; q = (w*r).sum()/w.sum(); X[i, j] = [np.sin(t)*q, s.c[1]-np.cos(t)*q, z]
        s.X = X; s.names = [f'Suka{q}{j}' for q in 'LR' for j in (0, 1)]; s.names = [f'Suso{i}_{j}' for i in range(RETSU) for j in range(3)]+s.names; s.L = np.linalg.norm(np.diff(X, axis=1), axis=2)
        s.wd = np.linalg.norm(np.roll(X, -1, 0)-X, axis=2); s.R0 = frame(np.diff(X, axis=1), (np.roll(X, -1, 0)-np.roll(X, 1, 0))[:, 1:]); s.S = {}
        s.par = {q: 'Chest' for q in SUKA}
        if SODE:
            for q, g in (('SukaL', 1), ('SukaR', -1)): t, b = A(SODE[1])*[g, 1, 1], A(SODE[2])*[g, 1, 1]; s.S[q] = A([t, (t+b)/2, b]); s.par[q] = SODE[0]+q[-1]
        for q, ps in {} if SODE else SUKA.items(): u = V[np.isin(nm, ps)]; top, bot = u[u[:, 2] > u[:, 2].max()-6].mean(0), u[u[:, 2] < u[:, 2].min()+6].mean(0); s.S[q] = A([top, (top+bot)/2, bot])
        s.x = None; s.sx = {}; s.clock = 0.; s.root = None

    def weights(s, V, nm, W, names, kind=None):
        ix = {n: i for i, n in enumerate(names)}; m = np.isin(nm, ('skirt', 'skirt_in')) | (kind == 'skirt' if kind is not None else False); P = V[m]; a = np.arctan2(P[:, 0], -(P[:, 1]-s.c[1])) % (2*np.pi)/(2*np.pi/RETSU); i0 = np.floor(a).astype(int) % RETSU; f = a-np.floor(a); z = P[:, 2]; W[m] = 0
        h1 = 1-ss(z, TAKASA[1]-MARU[0], TAKASA[1]+MARU[0]); h2 = 1-ss(z, TAKASA[2]-MARU[1], TAKASA[2]+MARU[1]); h0 = 1-ss(z, TAKASA[0]-18, TAKASA[0]+1); J_ = [h0*(1-h1), h1*(1-h2), h2]; k = np.flatnonzero(m); W[k, ix['Hips']] = 1-h0
        for i, w in ((i0, 1-f), ((i0+1) % RETSU, f)):
            for j in range(3): np.add.at(W, (k, [ix[f'Suso{b}_{j}'] for b in i]), w*J_[j])
        if SODE:      # 袂：腕の芯から袋の側へ離れるほど、揺れる骨へ渡す
            for q, sg in (('SukaL', 1), ('SukaR', -1)):
                m = np.flatnonzero((kind == 'sleeve') & (V[:, 0]*sg > 0)); P = V[m]*[sg, 1, 1]; e = np.interp(P[:, 2], [470, 620], [1, 0]); C = A([136.2, 13.1, 595.8]); u = P-C-((P-C) @ A(SODE[3]))[:, None]*A(SODE[3]); g = ss(u @ A(SODE[4]), 8, 66)*(((P-C) @ A(SODE[3])) > -30)*ss(-P[:, 2], -600, -560); t, _, b = s.S['SukaL']; h = ss((P-t) @ nz(b-t)/np.linalg.norm(b-t), .3, .72); W[m] *= (1-g)[:, None]; W[m, ix[q+'0']] = g*(1-h); W[m, ix[q+'1']] = g*h
        for q, ps in {} .items() if SODE else SUKA.items():
            m = np.isin(nm, ps); z = V[m][:, 2]; t, md, _ = s.S[q][:, 2]; g = 1-ss(z, t-16, t-2); h = 1-ss(z, md-14, md+14); W[m] = W[m]*(1-g)[:, None]; W[m, ix[q+'0']] = g*(1-h); W[m, ix[q+'1']] = g*h

    def step(s, D, P, J, dt, vel=(0, 0, 0), sub=4):
        """D, P: 体の骨の回りと位置, J: 休みの位置, vel: 走る速さ（u/s、体の座標）。揺れる骨の D, P を足す"""
        Rh, Ph = D['Hips'], P['Hips']; vel = A(vel, float); s.clock += dt; h = dt/sub; X = (s.X-J['Hips']) @ Rh.T+Ph; yw = np.arctan2(Rh[1, 0], Rh[0, 0]); c, q = np.cos(yw), np.sin(yw); Ry = A([[c, -q, 0], [q, c, 0], [0, 0, 1]]); r0 = np.diff(s.X, axis=1)
        a, b = r0 @ Rh.T, r0 @ Ry.T; g = nz(a*(1-A(TARE)[None, :, None])+b*A(TARE)[None, :, None])*s.L[..., None]      # 戻る先の向き
        caps = []; o0 = np.stack([np.sin(s.th), -np.cos(s.th), 0*s.th], 1)      # 列ごとの、外向き
        for n0, n1, r1, r2 in ASHI:
            for k in 'LR':
                A0, B0 = J[n0+k], J[n1+k]; e = B0-A0; l0 = nz((J['Shin'+k]-J['Thigh'+k]) @ Rh.T); l1 = nz(P['Shin'+k]-P['Thigh'+k]); Q = rotv(l0, l1) @ Rh; lm = []; Q2 = rotv(nz(e @ Rh.T), nz(P[n1+k]-P[n0+k])) @ Rh; bk = o0[:, 1] > .3      # 後ろの列は、すねの向き（後ろへ蹴った足の上に、布が乗る）      # 外向きは、ももと一緒に回す（すねも、ももの向き。すねで回すと、膝を曲げた時に前の布が下へ引かれる。ももが上がれば、前の布の「外」は上になる）
                for g_ in (0, 1):
                    o_ = nz(o0+np.roll(o0, -1, 0)*g_)
                    for f in FU:
                        y = s.X[:, :-1]+(s.X[:, 1:]-s.X[:, :-1])*f; y = (y+np.roll(y, -1, 0))/2 if g_ else y; u = np.clip((y-A0) @ e/(e @ e), 0, 1); w = y-A0-u[..., None]*e; lm.append((np.where(bk[:, None], o_ @ Q2.T, o_ @ Q.T), f, g_, np.linalg.norm(w, axis=2)-1.))      # 休みで近い所は、休みの近さまで
                caps.append((P[n0+k], P[n1+k], r1, r2, lm, np.where(bk, .9, SUNE) if n0 == 'Shin' else 1.01))
        for k, sg in (('L', 1), ('R', -1)) if KUTSU else ():      # 後ろへ蹴った足や、踏み出したつま先が、裾を突き抜けないように。押す向きは、腰から見た列の外向き
            A0, B0 = A(KUTSU[0])*[sg, 1, 1], A(KUTSU[1])*[sg, 1, 1]; e = B0-A0; lm = []; to = lambda q: P['Foot'+k]+D['Foot'+k] @ (q-J['Foot'+k])
            for g_ in (0, 1):
                o_ = nz(o0+np.roll(o0, -1, 0)*g_)
                for f in FU: y = s.X[:, :-1]+(s.X[:, 1:]-s.X[:, :-1])*f; y = (y+np.roll(y, -1, 0))/2 if g_ else y; u = np.clip((y-A0) @ e/(e @ e), 0, 1); lm.append((o_ @ Ry.T, f, g_, np.linalg.norm(y-A0-u[..., None]*e, axis=2)-1.))
            caps.append((to(A0), to(B0), KUTSU[2], KUTSU[3], lm, 1.01))
        lim = np.repeat(np.radians(A(KAGIRI))[None], RETSU, 0)      # ももが上がった側の前の列は、ももに沿う所まで緩める（裾の節は緩めない）
        for k, sg in (('L', 1), ('R', -1)): d = nz(P['Shin'+k]-P['Thigh'+k]); a_ = np.arccos(np.clip(-d[2], -1, 1))+np.radians(8); g_ = (o0[:, 0]*sg > -.45) & ((o0 @ Rh.T) @ (d*[1, 1, 0]) > -.05); lim[g_, :2] = np.maximum(lim[g_, :2], min(a_, np.radians(112)))
        for k, sg in (('L', 1), ('R', -1)):      # 後ろへ蹴った足の側は、裾の限りも緩める
            d = nz(P['Foot'+k]-P['Shin'+k]); a_ = np.degrees(np.arccos(np.clip(-d[2], -1, 1))); g_ = (o0[:, 1] > .3) & (o0[:, 0]*sg > -.45) & (d @ (Rh @ A([0, 1., 0])) > 0); lim[g_, 2] = np.maximum(lim[g_, 2], np.radians(min(a_, 78.)))
        oh = nz(o0 @ Rh.T*[1, 1, 0])      # 布が体の方へ折れ返らないようにする向き
        if s.x is None: s.x = X[:, :1]+np.cumsum(g, 1); s.v = np.zeros_like(s.x); s.p = X[:, 0].copy(); s.yaw = yw, Ph.copy()
        dy = (yw-s.yaw[0]+np.pi) % (2*np.pi)-np.pi; o_ = s.yaw[1]
        for j in range(3): a_ = dy*HINERI[j]; r_ = A([[np.cos(a_), -np.sin(a_), 0], [np.sin(a_), np.cos(a_), 0], [0, 0, 1]]); s.x[:, j] = (s.x[:, j]-o_) @ r_.T+o_; s.v[:, j] = s.v[:, j] @ r_.T
        s.yaw = yw, Ph.copy(); p0 = s.p; x, v = s.x, s.v; ks, cs = A(MODORI)[None, :, None], A(TEIKOU)[None, :, None]; fl = 1+.5*np.sin(s.clock*6.1+s.th*1.7)+.3*np.sin(s.clock*10.7+s.th*3.1); F = -vel*WIND*fl[:, None, None]
        def osu(y, top, j):      # 脚：布の節の先・真ん中・となりの列との間を、脚の表側へ。どれだけ深く入っても、必ず表へ戻る
            for A0, B0, r1, r2, lm, um in caps:
                e = B0-A0
                for o_, f, g_, l_ in lm:
                    q = top+(y[:, j]-top)*f; q = (q+np.roll(q, -1, 0))/2 if g_ else q; u = np.clip((q-A0) @ e/(e @ e), 0, 1); w = q-A0-u[:, None]*e; t = (w*o_).sum(1); lt = np.linalg.norm(w-t[:, None]*o_, axis=1); rr = np.minimum(r1+(r2-r1)*u, l_[:, j]); t = np.clip(np.sqrt(np.maximum(rr*rr-lt*lt, 0))-t, 0, None)*(lt < rr)*(u < um); t = np.minimum(t, 30.)[:, None]*o_/f
                    y[:, j] += t
                    if g_: y[:, j] += np.roll(t, 1, 0)
        for it in range(sub):
            p = p0+(X[:, 0]-p0)*(it+1)/sub; up = np.concatenate([p[:, None], x[:, :-1]], 1); v = (v+(F+(up+g-x)*ks)*h)*np.exp(-cs*h); y = x+v*h
            for _ in range(3):
                for j in range(3):
                    top = p if j == 0 else y[:, j-1]; d = nz(y[:, j]-top); y[:, j] = top+d*s.L[:, j, None]
                    osu(y, top, j)
                    e = np.roll(y[:, j], -1, 0)-y[:, j]; n = np.linalg.norm(e, axis=1); wd = s.wd[:, j+1]; t = n-np.clip(n, wd*.42, wd*HIROGARI[j]); e = e/(n[:, None]+1e-6)*t[:, None]*.5; y[:, j] += e; y[:, j] -= np.roll(e, 1, 0)
                    d = nz(y[:, j]-top); u = (d*oh).sum(1); d = nz(d+oh*np.maximum(-.3-u, 0)[:, None]); ca = np.cos(lim[:, j]); m = -d[:, 2] < ca; hv = nz(d*[1, 1, 0]); d = np.where(m[:, None], hv*np.sqrt(1-ca*ca)[:, None]-ca[:, None]*A([0, 0, 1.]), d); y[:, j] = top+d*s.L[:, j, None]
            if SHIAGE:      # 幅と角度の決まりで少し戻された分を、もう一度押し出す
                for j in range(3):
                    top = p if j == 0 else y[:, j-1]; osu(y, top, j)
                    if KUTSU: d = y[:, j]-top; y[:, j] = top+d*np.minimum(1, s.L[:, j]*1.1/(np.linalg.norm(d, axis=1)+1e-6))[:, None]      # 足に押されても、布は1割しか伸びない
            y[..., 2] = np.maximum(y[..., 2], JI)      # 地面の下へは行かない（裾は床に広がる）
            nv = (y-x)/h; m0, m1 = np.linalg.norm(nv, axis=2), np.linalg.norm(v, axis=2); v = nv*np.minimum(1, (m1+1e-6)/(m0+1e-6))[..., None]; x = y
        s.x, s.v, s.p = x, v, X[:, 0].copy(); N = np.concatenate([X[:, :1], x], 1); R = frame(np.diff(N, axis=1), (np.roll(N, -1, 0)-np.roll(N, 1, 0))[:, 1:]) @ np.swapaxes(s.R0, -1, -2)
        for i in range(RETSU):
            for j in range(3): D[f'Suso{i}_{j}'], P[f'Suso{i}_{j}'] = R[i, j], N[i, j]
        # スカーフ：胸に下がる二節の振り子。胸の内へは入らない
        Rc = D['Chest']; out = Rc @ A([0, -1., 0]); yc = np.arctan2(Rc[1, 0], Rc[0, 0]); c, q = np.cos(yc), np.sin(yc); Ry = A([[c, -q, 0], [q, c, 0], [0, 0, 1]])
        Rb, Pb, Yb = Rc, P['Chest'], Ry
        if SODE: cl = (N-P['Hips']) @ Yb; cr = np.hypot(cl[..., 0], cl[..., 1]-16)+22.      # 袂が当たる、いまの袴の表面：列ごとの高さと半径
        for q_, Q in s.S.items():
            pa = s.par[q_]; Rc = D[pa]; top = P[pa]+Rc @ (Q[0]-J[pa]); fr = pa == 'Chest'; w_ = .65 if fr else TATE
            for j in (0, 1):
                n = f'{q_}{j}'; L = Q[j+1]-Q[j]; l = np.linalg.norm(L); a = nz(Rc @ L); o = (a @ out)-.03; r = nz(a*(1-w_)+(Ry @ nz(L))*w_)
                if n not in s.sx: s.sx[n] = [top+r*l, np.zeros(3), top]
                x, v, p0 = s.sx[n]
                for it in range(sub):
                    p = p0+(top-p0)*(it+1)/sub; v = (v+((p+r*l-x)*(110., 70.)[j]-vel*1.3*fl[j])*h)*np.exp(-(7., 6.)[j]*h); d = nz(x+v*h-p); e = d @ out
                    if fr and e < o: d = nz(d+out*(o-e))
                    if not fr:      # 袂は、垂れる向きから FURE 度までしか振れない
                        o_ = d @ r
                        if o_ < FURE[0]: d = r*FURE[0]+nz(d-r*o_)*FURE[1]
                    if not fr:      # 袂は、腰と袴の中へ入れない
                        b_ = (p+d*l-P['Hips']) @ Yb; b_, hit = omote(b_, cl, cr); d = nz(P['Hips']+Yb @ b_-p) if hit else d; b_ = (p+d*l-P['Hips']) @ Yb; k_ = max(MI[4]-485.-b_[2], 0); ra, rb = MI[0]+MI[2]*k_, MI[1]+MI[3]*k_; r_ = np.hypot(b_[0]/ra, (b_[1]-16)/rb)
                        if r_ < 1 and b_[2] < 45: b_[:2] = (b_[0]/r_, 16+(b_[1]-16)/r_); d = nz(P['Hips']+Yb @ b_-p)
                    y = p+d*l; nv = (y-x)/h; v = nv*min(1, (np.linalg.norm(v)+1e-6)/(np.linalg.norm(nv)+1e-6)); x = y
                s.sx[n] = [x, v, top]; D[n] = rotv(a, nz(x-top)) @ Rc; P[n] = top; top = x
        return D, P

    def rest(s, n):
        if n[:4] == 'Suso': i, j = n[4:].split('_'); return s.X[int(i), int(j)]
        return s.S[n[:-1]][int(n[-1])]
