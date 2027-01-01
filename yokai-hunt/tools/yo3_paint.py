"""音符の虫・夜鳴きの色。計算で塗る。色は BGR。夜鳴きの中は木・鉄・弦だけの色（赤は使わない）"""
import numpy as np
from tenko_paint import grain
from yo2_paint import wood
A = np.array


def hibi(p, seed, step, w, warp=.25):
    """ひび割れ：点のなわばりの境目。0〜1"""
    from scipy.spatial import cKDTree
    r = np.random.default_rng(seed); lo, hi = p.min(0)-step, p.max(0)+step; n = int(np.prod((hi-lo)/step)*1.1)+8; q = p+step*warp*np.stack([grain(p, 2.2/step, seed+i)-.5 for i in range(3)], 1); d, i = cKDTree(r.uniform(lo, hi, (n, 3))).query(q, k=2); return np.clip(1-(d[:, 1]-d[:, 0])/w, 0, 1)


def paint(n, nm, pos, nor, col, wt, S, tri, heal, noise8):
    st = nm.astype(str); mt = np.array([s[:2] for s in st]); bn = np.array([s[2:] for s in st]); an = np.abs(nor); mix = lambda c, k, b: c*(1-k[:, None])+A(b, float)*k[:, None]
    def on(a): k = mt == a; return k, pos[k], nor[k]
    L = nor @ (A([-.35, -.55, .76])/np.linalg.norm([-.35, -.55, .76]))
    k, p, q = on('Ku')      # 黒い殻：青みのある黒。割れ目と、にぶい照り
    if k.any():
        c = A([50, 45, 43.])*(.56+.45*grain(p, .02, 1)+.22*grain(p, .2, 2))[:, None]; c = mix(c, np.clip((L[k]-.62)/.38, 0, 1)**1.3*.75*(.5+.7*grain(p, .035, 3)), (150, 138, 130)); h = hibi(p, 4, 74, 2.)*(grain(p, .012, 5) > .40); hl = hibi(p+[1.2, 1.5, -2.2], 4, 74, 2.)*(grain(p, .012, 5) > .40); c = mix(c, hl*.34*(1-h), (120, 112, 108)); c = mix(c, h*.92, (12, 10, 10)); s = np.sin(p[:, 0]*.09+p[:, 2]*.05)*.5+.5; c *= (1-.12*s*(grain(p*[3, .2, 1], .06, 6) > .5))[:, None]; col[k] = c
    k, p, q = on('Ue')
    if k.any(): c = A([44, 46, 52.])*(.6+.5*grain(p, .05, 10)+.2*grain(p, .3, 11))[:, None]; c *= (1-.45*(np.sin(p[:, 1]*.285+1.2) > .82))[:, None]; col[k] = c
    k, p, q = on('As')      # 脚：赤みを抑えた焦げ茶
    if k.any(): c = A([48, 56, 70.])*(.46+.45*grain(p, .07, 20)+.32*grain(p*[1, 1, .3], .3, 21))[:, None]; c = mix(c, np.clip((L[k]-.3)/.7, 0, 1)*.30, (98, 110, 128)); c *= (.72+.28*np.clip(p[:, 2]/90, 0, 1))[:, None]; col[k] = c
    k, p, q = on('Ki')      # 牙：古い象牙。付け根は茶、縦の筋
    if k.any(): t = np.clip((-170-p[:, 1])/135, 0, 1); c = A([140, 180, 200.])*(.64+.20*grain(p*[1, .25, .6], .22, 30)+.18*grain(p, .04, 31))[:, None]; c = mix(c, (1-t)**1.5*.7, (58, 92, 124)); c = mix(c, np.clip((t-.80)*4, 0, 1)*.35, (96, 138, 164)); c = mix(c, hibi(p, 32, 46, 1.8)*(grain(p, .03, 33) > .52)*.6, (50, 78, 104)); col[k] = c
    k, p, q = on('Hz')
    if k.any(): a = np.arctan2(q[:, 0], q[:, 1]); c = A([46, 42, 42.])*(.55+.35*grain(p*[1, 1, .08], .4, 40)+.35*grain(p, .05, 41))[:, None]; c = mix(c, np.clip((L[k]-.35)/.65, 0, 1)*.45, (112, 104, 100)); col[k] = c*(1-.25*(np.sin(a*9+p[:, 2]*.02) > .72))[:, None]
    k, p, q = on('Ha')      # 旗：羽虫の翅のような、くすんだ膜
    if k.any():
        z0 = np.where(bn[k] == 'Hata1', 700, 562); u = p[:, 0]/.66; v = p[:, 2]-z0; c = A([66, 68, 74.])*(.62+.42*grain(p, .035, 50)+.18*grain(p, .3, 51))[:, None]; c = mix(c, np.clip((grain(p, .028, 52)-.5)*3, 0, 1)*.5, (70, 88, 108)); f = np.exp(-((np.abs((np.arctan2(-v-4, u+34)*6.5) % 1-.5)/.07)**2)); c = mix(c, f*.55, (30, 28, 30)); c *= (1-.35*np.clip((-v-.55*u-58)/50, 0, 1))[:, None]; col[k] = c
    # ---------- 夜鳴き
    k, p, q = on('Ur')      # 黒い漆の板：すれた角と、はげた所に下の木が出る
    if k.any():
        c = A([40, 40, 42.])*(.62+.34*grain(p*[.3, 1, 1], .05, 60)+.20*grain(p, .3, 61))[:, None]; c = mix(c, np.clip((L[k]-.45)/.55, 0, 1)*.30*(.4+.9*grain(p, .02, 62)), (104, 98, 92)); e = np.sort(an[k], 1)[:, 2] < .93; w_ = wood(p, np.broadcast_to(A([1., 0, 0]), p.shape), (46, 66, 90), 63, .5); g_ = grain(p, .018, 64)*.62+grain(p, .085, 65)*.30+grain(p, .3, 66)*.12
        m = np.clip((g_-(.705-.13*e))*20, 0, 1); rim = np.clip((g_-(.68-.13*e))*20, 0, 1)*(1-m); c = mix(c, rim*.55, (16, 16, 18)); c = c*(1-m[:, None])+w_*.80*m[:, None]; h = hibi(p, 67, 150, 3.)*(grain(p, .010, 68) > .45); c = mix(c, h*.9, (14, 13, 14)); u = p[:, 0]*.6+p[:, 1]*.5+p[:, 2]*.9; s = np.exp(-((np.abs((u/33+.9*np.sin(p[:, 0]*.02+p[:, 1]*.013)) % 1-.5)/.012)**2))*(grain(p, .025, 69) > .62); col[k] = mix(c, s*.35, (120, 118, 116))
    k, p, q = on('Wo')
    if k.any():
        b = bn[k]; lng = np.where((b == 'Futa')[:, None], [0, 1., 0], [1., 0, 0]); lng = np.where((b == 'Bou')[:, None], [0, 0, 1.], lng); c = wood(p, lng, (44, 64, 88), 70, .6); dk = (b == 'Head') | (b == 'Jaw'); c[dk] *= .55; col[k] = c*(np.where(b == 'Futa', .66, .92))[:, None]
    k, p, q = on('Ga')      # 鉄骨：くすんだ金
    if k.any(): c = A([60, 106, 132.])*(.50+.40*grain(p, .04, 80)+.25*grain(p, .3, 81))[:, None]; c = mix(c, np.clip((grain(p, .05, 82)-.55)*5, 0, 1)*.6, (42, 62, 82)); col[k] = mix(c, np.clip((L[k]-.5)/.5, 0, 1)*.25, (116, 168, 192))
    k, p, q = on('In')
    if k.any(): c = A([88, 90, 94.])*(.38+.5*grain(p, .06, 90)+.25*grain(p, .5, 91))[:, None]; c = mix(c, np.clip((grain(p, .03, 92)-.55)*4, 0, 1)*.5, (52, 74, 100)); t = np.sin((p[:, 0]+p[:, 1]+p[:, 2])*1.3) > .2; col[k] = c*np.where(t, 1.08, .86)[:, None]
    k, p, q = on('Sh')      # 白い鍵：古い象牙。割れ目と、欠けた所に木
    if k.any():
        c = A([160, 192, 208.])*(.66+.26*grain(p, .04, 100)+.14*grain(p, .35, 101))[:, None]; c = mix(c, np.clip((grain(p, .05, 102)-.60)*6, 0, 1)*.55, (88, 128, 158)); m = np.clip((grain(p, .035, 103)*.7+grain(p, .2, 104)*.3-.70)*22, 0, 1); c = mix(c, m*.9, (52, 82, 114)); ed = np.sort(an[k], 1)[:, 2] < .93; c[ed] *= .80; side = an[k, 0] > .8; c[side] *= .66; col[k] = c
    k, p, q = on('Kk')
    if k.any(): c = A([30, 30, 32.])*(.7+.5*grain(p, .1, 110))[:, None]; col[k] = mix(c, np.clip((q[:, 2]-.6)/.4, 0, 1)*.30, (110, 106, 104))
    k, p, q = on('Le')      # 彫った脚：黒みのある木。彫りの高い所はすれて明るい
    if k.any():
        c = wood(p, np.broadcast_to(A([0, 0, 1.]), p.shape), (40, 48, 62), 120, .5)*.88; cx = np.where(p[:, 1] > 40, 148, 192); o = np.abs(p[:, 0])-cx; hi = np.clip((o-47)/9, 0, 1)*(p[:, 2] > 150); c = mix(c, hi*.45, (88, 104, 126)); gr = np.exp(-((o-45)/3.)**2)*(p[:, 2] > 150); col[k] = mix(mix(c, gr*.35, (18, 22, 30)), np.clip((L[k]-.5)/.5, 0, 1)*.20, (120, 132, 152))
    k, p, q = on('Br')      # 真鍮の足と爪
    if k.any():
        c = A([54, 104, 132.])*(.42+.42*grain(p, .05, 130)+.30*grain(p, .25, 131))[:, None]; c = mix(c, np.clip((grain(p, .06, 132)-.52)*4, 0, 1)*.6, (40, 62, 84)); c = mix(c, np.clip((L[k]-.45)/.55, 0, 1)*.38, (118, 176, 200)); c = mix(c, np.clip((-q[:, 2]+.1)/.8, 0, 1)*.5, (26, 42, 58)); col[k] = c
    k, p, q = on('Fe'); col[k] = A([168, 198, 212.])*(.66+.40*grain(p, .3, 140)+.1*grain(p, .9, 141))[:, None]
    k, p, q = on('Ao')
    if k.any(): r = np.linalg.norm((p-A([0, -152, 306]))/A([46, 60, 40]), axis=1); col[k] = mix(np.broadcast_to(A([236, 196, 138.]), p.shape), np.clip(-q[:, 1], 0, 1)**2, (255, 250, 226))*(.8+.2*grain(p, .1, 150))[:, None]
    k = mt == 'Ya'; col[k] = A([11, 10, 10.])
