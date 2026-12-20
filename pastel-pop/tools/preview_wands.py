"""生成した GLB を 色つきで 並べて プレビュー画像にする（確認用）。"""
import sys
import numpy as np, trimesh
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from mpl_toolkits.mplot3d.art3d import Poly3DCollection
PAL = dict(pink=(255, 110, 160), pinkbow=(255, 140, 175), pinkheart=(255, 90, 140), white=(250, 248, 252), gold=(255, 205, 70),
           mint=(130, 225, 185), aqua=(90, 215, 225), yellow=(255, 225, 60), bubble=(200, 240, 255), lavender=(185, 150, 240),
           silver=(220, 225, 235), rb_red=(255, 110, 120), rb_orange=(255, 170, 90), rb_yellow=(255, 230, 100), rb_green=(140, 225, 140),
           rb_blue=(120, 180, 255), rb_purple=(190, 140, 255))
names = sys.argv[2:] or ['heart_wand', 'bubble_rod', 'candy_burst', 'star_rod', 'moon_bow', 'dream_bell', 'rainbow_prism', 'unicorn_scepter']
fig = plt.figure(figsize=(16, 8), facecolor=(0.85, 0.85, 0.85))
L = np.array([0.4, 0.6, 0.7]); L /= np.linalg.norm(L)
for i, n in enumerate(names):
    ax = fig.add_subplot(2, 4, i + 1, projection='3d'); ax.set_facecolor((0.85, 0.85, 0.85))
    sc = trimesh.load(f'art/mesh/{n}.glb')
    allv = []
    for nm, g in sc.geometry.items():
        v = g.vertices[:, [0, 2, 1]]; v[:, 1] *= -1  # y up → z up
        tri = v[g.faces]
        nrm = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]); nrm /= np.linalg.norm(nrm, axis=1, keepdims=True) + 1e-9
        base = np.array(PAL.get(nm, (128, 128, 128))) / 255
        sh = 0.55 + 0.45 * np.clip(nrm @ np.array([0.3, -0.8, 0.6]) / 1.0, 0, 1)
        cols = np.clip(base[None] * sh[:, None], 0, 1)
        pc = Poly3DCollection(tri, facecolors=cols, edgecolors='none'); ax.add_collection3d(pc); allv.append(v)
    v = np.vstack(allv); c = (v.max(0) + v.min(0)) / 2; r = (v.max(0) - v.min(0)).max() / 2
    ax.set_xlim(c[0] - r, c[0] + r); ax.set_ylim(c[1] - r, c[1] + r); ax.set_zlim(c[2] - r, c[2] + r)
    ax.view_init(elev=8, azim=-75); ax.set_axis_off(); ax.set_title(n)
plt.tight_layout(); plt.savefig(sys.argv[1], dpi=70)
