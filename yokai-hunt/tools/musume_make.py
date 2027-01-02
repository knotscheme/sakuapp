"""花の着物の女の子：形（musume_shape）に、設定画の絵をそのまま貼る。
→ art/tex/musume_{color,rough}.jpg, _normal.png（着物と履物）, musume_extra_*（顔と手）, musume_hair_*（髪と簪、透ける）, $WORK/mob_musume.blend, $WORK/musume_x.npz"""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import cv2, musume_shape as M
from sculpt import raster, normals, ndi
from kaihatsu_head import fill
A = np.array; WORK = os.environ['WORK']; ss, nz, K, Q = M.ss, M.nz, M.K, M.Q; RAW = f'{ROOT}/art/raw/musume_'; rng = np.random.default_rng(3); T = 2048
IM = {k: cv2.imread(f'{RAW}{k}.jpg').astype(np.float32) for k in ('sheet', 'naname', 'parts')}; SH, HD, PT = IM['sheet'], IM['naname'], IM['parts']
lum = lambda i: i.max(-1); sat = lambda i: i.max(-1)-i.min(-1); box = lambda im, x0, y0, x1, y1: (lambda m: (m.__setitem__((slice(y0, y1), slice(x0, x1)), True), m)[1])(np.zeros(im.shape[:2], bool))
er = lambda m, n: cv2.erode(m.astype(np.uint8), np.ones((n, n))).astype(bool); di = lambda m, n: cv2.dilate(m.astype(np.uint8), np.ones((n, n))).astype(bool)
def poly(im, P): m = np.zeros(im.shape[:2], np.uint8); cv2.fillPoly(m, [A(P, np.int32)], 1); return m > 0
def at(im, u, v): return np.stack([ndi.map_coordinates(im[..., i], [np.clip(v, 0, im.shape[0]-1), np.clip(u, 0, im.shape[1]-1)], order=1, mode='nearest') for i in range(im.shape[2])], 1) if im.ndim == 3 else ndi.map_coordinates(im.astype(np.float32), [np.clip(v, 0, im.shape[0]-1), np.clip(u, 0, im.shape[1]-1)], order=1, mode='nearest')
PURP = A([140., 62, 92])      # 着物の地の紫 (BGR)


# ── 布の絵の下ごしらえ：髪・帯・輪郭線を取り除いて、まわりの柄で埋める ──
dark = lambda im, a=62: (lum(im) < a) & (sat(im) < 42)
def clean(im, region, bad, purple=True): ok = er(region, 3) & ~bad; f = fill(im.copy(), (ok & ((im[..., 0] > im[..., 2]+18) | (not purple))).astype(np.float32)); k = cv2.GaussianBlur(er(ok, 3).astype(np.float32), (0, 0), 1.)[..., None]; return im*k+f*(1-k)
bgS = (SH.min(2) > 175) & (sat(SH) < 34); _n, _lb, _st, _ = cv2.connectedComponentsWithStats(bgS.astype(np.uint8)); bgS = np.isin(_lb, 1+np.flatnonzero(_st[1:, 4] > 900)); bgS = di(bgS, 3)
tf = poly(SH, [(180, 196), (343, 196), (331, 268), (331, 386), (190, 386), (190, 268)]); hairF = di(dark(SH, 74) & box(SH, 190, 30, 335, 226), 5)
TF = clean(SH, tf, hairF | di(box(SH, 0, 266, 1344, 357), 3) | poly(SH, [(226, 170), (296, 170), (290, 196), (262, 232), (240, 270), (222, 270), (250, 226), (236, 196)]))
tb = poly(SH, [(1000, 196), (1166, 192), (1157, 256), (1155, 385), (1005, 385), (1005, 250)]); TB = clean(SH, tb, di(dark(SH, 80) & box(SH, 1005, 30, 1160, 244), 7) | box(SH, 0, 250, 1344, 358))
def skirt_im(x0t, x1t, x0b, x1b, y0=97, y1=467):      # 前後の裾の絵を、真っすぐな四角へ伸ばす
    H, W = 720, 560; v, u = np.mgrid[0:H, 0:W].astype(np.float32); t = v/(H-1); l, r = x0t+(x0b-x0t)*t+2.5, x1t+(x1b-x1t)*t-2.5; return cv2.remap(PT, l+(r-l)*u/(W-1), y0+(y1-y0)*t+(-6*np.sin(np.pi*u/(W-1)) if 0 else 0), cv2.INTER_CUBIC).clip(0, 255)
