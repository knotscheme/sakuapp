"""陽子の顔の絵：設計図の正面と横顔を、頭の形へ写す。頭の網は一段細かくしてなめらかにする"""
import os, sys, numpy as np, cv2
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import yoko_sk as Y, yoko_head as H
from kaihatsu_head import ss, fill, front, tris
from scipy.ndimage import map_coordinates as mc
A = np.array; Q = Y.Q; U4 = 4; ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def subdiv(X, F, uv, UV):
    """四角の網を一段細かく、なめらかに（カトマル・クラーク）。絵の座標は角ごとにまっすぐ割る"""
    n = len(X); E = np.sort(np.stack([F, np.roll(F, -1, 1)], 2).reshape(-1, 2), 1); e, inv, cnt = np.unique(E, axis=0, return_inverse=True, return_counts=True); ei = inv.reshape(F.shape); fp = X[F].mean(1); m = (X[e[:, 0]]+X[e[:, 1]])/2; sf = np.zeros_like(m); np.add.at(sf, ei.ravel(), np.repeat(fp, 4, 0)); b = cnt < 2; ep = np.where(b[:, None], m, (m*2+sf)/4)
    val = np.bincount(e.ravel(), minlength=n)[:, None]; R = np.zeros_like(X); np.add.at(R, e[:, 0], m); np.add.at(R, e[:, 1], m); fc = np.zeros_like(X); np.add.at(fc, F.ravel(), np.repeat(fp, 4, 0)); nf = np.bincount(F.ravel(), minlength=n)[:, None]; vp = np.where(val > 0, (fc/np.maximum(nf, 1)+2*R/np.maximum(val, 1)+(val-3)*X)/np.maximum(val, 1), X)
    bv = np.zeros(n, bool); bv[e[b].ravel()] = 1; r = np.zeros_like(X); c = np.zeros(n); np.add.at(r, e[b][:, 0], m[b]); np.add.at(r, e[b][:, 1], m[b]); np.add.at(c, e[b].ravel(), 1); vp[bv] = (r[bv]/c[bv][:, None]+X[bv])/2
    P = np.r_[vp, ep, fp]; a = F; ab = n+ei; da = np.roll(ab, 1, 1); f = n+len(e)+np.arange(len(F)); G = np.stack([a, ab, np.repeat(f[:, None], 4, 1), da], 2).reshape(-1, 4); q = uv[UV]; qm = (q+np.roll(q, -1, 1))/2; qf = np.repeat(q.mean(1, keepdims=True), 4, 1); C = np.stack([q, qm, qf, np.roll(qm, 1, 1)], 2).reshape(-1, 4, 2); return P, G, C


