"""陽子の目の骨：片目に3本（目玉 Eye・上まぶた LidU・下まぶた LidD）。点ごとの重みを決め、瞬きと視線を動かす。
作る： WORK=… python tools/yoko_me.py   → $WORK/yoko_me.npz（重み）と tools/yoko_me.json（骨の軸と動く量。ゲーム側も同じ式で動かす）
使う： import yoko_me; V2 = yoko_me.pose(V, blink=0..1（負は見開き）, yaw=度（+は本人の左へ）, pitch=度（+は上へ）)
"""
import os, sys, json; ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, ROOT+'/tools')
import numpy as np, yoko_sk as Y, yoko_head as H
from scipy.ndimage import gaussian_filter1d as gf
A = np.array; Q = Y.Q; ss = lambda x, a, b: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1)); FN = ROOT+'/tools/yoko_me.json'
VV = lambda z: 137+(905-z)/Q; ZZ = lambda v: 905-(np.asarray(v, float)-137)*Q


def height(V, F, a0=8., a1=66., v0=236., v1=300., n=10):
    """正面から見た一番手前の深さ（y、px）。穴は nan"""
    from sculpt import raster
    w, h = int((a1-a0)*n), int((v1-v0)*n); xy = np.c_[(V[:, 0]/Q-a0)*n, (VV(V[:, 2])-v0)*n]; z, _, f = raster(xy.astype(float), (V[:, 1]/Q).astype(float), F.astype(np.int32), np.zeros((len(V), 1)), w, h); return np.where(f >= 0, z, np.nan)


# 絵の中の目の縁（px）。穴の外の、肌に描いた目頭・目じりまで含める
TOP = A([(17.2, 276.2), (19.4, 272.6), (21.2, 269.8), (23.2, 267.4), (25.5, 265.6), (29, 264.4), (34, 263.9), (40, 265.), (45, 266.9), (48, 269.), (50, 270.4), (52.6, 271.4)]); LOW = A([(17.2, 276.4), (22.5, 276.), (30, 276.), (36, 276.3), (42, 276.2), (45, 275.3), (48, 273.4), (50, 272.), (52.6, 271.5)])
top = lambda a: np.interp(a, *TOP.T); low = lambda a: np.interp(a, *LOW.T)


def axis(b, s): return A([np.cos(b), s*np.sin(b), 0.])
def turn(u, g):
    g = np.radians(g); K = A([[0, -u[2], u[1]], [u[2], 0, -u[0]], [-u[1], u[0], 0]]); return np.eye(3)+np.sin(g)*K+(1-np.cos(g))*(K @ K)


def build(npz):
    K = np.load(npz); V, F, names, part, fp = K['V'].astype(float), K['F'], list(K['names']), K['part'], K['fpart']; ih = names.index('head'); a, v, y = np.abs(V[:, 0])/Q, VV(V[:, 2]), V[:, 1]/Q; W = {k: np.zeros(len(V)) for k in ('E', 'U', 'D')}; sd = np.where(V[:, 0] >= 0, 1, -1); a = H.modosu(a, sd)
    fh = F[fp == ih]; fh = fh[(V[fh][:, :, 1].max(1) < -18)]; H_ = height(V, fh); at = np.linspace(18, 52.6, 140); yt = A([np.nanmin(H_[max(int((q-236)*10)-14, 0):int((q-236)*10)-1, int((x-8)*10)]) for x, q in zip(at, top(at))]); yt = gf(yt, 3)      # 縁のすぐ上の肌の深さ
    up = .14; gap = low(at)-top(at); G = gap.max(); m = (at > 24) & (at < 50); k = float(os.environ.get('KATA', .28)); c = np.median(yt[m]-k*at[m]); b = np.arctan(k); R = 12.5      # 軸は、まぶたの縁が顔に沿って後ろへ回る向きに傾ける
    d = dict(up=up*G, b=float(b), c=[0., float((c+R)*Q), float(ZZ(270.5))]); cen = A(d['c']); u = axis(b, 1); P0 = np.c_[at*Q, yt*Q, ZZ(top(at))]; goal = ZZ(low(at)-up*gap+1.1*ss(gap, 0, 3)); need = P0[:, 2]-goal
    for ph in np.arange(20, 90, .5):
        q = (P0-cen) @ turn(u, ph).T+cen; full = P0[:, 2]-q[:, 2]; w = np.clip(need/np.maximum(full, 1e-6), 0, 9)
        if w[(at > 21) & (at < 51)].max() <= 1: break
    w = gf(np.clip(w, 0, 1), 2)*(1-ss(at, 51.5, 52.6))*ss(at, 18, 18.8); d['phi'] = float(ph); print('軸の傾き', np.degrees(b).round(1), '回る角度', ph, '縁の重み', w[::14].round(2))
    e_ = lambda x: np.interp(x, np.r_[at[0]-.5, at, at[-1]+.5], np.r_[0, w, 0]); hd = (part == ih) & (V[:, 1] < -18) & (a > 17) & (a < 54); T, L = top(a), low(a); s_ = np.clip((v-T)/np.maximum(L-T, .5), 0, 1); hi = np.clip((T-v)/13., 0, 1); wv = np.where(v < T, (1-hi)**1.5*(1-ss(hi, .8, 1)), 1-s_)      # 縁の上は、眉へ向けて動きを消す。縁と縁の間に描いた目頭は、線になるまでたたむ
    hu = hd & (v > 236) & (v < L+.3); ins = hd & (H_[np.clip(((v-236)*10).astype(int), 0, H_.shape[0]-1), np.clip(((a-8)*10).astype(int), 0, H_.shape[1]-1)] < y-1.2); upr = v < T*.5+L*.5; wv = np.where(ins & upr, np.where(v < T+2.5, 1., wv), wv); W['U'][hu] = (e_(a)*wv)[hu]
    g_ = np.interp(a, at, gap/G); W['D'][hd] = (g_*np.where(v > L, 1-ss(v-L, .6, 11), 0)+g_*np.where(v <= L, s_, 0))[hd]
    mt = np.isin(part, [names.index(x) for x in ('matsuge_L', 'matsuge_R')]); W['U'][mt] = e_(a[mt])
    for x in ('eye_L', 'eye_R'): W['E'][part == names.index(x)] = 1
    t_ = W['U']+W['D']; f = np.maximum(t_, 1); W['U'] /= f; W['D'] /= f; d['ex'] = [32.*Q, 34.6*Q]; d['e'] = [32.*Q, (-73.9+R)*Q, float(ZZ(269.6))]; return d, W, sd