SKF, SKB = skirt_im(178, 384, 163, 396), skirt_im(566, 783, 552, 798); OHF = cv2.resize(PT[60:92, 184:380], (560, 90), interpolation=cv2.INTER_CUBIC).clip(0, 255); OHB = cv2.resize(PT[60:92, 572:777], (560, 90), interpolation=cv2.INTER_CUBIC).clip(0, 255)
SKS = clean(SH, poly(SH, [(604, 512), (680, 505), (741, 480), (746, 662), (603, 652)]), bgS)
slF = {1: poly(SH, [(345, 204), (440, 362), (386, 399), (378, 440), (377, 486), (364, 498), (346, 480), (338, 396), (334, 280)]), -1: poly(SH, [(176, 204), (82, 362), (133, 399), (143, 440), (143, 486), (156, 498), (176, 480), (182, 396), (187, 280)])}
slB = {1: poly(SH, [(997, 204), (902, 358), (952, 398), (964, 440), (965, 486), (978, 498), (996, 480), (1002, 396), (1004, 280)]), -1: poly(SH, [(1167, 200), (1264, 358), (1212, 398), (1201, 440), (1200, 486), (1186, 498), (1166, 480), (1158, 396), (1158, 280)])}
lin = lambda im: (sat(im) < 50) & (lum(im) > 130)      # 振りの内側の、淡い裏地
SLF, SLB = {k: clean(SH, m, bgS) for k, m in slF.items()}, {k: clean(SH, m, bgS | di(lin(SH) & (box(SH, 1000, 360, 1020, 480) | box(SH, 1143, 360, 1160, 480)), 5)) for k, m in slB.items()}
SLS = clean(SH, poly(SH, [(690, 202), (712, 204), (728, 260), (733, 372), (764, 448), (745, 474), (724, 482), (700, 502), (684, 478), (663, 452), (662, 424), (626, 402), (636, 350), (654, 258), (664, 216)]), di(dark(SH, 74) & box(SH, 600, 30, 770, 262), 5) | bgS | (box(SH, 620, 404, 668, 480) & (SH[..., 2] > SH[..., 0]+20)))
ob = PT[592:686, 92:312].copy(); l_ = ob[:, 3:88]; m_ = np.ones(l_.shape[:2], np.float32); m_[21:49] = 0; l_ = np.where(m_[..., None] > 0, l_, np.roll(l_, 34, 0)); l_ = cv2.GaussianBlur(l_, (0, 0), .01) if 0 else l_; OB = np.hstack([l_, l_[:, ::-1], l_]); AG = cv2.resize(PT[550:572, 96:308], (600, 60), interpolation=cv2.INTER_CUBIC)
BW = clean(PT, poly(PT, [(396, 533), (470, 558), (530, 558), (606, 533), (614, 620), (630, 655), (560, 706), (524, 640), (476, 640), (445, 706), (375, 655), (392, 620)]), np.zeros(PT.shape[:2], bool), False)


# ── 顔 ──
def faces():
    f = poly(HD, [(104, 330), (118, 306), (130, 298), (250, 298), (262, 306), (276, 330), (277, 380), (270, 408), (252, 432), (230, 450), (208, 459), (190, 461), (172, 459), (150, 450), (128, 432), (110, 408), (103, 380)]) | poly(HD, [(144, 452), (238, 452), (212, 500), (190, 512), (168, 500)])
    keep = box(HD, 116, 322, 172, 354) | box(HD, 212, 322, 266, 354) | box(HD, 112, 300, 262, 322) | box(HD, 148, 392, 232, 436) | box(HD, 166, 356, 214, 388); bad = di((lum(HD) < 118) & ~keep, 5); bad |= di((lum(HD) < 84) & box(HD, 90, 240, 290, 301), 7); lineof = box(HD, 100, 436, 280, 468) & (lum(HD) < 175); bad |= di(lineof, 5); bad |= (HD[..., 0] > HD[..., 2]-14) & ~keep; F_ = fill(HD.copy(), (er(f, 5) & ~bad).astype(np.float32))
    s = poly(HD, [(706, 302), (760, 306), (770, 340), (780, 390), (788, 440), (786, 474), (765, 456), (736, 455), (724, 446), (718, 428), (712, 420), (735, 402), (706, 398), (704, 386), (697, 374), (712, 345)]); b = di(lum(HD) < 120, 5) | (HD[..., 0] > HD[..., 2]-14); return F_, fill(HD.copy(), (er(s, 5) & ~b).astype(np.float32))
