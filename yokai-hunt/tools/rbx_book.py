"""妖怪図鑑の姿絵 art/rbx/ui/book_<名前>.png（背景なし）。ゲームと同じ模型・動きの一場面を描く。python tools/rbx_book.py <名前>"""
import os, sys, re
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D); who = sys.argv[1]; TRY = sys.argv[2:]      # 試しに描く時：動き 秒 向き 出す先
POSE = dict(onpumushi=('idle', .3, -38), yopiano=('kami', .55, -32), uwabaki=('idle', .4, -38), tobibako=('idle', .5, -34), dankazoe=('idle', .5, -22), tenko=('idle', .5, -30), kageboshi=('idle', .5, -30), yotsuashi=('tobi', .62, -40), akaname=('idle', .5, -40), bakedanuki=('kasa', .5, -34), ungaikyo=('hikari', 1.2, -26), nue=('idle', .5, -46), katashiro=('attack', .62, -38), gaki=('leap', .30, -46), karakasa=('idle', .5, -30), kamaitachi=('idle', .5, -52), oni=('walk', .3, -18), hero=('guard', .5, -34),
    datara=('smash', .62, -40), mokugyo=('call', .9, 34), karasu=('run', .2, -30), tengu=('idle', .5, -32), kappa=('palm', .35, -44), gama=('idle', .5, -38), dorotabo=('slam', .55, -34), ushioni=('roar', 1.3, -38),
    chochin=('spit', .9, -30), shamisen=('chord', .8, -35), oboro=('roar', .5, -35), honeonna=('play', 1.0, -28), momen=('whip', .60, -34), ningyo=('spin', .55, -36), tsuchigumo=('roar', 1.1, -40), nunobito=('walk', .5, -32), teshoji=('reach', .9, -34), yanushi=('roar', 1.6, -30), gashadokuro=('roar', 1.8, -28), jorogumo=('roar', 1.3, -30), shishi=('idle', 1.0, -40), funayurei=('swing', .5, -26), bakegani=('slam', .9, -34), isonade=('swipe', 1.0, -48), umibozu=('uzu', 2.4, -24)); clip, t, az = POSE[who]; S = 1500
if TRY: clip, t, az = TRY[0], float(TRY[1]), float(TRY[2])
src = open(f'{D}/preview_{"anim" if who in ("oni", "hero") else "mob"}.py', encoding='utf-8').read().split("if __name__ == '__main__':")[0]
n = src.count('return np.clip(im, 0, 255).astype(np.uint8)'); assert n == 1; src = src.replace('return np.clip(im, 0, 255).astype(np.uint8)', 'return np.dstack([np.clip(im, 0, 255), m*255.])')
src = src.replace('np.radians(8)', 'np.radians(0)') if who == 'oni' else src      # 鬼は低い所から見る：金棒を引きずって、こちらへ来る
BL = os.environ.get('BLADE')      # 刀を持ち替えた主人公（身支度の画面）：刀の模型と絵を、そのまま手に持たせる → hero_<刀>.png
if BL and BL != 'mumei':
    i = src.index('def pose_mesh(p)'); src = src[:i]+f"""
import sys as _s; _s.path.insert(0, ROOT+'/tools'); from rbx_glb import parts as _p
_g = _p(f'{{ROOT}}/art/rbx/sw_{BL}.glb'); _a = [q for q in _g if not q[0].startswith('Sheath')]; _b = [q for q in _g if q[0].startswith('Sheath')]
def _j(l):
    V, F, U, n = [], [], [], 0
    for _, v, u, f in l: V.append(v); U.append(u); F.append(f+n); n += len(v)
    return np.concatenate(V)*PX, np.concatenate(F), np.concatenate(U)
WV, WF, _u = _j(_a); SV, _f, _w = _j(_b); WV = WV+[0, 0, .066*PX]; NW = len(WV); sy = True; WF = np.r_[WF, _f+NW]; WC = np.c_[np.r_[_u, _w], np.zeros(len(_u)+len(_w))]
_t = [cv2.imread(f'{{ROOT}}/art/rbx/sw_{BL}_{{k}}.png').astype(np.float32) for k in ('color', 'metal', 'rough')]; _t[0] = _t[0]*(1-_t[1]/255)+np.clip(_t[0]*1.45+34, 0, 255)*_t[1]/255
"""+src[i:]
    a = 'c[k] = ow[k, :3]; n[k] = ow[k, 3:]'; assert src.count(a) == 1
    src = src.replace(a, "ws = _t[0].shape[0]; wc = [np.clip(ow[k, 1], 0, 1)*ws-.5, np.clip(ow[k, 0], 0, 1)*ws-.5]; c[k] = np.stack([ndi.map_coordinates(_t[0][..., i], wc, order=1, mode='nearest') for i in range(3)], 1); n[k] = ow[k, 3:]/(np.linalg.norm(ow[k, 3:], axis=1, keepdims=True)+1e-9); gl = np.full(len(k), .12); gl[k] = .15+1.1*(1-ndi.map_coordinates(_t[2][..., 0], wc, order=1, mode='nearest')/255)").replace('np.where(k, .9, .12)', 'gl')
