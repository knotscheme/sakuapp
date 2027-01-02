"""こめかみの面（fuda_ne）と耳の前の束（fuda_ta）の絵：斜めの設計図（42・68度）を、立体の点から逆に引いて写す。
yoko_make.py の後に毎回。赤い紐と鈴は抜いて埋め、毛の流れに沿った細い筋を足す。絵の抜き（透け）も設計図の髪の形から作る"""
import os, sys, numpy as np, cv2
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import yoko_view as v, yoko_sk as Y, yoko_clay as C
from sculpt import raster
A = np.array; ss = lambda x, a, b: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1)); K = 6; b = lambda i, q: cv2.GaussianBlur(i, (0, 0), q)
R = cv2.imread(v.ROOT+'/art/raw/yoko_naname.jpg')
# 頬の髪の線（設計図の真横）：前の縁（高さ→奥行き）と、下の縁（奥行き→高さ）。こめかみから弧を描いて下り、耳の前で一つに尖る
SIDE_F = [190, 205, 222, 236, 246, 254, 264, 280, 296, 306], [680, 692, 720, 748, 770, 785, 793.5, 799, 802, 804]
SIDE_B = [700, 803, 805, 808, 812, 817, 824, 834, 848, 860, 872, 885], [306, 306, 292, 279, 269, 262, 257, 255, 256, 264, 285, 300]
def panel(i):
    """一コマを6倍にして、(髪の色, 髪かどうか, 元の明るさ)"""
    P = R[:, i*168:i*168+168]; f = P.astype(np.float32); g_, r_ = f[..., 1], f[..., 2]; seed = (r_ > 1.75*g_) & (r_-g_ > 26) & (g_ < 85); oy = np.arange(R.shape[0])[:, None]; ox = np.arange(168)[None]; seed |= (r_-g_ > 11) & (r_ > 1.35*g_) & (g_ < 62) & (oy < 272) & (ox > 84); weak = (r_-g_ > 7) & (r_ > 1.18*g_) & (g_ < 95); red = seed.astype(np.uint8)
    for _ in range(5): red = cv2.dilate(red, np.ones((3, 3)))*(weak | (red > 0)).astype(np.uint8)
    red = cv2.dilate(red, np.ones((5, 5))); red[(np.arange(168)[None] > {5: 128, 6: 108}[i]) & (r_-f[..., 0] > 45) & (g_ < 175) & (np.arange(R.shape[0])[:, None] < 330)] = 1
    G = cv2.inpaint(P, red, 4, cv2.INPAINT_TELEA); U = cv2.resize(G, None, fx=K, fy=K, interpolation=cv2.INTER_CUBIC).astype(np.float32); L = U.max(2); warm = U[..., 2]-U[..., 0]; m = (1-ss(L, 92, 138))*(1-ss(warm, 14, 34)*ss(L, 58, 80))
    g = b(U.mean(2), 7.); gx, gy = cv2.Sobel(g, cv2.CV_32F, 1, 0), cv2.Sobel(g, cv2.CV_32F, 0, 1); J = [b(q, 30.) for q in (gx*gx, gy*gy, gx*gy)]; th = .5*np.arctan2(2*J[2], J[0]-J[1])+np.pi/2; dx, dy = np.cos(th).astype(np.float32), np.sin(th).astype(np.float32); h, w = g.shape; yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); nz_ = b(np.random.default_rng(3).normal(0, 1, (h, w)).astype(np.float32), .9); ac = nz_.copy()
    for sg in (1, -1):      # 毛の流れに沿って、ざらつきを長くのばす（細い毛の筋になる）
        x, y, ox, oy = xx.copy(), yy.copy(), dx*sg, dy*sg
        for _ in range(26):
            x += ox*1.6; y += oy*1.6; ux, uy = cv2.remap(dx, x, y, 1, borderMode=1), cv2.remap(dy, x, y, 1, borderMode=1); f_ = np.sign(ux*ox+uy*oy); f_[f_ == 0] = 1; ox, oy = ux*f_, uy*f_; ac += cv2.remap(nz_, x, y, 1, borderMode=1)
    ac = ac-b(ac, 6.); ac /= ac.std(); H = U+.55*(U-b(U, 5.)); core = ((L < 150) & ((warm < 12) | (L < 55))).astype(np.float32); core = cv2.erode(core, np.ones((5, 5))); q = np.maximum(b(core, 7.), 1e-3)[..., None]; H = np.where((core > 0)[..., None], H, b(H*core[..., None], 7.)/q); H = .08*H+.92*H.mean(2, keepdims=True)*A([1.05, 1., .965]); H = np.clip(H*(1+.075*np.clip(ac, -2, 2))[..., None], 8, 150); return H, m, L
