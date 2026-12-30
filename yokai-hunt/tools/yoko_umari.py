"""髪が顔・耳・服に埋まっていないか測る。使い方 WORK=… python tools/yoko_umari.py（面からの距離が負=埋まっている。単位は px）"""
import os, sys, numpy as np, cv2; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import yoko_sk as Y, yoko_view as v
from scipy.spatial import cKDTree
d = np.load(os.environ['WORK']+'/yoko_parts.npz'); nm = d['names'].astype(str); V, F, fp = d['V'].astype(float), d['F'], d['fpart']; T = cv2.imread(v.ROOT+'/art/tex/yoko_hair_color.png', -1)[..., 3]
SK = [i for i, n in enumerate(nm) if n in ('head', 'neck', 'mune') or n.startswith(('torso', 'sleeve', 'collar', 'eriin'))]
def pts(f, n):      # 三角形の上にも点をまく
    r = np.random.default_rng(0).dirichlet((1, 1, 1), (n, 1)); return np.concatenate([(V[f]*q[0][:, None]).sum(1) for q in r]), np.concatenate([(d['uv'][f]*q[0][:, None]).sum(1) for q in r])
f = F[np.isin(fp, SK)]; c, _ = pts(f, 6); g = np.cross(V[f[:, 1]]-V[f[:, 0]], V[f[:, 2]]-V[f[:, 0]]); g /= np.linalg.norm(g, axis=1)[:, None]+1e-9; g = np.tile(g, (6, 1)); t = cKDTree(c)
def fukasa(names):
    j = [i for i, n in enumerate(nm) if n in names]; p, u = pts(F[np.isin(fp, j)], 60); a = T[(u[:, 1]*T.shape[0]).astype(int).clip(0, T.shape[0]-1), (u[:, 0]*T.shape[1]).astype(int).clip(0, T.shape[1]-1)]; p = p[a > 128]; r, i = t.query(p, 5); s = np.median(((p[:, None]-c[i])*g[i]).sum(2), 1)/Y.Q; return 137+(905-p[:, 2])/Y.Q, np.where(r[:, 0] < 14, s, 9)
if __name__ == '__main__':
    for n in ('fuda_ta1', 'fuda_ta-1', 'fuda_ne1', 'fuda_ne-1'):
        h, s = fukasa([n]); print(n, [(a, f'{(s[k] < 0).mean()*100:.0f}%', round(float(np.percentile(s[k], 2)), 1)) for a in range(200, 440, 20) if (k := (h >= a) & (h < a+20)).sum() > 30])
    m = [n for i, n in enumerate(nm) if n.startswith('fuda') and '_' not in n and (d['hang'][d['part'] == i][:, 0] == 1).all()]; h, s = fukasa(m); print('胸の束', len(m), [(a, f'{(s[k] < 0).mean()*100:.0f}%', round(float(np.percentile(s[k], 2)), 1)) for a in range(280, 620, 30) if (k := (h >= a) & (h < a+30)).sum() > 30])
