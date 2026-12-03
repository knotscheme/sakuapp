"""マップの置き物・建物・噴水などのシート（マゼンタ背景に横一列）を、ドット絵に変換するスクリプト。
tools/pixelize_monsters.py をそのまま使い、大きさ（--canvas）だけ変える。
シートの一部だけを別の大きさにしたいとき（ダンジョン入口・バトルの台・宝箱）は、x の範囲で切り出してから変換する。

使い方: python3 -I tools/make_map_sprites.py   （assets/raw の各シート → assets/pixel/map/）
"""
import os, subprocess, sys
from PIL import Image

R, O = 'assets/raw', 'assets/pixel/map'
TMP = '/tmp/mtr_crop'
os.makedirs(TMP, exist_ok=True)
# (シート, x範囲[0〜1] または None, 出力の大きさ, 名前…)
JOBS = [
    ('props_town', None, 88, ['t_tree', 't_bush', 't_flower', 't_rock', 't_lamp']),
    ('props_grass', None, 88, ['g_oak', 'g_stump', 'g_grass', 'g_mossrock', 'g_sign']),
    ('props_volcano', None, 88, ['v_rock', 'v_lavarock', 'v_crystal', 'v_deadtree', 'v_bones']),
    ('props_coral', None, 88, ['a_coral', 'a_seaweed', 'a_pillar', 'a_clam', 'a_barnacle']),
    ('props_sky', None, 88, ['s_column', 's_broken', 's_statue', 's_crystal', 's_rubble']),
    ('props_demon', None, 88, ['d_brazier', 'd_pillar', 'd_gargoyle', 'd_crystal', 'd_bricks']),
    ('bld_a', None, 192, ['b_upgrade', 'b_bait', 'b_equip', 'b_cloth']),
    ('bld_b', (0, .73), 192, ['b_hair', 'b_clinic', 'b_fusion']),
    ('bld_b', (.73, 1), 224, ['b_gate']),
    ('objs', (0, .21), 150, ['o_fountain']),
    ('objs', (.21, .62), 240, ['o_plat', 'o_plat_v']),
    ('objs', (.62, 1), 40, ['o_chest', 'o_chest_open']),
]
for sheet, xr, cv, names in JOBS:
    src = f'{R}/{sheet}.jpg'
    if xr:
        im = Image.open(src)
        w = im.width
        src = f'{TMP}/{sheet}_{names[0]}.png'
        im.crop((int(xr[0] * w), 0, int(xr[1] * w), im.height)).save(src)
    subprocess.run([sys.executable, '-I', 'tools/pixelize_monsters.py', src, O, *names, '--nodeco', '--shadow', '--canvas', str(cv)], check=True)