FF, FS = faces(); q_ = lambda im, x0, y0, x1, y1: im[y0:y1, x0:x1].reshape(-1, 3).mean(0); FS = FS*(q_(FF, 104, 372, 122, 400)/q_(FS, 750, 372, 775, 400)); SKIN = q_(FF, 170, 436, 212, 446)


HSK = q_(SH, 82, 396, 96, 410)*1.06; print('肌', SKIN.round(), HSK.round())


def skin(p, n, nm):
    if nm.startswith('Ear'): d = ((p[:, 1]-21)/13)**2+((p[:, 2]-896)/22)**2; g = np.abs(p[:, 0]); return SKIN*A([.90, .92, .98])*(1-.30*np.exp(-((d-.36)/.16)**2))[:, None]
    u, v = p[:, 0]/Q+M.HX, 172+(1027.5-p[:, 2])/Q; f = at(FF, u, v); s = at(FS, (p[:, 1]+85)/Q+M.HS, v); a = np.abs(p[:, 0])/Q; w = (1-ss(a, 76, 87))*ss(-p[:, 1], 12, 30); under = ss(-n[:, 2], .35, .75)*ss(v, 452, 460); c = f*w[:, None]+s*(1-w)[:, None]
    low = ss(v, 458, 463)*ss(p[:, 1], -66, -52); c = c*(1-low[:, None])+SKIN*A([.70, .76, .84])*(1+.22*ss(v, 468, 500))[:, None]*low[:, None]; c = c*(1-.35*under)[:, None]+SKIN*A([.72, .78, .86])*(.35*under)[:, None]; hid = ss(a, 86, 90)*ss(p[:, 1], 6, 22); return c*(1-hid*.35)[:, None]


