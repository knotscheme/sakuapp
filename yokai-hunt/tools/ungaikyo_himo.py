"""雲外鏡の赤い紐だけを茶色にする（2026-12-30、利用者の「茶色に変えて送って」）。切れ端が肉の筋に見えて、審査で止まらないように。二度かけても変わらない。
python tools/ungaikyo_himo.py → art/tex と art/rbx の色の絵。rbx_mob.py からも呼ぶ"""
import os, cv2, numpy as np
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
def cha(im):
    h, s, v = [q.astype(np.float32) for q in cv2.split(cv2.cvtColor(im, cv2.COLOR_BGR2HSV))]; a = np.where(h > 90, h-180, h)
    f = cv2.GaussianBlur(np.clip((9-np.abs(a-3))/3, 0, 1)*np.clip((s-85)/30, 0, 1), (0, 0), .7); a = a*(1-f)+15*f
    return cv2.cvtColor(np.clip(cv2.merge([a % 180, s*(1-.12*f), v*(1-.04*f)]), 0, 255).astype(np.uint8), cv2.COLOR_HSV2BGR)
def nuru():
    t = cha(cv2.imread(f'{R}/art/tex/ungaikyo_color.jpg')); cv2.imwrite(f'{R}/art/tex/ungaikyo_color.jpg', t, [1, 95]); cv2.imwrite(f'{R}/art/rbx/ungaikyo_color.jpg', cv2.resize(t, (1024, 1024), interpolation=cv2.INTER_AREA), [1, 94])
if __name__ == '__main__': nuru()
