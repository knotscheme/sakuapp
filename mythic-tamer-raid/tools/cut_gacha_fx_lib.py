"""cut_gacha_fx / cut_gacha_sky の共通（区切り・黒を透明に）"""
import numpy as np


def runs_of(cols, gap, minw):
    runs, x, W = [], 0, len(cols)
    while x < W:
        if cols[x]:
            s = x
            while x < W and cols[x]:
                x += 1
            runs.append([s, x])
        else:
            x += 1
    merged = []
    for s, e in runs:
        if merged and s - merged[-1][1] < gap:
            merged[-1][1] = e
        else:
            merged.append([s, e])
    return [m for m in merged if m[1] - m[0] > minw]


def glow(c, k=1.0):
    a = c.max(axis=2)
    a = np.where(a < 18, 0, a)
    rgb = np.where(a[..., None] > 0, c / np.maximum(a[..., None], 1) * 255, 0)
    a = np.clip((a - 18) / (255 - 18), 0, 1) ** 1.1 * 255
    return np.dstack([np.clip(rgb, 0, 255), a]).astype(np.uint8)


