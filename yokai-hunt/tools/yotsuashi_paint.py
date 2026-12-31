"""四つ脚の色。使い込んだ机の板・赤茶の棒・鈍い鉄・墨・鉛筆・鞄の紐を、計算で塗る。色は BGR"""
import numpy as np
from tenko_paint import grain
A = np.array


def paint(nm, pos, nor, col, wt, S, tri, heal, noise8):
    mt = np.array([s[:2] for s in nm.astype(str)]); bn = np.array([s[2:] for s in nm.astype(str)])
    k = mt == 'Wd'      # 板：横へ通る木目、角のすれ、白墨のかすれ、刃物の傷
    p = pos[k]; n_ = np.abs(nor[k]); b = bn[k]; lng = np.where(np.isin(b, ('UpperArmL', 'UpperArmR', 'ThighL', 'ThighR', 'Tail2'))[:, None], [0, 0, 1.], [1., 0, 0]); side = np.isin(b, ('Head', 'Jaw')) & (n_[:, 0] > .7); lng = np.where(side[:, None], [0, .85, .5], lng)
    al = (p*lng).sum(1); ac = p-al[:, None]*lng; r = ac[:, 0]*.9+ac[:, 1]*.75+ac[:, 2]*1.; w = 3*grain(p, .014, 1)+.5*np.sin(al*.012+r*.04); s = .5+.5*np.sin(r*.62+w*2.2); s2 = .5+.5*np.sin(r*1.9+w*3.1+al*.01); q = p*(1-lng*.86); fi = grain(q, .42, 2)
    c = A([56, 84, 116.])*(.64+.10*s+.12*s2+.42*fi)[:, None]; c *= (.80+.40*grain(p, .02, 3))[:, None]; dk = np.clip((grain(p, .045, 4)-.60)*4, 0, 1)[:, None]*.5; c = c*(1-dk)+A([30, 44, 62])*dk
    ch = np.clip((grain(p*[1, 1, .6], .05, 5)-.66)*7, 0, 1)*np.clip((grain(p, .5, 6)-.35)*2.4, 0, 1); c = c*(1-.42*ch[:, None])+A([150, 160, 168])*.42*ch[:, None]      # 白墨のよごれ
    u = p[:, 0]*.8+p[:, 1]*.35+p[:, 2]*.62; v = p[:, 0]*.6-p[:, 1]*.5-p[:, 2]*.7; sc = np.exp(-((np.abs((u/37+.9*np.sin(v*.012)) % 1-.5)/.012)**2))*(grain(p, .02, 7) > .60); c = c*(1-.45*sc[:, None])+A([96, 140, 176])*.45*sc[:, None]
    ed = np.sort(n_, 1)[:, 2] < .93; c[ed] = c[ed]*.86+A([70, 104, 140])*.16; col[k] = c
    k = mt == 'Br'; p = pos[k]; g = grain(p*[1, 1, .35], .10, 8); c = A([48, 60, 86.])*(.52+.55*g+.35*grain(p, .5, 9))[:, None]; h = np.clip((grain(p, .07, 10)-.56)*5, 0, 1)[:, None]*.55; c = c*(1-h)+A([72, 94, 128])*h; col[k] = c      # 赤茶の、塗りの剥げた棒
    k = mt == 'Mt'; p = pos[k]; g = grain(p, .09, 11); c = A([86, 90, 94.])*(.56+.50*g+.28*grain(p, .5, 12))[:, None]; h = np.clip((grain(p, .055, 13)-.56)*5, 0, 1)[:, None]*.55; c = c*(1-h)+A([44, 66, 104])*h; foot = np.isin(bn[k], ('PawL', 'PawR', 'HandL', 'HandR')); c[foot] = c[foot]*1.18+8; col[k] = c
    k = mt == 'Ik'; p = pos[k]; col[k] = A([32, 29, 29])*(.55+.6*grain(p*[1, .5, 1], .12, 14)+.4*grain(p, .4, 15))[:, None]
    k = mt == 'Ya'; col[k] = A([9, 8, 9.])
    k = mt == 'Hi'; p = pos[k]; col[k] = A([52, 54, 58])*(.6+.35*grain(p, .3, 16)+.25*(.5+.5*np.sin(p[:, 0]*2.4)))[:, None]
    # 鉛筆：軸は塗りの剥げた黄と茶、削った木、黒い芯。根元からの割合は、歯ごとの長さで決める
    k = np.flatnonzero(mt == 'En')
    if len(k):
        import yotsuashi_shape as Y
        P = Y.TEETH; p = pos[k]; best = np.full(len(k), 1e9); t = np.zeros(len(k)); id_ = np.zeros(len(k), int)
        for i, (a, d, l) in enumerate(P): e = (p-a)@d; ds = np.linalg.norm(p-a-np.clip(e, 0, l)[:, None]*d, axis=1); m = ds < best; best[m] = ds[m]; t[m] = e[m]/l; id_[m] = i
        pal = A([(84, 130, 176), (70, 106, 156), (96, 146, 186), (76, 112, 150)], float)[id_ % 4]; c = pal*(.72+.4*grain(p, .3, 17))[:, None]; wd = t+.03*np.sin(best*2+id_) > .63; c[wd] = A([126, 170, 204])*(.8+.3*grain(p[wd], .4, 18))[:, None]; c[t > .925] = A([34, 34, 36]); col[k] = c
