"""学校の小道具の絵。4×4 の升に、布・革・真鍮・鋼・竹・紐の色をまとめる。python tools/ko21.py → art/rbx/ko21_{color,normal,rough}
色は利用者の絵 art/raw/y1_kodougu.jpg から測り、布目と木目は、もうある絵（zabu・ita）から借りる。文字は無い"""
import os, re
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); s = open(f'{R}/tools/ko8.py').read(); exec(s[s.index('import os, cv2'):s.index("W = cv2")])      # 八章の作り方を写す
g = np.random.default_rng(211); W = cv2.imread(f'{R}/art/raw/y1_kodougu.jpg').astype(np.float32); px = lambda x0, x1, y0, y1: np.median(W[y0:y1, x0:x1].reshape(-1, 3), 0)
exec(next(l for l in s.split('\n') if l.startswith('def ori'))); C = [None]*16; Rg = [.95]*16; y, x = np.mgrid[0:S, 0:S]/S; nu = ori('zabu'); f = lambda c, k: c[None, None]*k[..., None]; e = np.minimum.reduce([x, 1-x, y, 1-y])
an = lambda a, b: (lambda q: q/q.std())(cv2.GaussianBlur(g.normal(0, 1, (S+800, S+800)).astype(np.float32), (0, 0), sigmaX=a, sigmaY=b)[400:-400, 400:-400])      # 縦に長い、なめらかな木目
def moku(d=1.): w_ = np.interp(np.arange(S)+0, np.arange(S), np.arange(S)); q = an(1.0, 45)*.5+an(2.6, 110)*.6+an(9, 160)*.45; return np.clip(1+d*(.105*q-.10*np.clip(an(.8, 60)-1.5, 0, 2)), .45, 1.5)
tsuya = lambda k: 1+k*(np.exp(-((x-.30)/.10)**2)+.45*np.exp(-((x-.82)/.07)**2)-.55*np.exp(-((x-.58)/.13)**2)-.30*np.exp(-(x/.08)**2))      # 金物の照り返し
kizu = lambda s_, t: np.clip(nz(s_)-t, 0, 2)
C[0] = f(px(360, 420, 90, 160)*.92, nu**.7*(1+.06*nz(30)+.18*kizu(5, 2.1))); C[1] = f(np.array([104, 142, 168.]), 1+.16*np.sin(y*S*.8)+.05*nz(3)); Rg[0] = .85      # 黒い布張り・頁の小口
C[2] = f(np.array([178, 180, 180.]), (1+.04*nz(26)+.02*nz(1.5))*tsuya(.42)); Rg[2] = .32; C[3] = f(np.array([70, 75, 76.]), (1+.07*nz(14)+.04*nz(2))*tsuya(.35)); Rg[3] = .55      # 鋼・鉄
C[4] = f(np.array([58, 112, 138.]), (1+.07*nz(36)+.03*nz(5)-.08*kizu(6, 1.4))*tsuya(.30)); Rg[4] = .38; C[5] = f(np.array([38, 58, 98.]), moku(.9)*tsuya(.30)); Rg[5] = .42      # 真鍮・磨いた柄の木
C[6] = f(np.array([42, 60, 84.]), moku(1.3)); Rg[6] = .6; C[7] = f(px(596, 602, 80, 190), 1+.03*nz(30)+.02*nz(2)-.10*kizu(20, 1.2)); C[8] = f(px(620, 670, 100, 180), 1+.05*nz(60)+.02*nz(2)-.16*np.exp(-e/.06)); Rg[8] = .4      # 額の木・台紙・何も写っていない写真
C[9] = f(np.array([74, 134, 184.]), moku(.55)*(1+.05*nz(30))); Rg[9] = .5; C[10] = f(px(305, 330, 490, 520)*1.02, 1+.05*nz(16)+.04*nz(2)-.10*kizu(12, 1.1)); C[11] = f(np.array([48, 86, 122.]), 1+.06*nz(9)+.05*nz(2)); Rg[11] = .6      # 竹・柄の白い革・鍔の革
C[12] = f(np.array([38, 50, 94.]), 1+.09*nz(34)+.035*nz(5)+.02*nz(1.4)+.16*kizu(9, 2.)); Rg[12] = .48; C[13] = f(np.array([48, 40, 160.]), 1+.13*np.sign(np.sin((x+np.mgrid[0:len(x), 0:len(x)][0]/len(x))*138))*np.ones((len(x), len(x)))); C[14] = f(np.array([52, 82, 118.]), moku(1.2)*(1+.06*nz(34))); Rg[14] = .7; C[15] = f(np.array([46, 72, 104.]), moku(1.35)*(1+.07*nz(30))); Rg[15] = .72      # 鞄の革・赤い紐・机の木・下駄箱の木
exec(s[s.index('co = np.vstack'):].replace('ko8', 'ko21'))