# ── 布 ──
def cloth(p, n, nm):
    x, y, z = p.T; v = M.GY-z/K; uf, ub, us = x/K+M.CX, M.BX+2-x/K, y/K+M.SX; ny, nx = -n[:, 1], np.abs(n[:, 0]); f, b, s = np.clip(ny, 0, 1)**3, np.clip(-ny, 0, 1)**3, nx**3
    if nm == 'Torso':
        c = at(TF, uf, v)*(f+.02)[:, None]+at(TB, ub, v)*(b+.02)[:, None]+PURP*(s*.8)[:, None]; c /= (f+b+.04+s*.8)[:, None]; w = M.tab(z, M.TT)[0]; o = ss(-z, -558, -552)[:, None]; t = np.clip(x/w*.5+.5, .01, .99)*559; q = np.where((ny > 0)[:, None], at(OHF, t, (555-z)/45*88), at(OHB, 559-t, (555-z)/45*88)); c = c*(1-o)+q*o; return c*(1-.42*np.exp(-((z-553)/7)**2))[:, None]
    if nm == 'Skirt':
        w, cy, d, e = M.tab(z, M.TS); t = np.arctan2(x/w, -(y-cy)/d); t = np.arctan2(np.sign(np.sin(t))*np.abs(np.sin(t))**(e/2), np.sign(np.cos(t))*np.abs(np.cos(t))**(e/2)); fr = np.abs(t) < np.pi/2; h = lambda q: np.sin(q)*.45+q/(np.pi/2)*.55; vv = (v-385)/(668-385)*719
        af, ab = np.clip(h(np.clip(t, -np.pi/2, np.pi/2)), -1, 1), np.clip(h(np.clip(np.where(t > 0, np.pi-t, -np.pi-t), -np.pi/2, np.pi/2)), -1, 1); c = np.where(fr[:, None], at(SKF, (af+1)/2*559, vv), at(SKB, (1-ab)/2*559, vv)); k = np.exp(-((np.abs(t)-np.pi/2)/.30)**2)*ss(v, 500, 540)
        return (c*(1-k[:, None])+at(SKS, us, v)*k[:, None])*(1-.45*np.exp(-((z-513)/6)**2))[:, None]
    if nm.startswith('Sleeve'):
        g = 1 if nm[-1] == 'L' else -1; o = np.clip(n[:, 0]*g, 0, 1)**3; i = np.clip(-n[:, 0]*g, 0, 1)**3; cen = lambda u, l, r: l+(r-l)*(.03+.94*np.clip((u-l)/(r-l), 0, 1)); ou, in_, fr, bk = M.tab(v, M.SL)
        uu = np.abs(x)/K; hf = cen(M.CX-uu, ou, in_); c = at(SLF[g], hf if g < 0 else 2*M.CX-hf, v)*(f+.02)[:, None]+at(SLB[g], (M.BX+1)-g*(M.CX-hf), v)*(b+.02)[:, None]+at(SLS, cen(us, fr, bk), v)*(o*1.1)[:, None]+at(SLB[g], (M.BX+1)-g*(M.CX-hf), v)*(i*.6)[:, None]; c /= (f+b+.04+o*1.1+i*.6)[:, None]
        m = ss(-n[:, 2], .42, .62)*ss(v, 350, 366)*(1-ss(v, 404, 412))*(uu > 60); lin_ = A([112., 62, 122])*(.42+.5*np.abs(ss(v, 362, 402)-.5)*2+.0*x)[:, None]; rim = np.exp(-((-n[:, 2]-.40)/.09)**2)*ss(v, 352, 362)*(1-ss(v, 402, 410)); c = c*(1-m[:, None])+lin_*m[:, None]; return c*(1-rim[:, None]*.8)+A([120., 92, 196])*rim[:, None]*.8
    if nm == 'SkirtIn': return np.tile(A([104., 74, 150]), (len(p), 1))*(.35+.5*ss(-z, -190, -90))[:, None]
    if nm == 'Obi':
        w, cy, d, e = M.tab(np.full(len(z), 608.), M.TT); t = np.arctan2(x/w, -(y-cy)/d)/np.pi*2; t = np.abs((t*1.05+1) % 4-2)/2; return at(OB, 3+t*212, (662-z)/106*92)*(1-.35*np.maximum(np.exp(-((z-662)/5)**2), np.exp(-((z-556)/4)**2)))[:, None]
    if nm == 'Obiage': t = np.arctan2(x, -(y+6))/np.pi*2; t = np.abs((t+1) % 4-2)/2; return at(AG, 4+t*590, 4+(692-z)/30*52)*(1-.30*np.exp(-((z-663)/6)**2))[:, None]
    if nm == 'Himo': t = np.arctan2(x, -(y+6)); return A([136., 72, 108])*(1+.28*np.sin(t*150+z*1.1))[:, None]*(.8+.3*ss(z, 602, 612))[:, None]
    if nm[:4] in ('Tare', 'Hane', 'Knot'):
        px, py = 502-x*1.02, 531+(712-z)*1.035; c = at(BW, px, py); y0 = float(M.tback(0, 610.)); return c*(1-.38*(1-ss(y, y0+4, y0+26)))[:, None]
    if nm.startswith('Zori'): top = ss(n[:, 2], .5, .8)[:, None]; return A([74., 40, 62])*(1-top)+A([112., 62, 92])*top-10*np.exp(-((z-13)/1.6)**2)[:, None]*(1-top)
    if nm[:4] in ('Hana', 'Mae1'): return A([140., 66, 106])+A([60., 70, 74])*(np.sin(x*.9+y*.31)*np.sin(y*.42+z*.7) > .78)[:, None]
    if nm.startswith('Tabi') or nm.startswith('Shin'): f_ = .5+.5*np.sin(z*.21+y*.05); g = np.abs(x)-57; split = np.exp(-((g+3-(y+50)*.05)/1.5)**2)*(y < -40); return A([236., 234, 236])*(1-.05*f_-.10*ss(-n[:, 2], -.2, .7)-.45*split)[:, None]*(1-.35*ss(z, 95, 130))[:, None]
    return np.tile(PURP, (len(p), 1))


