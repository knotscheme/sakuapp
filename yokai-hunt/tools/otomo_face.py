"""お供を選ぶ画面の顔（256px が四つ、横並び）。python tools/otomo_face.py → art/rbx/ui/otomo.png
豆狸・猫又は模型から。まだ会えない二匹は影で出すので、提灯の形と、シロの設計図の形だけを使う"""
import preview_mob as P
from preview_mob import *
from PIL import Image
S = 1024


def face(n, i, az, off, w):
    hd = P.posed(n, 'idle', i); an = P.load(n)[7]; k = [str(q) for q in skel(n)[0]].index('Head'); p = an['idle_T'][i][k]+A(off); o = []
    for c in ((0, 0, 0), (200, 40, 220)): P.BG[:] = [c, c]; o.append(P.draw((n, 'idle', i, az, S, S, 0, (p[0], p[1], p[2], w))).astype(np.float32))
    a = (np.abs(o[0]-o[1]).max(2) < 1).astype(np.float32); a = cv2.morphologyEx(a, cv2.MORPH_CLOSE, np.ones((3, 3))); return soft(o[0], a)


def soft(c, a):      # 下へ行くほど、消えていく
    y = np.mgrid[0:S, 0:S][0]/S; a = a*np.clip((1-y)/.22, 0, 1); q = np.dstack([c*a[..., None], a*255]); q = cv2.resize(q, (256, 256), interpolation=cv2.INTER_AREA); al = q[..., 3:]/255
    return np.dstack([np.where(al > .004, q[..., :3]/np.maximum(al, .004), 0).clip(0, 255), q[..., 3]])


def shiro():
    im = cv2.imread(f'{ROOT}/art/raw/shiro_sheet.jpg'); h, w = im.shape[:2]; m = np.zeros((h+2, w+2), np.uint8); g = im.copy()
    for x in range(4, w, 40): cv2.floodFill(g, m, (x, 4), 0, (5,)*3, (5,)*3, cv2.FLOODFILL_MASK_ONLY | 4)
    a = 1-m[1:-1, 1:-1].astype(np.float32); a = cv2.resize(a, (900*4, 600*4)); a = (cv2.GaussianBlur(cv2.morphologyEx(a, cv2.MORPH_CLOSE, np.ones((9, 9))), (0, 0), 6) > .5).astype(np.float32); x0, y0, d = 260, 400, 800; a = cv2.resize(a[y0:y0+d, x0:x0+d], (S, S)); return soft(np.zeros((S, S, 3), np.float32), a)


def lamp():
    y, x = np.mgrid[0:S, 0:S]/S; dx = np.abs(x-.5); z = (y-.52)/.33; r = .235*np.sqrt(np.clip(1-np.abs(z)**2.6, 0, 1))+.006*np.abs(np.sin(z*22)); a = (np.abs(z) < .97) & (dx < r); a |= (np.abs(y-.19) < .03) & (dx < .12); a |= (np.abs(y-.85) < .03) & (dx < .12); a |= (y < .19) & (np.abs(np.hypot(dx/.11, (y-.17)/.13)-1) < .09)
    a = a.astype(np.float32); return soft(np.zeros((S, S, 3), np.float32), a)


if __name__ == '__main__':
    q = np.hstack([face('mamedanuki', 5, -24, (0, -40, 44), 430), face('nekomata', 5, -24, (0, -40, 34), 350), lamp(), shiro()]); cv2.imwrite(f'{ROOT}/art/rbx/ui/otomo.png', q.astype(np.uint8)); a = q[..., 3:]/255
    cv2.imwrite(f'{WK}/oface.jpg', (q[..., :3]*a+(1-a)*A([48, 58, 72])).clip(0, 255).astype(np.uint8))
