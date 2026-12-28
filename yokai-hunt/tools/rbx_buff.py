"""奥義の恵み（バフ）の絵を、丸く切り抜いて一枚に並べる。横5・縦5、1マス192 → art/rbx/ui/buffs.png
1〜15: どの刀でも使う物、16〜18: 九尾の刀だけの物、19〜21: 紅蓮の刀だけの物"""
import cv2, numpy as np
C = 192; O = np.zeros((C*5, C*5, 4), np.float32)
def disc(im, n):
    g = cv2.GaussianBlur(cv2.cvtColor(im, cv2.COLOR_BGR2GRAY), (5, 5), 0); m = cv2.morphologyEx((g > 58).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8))
    c = [cv2.minEnclosingCircle(k) for k in cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0]]; c = sorted([k for k in c if k[1] > 80], key=lambda k: (round(k[0][1]/150), k[0][0])); assert len(c) == n, [k for k in c]; return c
i = 0
for f, n in (('buff_common', 15), ('buff_kyubi', 3), ('buff_guren', 3)):
    im = cv2.imread(f'art/raw/{f}.jpg')
    for (x, y), r in ([((q, 378), 194.5) for q in (244.5, 671.5, 1098.5)] if f == 'buff_guren' else disc(im, n)):      # 紅蓮は角が枠から出ているので、円は決め打ち
        r -= 1.5; gu = f == 'buff_guren'; s = (C-8)/2/r/(1.055 if gu else 1); big = cv2.warpAffine(im, np.float32([[s*4, 0, (C/2-x*s)*4], [0, s*4, (C/2-y*s)*4]]), (C*4, C*4), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE).astype(np.float32)
        yy, xx = np.mgrid[:C*4, :C*4]; d = np.hypot(xx-C*2+.5, yy-C*2+.5); a = np.clip(r*s*4-d+.5, 0, 1)
        if gu:      # 枠の外へ出た角の先も残す
            h = ((np.abs(big-np.float32([31, 29, 28])).max(2) > 22) & (d < r*s*4*1.12) & (yy < C*2)).astype(np.uint8); h = cv2.morphologyEx(cv2.morphologyEx(h, cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8)), cv2.MORPH_OPEN, np.ones((7, 7), np.uint8)); a = np.maximum(a, cv2.GaussianBlur(h.astype(np.float32), (0, 0), 1.5))
        a = a[..., None]*255
        O[i//5*C:(i//5+1)*C, i % 5*C:(i % 5+1)*C] = cv2.resize(np.concatenate([big, a], 2), (C, C), interpolation=cv2.INTER_AREA); print(i+1, round(x), round(y), round(r, 1)); i += 1
cv2.imwrite('art/rbx/ui/buffs.png', np.clip(O, 0, 255).astype(np.uint8))
