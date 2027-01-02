"""百灯の塔の素材6つ。art/raw/tou_items.jpg（横4縦2、終わりの二枡は空）→ art/rbx/ui/items14.png（192px・横5縦3、並びは Tou.itemOrder）"""
import os, numpy as np, cv2
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); C = 192
SRC = (4, 0, 1, 2, 3, 5)      # 芯・薬壺・羽・石・糸巻・鉢
def main():
    im = cv2.imread(f'{R}/art/raw/tou_items.jpg'); out = np.zeros((C*3+192, 1024, 4), np.float32); H, W = im.shape[:2]
    for j, i in enumerate(SRC):
        c, r = i % 4, i//4; a = im[r*H//2+5:(r+1)*H//2-5, c*W//4+5:(c+1)*W//4-5]; a = cv2.resize(a, None, fx=2, fy=2, interpolation=cv2.INTER_CUBIC); h, w = a.shape[:2]
        f = a.astype(np.float32)/255; rim = np.concatenate([f[:10].reshape(-1, 3), f[-10:].reshape(-1, 3)]); bg = np.median(rim, 0); d = np.abs(cv2.GaussianBlur(f, (0, 0), 1)-bg).max(2); sat = f.max(2)-f.min(2)
        y, x = np.where(d > .10); m = np.full((h, w), cv2.GC_BGD, np.uint8); x0, x1, y0, y1 = (np.percentile(x, .2), np.percentile(x, 99.8), np.percentile(y, .2), np.percentile(y, 99.8)); p = 10
        m[max(0, int(y0)-p):int(y1)+p, max(0, int(x0)-p):int(x1)+p] = cv2.GC_PR_BGD; m[(d > .07) & (m != cv2.GC_BGD)] = cv2.GC_PR_FGD; m[(d > .22)] = cv2.GC_FGD; cv2.grabCut(a, m, None, np.zeros((1, 65)), np.zeros((1, 65)), 4, cv2.GC_INIT_WITH_MASK)
        k = ((m == 1) | (m == 3)).astype(np.uint8); k = cv2.morphologyEx(k, cv2.MORPH_CLOSE, np.ones((7, 7), np.uint8)); n, l, s, _ = cv2.connectedComponentsWithStats(k); k = np.isin(l, [q for q in range(1, n) if s[q, 4] > max(400, s[1:, 4].max()*.02)])
        n, l, s, _ = cv2.connectedComponentsWithStats((~k).astype(np.uint8)); k |= np.isin(l, [q for q in range(1, n) if s[q, 4] < 900])
        if i in (2, 4):      # 暗い石と、黒い金具は、地に溶けた縁を、外側の線で補う
            q = (k | (d > .055)).astype(np.uint8); q = cv2.morphologyEx(q, cv2.MORPH_OPEN, np.ones((5, 5), np.uint8)); n, l, s, _ = cv2.connectedComponentsWithStats(q); q = l == 1+s[1:, 4].argmax()
            if i == 4: q &= (np.arange(h)[:, None] > h*.44) & (np.arange(w)[None] < w*.62)
            z = np.zeros((h, w), np.uint8); cv2.fillPoly(z, [cv2.convexHull(np.argwhere(q)[:, ::-1].astype(np.int32))], 1); k |= z > 0
        al = np.clip(cv2.GaussianBlur(k.astype(np.float32), (0, 0), 1.4)*1.6-.4, 0, 1)
        glow = np.clip((f.max(2)-bg.max()-.03)*2.2, 0, 1)*np.clip((sat-.05)*6, 0, 1) if i == 4 else 0      # 芯の火の、まわりの明かり
        if i == 0: glow = np.clip((cv2.GaussianBlur(f, (0, 0), 1.2).mean(2)-bg.mean()-.018)*3.2, 0, .8)      # 壺のまわりの煙
        al = np.maximum(al, glow); y, x = np.where(al > .3); y0, y1, x0, x1 = y.min(), y.max(), x.min(), x.max(); s = 176/max(y1-y0, x1-x0); M = np.float32([[s, 0, 96-s*(x0+x1)/2], [0, s, 96-s*(y0+y1)/2]])
        o = cv2.warpAffine(np.dstack([f*al[..., None], al]), M, (C, C), flags=cv2.INTER_AREA); A = np.clip(o[..., 3:], 0, 1); r, c = j//5, j % 5
        out[r*C:(r+1)*C, c*C:(c+1)*C] = np.dstack([np.clip(o[..., :3]/np.maximum(A, .02)*1.25, 0, 1), A])
    cv2.imwrite(f'{R}/art/rbx/ui/items14.png', (out*255+.5).astype(np.uint8)); return out
if __name__ == '__main__':
    import sys; o = main()
    if len(sys.argv) > 1: g = o[:384, :960]; cv2.imwrite(sys.argv[1], ((g[..., :3]*g[..., 3:]+.25*(1-g[..., 3:]))*255).astype(np.uint8))
