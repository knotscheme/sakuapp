"""攻略サイトのトップの絵（art/raw/key_thumb.jpg）を大きくし、奥行きの型紙（R=手前ほど明るい、G=霧に出入りする赤鬼の所）を作る。
python tools/site_hero.py → art/site/hero.webp, hero_k.png（絵を替えた時だけ動かす。点は元の絵 1024×576 の画素）"""
import os, numpy as np, cv2
from PIL import Image
R = os.path.dirname(os.path.abspath(__file__))+'/../'; O = R+'art/site/'; os.makedirs(O, exist_ok=True)
im = Image.open(R+'art/raw/key_thumb.jpg').convert('RGB'); w, h = im.size; Y, X = np.mgrid[0:h, 0:w].astype(np.float32)
def poly(p, s): m = np.zeros((h, w), np.float32); cv2.fillPoly(m, [np.array(p, np.int32)], 1.); return cv2.GaussianBlur(m, (0, 0), s)
d = np.maximum(np.clip(np.abs(X-525)/470, 0, 1)*.62, np.clip((Y-372)/204, 0, 1)*.8)
oni = poly([(480, 160), (515, 140), (560, 190), (575, 310), (560, 385), (495, 385), (480, 300)], 12)
for p, v, s in (([(480, 160), (515, 140), (560, 190), (575, 310), (560, 385), (495, 385), (480, 300)], .16, 10), ([(628, 275), (662, 275), (695, 340), (692, 420), (690, 540), (600, 545), (606, 440), (590, 350)], .72, 7), ([(108, 0), (196, 0), (150, 576), (62, 576)], 1., 7), ([(846, 0), (922, 0), (975, 576), (890, 576)], 1., 7)): m = poly(p, s); d = d*(1-m)+v*m
K = np.dstack([d, cv2.GaussianBlur(oni, (0, 0), 14), 0*d]); Image.fromarray((cv2.resize(K, (512, 288), interpolation=cv2.INTER_AREA)*255).astype(np.uint8)).save(O+'hero_k.png', optimize=True)
b = np.asarray(im.resize((1920, 1080), Image.LANCZOS)).astype(np.float32); b += .55*(b-cv2.GaussianBlur(b, (0, 0), 2)); Image.fromarray(np.clip(b, 0, 255).astype(np.uint8)).save(O+'hero.webp', quality=84, method=6)
for n in sorted(os.listdir(O)): print(n, os.path.getsize(O+n)//1024, 'KB')