def eri(p, n, uv, nm):
    a = uv[:, 1]; c = np.tile(PURP*1.02, (len(p), 1))*(1+.05*np.sin(p[:, 2]*.3+p[:, 0]*.2))[:, None]; e = np.minimum(a, 1-a); r = np.exp(-((e-.20)/.045)**2)[:, None]; return (c*(1-r)+A([112., 84, 206])*r)*(1-.35*ss(-e, -.14, -.05))[:, None]


# ── 髪：後ろ姿の絵の毛流れを折り返して回し、前髪は正面の絵のまま ──
HK = fill(HD.copy(), er(dark(HD, 135) & poly(HD, [(1064, 196), (1120, 178), (1190, 178), (1250, 200), (1268, 260), (1274, 420), (1282, 560), (1040, 560), (1052, 420), (1056, 300)]) & ~box(HD, 1020, 200, 1062, 400), 3).astype(np.float32)); HF_ok = dark(HD, 150) & box(HD, 60, 170, 300, 312); HFR = fill(HD.copy(), er(HF_ok & ~box(HD, 268, 195, 350, 400), 3).astype(np.float32))
BA = ((HD[..., 2]-HD[..., 0] < 44) | (lum(HD) < 118)) & box(HD, 60, 170, 300, 312); BA[:226] = 1; BA = cv2.GaussianBlur(BA.astype(np.float32), (0, 0), .8)
def hair(p, av, side, tuck):
    v, c = av.T; arc = np.interp(c, [0, 34, 47], [0, 208, 330]); r = np.abs((arc+88) % 176-88) if 0 else 88-np.abs(arc % 176-88); col = at(HK, 1162-side*(4+r), np.where(v < 222, 222+(222-v)*.8, v)*np.interp(v, [170, 604], [1, .985])); lx = p[:, 0]/Q; bang = ss(c, 28, 34)*(1-ss(v, 306, 312)); col = col*(1-bang[:, None])+(at(HFR, M.HX+np.minimum(lx, 70), v)*(1-ss(lx, 44, 66))[:, None]+at(HFR, M.HX-np.abs(lx), v)*ss(lx, 44, 66)[:, None])*bang[:, None]
    lk = np.sin(arc*.31+1.7*np.sin(arc*.083)); tip = lambda e, h: 1-ss(v, e-h*(.5+.5*lk)-3, e-h*(.5+.5*lk)+9); a = np.ones(len(v)); br = c < 23.5; a = np.where(br, tip(598-8*ss(c, 6, 22), 34), tip(584, 30)); fc = np.interp(v, [500, 540, 584], [0, .25, 1.]); wid = np.abs(c-28.5)/5.2; a = np.where(br, a, a*(1-ss(wid, 1.15-fc*.75, 1.35-fc*.72)*(v > 500)))
    x_ = np.abs(lx); w = (1-ss(x_, 90, 94))*(c > 32); al = at(BA, np.where(lx > 66, -lx, lx)+M.HX, v); a = a*(1-w*(c > 33.2))+np.where(v > 226, al, 1)*w*(c > 33.2); low = (c > 33)*ss(v, 300, 306)*(x_ >= 90); a = a*(1-low*(c > 33.5))
    cut = 288+np.clip(x_-52, 0, 40)*.62+4*lk; a = np.where((c > 33.2) & (x_ < 92), a*(1-ss(v, cut-2, cut+3)), a)
    if tuck == 'in': return np.c_[np.clip(col*.5, 6, 200), a*255]
    if tuck: a = np.where(v > 300, tip(576, 30), 1); col = col*.55
    return np.c_[np.clip(col, 6, 200), np.clip(a, 0, 1)*255]


