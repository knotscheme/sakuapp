"""行き先の矢印（筆の跡）を描く。python tools/rbx_way.py → art/rbx/ui/fx_way.png"""
import numpy as np, cv2, os
from scipy.ndimage import gaussian_filter as gf, map_coordinates as mc
N = 1024; R = np.random.default_rng(11); o = np.zeros((N, N))
def stroke(pts, w0, w1, seed):
    """太い所から細く抜ける、かすれのある一筆"""
    g = np.random.default_rng(seed); P = np.array(pts, float); t = np.linspace(0, 1, 900)[:, None]; p = (1-t)**2*P[0]+2*t*(1-t)*P[1]+t**2*P[2]; d = np.gradient(p, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); n = np.c_[-d[:, 1], d[:, 0]]; t = t[:, 0]
    W = w0*2.05*t**.62*(1-t)**.52+w1*t*np.clip((1-t)/.06, 0, 1)**.5; hairs = 120; tone = gf(g.random(hairs), 1.1); tone = (tone-tone.min())/np.ptp(tone); run = gf(g.random((hairs, 900)), (.8, 26)); run = (run-run.min())/np.ptp(run); lay = np.zeros((N, N))
    for h in range(hairs):
        u = (h/(hairs-1)-.5)*2; edge = 1-abs(u)**6*.4; q = p+n*(W*u+3*np.sin(t*9+h))[:, None]; k = np.clip((tone[h]*.6+run[h]*.9-.36-.50*t**2.2)*6, 0, 1)*edge
        for i in range(899):
            if k[i] > .04: cv2.line(lay, tuple(int(v*16) for v in q[i]), tuple(int(v*16) for v in q[i+1]), float(k[i]), max(2, int(W[i]/hairs*5)), cv2.LINE_AA, 4)
    return lay
o = np.maximum(stroke([(514, 108), (640, 470), (906, 742)], 74, 7, 3), stroke([(510, 108), (400, 480), (112, 770)], 82, 6, 8)); o = np.maximum(o, .95*stroke([(512, 330), (522, 560), (506, 930)], 40, 4, 5)); a = np.clip(gf(o, 1.1), 0, 1); a = cv2.resize(a, (256, 256), interpolation=cv2.INTER_AREA)
im = np.dstack([np.full((256, 256, 3), 255, np.uint8), (a*255).astype(np.uint8)]); p = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/art/rbx/ui/fx_way.png'; cv2.imwrite(p, im); print(p)
