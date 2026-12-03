"""全モンスターを、ゲームで表示する大きさのキャンバスで変換し直すスクリプト。

64pxで変換して表示のときに拡大・縮小すると、輪郭線（1px）の太さがモンスターごとに変わり、
主人公（1px線）と並べたときに太さがそろわない。そこで種族ごとの大きさ（ゲームの SPSZ と同じ値）×64 を
キャンバスの大きさにして変換し、表示ではほぼ等倍（レア度の倍率 0.92〜1.08 だけ）にする。

使い方: python3 -I tools/make_monsters.py   （assets/raw/mon_*.jpg → assets/pixel/mon/）
※ SPSZ を変えたら、ゲームの SPSZ（prototype/index.html）とここの両方を直して、このスクリプトを実行し直す
"""
import subprocess, sys

SPSZ = {'slime': .56, 'rabbit': .58, 'flower': .58, 'mushroom': .6, 'bat': .6, 'fish': .6, 'fairy': .6, 'crab': .64, 'cat': .64,
        'beetle': .66, 'owl': .66, 'imp': .66, 'ghost': .7, 'snake': .74, 'turtle': .95, 'wolf': 1, 'griffin': 1.25, 'unicorn': 1.3,
        'dragon': 1.45, 'bear': 1.5, 'golem': 1.6, 'chimera': 1.6,
        'ur_phoenix': 1.8, 'ur_ignis': 2.3, 'ur_leviath': 2, 'ur_frostia': 2.3, 'ur_sylva': 1.85, 'ur_gaia': 1.85, 'ur_seraphia': 1.9,
        'ur_stella': 2, 'ur_noctis': 2.15, 'ur_abyss': 2.1}
cv = lambda k: str(round(64 * SPSZ[k]))
EL = ['Fire', 'Water', 'Grass', 'Light', 'Dark']
JOBS = []
for sp in ['slime', 'rabbit', 'bat', 'wolf', 'turtle', 'griffin', 'imp', 'cat', 'crab', 'ghost', 'bear', 'golem', 'mushroom', 'fish',
           'flower', 'beetle', 'owl', 'snake', 'fairy']:
    JOBS.append((f'mon_{sp}.jpg', [f'{sp}_{e}' for e in EL], cv(sp)))
JOBS.append(('mon_dragon.jpg', ['dragon_Water', 'dragon_Grass', 'dragon_Dark'], cv('dragon')))
# 1枚のシートに大きさの違う種族が入っているものは、シートを2回変換してそれぞれの大きさのものだけ使う
SPLIT = [('mon_fusion.jpg', ['chimera', 'unicorn']),
         ('mon_ur_a.jpg', ['ur_phoenix', 'ur_ignis', 'ur_leviath', 'ur_frostia', 'ur_sylva']),
         ('mon_ur_b_split.png', ['ur_gaia', 'ur_seraphia', 'ur_stella', 'ur_noctis', 'ur_abyss'])]
TMP = '/tmp/mtr_mon'
for f, ids, c in JOBS:
    subprocess.run([sys.executable, '-I', 'tools/pixelize_monsters.py', f'assets/raw/{f}', 'assets/pixel/mon', *ids, '--nodeco', '--canvas', c], check=True)
for f, ids in SPLIT:
    for k in ids:
        subprocess.run([sys.executable, '-I', 'tools/pixelize_monsters.py', f'assets/raw/{f}', TMP, *ids, '--nodeco', '--canvas', cv(k)], check=True, capture_output=True)
        subprocess.run(['cp', f'{TMP}/{k}.png', f'assets/pixel/mon/{k}.png'], check=True)
    print('saved', ids)
