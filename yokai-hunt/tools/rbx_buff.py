"""奥義の恵み（バフ）の絵を、丸く切り抜いて一枚に並べる。横5・縦5、1マス192 → art/rbx/ui/buffs.png
1〜15: どの刀でも使う物、16〜18: 九尾の刀だけの物、19〜21: 紅蓮の刀だけの物（枠は、焼けた鉄の色に落とす）"""
import cv2, numpy as np
C = 192; O = np.zeros((C*5, C*5, 4), np.float32)
def disc(im, n):
    g = cv2.GaussianBlur(cv2.cvtColor(im, cv2.COLOR_BGR2GRAY), (5, 5), 0); m = cv2.morphologyEx((g > 58).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8))
    c = [cv2.minEnclosingCircle(k) for k in cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0]]; c = sorted([k for k in c if k[1] > 80], key=lambda k: (round(k[0][1]/150), k[0][0])); assert len(c) == n, [k for k in c]; return c
i = 0
for f, n in (('buff_common', 15), ('buff_kyubi', 3), ('buff_guren', 3)):
    im = cv2.imread(f'art/raw/{f}.jpg')
    for (x, y), r in disc(im, n):
        if f == 'buff_guren':
            Y, X = np.mgrid[:im.shape[0], :im.shape[1]]; q = np.hypot(X-x, Y-y)/r; k = (np.clip((q-.752)/.012, 0, 1)*(q < 1.02))[..., None]; L = im.max(2, keepdims=True)/255.
            hot = np.clip((L-.55)/.4, 0, 1)*np.clip(1-(q[..., None]-.76)/.10, 0, 1)      # 内側の縁だけ、火に照らされて赤い
            iron = L**1.25*np.float32([92, 96, 112])+hot*np.float32([8, 46, 120]); im = np.clip(im*(1-k)+iron*k, 0, 255).astype(np.uint8)
        r -= 1.5; s = (C-8)/2/r; big = cv2.warpAffine(im, np.float32([[s*4, 0, (C/2-x*s)*4], [0, s*4, (C/2-y*s)*4]]), (C*4, C*4), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE).astype(np.float32)
        yy, xx = np.mgrid[:C*4, :C*4]; a = np.clip((C/2-4)*4-np.hypot(xx-C*2+.5, yy-C*2+.5)+.5, 0, 1)[..., None]*255
        O[i//5*C:(i//5+1)*C, i % 5*C:(i % 5+1)*C] = cv2.resize(np.concatenate([big, a], 2), (C, C), interpolation=cv2.INTER_AREA); print(i+1, round(x), round(y), round(r, 1)); i += 1
cv2.imwrite('art/rbx/ui/buffs.png', np.clip(O, 0, 255).astype(np.uint8))
