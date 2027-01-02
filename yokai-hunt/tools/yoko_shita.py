"""映像の下見に置く陽子の形を書く：python tools/yoko_shita.py 動き:秒 … → $WORK/after_yoko.npz（rbx_stage.py の SHOTS が読む）"""
import os, pickle, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, yoko_poze as P
s = P.Ningyo(); mo = pickle.load(open(P.WORK+'/yoko_ugoki.pkl', 'rb')); o = {}
for a in sys.argv[1:]: c, t = a.split(':'); S, lp, v = mo[c]; *_, (i, q, (X, N)) = s.run(S, float(t), float(t), lp, v); o[f'{c}_{t}'] = X/532
np.savez(P.WORK+'/after_yoko.npz', F=s.sc.F, ft=np.array([str(t) for t in s.sc.ft]), uv=np.c_[s.sc.uv[:, 0], 1-s.sc.uv[:, 1]], **o); print(list(o))