def make_relief(o):
    im = IM[o['img'].split('_')[1]]; x0, y0, x1, y1 = o['box']; pad = 6; c = im[y0-pad:y1+pad, x0-pad:x1+pad]; k = 4; C = cv2.resize(c, None, fx=k, fy=k, interpolation=cv2.INTER_CUBIC).clip(0, 255); L, Sx = lum(C), sat(C); nm = o['name']
    fg = {'Kanzashi': ((Sx > 52) & (L > 88)) | ((C[..., 2] > 150) & (L > 150)), 'Fusa': ((C[..., 0] > C[..., 1]+8) & (L > 95) | (C.min(2) > 150) & (C[..., 0] > C[..., 1]-3)), 'Hana': (Sx > 0) & (C.min(2) < 172) & (L > 60) | ((C[..., 1] < C[..., 2]-42)), 'Musubi': (C[..., 0] > C[..., 1]-1) & (L < 225)}[nm]
    fg = cv2.morphologyEx(fg.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((9, 9))); fg = cv2.morphologyEx(fg, cv2.MORPH_OPEN, np.ones((5, 5)))
    if nm == 'Hana': yy, xx = np.mgrid[0:C.shape[0], 0:C.shape[1]]; fg = ((xx/k-pad-14)**2+(yy/k-pad-15.5)**2 < 12.4**2).astype(np.uint8)
    n, lb, st, _ = cv2.connectedComponentsWithStats(fg); fg = np.isin(lb, 1+np.flatnonzero(st[1:, 4] > (120 if nm != 'Musubi' else 260))); fg = di(fg, 3 if nm != 'Musubi' else 3); C = fill(C.astype(np.float32), er(fg, 3).astype(np.float32)); d = cv2.distanceTransform(fg.astype(np.uint8), cv2.DIST_L2, 5)/k; al = cv2.GaussianBlur(fg.astype(np.float32), (0, 0), 1.6); al = np.clip((al-.25)/.5, 0, 1)
    u, v = o['grid']; h = at(d, (u.ravel()-x0+pad)*k, (v.ravel()-y0+pad)*k).reshape(u.shape); h = o['puff']*np.clip(h/(o['puff']*.9), 0, 1)**.6; P = o['place'](u, v, h); V, F, U = M.grid(P); near = at(di(fg, 25), (u.ravel()-x0+pad)*k, (v.ravel()-y0+pad)*k) > .02; F = F[near[F].any(1)]; ref = o['place'](u, v, h-20).reshape(-1, 3); F = M.outward(V, F, ref[F].mean(1)); ix, inv = np.unique(F, return_inverse=True)
    if o['bone'] in ('Head', 'Fusa'): V, U, uu, vv = [np.concatenate([q, q]) for q in (V, U, u.ravel(), v.ravel())]; F = np.r_[F, F[:, ::-1]+len(V)//2]; ix, inv = np.unique(F, return_inverse=True)
    else: uu, vv = u.ravel(), v.ravel()
    w = al*255; uv = np.stack([(uu-x0+pad)*k/C.shape[1], (vv-y0+pad)*k/C.shape[0]], 1); o.update(V=V[ix], F=inv.reshape(-1, 3), U=uv[ix], pic=np.dstack([C, w]), wh=(C.shape[1], C.shape[0]))


def simplify_hand(o, n=1900):
    """手の形を粗くし、二方向の展開へ貼り直す"""
    V, F = o['V'], o['F']; _, i, inv = np.unique(np.round(V, 4), axis=0, return_index=True, return_inverse=True); f = inv.ravel()[F]; f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 2] != f[:, 0])]; P = V[i].copy(); E = np.unique(np.sort(np.r_[f[:, :2], f[:, 1:], f[:, ::2]], 1), axis=0); c = np.bincount(E.ravel(), minlength=len(P))[:, None]+1e-9      # 子供の手：骨ばった所をならし、少しふっくらさせる
    for k_ in range(28): S_ = np.zeros_like(P); np.add.at(S_, E[:, 0], P[E[:, 1]]); np.add.at(S_, E[:, 1], P[E[:, 0]]); P = P+(S_/c-P)*.5
    P = P+normals(P, f.astype(np.int32))*1.1; me = bpy.data.meshes.new('h'); me.from_pydata(P.tolist(), [], f.tolist()); b = bpy.data.objects.new('h', me); bpy.context.scene.collection.objects.link(b); md = b.modifiers.new('d', 'DECIMATE'); md.ratio = n/len(f); dg = bpy.context.evaluated_depsgraph_get(); m2 = b.evaluated_get(dg).to_mesh(); m2.calc_loop_triangles(); v = A([q.co for q in m2.vertices]); t = A([q.vertices for q in m2.loop_triangles]); u, F_, U = M.unwrap(v, t); bpy.data.objects.remove(b); o.update(V=v[u], F=F_, U=U, NN=normals(v, t.astype(np.int32))[u])


