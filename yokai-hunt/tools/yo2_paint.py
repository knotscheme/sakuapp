"""上履き・跳び箱・段数えの色。計算で塗る。色は BGR"""
import numpy as np
from tenko_paint import grain
A = np.array


def wood(p, lng, base, sd=0, dirt=.5):
    """木目：lng に沿って長く通る"""
    al = (p*lng).sum(1); ac = p-al[:, None]*lng; r = ac[:, 0]*.9+ac[:, 1]*.75+ac[:, 2]; q = p*(1-np.abs(lng)*.88); w = 2.6*grain(q, .016, sd+1)+.5*np.sin(al*.013+r*.05)
    s, s2 = .5+.5*np.sin(r*.46+w*2.4), .5+.5*np.sin(r*1.6+w*3.3); c = A(base, float)*(.60+.16*s+.14*s2+.44*grain(q, .36, sd+2))[:, None]*(.78+.44*grain(p, .018, sd+3))[:, None]
    dk = np.clip((grain(p, .05, sd+4)-.60)*4, 0, 1)[:, None]*dirt; c = c*(1-dk)+A(base)*.42*dk; ck = np.exp(-((np.abs((r/46+.35*w) % 1-.5)/.022)**2))*(grain(q, .03, sd+5) > .58); return c*(1-.62*ck[:, None])