def eye_move(d, yaw, pitch, s):
    """目玉：中心で回し、目頭・目じりがまぶたを突き抜けない分だけ奥へ下げる"""
    out = yaw*s; back = d['bo']*max(out, 0)+d['bi']*max(-out, 0)+d['bp']*abs(pitch); yr = yaw if out > 0 else yaw*.45; return turn(A([0, 0, 1.]), yr) @ turn(axis(d['b'], s), -pitch), A([d['ex'][s < 0]*s, *d['e'][1:]]), A([12.5*Q*np.sin(np.radians(yaw-yr)), back*Q, 0])      # 鼻の方を見る目は、半分は横へずらす（回すと目じり側が前へ突き出る）


def pose(V, blink=0., yaw=0., pitch=0., rig=None, right=None):
    """blink は両目（right を渡すと本人の右目だけ別）。まぶたは視線の上下にも少しついて行く"""
    d, W, sd = rig or load(); o = V.copy()
    for s in (1, -1):
        b = blink if s > 0 or right is None else right; k = sd == s; lid = float(np.clip(b-(1-max(b, 0))*pitch*.012, -.2, 1)); Ru = turn(axis(d['b'], s), d['phi']*lid); c = A(d['c']); D = np.zeros_like(V)
        i = (W['U'] > 0) & k; D[i] += W['U'][i][:, None]*((V[i]-c) @ Ru.T+c-V[i]+A([0, -.9*Q*np.clip(lid, 0, 1), 0])); i = (W['D'] > 0) & k; D[i] += W['D'][i][:, None]*A([0, -1.*Q*max(lid, 0), d['up']*Q*max(lid, 0)])
        i = (W['E'] > 0) & k; R, c, t = eye_move(d, yaw, pitch, s); D[i] = (V[i]-c) @ R.T+c+t-V[i]+A([0, 2.4*Q*np.clip(lid, 0, 1)**2, 0]); o[k] += D[k]
    return o


def load():
    k = np.load(os.environ['WORK']+'/yoko_me.npz'); return json.load(open(FN)), {x: k[x] for x in 'EUD'}, k['sd']


def iris(face, s):
    """正面の絵から、黒目の中心と大きさを測る（下と横の縁：内が黒く、外が白い所）"""
    g = np.radians(np.r_[np.arange(-10, 61, 5), np.arange(120, 191, 5)]); L = lambda r, a, v: face.at(face.F, Y.HF+s*(a+r*np.cos(g)), v+r*np.sin(g), face.f0).mean(1); best = max(((L(r+.9, a, v)-L(r-.6, a, v)).clip(-40, 70).mean(), a, v, r) for a in np.arange(29, 36, .4) for v in (269.4, 269.8, 270.2) for r in (7.1, 7.4)); return best[1:]