def pack(ps, S_):
    ks = sorted(range(len(ps)), key=lambda i: -ps[i]['wh'][1])
    def tr(s):
        o, x, y, h = {}, 2, 2, 0
        for i in ks:
            w_, h_ = [max(10, int(q*s)) for q in ps[i]['wh']]
            if x+w_+4 > S_: x, y, h = 2, y+h+4, 0
            if x+w_+4 > S_ or y+h_+4 > S_: return None
            o[i] = (x, y, w_, h_); x += w_+4; h = max(h, h_)
        return o
    lo, hi = .05, 6
    for _ in range(24): m = (lo+hi)/2; lo, hi = (m, hi) if tr(m) else (lo, m)
    return tr(lo), lo


def weld(V, F):
    N0 = normals(V, F.astype(np.int32)); _, iv = np.unique(np.round(V, 2), axis=0, return_inverse=True); iv = iv.ravel(); fn = np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]]); S = np.zeros((iv.max()+1, 3)); [np.add.at(S, iv[F[:, i]], fn) for i in range(3)]; return nz(S)[iv]


def bake(ps, S_, tag, rough):
    at_, k = pack(ps, S_); print(tag, '絵の倍率', round(k, 2)); al = tag == 'hair'; img = np.zeros((S_, S_, 4), np.float32); ro = np.full((S_, S_), rough, np.float32); on = np.zeros((S_, S_), bool)
    for i, o in enumerate(ps):
        x, y, w, h = at_[i]; uv = o['U']*[w-1, h-1]+[x, y]; V, N = o['V'], o['NN'] if 'NN' in o else weld(o['V'], o['F']); o['UV'] = np.c_[(uv[:, 0]+.5)/S_, 1-(uv[:, 1]+.5)/S_]; av = o.get('av', np.zeros((len(V), 2))); attr = np.c_[V, N, o['U'], av].astype(np.float32); uu = uv-[x-2, y-2]; _, a, f = raster(uu.astype(np.float32), np.zeros(len(V), np.float32), o['F'].astype(np.int32), attr, w+4, h+4); m = f >= 0
        if not m.any(): continue
        ij = ndi.distance_transform_edt(~m, return_distances=False, return_indices=True); a = a[tuple(ij)]; full = ndi.binary_dilation(m, iterations=3); q = a[full]; p, n, u_, av_ = q[:, :3], nz(q[:, 3:6]), q[:, 6:8], q[:, 8:]; nm = o['name']; r = rough
        if 'pic' in o: C = o['pic']; c = at(C, u_[:, 0]*C.shape[1], u_[:, 1]*C.shape[0])
        elif o['mat'] == 'hair': c = hair(p, av_, o['side'], 'in' if o.get('inn') else o.get('tuck'))
        elif o['mat'] == 'skin': c = skin(p, n, nm)
        elif o['mat'] == 'hand': import nhand; c = nhand.paint('musume', M.HANDP+(1.,), nm, p, n, HSK)
        elif o['mat'] == 'eri': c = eri(p, n, u_, nm)
        elif o['mat'] == 'uchi': e = np.minimum(u_[:, 1], 1-u_[:, 1]); c = A([232., 230, 238])*(1-.22*ss(-e, -.2, -.03))[:, None]*(.92+.08*np.sin(p[:, 2]*.4))[:, None]
        else: c = cloth(p, n, nm)
        if c.shape[1] == 3: c = np.c_[c, np.full(len(c), 255.)]
        Y, X_ = np.nonzero(full); img[Y+y-2, X_+x-2] = c; on[Y+y-2, X_+x-2] = 1; ro[Y+y-2, X_+x-2] = {'skin': .62, 'hand': .62, 'hair': .42, 'relief': .45, 'zori': .35, 'bow': .55, 'obi': .55}.get(o['mat'], .72)
    if not al: i = ndi.distance_transform_edt(~on, return_distances=False, return_indices=True); img = img[tuple(i)]
    c = np.clip(img[..., :3], 0, 255); gr = cv2.cvtColor(c.astype(np.float32), cv2.COLOR_BGR2GRAY)/255; h = np.clip(ndi.gaussian_filter(gr, .8)-ndi.gaussian_filter(gr, 4), -.12, .12)*(.35 if tag in ('', 'suso') else .22 if tag == 'extra' else .8); gx, gy = cv2.Sobel(h, cv2.CV_32F, 1, 0)/8, cv2.Sobel(h, cv2.CV_32F, 0, 1)/8; e = ndi.binary_erosion(on, iterations=2); gx[~e] = gy[~e] = 0; nm = np.stack([-gx*7, gy*7, np.ones_like(gx)], 2); nm = nm/np.linalg.norm(nm, axis=2, keepdims=True)*.5+.5
    b = f'{ROOT}/art/tex/musume_'+(tag+'_' if tag else ''); cv2.imwrite(b+'normal.png', (nm[..., ::-1]*255).astype(np.uint8)); cv2.imwrite(b+('rough.jpg' if not tag else 'rough.png'), (ro*255).astype(np.uint8))
    if al: cv2.imwrite(b+'color.png', np.dstack([c, img[..., 3]]).clip(0, 255).astype(np.uint8))
    else: cv2.imwrite(b+'color.jpg', c.astype(np.uint8), [1, 94])
    return img