class Face:
    def __init__(s):
        im = cv2.imread(f'{ROOT}/art/raw/yoko_head.jpg'); s.raw = im.astype(np.float32); f = im[100:420, 20:340]; d = im[100:420, 690:1010]; s.f0, s.s0 = (20, 100), (690, 100); up = lambda i: cv2.resize(i, None, fx=U4, fy=U4, interpolation=cv2.INTER_CUBIC).astype(np.float32); s.F, s.S = up(f), up(d)
        for k in 'FS': i = getattr(s, k); i = np.clip(i+.55*(i-cv2.GaussianBlur(i, (0, 0), 3.2)), 0, 255); i = cv2.bilateralFilter(i, 7, 9, 5); setattr(s, k, i)
        yy, xx = np.mgrid[0:s.F.shape[0], 0:s.F.shape[1]]/U4; s.X, s.V = xx+20+.375*0, yy+100; s.Xs = xx+690; s.mf = s.front_mask(); s.ms = s.side_mask(); s.seed(); s.f = s.blend(s.F, s.mf, 13); s.s = s.blend(s.S, s.ms, 13); s.fl, s.sl = s.low(s.f), s.low(s.s); s.brow()
        v = s.V[:, 0]; g = lambda i, ok: np.stack([np.interp(v, v[ok.sum(1) > 6], ((i*ok[..., None]).sum(1)/np.maximum(ok.sum(1), 1)[:, None])[ok.sum(1) > 6, c]) for c in range(3)], 1); r = []
        for a, b in ((-56, -42), (42, 56)): q = g(s.f, (s.X-Y.HF > a) & (s.X-Y.HF < b))/g(s.s, (s.Xs > 762) & (s.Xs < 776)); r.append(np.clip(cv2.GaussianBlur(q.astype(np.float32), (1, 0), sigmaX=.1, sigmaY=60), .88, 1.14))
        s.gain = r
    def seed(s):
        """絵に肌が見えない所（額の奥・首・こめかみの奥）は、見えている肌の色から始める"""
        med = lambda i, m: np.median(i[m & s.warm(i)], 0); u, v = s.X-Y.HF, s.V; fh = med(s.F, (np.abs(u) < 32) & (v > 214) & (v < 243) & (s.F[..., 2] > 185)); ch = med(s.F, (np.abs(u) > 30) & (np.abs(u) < 46) & (v > 290) & (v < 320)); s.neck = med(s.F, (np.abs(u) < 26) & (v > 380) & (v < 396))*.35+ch*.95*.65; s.skin = ch; fh = fh*.4+ch*.6*.99; print('額', fh.round(), '頬', ch.round(), '首', s.neck.round())
        for i, m, a, b in ((s.F, s.mf, v < 226, fh), (s.S, s.ms, v < 226, fh), (s.F, s.mf, (v > 388), s.neck), (s.S, s.ms, (v > 392), s.neck), (s.S, s.ms, ((s.Xs > 806) | (s.Xs > 782) & (v < 258)) & (v > 226) & (v < 345), ch*.95), (s.F, s.mf, (np.abs(u) > 66) & (v > 226) & (v < 340), ch*.93)): i[a] = b; m |= a
    def warm(s, i): return (i[..., 2] > 112) & (i[..., 2]-i[..., 0] > 12)
    def clean(s, i, lo=158):
        """肌だけの所：明るく、細い髪の線が通っていない"""
        g = cv2.GaussianBlur(i.mean(2).astype(np.float32), (0, 0), 1.5); hat = cv2.morphologyEx(g, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (41, 41)))-g; return s.warm(i) & (i[..., 2] > lo) & (hat < 9)
    def blend(s, i, ok, w):
        e = (((np.abs(s.X-Y.HF)-35.5)/21)**2+((s.V-271.5)/12)**2 < 1)*1. if i is s.F else (((s.Xs-753)/19)**2+((s.V-271)/11)**2 < 1)*1.; e = cv2.GaussianBlur(e.astype(np.float32), (0, 0), 11); k = np.clip(cv2.distanceTransform(ok.astype(np.uint8), cv2.DIST_L2, 5)/w, 0, 1); k = (ss(k, 0, 1)*np.maximum(np.where(s.V < 240, 1, ss(s.V, 256, 270)), e))[..., None]; o = i*k+fill(i, ok.astype(np.float32), 9)*(1-k)
        u, v = (np.abs(s.X-Y.HF), s.V) if i is s.F else (s.Xs, s.V); fm = np.maximum(e, (1-ss(u, 22, 31))*ss(v, 262, 270)*(1-ss(v, 354, 366)) if i is s.F else (1-ss(u, 764, 774))*ss(v, 262, 270)*(1-ss(v, 354, 366)))[..., None]; b = cv2.GaussianBlur(o.astype(np.float32), (0, 0), 15); return o*fm+b*(1-fm)      # 目・鼻・口のほかは、髪の消し跡が残らないようにならす
    def low(s, i): return cv2.GaussianBlur(i.astype(np.float32), (0, 0), 26)
    def front_mask(s):
        """正面で、肌として使ってよい所。髪・背景・あごの輪郭線は使わない"""
        u, v = s.X-Y.HF, s.V; e = np.interp(v, [255, 290, 312, 330, 345, 358, 368, 373], [60, 59, 56, 50, 41.5, 29, 15, 3]); ok = s.warm(s.F) & (np.abs(u) < e-1.5) & (v < 361); hair = cv2.dilate((~s.clean(s.F)).astype(np.uint8), np.ones((19, 19))).astype(bool); ok &= ~hair
        keep = (((np.abs(u)-35.5)/19.5)**2+((v-270.5)/12.5)**2 < 1) & (v > 258.5) | (np.abs(u) < 27) & (v > 286) & (v < 356); keep |= (np.abs(u) < 14) & (v > 264) & (v < 290) | (np.abs(u) < 52) & (v > 260) & (v < 302); ok |= keep; ok &= (v > 259+0*u); ok &= ~((np.abs(u) > 44) & (v < 262)); return ok
    def side_mask(s):
        u, v = s.Xs, s.V; ok = s.warm(s.S); hair = cv2.dilate((~s.clean(s.S, 170)).astype(np.uint8), np.ones((21, 21))).astype(bool); ok &= ~hair; keep = (((u-753)/18)**2+((v-270)/11)**2 < 1) | (u > 722) & (u < 762) & (v > 300) & (v < 350); ok &= u < 822; ok |= keep; ok &= (v > 257)
        red = (s.S[..., 2] > 1.75*s.S[..., 1]) & (u > 800); ok &= ~cv2.dilate(red.astype(np.uint8), np.ones((17, 17))).astype(bool); ok &= ~((v > 338) & (u > 798) & (v > 330+(u-798)*0)); prof = np.interp(v, *A(H.PROF)[:, :].T); ok &= u > prof+2.2; ok &= ~((u > 800) & (v < 262)); ok &= v < 360; return ok
    def brow(s):
        """前髪に隠れた眉を、見えている色で描く"""
        rng = np.random.default_rng(3)
        for g in (-1, 1):
            u = (s.X-Y.HF)*g; t = np.clip((u-15.5)/38, 0, 1); c = 249.9-.7*np.sin(t*np.pi*.7)+1.6*ss(t, .55, 1.); h = 3.75*(1-ss(t, .7, 1.)*.45)*(.8+.2*ss(t, 0, .18)); n = cv2.GaussianBlur(rng.normal(0, 1, s.X.shape).astype(np.float32), (0, 0), 5, sigmaY=1.); n /= n.std(); k = (1-ss(np.abs(s.V-c)/h, .42, 1.25))*ss(u, 13, 21)*(1-ss(u, 47, 54.5))*np.clip(.93+.015*n, 0, .97); s.f = s.f*(1-k[..., None])+A([40, 41, 49.])*k[..., None]
    def at(s, i, u, v, o): return np.stack([mc(i[..., c], [(v-o[1])*U4+1.5, (u-o[0])*U4+1.5], order=1, mode='nearest') for c in range(3)], 1)
    def __call__(s, p, n):
        x, y, z = p.T; v = Y.HY(0)*0+137+(905-z)/Q; a = np.abs(x)/Q; f, fl = s.at(s.f, Y.HF+x/Q, v, s.f0), s.at(s.fl, Y.HF+x/Q, v, s.f0); us = Y.HS_+y/Q; d, dl = s.at(s.s, us, v, s.s0), s.at(s.sl, us, v, s.s0); vi = np.clip((v-100)*U4, 0, len(s.gain[0])-1).astype(int); r = ss(x, -14, 14)[:, None]; g = s.gain[0][vi]*(1-r)+s.gain[1][vi]*r; ear = ss(us, 812, 822); g = g*(1-ear[:, None])+ear[:, None]; d, dl = d*g, dl*g
        t = np.degrees(np.arctan2(np.abs(n[:, 0]), -n[:, 1])); e = np.interp(v, [255, 290, 312, 330, 345, 358, 368, 373], [60, 59, 56, 50, 41.5, 29, 15, 3]); inner = (1-ss(a, 50, 56))*ss(v, 252, 258)*(1-ss(v, 280, 290)); inner = np.maximum(inner, (1-ss(a, 22, 30))*(1-ss(v, 352, 362)))
        k = np.maximum((1-ss(t, 46, 66))*(1-ss(a-e, -9, 0)), inner)*(1-ear)*(-y > 6); kl = np.maximum((1-ss(t, 40, 80))*(1-ss(a-e, -16, 0)), inner)*(1-ear)*(-y > 6); k, kl = k[:, None], kl[:, None]
        lo = fl*kl+dl*(1-kl); c = np.exp(np.log((f+3)/(fl+3))*k+np.log((d+3)/(dl+3))*(1-k))*lo; un = (ss(-n[:, 2], .25, .6)*ss(v, 356, 368)*(1-ss(us, 798, 830))*(1-ss(v, 376, 390)))[:, None]; nk = ss(v, 372, 384)[:, None]; tm = (np.maximum(ss(us, 770, 788)*(1-ss(v, 300, 330)), ss(a, 49, 57)*(1-ss(v, 296, 312)))*(1-ear)*ss(-y, -40, -20))[:, None]; c = c*(1-tm)+s.skin*A([.985, .98, .975])*tm; c = c*(1+.05*np.exp(-((a-36)/17)**2-((v-289)/8)**2))[:, None]; ue = (.62*np.exp(-((a-38)/20)**4)*ss(v, 279.5, 285)*(1-ss(v, 296, 310))*ss(a, 17, 25)*(1-ear))[:, None]; c = c*(1-ue)+np.maximum(c, s.skin*1.0)*ue; du = H.under(p); dv = np.maximum(np.where(us > 768, np.minimum(np.where(du > -1, du, 99), np.maximum(v-np.interp(a, [0, 14, 25, 33, 41, 46], [373.5, 370.5, 365, 358, 350, 344]), 0)), du), 0); kd = ss(us, 780, 800); dv = dv*(1-kd)+np.maximum(du, 0)*kd; bk = 1-ss(us, 822, 836); un = (ss(du, -.6, 2.2)*(1-ss(us, 846, 862))*ss(v, 311, 317))[:, None]; nk = np.maximum(nk[:, 0], ss(us, 824, 836)*ss(v, 316, 326))[:, None]; w = np.maximum(un, nk); base = A([170, 185, 208.]); c = c*(1-w)+(base*(1-((.17*np.exp(-(np.clip(dv-1, 0, 99)/11)**1.3)+.20*np.exp(-((dv-.8)/1.5)**2))*(1-ss(us, 850, 872)))[:, None]*A([1.12, 1.04, .84]))*w); er = (ss(np.abs(x), 43.5, 46.5)*ss(us, 818, 826)*(1-ss(v, 318, 326))*ss(v, 250, 256))[:, None]; q = ss(np.abs(n[:, 0]), .15, .92)[:, None]; c_ = s.skin*(.96*q+A([.44, .47, .66])*(1-q)); return c*(1-er)+c_*er


def eye_paint(face, x, z):
    """目の玉：正面の絵をそのまま。まぶたの奥へ続く所は白目で埋める"""
    u, v = Y.HF+x/Q, 137+(905-z)/Q; c = face.at(face.F, u, v, face.f0); return c
