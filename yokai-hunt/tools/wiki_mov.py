"""攻略wikiに載せる動く画像 wiki/img/mv_*.webp（wikiの添付は一つ512KBまで。mp4はページの中で再生できないので、WebPにする）
WORK=（*_rig.npz と *_anim.npz のある所） FONT=（明朝） python tools/wiki_mov.py 名前 …"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from preview_mob import *
import preview_mob
from PIL import Image, ImageDraw, ImageFont
W, H, FPS = 640, 360, 15
JA.setdefault('honeonna', 1500)
def fit(n, cl): # 全部の動きが入る、一番近い寄り：（真ん中の高さ, 写る高さ）
    hi = wd = 0
    for c, _ in cl:
        N_, (lp, v), rt = info(n, c)
        for i in range(0, N_, 18): V = posed(n, c, i)[0]; q = V[:, :2]-(V[:, :2].min(0)+V[:, :2].max(0))/2; hi = max(hi, V[:, 2].max()); wd = max(wd, 2*np.linalg.norm(q, axis=1).max()*.8)
    return hi*.47, max(hi*1.2, wd*H/W*1.1)
# 動き：（名, 出す言葉）
L = dict(tengu=('大天狗', [('roar', '咆哮'), ('fan', '団扇で吹き飛ばす'), ('claw', '爪で裂く')]), ushioni=('牛鬼', [('roar', '咆哮'), ('gore', '角で突き上げる'), ('stab', '脚で刺す')]),
         jorogumo=('絡新婦', [('roar', '咆哮'), ('claw', '脚で裂く'), ('reel', '糸で引き寄せる')]), honeonna=('骨女', [('play', '三味線を弾く'), ('sweep', '薙ぎ払う'), ('whirl', '舞う')]),
         gashadokuro=('がしゃどくろ', [('roar', '咆哮'), ('slam', '叩き落とす'), ('bite', '噛みつく')]), shishi=('大獅子', [('roar', '咆哮'), ('bite', '噛みつく'), ('stomp', '踏みつける')]),
         umibozu=('海坊主', [('roar', '声の無い叫び'), ('slam', '叩き落とす'), ('sweep', '薙ぎ払う')]),
         mamedanuki=('豆狸', [('walk', '歩く'), ('joy', '喜ぶ'), ('act', '握り飯を差し出す')]), nekomata=('猫又', [('walk', '歩く'), ('joy', '喜ぶ'), ('act', '飛びかかる')]))
CEN = {}
def cen(n, c, k): # 体の真ん中（6コマごとに出して、間はつなぐ）
    if (c, k) not in CEN: V = posed(n, c, k)[0][:, :2]; CEN[c, k] = (V.min(0)+V.max(0))/2
    return CEN[c, k]
def mid(n, c, i): # 体の真ん中を追う（ゆっくり）
    N_ = info(n, c)[0]; at = lambda f: (lambda a, b: cen(n, c, a)*(1-(f-a)/max(b-a, 1))+cen(n, c, b)*(f-a)/max(b-a, 1))(int(f)//6*6, min(int(f)//6*6+6, N_-1)); return np.mean([at(k) for k in np.clip(np.arange(i-12, i+13, 6), 0, N_-1)], 0)
def small(ims, out): # 512KB に収まる一番きれいな質で書く
    for q in range(80, 19, -6):
        ims[0].save(out, save_all=True, append_images=ims[1:], duration=1000//FPS, loop=0, quality=q, method=4)
        if os.path.getsize(out) < 510_000: break
    else: return small([i.resize((i.width*3//4, i.height*3//4), 3) for i in ims], out) # 質を落とし切っても収まらなければ、小さくする
    print(out, len(ims), '枚 質', q, os.path.getsize(out)//1024, 'KB')
def label(im, a, b, f1, f2):
    d = ImageDraw.Draw(im); d.text((20, 14), a, 'white', f1, stroke_width=2, stroke_fill=(20, 20, 20)); d.text((20, H-40), b, (240, 215, 160), f2, stroke_width=2, stroke_fill=(20, 20, 20)); return im
if __name__ == '__main__':
    f1, f2 = [ImageFont.truetype(os.environ['FONT'], s) for s in (32, 22)]; preview_mob.BG[:] = [(58, 55, 47), (0, 0, 0)]
    for n in sys.argv[1:]:
        ja, cl = L[n]; J, lab, go = [], [], 0.; cz, sp = fit(n, cl)
        for c, t in cl:
            N_, (lp, v), rt = info(n, c); m = N_*(-(-45//N_)) if lp else N_
            for i in range(0, m, 2):
                go += v/15 if lp else 0; J.append((n, c, i % N_, -42, W*2, H*2, go, (*mid(n, c, i % N_), cz, sp))); lab.append(t)
        with ProcessPoolExecutor(int(os.environ.get('PROC', 2))) as e: ims = [label(Image.fromarray(cv2.cvtColor(cv2.resize(x, (W, H), interpolation=cv2.INTER_AREA), cv2.COLOR_BGR2RGB)), ja, t, f1, f2) for x, t in zip(e.map(draw, J, chunksize=4), lab)]
        small(ims, f'{ROOT}/wiki/img/mv_{n}.webp')