if __name__ == '__main__':
    if 'dbg' in sys.argv: cv2.imwrite(WORK+'/dbg.jpg', np.hstack([cv2.resize(FF[280:500, 90:290], None, fx=3, fy=3), cv2.resize(FS[280:500, 690:890], None, fx=3, fy=3)]))
    reset(); P = M.everything()
    for o in P:
        if o['mat'] == 'relief': make_relief(o)
        if o['mat'] == 'hand': simplify_hand(o)
        if o['name'].startswith('Sleeve'): t = ss(o['V'][:, 2], 690, 790); o['V'][:, 0] -= np.sign(o['V'][:, 0])*15*t; o['V'][:, 2] -= 13*t      # 肩の布を、身頃へ沈めて、すき間を閉じる
        if o['mat'] in ('skin', 'hand', 'uchi'): o['tex'] = 'extra'
        elif o['tex'] == 'extra': o['tex'] = 'hair'
        if o['mat'] == 'hair': o['wh'] = (190, 640) if not o.get('tuck') and not o.get('inn') else (30, 300) if o.get('tuck') else (80, 260); o['U'] = o['U'][:, ::-1]      # 行=高さ
        if o['name'] in ('Skirt', 'SkirtIn', 'Obi', 'Obiage', 'Himo') or o['bone'] == 'Bow': o['tex'] = 'suso'
        if o['name'] == 'Head': o['wh'] = tuple(q*1.7 for q in o['wh'])
    P = [o for o in P if len(o['F'])]; tx = {k: bake([o for o in P if o['tex'] == k], T, '' if k == 'body' else k, .7) for k in ('body', 'suso', 'extra', 'hair')}
    np.savez(f'{WORK}/musume_x.npz', n=len(P), **{f'{i}_{k}': o[k] for i, o in enumerate(P) for k in ('V', 'F', 'UV')}, meta=A([(o['name'], o['tex'], o['bone']) for o in P])); print({k: sum(len(o['F']) for o in P if o['tex'] == k) for k in tx})
    for o in P:
        if o['tex'] not in ('body', 'suso'): continue
        me = bpy.data.meshes.new(o['name']); me.from_pydata(o['V'].tolist(), [], o['F'].tolist()); l = me.uv_layers.new(name='UVMap'); l.data.foreach_set('uv', o['UV'][o['F'].ravel()].ravel().astype(np.float32)); [setattr(q, 'use_smooth', True) for q in me.polygons]; bpy.context.scene.collection.objects.link(bpy.data.objects.new(o['name'], me))
    mat = bpy.data.materials.new('musume'); mat.use_nodes = True; nt = mat.node_tree; t = nt.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(f'{ROOT}/art/tex/musume_color.jpg'); nt.links.new(t.outputs[0], nt.nodes['Principled BSDF'].inputs['Base Color'])
    for o in bpy.data.objects:
        if o.type == 'MESH': o.data.materials.append(mat)
    bpy.ops.wm.save_as_mainfile(filepath=f'{WORK}/mob_musume.blend')
