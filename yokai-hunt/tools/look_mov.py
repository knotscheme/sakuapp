"""着せ替えの動く絵 wiki/img/mv_look_*.webp：自分の刀を構えて一回り → 三太刀。衣の揺れも入る。
S=作業の置き場（kvs.py sc2.py nm.py と *_parts *_rig） FONT=明朝 SKIN=hero|kyubi|shogatsu|uragoromo|guren python tools/look_mov.py 刀 見出し"""
import os, sys
_B, _T = sys.argv[1], sys.argv[2]; _P = os.path.dirname(os.path.abspath(__file__)); sys.argv = ['x', _B]
_s = open(_P+'/kit_shot.py').read(); exec(_s[:_s.index("    V,F,U,N=map(np.concatenate")]) # 刀の形・絵・体の用意は、姿絵と同じ物を使う
from PIL import Image, ImageDraw, ImageFont
from wiki_mov import small
sw = [('Sheath' in n[:6], np.asarray(v, float)[:, [0, 2, 1]]*[1, 1, -1]*K+([0, OFF*K, 0] if b != 'mumei' and not n.startswith('Sheath') else [0, 0, 0]), f.astype(np.int32)) for n, v, u, f in pr]
U = np.concatenate(Us); W, H = 560, 480; A0 = 16 if SK == 'shogatsu' else 34; f1, f2 = [ImageFont.truetype(os.environ['FONT'], q) for q in (30, 21)]
yy, xx = np.mgrid[0:H, 0:W]; r = np.hypot((xx-W/2)/W, (yy-H*.5)/H)[..., None]; BG = np.array([86, 80, 72.])*(1.05-.75*r); BG *= 1-.45*np.exp(-((xx-W/2)/(W*.2))**2-((yy-H*.86)/(H*.045))**2)[..., None]
def one(c, i, az, t):
    X, w, s, D, P = pose(c, i); a, e = fr(w, mv.wv), fr(s, mv.sv); Vs, Fs, Ns, o = [X], [F0], [nrm(X, F0)], len(X)
    for sh, v, f in sw: Y = np.c_[v, np.ones(len(v))]@(e if sh else a); Vs.append(Y); Fs.append(f+o); Ns.append(vn(Y, f)); o += len(v)
    im, on = NMS.shade(np.concatenate(Vs)-[P['Hips'][0], P['Hips'][1], 0], np.concatenate(Fs), np.concatenate(Ns), U, T2, az, 500, .39*2, W*2, H*2, 8, (0, 0, 0))
    al = cv2.resize(on.astype(np.float32), (W, H), interpolation=cv2.INTER_AREA)[..., None]; im = cv2.resize(im*on[..., None], (W, H), interpolation=cv2.INTER_AREA)+BG*(1-al)
    g = Image.fromarray(np.clip(im, 0, 255).astype(np.uint8)[..., ::-1]); d = ImageDraw.Draw(g); d.text((18, 12), _T, 'white', f1, stroke_width=2, stroke_fill=(20, 20, 20)); d.text((18, H-36), t, (240, 215, 160), f2, stroke_width=2, stroke_fill=(20, 20, 20)); return g
q = b if b != 'mumei' else None; cut = [f'{q}_{j}' for j in (1, 2, 3)] if q else ['slash1', 'slash2', 'slash3']; gd = f'{q}_guard' if q else 'guard'
J = [(gd, j*2, A0+j*8, '構え') for j in range(45)]+[(c, i, A0, '斬る') for c in cut for i in range(0, len(mv.A[c][0]), 2)]
if os.environ.get('TRY'): J = [J[int(k)] for k in np.linspace(0, len(J)-1, 8)]
ims = [one(*j) for j in J]; n = 'tabi' if SK == 'hero' else SK
if os.environ.get('TRY'): o = Image.new('RGB', (W*4, H*2)); [o.paste(m, (k%4*W, k//4*H)) for k, m in enumerate(ims)]; o.resize((W*2, H)).save(f'{S}/try_{n}.png')
else: small(ims, f'wiki/img/mv_look_{n}.webp')