sys.argv = [sys.argv[0], who]; g = dict(__name__='pv', __file__=f'{D}/preview_anim.py'); exec(compile(src, 'pv', 'exec'), g); cv2, np = g['cv2'], g['np']
if who in ('oni', 'hero'): g['SHOW'][who] = [(clip, 1)]; q = g['reel'](g[who]())[int(t*30)][0]; im = g['draw'](q, az, S, S, tuple(q['hip'][:2]))
else: g['JA'].update(akaname=g['JA']['akaname']*1.25, nue=g['JA']['nue']*1.12); g['JA']['kamaitachi'] = 1500; A2 = (-90, -160); im = g['draw']((who, clip, int(t*30), az, S, S, 0, tuple(g['info'](who, clip)[2][int(t*30)]-[0, 0] if who != 'kamaitachi' else A2)))
a = im[..., 3:]/255; k = cv2.GaussianBlur; c = np.clip(im[..., :3]*(1.08 if who == 'oni' else 1.22), 0, 255)*a      # 縁がにじまないように、色を先に掛けてから縮める
y, x = np.nonzero(a[..., 0]); p = 12; y0, y1, x0, x1 = y.min()-p, y.max()+p, x.min()-p, x.max()+p; w, h = x1-x0, y1-y0; W, H = 460, 600; s = min(W/w, H/h); M = np.float32([[s, 0, W/2-s*(x0+x1)/2], [0, s, H-s*y1]])
if BL: W, H = 640, 720; s = .536; M = np.float32([[s, 0, 360-s*S/2], [0, s, H-6-s*y.max()]])      # 刀を替えても、立つ所と大きさを変えない
big = lambda q: cv2.resize(cv2.warpAffine(q, M*3, (W*3, H*3), flags=cv2.INTER_LINEAR), (W, H), interpolation=cv2.INTER_AREA)
A_ = big(a[..., 0]); C = big(c)/np.maximum(A_, 1e-3)[..., None]; far = A_ < .02; C[far] = (20, 24, 34)
_, L_, st_, _ = cv2.connectedComponentsWithStats((A_ > .05).astype(np.uint8), connectivity=8); A_ = A_*np.where(np.isin(L_, 1+np.flatnonzero(st_[1:, 4] >= .02*st_[1:, 4].max())), 1, 0)      # 宙に浮いた小さなかけらを消す
if who in ('datara', 'mokugyo', 'karasu', 'tengu', 'kappa', 'gama', 'dorotabo', 'ushioni', 'momen', 'ningyo', 'tsuchigumo', 'jorogumo', 'chochin', 'shamisen', 'oboro', 'honeonna', 'nunobito', 'teshoji', 'yanushi', 'gashadokuro', 'funayurei', 'bakegani', 'isonade', 'umibozu', 'nue', 'akaname'):      # 赤い紐や房が傷に見えないように、枯れた藁色へ
    h = cv2.cvtColor(np.clip(C, 0, 255).astype(np.uint8), cv2.COLOR_BGR2HSV).astype(np.float32); d = np.minimum(h[..., 0], 180-h[..., 0]); k = np.clip((13-d)/5, 0, 1)*np.clip((h[..., 1]-45)/40, 0, 1); k = cv2.GaussianBlur(k, (0, 0), 1.0)[..., None]; g = C.mean(2, keepdims=True); s_ = dict(chochin=.42, honeonna=.45).get(who, 1.); k = k*s_; C = C*(1-k)+g*np.array([.62, .98, 1.22])*k
out = np.dstack([np.clip(C, 0, 255), A_*255]).astype(np.uint8); cv2.imwrite(TRY[3] if TRY else f'{D}/../art/rbx/ui/{"hero_"+BL if BL else "book_"+who}.png', out); print(who, round(s, 2), w, h)