def paint(n, nm, pos, nor, col, wt, S, tri, heal, noise8):
    st = nm.astype(str); mt = np.array([s[:2] for s in st]); bn = np.array([s[2:] for s in st]); an = np.abs(nor); oz = lambda b, v=1.: np.broadcast_to(A(b, float)*v, (len(pos), 3))
    leg = np.char.startswith(bn, 'Thigh') | np.char.startswith(bn, 'Shin') | np.char.startswith(bn, 'Paw'); L = np.zeros((len(pos), 3)); L[:, 0] = 1
    k = (mt == 'Bo') & ~leg & (an[:, 0] > .7); L[k] = (0, 1, 0); L[leg] = (0, 0, 1)
    k = mt == 'Bo'      # 跳び箱：赤みのある、使い込んだ木。角は擦れて明るい
    if k.any():
        c = wood(pos[k], L[k], (52, 84, 122), 20); e = (np.sort(an[k], 1)[:, 2] < .95)[:, None]*.35; c = c*(1-e)+A([88, 124, 156])*e; u = pos[k, 0]*.7+pos[k, 1]*.5+pos[k, 2]*.5; sc = np.exp(-((np.abs((u/41+.8*np.sin(pos[k, 2]*.03+pos[k, 0]*.011)) % 1-.5)/.011)**2))*(grain(pos[k], .02, 27) > .60); col[k] = (c*(1-.4*sc[:, None])+A([116, 148, 174])*.4*sc[:, None])*np.where(leg[k], .78, 1)[:, None]
    k = mt == 'Wd'      # 階段：黒ずんだ古い板。踏む面の真ん中だけ、足で磨かれて明るい
    if k.any():
        head = np.isin(bn[k], ('Head', 'Jaw', 'Tail')) & (an[k, 0] > .7); L[np.flatnonzero(k)[head]] = (0, .9, .44); c = wood(pos[k], L[k], (44, 68, 96), 40, .6); e = (np.sort(an[k], 1)[:, 2] < .95)[:, None]*.30; c = c*(1-e)+A([84, 118, 152])*e
        m = np.exp(-(pos[k, 0]/52)**2)*(~leg[k])*(nor[k, 2]*.6+nor[k, 1]*.6 > .45)*.34*(.6+.6*grain(pos[k], .05, 48)); col[k] = c*(1-m[:, None])+A([96, 124, 150])*m[:, None]
    k = mt == 'Ka'      # 帆布：汚れた生成り。しみと、破れて見える中綿
    if k.any():
        p = pos[k]; wv = .94+.06*np.sin(p[:, 0]*1.5)*np.sin(p[:, 1]*1.5+p[:, 2]*1.5); c = A([172, 196, 206.])*(.70+.30*grain(p, .03, 60)+.12*grain(p, .3, 61))[:, None]*wv[:, None]; s = np.clip((grain(p, .022, 62)-.55)*4.5, 0, 1)[:, None]*.55; c = c*(1-s)+A([92, 126, 152])*s
        t = np.clip((grain(p, .03, 63)*.75+grain(p, .11, 64)*.35-.70)*16, 0, 1)[:, None]*.75; c = c*(1-t)+A([70, 98, 124])*t; lo = np.clip((628-p[:, 2])/22, 0, 1)[:, None]*.35; col[k] = c*(1-lo)
    k = mt == 'Nu'      # 上履きの布：黄ばんだ白。縫い目・脇のゴム・つま先の泥
    if k.any():
        p = pos[k]; c = A([168, 198, 212.])*(.74+.26*grain(p, .022, 70)+.10*grain(p, .35, 71))[:, None]; s = (np.clip((grain(p, .018, 72)-.52)*4, 0, 1)*.30+np.clip((grain(p, .026, 75)*.8+grain(p, .09, 76)*.3-.66)*14, 0, 1)*.34)[:, None]; c = c*(1-s)+A([92, 136, 170])*s; d = np.clip((120-p[:, 2])/90, 0, 1)[:, None]*.35; c = c*(1-d)+A([80, 112, 138])*d
        rr = np.hypot(p[:, 0]/74, (p[:, 1]-138)/158); up = nor[k, 2] > -.3
        for q, w in ((1.20, .014), (1.27, .014)): ln = np.exp(-((rr-q)/w)**2)*(.5+.5*np.sign(np.sin(np.arctan2(p[:, 0], p[:, 1]-138)*60)))*up*(p[:, 2] > 172); c = c*(1-.55*ln[:, None])
        go = (np.abs(p[:, 1]-28-(p[:, 2]-150)*.25) < 24) & (np.abs(p[:, 0]) > 62) & (p[:, 2] > 118); c[go] = A([150, 170, 180])*(.55+.45*(.5+.5*np.sin(p[go, 1]*1.1)))[:, None]; ed = (np.abs(np.abs(p[:, 1]-28-(p[:, 2]-150)*.25)-25) < 2.2) & (np.abs(p[:, 0]) > 62) & (p[:, 2] > 116); c[ed] *= .45
        cen = A([0, 20, 100.]); inn = ((p-cen)*nor[k]).sum(1) < -4; f = (p[:, 1] < -20)[:, None]; inn &= ~((p[:, 1] > 294) & (p[:, 2] > 190) & (np.abs(p[:, 0]) < 19)); c[inn] = (A([44, 62, 78])*(.7+.5*grain(p, .2, 73))[:, None]*np.where(f, 1., .55))[inn]; col[k] = c      # 裏は暗い茶の布
    k = mt == 'Go'; p = pos[k]
    if k.any():
        c = A([176, 202, 212.])*(.72+.28*grain(p, .03, 80)+.1*grain(p, .4, 81))[:, None]; a = np.arctan2(p[:, 0], -p[:, 1]-60); rb = (p[:, 1] < -190)*(p[:, 2] > 34); c *= (1-.30*rb*(np.sin(p[:, 0]*.62) > .3))[:, None]; s = np.clip((grain(p, .03, 82)-.5)*4, 0, 1)[:, None]*.5; c = c*(1-s)+A([96, 130, 156])*s; c[(np.abs(p[:, 2]-44) < 1.6) & (p[:, 1] > -190)] *= .6; col[k] = c; i_ = k.copy(); i_[k] = nor[k, 2] > .9; col[i_] = A([40, 54, 68])
    for a, b, s in (('Gs', (44, 62, 84), 90), ('Hi', (88, 118, 140), 100), ('It', (150, 176, 188), 110), ('Ik', (26, 28, 34), 120)):
        k = mt == a
        if k.any(): p = pos[k]; c = A(b, float)*(.62+.5*grain(p, .25, s)+.2*grain(p, .05, s+1))[:, None]; col[k] = c*(1 if a != 'Hi' else (.72+.42*(np.sin(p[:, 2]*.9+p[:, 0]*.9+p[:, 1]*.9) > 0))[:, None])
    k = mt == 'Mt'; p = pos[k]
    if k.any(): h = np.clip((grain(p, .08, 130)-.45)*4, 0, 1)[:, None]*.6; c = A([78, 80, 84.])*(.6+.5*grain(p, .3, 131))[:, None]; col[k] = c*(1-h)+A([40, 62, 100])*h
    k = mt == 'Ya'; col[k] = A([9, 8, 9.]); k = mt == 'Me'; col[k] = A([250, 252, 250.])
    k = np.flatnonzero(mt == 'Ha')      # 歯：根元は茶、先は生成り
    if len(k):
        import yo2_shape as Y
        if not Y.HA: Y.uwabaki(None, None)
        p = pos[k]; best = np.full(len(k), 1e9); t = np.zeros(len(k))
        for a, d, l in Y.HA: e = (p-a) @ d; ds = np.linalg.norm(p-a-np.clip(e, 0, l)[:, None]*d, axis=1); m = ds < best; best[m] = ds[m]; t[m] = e[m]/l
        m = np.clip(t/.3, 0, 1)[:, None]; col[k] = (A([92, 124, 148])*(1-m)+A([222, 238, 244])*m)*(.86+.2*grain(p, .2, 140))[:, None]
