"""送る前に、質感の赤みだけを茶や灰へ寄せる（形も模様も変えない）。切れ端が血や肉に見えて、審査で止まらないように。python tools/akami.py 名… → art/rbx/<名>_color.jpg"""
import sys, os, cv2, numpy as np
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
def soft(im):
    h, s, v = [q.astype(np.float32) for q in cv2.split(cv2.cvtColor(im, cv2.COLOR_BGR2HSV))]
    a = np.where(h > 90, h-180, h)      # 赤を 0 に。+ が橙、- が紫
    en = np.clip((4-a)/8, 0, 1)*np.clip((a+45)/12, 0, 1)*np.clip((s-40)/40, 0, 1)      # えんじ・桃：灰がかった焦げ茶へ
    da = np.clip((12-np.abs(a-6))/5, 0, 1)*np.clip((s-50)/50, 0, 1)*(1-en)      # 赤茶：黄みの茶へ
    h2 = np.where(en > .02, a*(1-en)+13*en, a); h2 = h2*(1-da)+np.maximum(h2, 13)*da
    s2 = s*(1-.62*en-.30*da); v2 = v*(1-.08*en)
    return cv2.cvtColor(np.clip(cv2.merge([h2 % 180, s2, v2]), 0, 255).astype(np.uint8), cv2.COLOR_HSV2BGR)
if __name__ == '__main__':
    if sys.argv[1] == 'hito':      # 人物の粗さ：顔や手の形が浮かないように、平らへ寄せる（python tools/akami.py hito 名…）
        for n in sys.argv[2:]: r = cv2.imread(f'{R}/art/rbx/{n}_rough.png', 0).astype(np.float32); cv2.imwrite(f'{R}/art/rbx/{n}_rough.png', cv2.GaussianBlur(np.clip(r.mean()+(r-r.mean())*.12, 0, 255), (0, 0), 6).astype(np.uint8))
        sys.exit()
    for n in sys.argv[1:]: c = soft(cv2.imread(f'{R}/art/tex/{n}_color.jpg')); cv2.imwrite(f'{R}/art/rbx/{n}_color.jpg', cv2.resize(c, (1024, 1024), interpolation=cv2.INTER_AREA), [1, 94])
