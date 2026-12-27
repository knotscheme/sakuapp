"""コミュニティ用の絵：カバー写真 1440x456。python tools/community_art.py（プロジェクトの直下で）"""
import cv2, numpy as np
b = cv2.imread('art/raw/key_thumb.jpg'); c = cv2.resize(b[142:466], (1440, 456), interpolation=cv2.INTER_LANCZOS4).astype(np.float32); c = c+.35*(c-cv2.GaussianBlur(c, (0, 0), 2))
x = np.linspace(0, 1, 1440)[None, :, None]; c *= 1-.62*np.clip((.42-x)/.30, 0, 1)
t = cv2.imread('art/rbx/ui/load_text.png', -1).astype(np.float32)/255; g = np.clip((t[40:470, 0:245, 3]-.62)/.33, 0, 1); ys, xs = np.where(g > .3); g = np.pad(g[ys.min():ys.max()+1, xs.min():xs.max()+1], 3)
h = 330; g = cv2.resize(g, (int(g.shape[1]*h/g.shape[0]), h), interpolation=cv2.INTER_AREA); m = np.zeros((456, 1440), np.float32); m[63:63+h, 150:150+g.shape[1]] = g
c *= 1-.55*cv2.GaussianBlur(m, (0, 0), 14)[..., None]; c = c*(1-m[..., None])+np.array([214, 228, 234.])*m[..., None]; cv2.imwrite('art/community/cover.png', np.clip(c, 0, 255).astype(np.uint8))
