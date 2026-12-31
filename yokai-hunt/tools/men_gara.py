"""名無しの顔の札（面布）の柄。利用者の絵（art/ref/men/名.jpg）を、もとの札と同じ縦横の比に切り、布のしわの陰を薄く重ねる。
python tools/men_gara.py 出力の置き場 → 名.png（522x766）。jibun は、まん中の丸に本人のキャラが入る枠"""
import os, sys
import cv2, numpy as np
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); W, H = 522, 766; UE = 100      # UE: 上の、紐に隠れる所。柄は、その下に収める
# 名: 切り取る所（左右の端, 上, 下。絵の幅・高さを 1 とする）
KIRI = {'hitotsume': (.03, .06, .95), 'kitsune': (.03, .04, .97), 'ume': (.03, .035, .965), 'tsuki': (.02, .03, .97), 'oni': (.02, .025, .965), 'jibun': (.02, .035, .965),
        'heno': (.02, .05, .965), 'hyottoko': (.0, .0, .985), 'nemui': (.01, .08, .93), 'mike': (.0, .0, .84), 'ryu': (.02, .0, .985)}
MARU = (342/683, 515/1024, 196/683)      # 枠の丸：真ん中の x, y（絵の幅・高さを 1）と半径（幅を 1）
at = cv2.imread(f'{R}/art/rbx/hero_extra_color.jpg')[2:764, 1493:2012]
g = cv2.resize(at, (W, H)).astype(np.float32).mean(2); m = cv2.dilate(((g < 150) & (abs(np.arange(W)[None]-W/2) < 80)).astype(np.uint8), np.ones((23, 23), np.uint8))
kage = cv2.GaussianBlur(cv2.inpaint(g.astype(np.uint8), m*255, 9, cv2.INPAINT_TELEA).astype(np.float32), (0, 0), 7); kage = np.clip(kage/np.percentile(kage, 80), .55, 1.06)**.7      # しわの陰だけ
def waku(k):
    a, t, b = KIRI[k]; im = cv2.imread(f'{R}/art/ref/men/{k}.jpg'); h, w = im.shape[:2]; return im, a*w, t*h, (1-a)*w, b*h
def gara(k):
    im, x0, y0, x1, y1 = waku(k); o = cv2.resize(im[int(y0):int(y1), int(x0):int(x1)], (W, H-UE), interpolation=cv2.INTER_AREA).astype(np.float32); o = cv2.copyMakeBorder(o, UE, 0, 0, 0, cv2.BORDER_REPLICATE); o[:UE] = o[UE:UE+24].mean((0, 1))*(.5+.5*o[UE*2:UE:-1].mean(2, keepdims=True)/o[UE:UE*2].mean()); return np.clip(o*kage[..., None], 0, 255)
def maru():      # 札の絵の中での、丸の真ん中と、横・縦の半径
    im, x0, y0, x1, y1 = waku('jibun'); h, w = im.shape[:2]; sx, sy = W/(x1-x0), (H-UE)/(y1-y0); return (MARU[0]*w-x0)*sx, UE+(MARU[1]*h-y0)*sy, MARU[2]*w*sx, MARU[2]*w*sy
if __name__ == '__main__':
    for k in KIRI: cv2.imwrite(f'{sys.argv[1]}/{k}.png', gara(k).astype(np.uint8))
    print('丸', [round(v, 1) for v in maru()])