def taba(w, h):
    """耳の前の束の抜き：設計図の縁を測ってなめらかな線にした物。細い毛を前と後ろに一本ずつ、先は三つに分ける（絵からの抜きのままだと、縁がギザギザで切れ端も残る）"""
    from scipy.interpolate import PchipInterpolator as PC
    X, Y_ = np.meshgrid((np.arange(w)+.5)/w*300, (np.arange(h)+.5)/h*900); al = np.zeros((h, w))
    def ke(ya, xa, yb, xb, so=2.2): a, c = PC(ya, xa)(np.clip(Y_, ya[0], ya[-1])), PC(yb, xb)(np.clip(Y_, yb[0], yb[-1])); return np.clip((X-a)/so+.5, 0, 1)*np.clip((c-X)/so+.5, 0, 1)*(Y_ < min(ya[-1], yb[-1]))
    # 面そのものが設計図の形なので、抜きは縁の毛羽と、先の分かれだけ
    al = np.maximum(al, ke([0, 130, 170, 235, 300, 480, 640, 757], [8, 8, 9, 10, 10, 12, 14, 60], [0, 330, 420, 560, 690, 750], [292, 288, 246, 236, 218, 150]))
    al = np.maximum(al, ke([360, 470, 600, 700, 745], [250, 262, 258, 246, 215], [360, 470, 600, 700, 745], [292, 291, 287, 268, 216]))
    al = np.maximum(al, .9*ke([200, 480, 757], [252, 272, 268], [200, 480, 757], [262, 277, 269]))
    return al*ss(Y_, 18, 80)*(1-ss(np.abs(X/150-1), .9, .985)*(Y_ < 300))
def proj(V, i):
    yaw, c = C.VIEW[i]; a = np.radians(yaw); X = np.abs(V[..., 0])*np.cos(a)+V[..., 1]*np.sin(a); return ((X-float(Y.HY(744))*np.sin(a))*C.SC+c), 305+(float(Y.HZ(270.5))-V[..., 2])*C.SC
if __name__ == '__main__':
    d = np.load(os.environ['WORK']+'/yoko_parts.npz'); nm = d['names'].astype(str); fn = v.ROOT+'/art/tex/yoko_hair_color.png'; T = cv2.imread(fn, -1).astype(np.float32); PN = {i: panel(i) for i in (5, 6)}
    for n, (x, y, w, h) in (('fuda_ne1', (1338, 4, 396, 852)), ('fuda_ta1', (1744, 4, 298, 852))):
        j = int(np.flatnonzero(nm == n)[0]); F = d['F'][d['fpart'] == j]; u, iv = np.unique(F, return_inverse=True); px = d['uv'][u]*2048-A([x, y]); _, at, f = raster(px.astype(float), np.zeros(len(u)), iv.reshape(-1, 3).astype(np.int32), d['V'][u].astype(float), w, h); V = cv2.inpaint(np.zeros((h, w), np.uint8), np.zeros((h, w), np.uint8), 1, 0)*0 if False else at[..., :3]; on = f >= 0
        vv = 137+(905-V[..., 2])/Y.Q; uu = 808+(V[..., 1]-float(Y.HY(808)))/Y.Q; az = np.degrees(np.arctan2(np.abs(V[..., 0])/58, -(V[..., 1]-7)/66)); s = {}
        for i in PN: p, q = proj(V, i); mx, my = ((p+.5)*K-.5).astype(np.float32), ((q+.5)*K-.5).astype(np.float32); s[i] = [cv2.remap(z.astype(np.float32), mx, my, 1, borderMode=1) for z in PN[i]]+[p, q]
        if n == 'fuda_ne1':
            k = ss(az, 58, 74); c = s[5][0]*(1-k[..., None])+s[6][0]*k[..., None]; m = s[5][1]*(1-k)+s[6][1]*k; al = np.ones_like(vv)
            fr = np.interp(vv, *SIDE_F); r_ = np.random.default_rng(8); jt = cv2.GaussianBlur(r_.normal(0, 1, (h, w)).astype(np.float32), (0, 0), 1.6, sigmaY=60); fr = fr+.7*jt/jt.std()*ss(vv, 215, 240)*(1-ss(vv, 275, 296)); al = al*np.where(vv < 205, 1, ss(uu, fr-2., fr+4.+2.*jt/jt.std().clip(.1))); cv_ = np.interp(uu, *SIDE_B)+.7*jt/jt.std(); al = al*(1-ss(vv, cv_-5, cv_+1.5)); g_ = np.exp(-((np.arange(w)[None]*.19+jt*3) % 1-.5)**2/.05); al = al*(1-ss(vv, 256, 296)*(.45+.45*g_)); q_ = (.7*(1-m)*ss(vv, 214, 230))[..., None]; c = c*(1-q_)+A([44., 42, 43])*(.8+.4*g_[..., None])*q_      # 耳の前の尖りは、細い毛がまばらになって肌へ溶ける; al = al*ss(az, 28, 40)*ss(vv, 146.5, 156)*(1-ss(az, 98, 116))*(1-ss(vv, 296, 306)*ss(uu, 806, 812))
        else:
            k = 0; c = s[6][0]; m = s[6][1]; e = np.linspace(-1, 1, w)[None]; al = taba(w, h); r_ = np.random.default_rng(9); jt = cv2.GaussianBlur(r_.normal(0, 1, (h, w)).astype(np.float32), (0, 0), 1.6, sigmaY=70); q_ = np.maximum(1-cv2.erode(m.astype(np.float32), np.ones((9, 9))), ss(vv, 325, 350))[..., None]; c = c*(1-q_)+A([45., 43, 44])*(1+.16*np.clip(jt/jt.std(), -2, 2))[..., None]*q_      # 設計図に髪が写っていない所と毛先は、髪の色で埋める
        al = np.where(on, al, 0); cv2.imwrite(os.environ['WORK']+f'/dbg_{n}.png', np.hstack([c, np.repeat(al[..., None]*255, 3, 2), np.repeat(s[5][2][..., None], 3, 2)])); T[y:y+h, x:x+w] = np.dstack([c, al*255])
    cv2.imwrite(fn, np.clip(T, 0, 255).astype(np.uint8))
