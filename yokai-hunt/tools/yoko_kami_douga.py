"""髪の揺れの動画（確認用）。使い方 WORK=… python tools/yoko_kami_douga.py 出力.mp4 [並べる番号 全体の数 [間引き]]。左=42度の前、右=斜め後ろ"""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, cv2, yoko_view as v, yoko_kami as K
FPS = 30; N = 390; ss = K.ss; rx = lambda t: K.rot((1, 0, 0), t); rz = lambda t: K.rot((0, 0, 1), t); ry = lambda t: K.rot((0, 1, 0), t)
# 秒・首の左右・うなずき（＋が下）・かしげ
KEY = np.array([(0, 0, 0, 0), (1., 0, 0, 0), (1.35, 42, 0, 0), (2.3, 42, 0, 0), (2.75, -42, 0, 0), (3.7, -42, 0, 0), (4.1, 0, 0, 0), (4.6, 0, 0, 0), (5.0, 0, 20, 0), (5.7, 0, 20, 0), (6.05, 0, -8, 0), (6.5, 0, 0, 0), (13, 0, 0, 0)], float)
def key(t, c): i = min(np.searchsorted(KEY[:, 0], t, 'right'), len(KEY)-1); a, b = KEY[i-1], KEY[i]; return a[c]+(b[c]-a[c])*ss(t, a[0], b[0])
def ugoki(t):
    """7〜9秒 歩く、9〜11.3秒 走る、そこで止まる → (首, 頭, 体の動き, 体の向き, 速さ m/s)"""
    wa, ru = ss(t, 7, 7.4)*(1-ss(t, 9, 9.3)), ss(t, 9, 9.35)*(1-ss(t, 11.3, 11.55)); y, n, k = key(t, 1), key(t, 2), key(t, 3); a, b = 2*np.pi*1.8*t, 2*np.pi*2.7*t
    root = np.array([2.2*np.sin(a/2)*wa+2.*np.sin(b/2)*ru, 0, 3.*np.cos(a)*wa+8.*np.cos(b)*ru]); lean = 2*wa+9*ru; Rb = rz(3*np.sin(a/2)*wa+6*np.sin(b/2)*ru) @ rx(lean); root = root+np.array([0, 0, 520.])-Rb @ [0, 0, 520.]      # 腰から、前（-y）へ傾く
    n = n-.7*lean+1.2*np.sin(a)*wa+2.5*np.sin(b)*ru; return rz(y*.35) @ rx(n*.35), rz(y*.65) @ rx(n*.65) @ ry(k), root, Rb, np.array([0, -(1.4*wa+5.2*ru), 0])
if __name__ == '__main__':
    i0, n = int(sys.argv[2]), int(sys.argv[3]); st = int(sys.argv[4]) if len(sys.argv) > 4 else 1; d = sys.argv[1]+'_f'; os.makedirs(d, exist_ok=True); KO = [int(q) for q in os.environ.get('KO', '').split(',') if q]; s = v.Scene(os.environ['WORK']+'/yoko_final.npz'); m = K.Kami(os.environ['WORK']+'/yoko_final.npz')
    for f in range(N):
        k_, a_, ro, Rb, ve = ugoki(f/FPS); T = m.step(1/FPS, k_, a_, ro, Rb, ve)
        if (f not in KO[i0::n]) if KO else f % (n*st) != i0*st: continue
        V, Nn = m.skin(T, ro); V = V+ro; cv2.imwrite(f'{d}/{f:04d}.png', cv2.hconcat([s.shot(q, 2.35, 540, 760, 730, c, V=V, N=Nn, aa=2) for q, c in ((42, 0.), (205, 0.))]))