def paint(face, x, z):
    """目玉の絵：見えている所は正面の絵のまま。まぶたの下は、黒目の続きと白目を描き足す（動かした時に、まぶたの絵が出ないように）"""
    out = np.zeros((len(x), 3))
    for s in (1, -1):
        k = np.where(x >= 0, 1, -1) == s
        if not k.any(): continue
        a, v = np.abs(x[k])/Q, VV(z[k]); at = lambda a_, v_: face.at(face.F, Y.HF+s*a_, v_, face.f0); ca, cv_, r = iris(face, s); c = at(a, v); rr = np.hypot(a-ca, v-cv_); g = np.radians(np.r_[np.arange(-5, 50, 5), np.arange(130, 186, 5)]); pr = np.stack([np.median(at(ca+q*np.cos(g), cv_+q*np.sin(g)), 0) for q in np.arange(0, 9.1, .25)]); ir = np.stack([np.interp(rr, np.arange(0, 9.1, .25), pr[:, j]) for j in range(3)], 1)
        ac = np.clip(a, 19.6, 49.); wh = at(ac, np.clip(v, top(ac)+.7, low(ac)-.5)); e = ss(rr, r+.1, r+.9)[:, None]; a0, a = a, H.modosu(a, s); at_ = at; at = lambda a_, v_: at_(H.zure(a_, s), v_); ca0, ca = ca, float(H.modosu(A([ca]), s)[0]); ac = np.clip(a, 18.6, 49.); wh = at(ac, np.clip(v, top(ac)+.7, low(ac)-.5)); side = at(np.where(ac > ca, np.maximum(ac, ca+r+1.6), np.minimum(ac, ca-r-1.2)), np.clip(v, 268.5, 274.)); down = ss(v-low(a), -.8, .6)[:, None]*(np.abs(a-ca) < r+1.6)[:, None]; wh = wh*(1-down)+side*down; base = ir*(1-e)+wh*e      # 見えない所は、縁の色をそのまま外へ延ばす
        see = ss(v-top(a), -.6, .4)*ss(low(a)-v, -.4, .5)*ss(a, 16.6, 17.6)*(1-ss(a, 49.5, 51.5)); out[k] = c*see[:, None]+base*(1-see[:, None]); print('黒目', s, round(ca0, 1), round(cv_, 1), round(r, 1))
    return out


def pierce(V, d, W, sd, npz, **kw):
    """目玉がまぶたより前へ出ている量（px）。出ていなければ負"""
    K = np.load(npz); F, fp, nm = K['F'], K['fpart'], list(K['names']); o = pose(V, rig=(d, W, sd), **kw); fh = F[fp == nm.index('head')]; fh = fh[V[fh][:, :, 1].max(1) < -18]; r = []; ac, vc = np.meshgrid(8+(np.arange(580)+.5)/10, 236+(np.arange(640)+.5)/10); ax = ac      # 穴の内側の壁は数えない
    for s, x in ((1, 'eye_L'), (-1, 'eye_R')):
        ac = H.modosu(ax, s); hole = (ac > 17.) & (ac < 50) & (vc > top(ac)-.9) & (vc < low(ac)+.7) if kw.get('blink', 0) <= 0 else (vc > low(ac)-3) & (vc < low(ac)+.7); P = o*A([s, 1, 1]); a = height(P, fh); b = height(P, F[fp == nm.index(x)]); b[hole] = np.nan; r.append(np.nanmax(a-b)); i = np.unravel_index(np.nanargmax(a-b), a.shape); r.append((round(8+i[1]/10, 1), round(236+i[0]/10, 1)))
    return r


if __name__ == '__main__':
    npz = os.environ['WORK']+'/yoko_parts.npz'; d, W, sd = build(npz); V = np.load(npz)['V'].astype(float); d.update(bo=0., bi=0., bp=0.); f = lambda **k: pierce(V, d, W, sd, npz, **k)[0]; b0 = f(); print('動かす前の突き抜け', round(b0, 2))
    for key, kw in (('bo', dict(yaw=12.)), ('bi', dict(yaw=-12.)), ('bp', dict(pitch=8.))): x = f(**kw); d[key] = max(x-max(b0, -.1), 0)/max(abs(list(kw.values())[0]), 1); print(kw, '突き抜け', round(x, 2), '→', round(f(**kw), 2))
    for t in (.25, .5, .75, 1.): print('瞬き', t, '突き抜け', pierce(V, d, W, sd, npz, blink=t))
    np.savez(os.environ['WORK']+'/yoko_me.npz', sd=sd, **W); d = {k: A(x, float).round(5).tolist() for k, x in d.items()}; json.dump(d, open(FN, 'w')); print(json.dumps(d), {k: int((x > 0).sum()) for k, x in W.items()})
