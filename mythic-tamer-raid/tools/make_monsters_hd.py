"""大きく出すとき用のモンスターの絵（MonHD）を作る：assets/raw/mon_*.jpg → assets/pixel/monhd/<id>.png（キャンバス 128）
ふだんの絵（assets/pixel/mon）は小さいモンスターだと 36〜42px しかなく、ストーリーの会話や右の大きな絵で 4〜6 倍にすると粗く見える。
クライアントは 2 倍より大きく出すときだけ MonHD を使う（Panels の monArt）。
使い方: python3 -I tools/make_monsters_hd.py
"""
import subprocess
import sys

EL = ['Fire', 'Water', 'Grass', 'Light', 'Dark']
SP = ['slime', 'rabbit', 'bat', 'wolf', 'turtle', 'griffin', 'imp', 'cat', 'crab', 'ghost', 'bear', 'golem', 'mushroom', 'fish',
      'flower', 'beetle', 'owl', 'snake', 'fairy']
for sp in SP:
    subprocess.run([sys.executable, '-I', 'tools/pixelize_monsters.py', f'assets/raw/mon_{sp}.jpg', 'assets/pixel/monhd', *[f'{sp}_{e}' for e in EL], '--nodeco', '--canvas', '128'], check=True)
subprocess.run([sys.executable, '-I', 'tools/pixelize_monsters.py', 'assets/raw/mon_dragon.jpg', 'assets/pixel/monhd', 'dragon_Water', 'dragon_Grass', 'dragon_Dark', '--nodeco', '--canvas', '128'], check=True)
