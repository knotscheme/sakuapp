"""素材と守りの絵を一枚に並べ、画面の背景を PNG にする。python tools/rbx_items.py"""
import os, numpy as np, cv2
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); O = f'{R}/art/rbx/ui'; im = cv2.imread(f'{R}/art/raw/ui_items.jpg').astype(np.float32)/255; H, W = im.shape[:2]; out = np.zeros((768, 1024, 4), np.float32); C = 192
y, x = np.mgrid[0:C, 0:C].astype(np.float32); e = np.minimum(np.minimum(x, y), np.minimum(C-1-x, C-1-y)); edge = np.clip(e/16, 0, 1)
for i in range(15):
    c, r = i % 5, i//5; a = im[round(r*H/3)+6:round((r+1)*H/3)-5, round(c*W/5)+6:round((c+1)*W/5)-5]; a = cv2.resize(a, (C, C), interpolation=cv2.INTER_CUBIC); bg = np.median(np.concatenate([a[:8].reshape(-1, 3), a[-8:].reshape(-1, 3), a[:, :8].reshape(-1, 3)]), 0)
    d = np.abs(a-bg).max(2); k = (d > .075).astype(np.uint8)
    if i == 7: k = cv2.morphologyEx(k, cv2.MORPH_CLOSE, np.ones((25, 25), np.uint8))      # 暗い布は、穴を埋める
    m = cv2.GaussianBlur(k.astype(np.float32), (0, 0), 2.2); m = np.clip(m*2.2-.25, 0, 1); dark = cv2.GaussianBlur(np.clip((bg.mean()-a.mean(2))*7, 0, 1), (0, 0), 1.5); al = np.maximum(m, dark*.8)*edge; out[r*C:(r+1)*C, c*C:(c+1)*C, :3] = np.clip(a*1.12, 0, 1); out[r*C:(r+1)*C, c*C:(c+1)*C, 3] = al
cv2.imwrite(f'{O}/items.png', (np.clip(out, 0, 1)*255).astype(np.uint8))
for n in ('forge', 'room', 'shrine', 'note'): a = cv2.imread(f'{R}/art/raw/ui_{n}.jpg'); cv2.imwrite(f'{O}/bg_{n}.png', cv2.resize(a, (1024, 576), interpolation=cv2.INTER_AREA))
