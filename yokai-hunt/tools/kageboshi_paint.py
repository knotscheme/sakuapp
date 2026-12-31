"""影法師の色。赤茶の木・くすんだ真鍮・黒い革・焼けた布・古い写真を計算で塗り、硝子の目だけ設計図から写す。色は BGR"""
import numpy as np
from scipy import ndimage as ndi
from tenko_paint import grain
A = np.array


def paint(nm, pos, nor, col, wt, S, tri, heal, noise8):
    import kageboshi_shape as K
    nm = nm.astype(str); mt = A([s[:2] for s in nm]); bn = A([s[2:] for s in nm])
    k = mt == 'Wd'; p, n_, b = pos[k], np.abs(nor[k]), bn[k]; lng = np.zeros((len(p), 3)); lng[:, 0] = 1
    side = (np.abs(p[:, 0]) > 94) & (p[:, 2] > 590) & (b == 'Body'); lng[side] = [0, 0, 1.]; lng[(b == 'Body') & (np.abs(p[:, 0]) > 88) & (p[:, 2] < 580) & (p[:, 1] > -220)] = [0, 1., 0]; lng[b == 'Front'] = [0, 0, 1.]
    for q, (a, m, f) in K.LEG.items():
        for i, w in (('Thigh', (a, m)), ('Shin', (m, f))): d = A(w[1], float)-A(w[0]); lng[b == i+q] = d/np.linalg.norm(d)
    al = (p*lng).sum(1); ac = p-al[:, None]*lng; r = ac[:, 0]*.9+ac[:, 1]*.8+ac[:, 2]; w = 3*grain(p, .014, 1)+.4*np.sin(al*.02+r*.05); s1, s2 = .5+.5*np.sin(r*.8+w*2.4), .5+.5*np.sin(r*2.3+w*3+al*.012); fi = grain(ac+lng*al[:, None]*.12, .5, 2)
    c = A([46, 64, 101.])*(.52+.12*s1+.12*s2+.52*fi)[:, None]*(.78+.44*grain(p, .025, 3))[:, None]; dk = np.clip((grain(p, .05, 4)-.60)*4, 0, 1)[:, None]*.5; c = c*(1-dk)+A([26, 34, 54])*dk
    e = np.clip((.955-np.sort(n_, 1)[:, 2])*7, 0, 1)[:, None]*.34; c = c*(1-e)+A([84, 116, 164])*e; so = np.clip((70-p[:, 2])/70, 0, 1)[:, None]*.35; col[k] = c*(1-so)
    k = mt == 'Br'; p, n_ = pos[k], nor[k]; g1, g2 = grain(p, .08, 11), grain(p, .4, 12); c = A([66, 108, 138.])*(.42+.42*g1+.42*g2)[:, None]; h = np.clip((grain(p, .055, 13)-.52)*5, 0, 1)[:, None]*.6; c = c*(1-h)+A([34, 60, 80])*h; v = np.clip((grain(p, .11, 14)-.70)*7, 0, 1)[:, None]*.35; c = c*(1-v)+A([84, 104, 92])*v
    e = np.clip((.95-np.sort(np.abs(n_), 1)[:, 2])*5, 0, 1)[:, None]*.28; c = c*(1-e)+A([122, 172, 202])*e; q = p-A([K.JT[0], K.JT[1], 0]); r = np.hypot(q[:, 0], q[:, 1]); dish = (bn[k] == 'Arm2') & (p[:, 2] > 858) & (n_[:, 2] > .2) & (r < 54); c[dish] *= (.50+.32*(r[dish]/54)**2+.3*grain(p[dish], .12, 15))[:, None]; col[k] = c      # 皿の内は、煤けている
    k = mt == 'Dk'; p = pos[k]; c = A([40, 40, 44.])*(.62+.42*grain(p, .1, 16)+.36*grain(p, .5, 17))[:, None]; j = bn[k] == 'Jabara'; y = p[j, 1]; t = np.clip((-4-y)/156, 0, 1); hw = np.where(True, 101-40*t, 0); hh = 103-35*t; out = np.maximum(np.abs(p[j, 0])-hw, np.abs(p[j, 2]-(712-18*t))-hh)
    ridge = np.clip((out+6)/6, 0, 1)[:, None]; cj = A([44, 50, 60.])*(.42+.5*grain(p[j], .10, 18)+.25*grain(p[j], .6, 19))[:, None]; cj = cj*(.62+.5*ridge)+A([40, 60, 90])*(ridge**3*.34*(grain(p[j], .06, 20) > .42)[:, None]); c[j] = cj
    hd = (bn[k] == 'Body') & (p[:, 2] > 829); c[hd] = A([34, 46, 66])*(.7+.5*grain(p[hd], .3, 21))[:, None]; col[k] = c
    k = mt == 'Gm'; q = pos[k]-K.LENS; im = S['front'].astype(np.float32); g = float(S['ground']); col[k] = np.stack([ndi.map_coordinates(im[..., i], [g-(K.LENS[2]+q[:, 2]*.94), 374.6+q[:, 0]*.94], order=1, mode='nearest') for i in range(3)], 1)
    k = mt == 'Ph'; c = np.zeros((k.sum(), 3)); p = pos[k]; b = bn[k]
    for i, (n_, (x, y, z, t)) in enumerate(K.PHOTO.items()):
        m = b == 'Photo'+n_; q = p[m]-A([x, y, z]); u, v = q[:, 0]*np.cos(t)+q[:, 2]*np.sin(t), q[:, 2]*np.cos(t)-q[:, 0]*np.sin(t); g = grain(q+i*40, .06, 22); f = grain(q+i*40, .4, 23); pa = A([146, 168, 178.])*(.74+.2*g+.16*f)[:, None]; ins = np.clip((20-np.abs(u))/1.2, 0, 1)*np.clip((26-np.abs(v-5))/1.2, 0, 1)*(nor[k][m][:, 1] < .2); im_ = A([70, 82, 90.])*(.55+.75*g+.2*f+.25*np.clip(v/40, -1, 1))[:, None]; e = np.clip((np.maximum(np.abs(u)-21, np.abs(v)-33)+3*g)/4, 0, 1)[:, None]*.4; c[m] = (pa*(1-ins[:, None])+im_*ins[:, None])*(1-e)
    col[k] = c
    k = mt == 'Ko'; col[k] = A([26, 26, 28])*(.7+.6*grain(pos[k], .4, 24))[:, None]; k = np.isin(nm, ('Himo', 'Shizuku')); col[k] = A([18, 17, 18])*(.8+.5*grain(pos[k], .3, 25))[:, None]
    # 焼けた布：黒に近い灰、裾は茶に焼け、くぼみは暗い
    k = nm == 'Nuno'; p, n_ = pos[k], nor[k]; g1, g2, g3 = grain(p*[1, 1, .25], .06, 26), grain(p, .035, 27), grain(p, .55, 28); th = np.arctan2(p[:, 0], p[:, 1]-20); f = .5+.5*np.sin(th*38+3*grain(p, .02, 29)*4); from scipy.spatial import cKDTree; K.cloth(); d_, i_ = cKDTree(K.FOLDS[0].reshape(-1, 3)).query(p, k=6, workers=1); w_ = 1/(d_+1.); fo = (K.FOLDS[1].ravel()[i_]*w_).sum(1)/w_.sum(1); c = A([58, 58, 58.])*((.46+.40*g1+.08*f+.22*g3)*np.clip(1+.62*fo, .38, 1.75))[:, None]
    sc = np.clip((640-p[:, 2])/170, 0, 1)*np.clip((g2-.40)*4.5, 0, 1)*np.clip(.9+.4*fo, .4, 1); c = c*(1-.72*sc[:, None])+A([50, 68, 92.])*(.6+.5*g1+.2*g3)[:, None]*.72*sc[:, None]; inn = (n_[:, 0]*p[:, 0]+n_[:, 1]*(p[:, 1]-40)) < 0; inn &= p[:, 2] < 825; c[inn] *= .42; e = np.clip((500-p[:, 2])/80, 0, 1)*np.clip((grain(p, .09, 30)-.5)*4, 0, 1); c = c*(1-.5*e)[:, None]
    # 後ろは、設計図のひだとたるみを写す（斜めに回る横までは、計算の色へなじませる）
    g = float(S['ground']); im = S['back'].astype(np.float32); ms = ndi.binary_erosion(S['m_back'], iterations=5); yy, xx = np.mgrid[0:im.shape[0], 0:im.shape[1]]; Z_ = g-yy; ms &= (Z_ < 822) & (np.abs(xx-266) < np.interp(Z_, (380, 520, 760, 840), (120, 196, 134, 118))) & (Z_ > 440); ms &= ~ndi.binary_dilation((im.max(2) > 128) | (im[..., 2]-im[..., 0] > 44), iterations=4); ds, ix = ndi.distance_transform_edt(~ms, return_indices=True); im = im[tuple(ix)]
    sx = p[:, 0]*np.interp(p[:, 2], (380, 520, 760, 840), (.90, .92, .98, .92)); b_ = np.stack([ndi.map_coordinates(im[..., i], [g-np.clip(p[:, 2]*1.0, 428, 818), 266-sx], order=1, mode='nearest') for i in range(3)], 1)*1.12*(.86+.28*g3)[:, None]
    fy = np.clip((p[:, 1]-(30+40*np.clip((800-p[:, 2])/350, 0, 1)))/60, 0, 1)*(~inn); fy = (fy*fy*(3-2*fy)*np.clip(np.abs(n_[:, 1])*2.4-.35, 0, 1)*np.clip(1.5-ndi.map_coordinates(ds, [g-p[:, 2], 266-sx], order=1, mode='nearest')/12, 0, 1))[:, None]; col[k] = c*(1-fy)+b_*fy
    k = nm == 'Sumi'; p = pos[k]; c = A([33, 30, 30.])*(.55+.5*grain(p*[1, 1, .2], .12, 31)+.35*grain(p, .4, 32))[:, None]; l = np.clip((330-p[:, 2])/150, 0, 1)[:, None]; col[k] = c*(1-.35*l)
