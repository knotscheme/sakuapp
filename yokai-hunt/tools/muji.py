"""送る絵から、肌・手・頭の形を消す。肌の所を無地の四角にする（書き出し hero_export.py・stage6.py の後に、必ず動かす）。python3 tools/muji.py"""
import os, cv2, numpy as np
A = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/art/rbx'
SKIN, HAIR, KURO = (108, 134, 164), (30, 36, 46), (22, 22, 24)      # 肌・髪の下・口の中（BGR）
# 絵の幅と高さを 1 とした四角 (x0, y0, x1, y1, 色)。上から順に塗る
BOX = {'guren': ((0, 0, .392, .2885, SKIN), (0, .2885, .505, .5475, SKIN), (0, 0, .092, .2885, HAIR), (.4175, .2885, .505, .352, KURO), (.1106, .498, .183, .5475, KURO)),
       'uragoromo': ((0, 0, .665, .7315, SKIN), (0, 0, .118, .385, HAIR), (.558, .385, .665, .470, KURO), (.147, .666, .240, .7315, KURO))}
def muji(n, c, s, r):      # 目で見て形の無い、細かなざらつきだけの面
    return np.clip(np.array(c, np.float32)+r.normal(0, s, (*n, 1)), 0, 255).astype(np.uint8)
def coat(im, src):
    h, w = im.shape[:2]; r = np.random.default_rng(7); im = im.copy()
    for x0, y0, x1, y1, c in BOX[src]: a, b, p, q = round(y0*h), round(y1*h), round(x0*w), round(x1*w); im[a:b, p:q] = muji((b-a, q-p), c, 1.6, r)
    return im
if __name__ == '__main__':
    for s in BOX: p = f'{A}/{s}_extra_color.jpg'; cv2.imwrite(p, coat(cv2.imread(p), s), [1, 95])
    r = np.random.default_rng(6); n = cv2.imread(f'{A}/hada6_color.jpg').shape[:2]      # 裏ノ里の手：色も凹凸もつやも、手から写さない
    cv2.imwrite(f'{A}/hada6_color.jpg', muji(n, (68, 84, 112), 2.2, r), [1, 95]); cv2.imwrite(f'{A}/hada6_normal.png', np.full((*n, 3), (255, 128, 128), np.uint8)); cv2.imwrite(f'{A}/hada6_rough.png', np.full(n, 216, np.uint8))
