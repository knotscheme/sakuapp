# 季節の見た目を切りかえる：python3 -I tools/season.py normal   （クリスマスにするときは xmas）
# ・街の絵：assets/town_<季節>.png → rbx/assets/town.png（ふだんの街は assets/town_normal.png に保管）
# ・ロード画面：assets/class/poster_<季節>.png → assets/class/poster.png
# ・街のBGM：Config/Audio.luau の SEASON
# そのあと：rbx_pack.py → rbx_upload.py Town と LoadingPoster → rbx_pack.py を2回 → ビルド・公開
# （聖夜の雪原ダンジョン・クリスマスガチャは別。ダンジョンを外すときは data.json の DUN から Xmas を消す）
import re, shutil, sys
name = sys.argv[1]
assert name in ('normal', 'xmas')
shutil.copy(f'assets/town_{name}.png', 'rbx/assets/town.png')
# ロード画面のポスター（ふだんのものは assets/class/poster_normal.png に保管）
shutil.copy(f'assets/class/poster_{name}.png', 'assets/class/poster.png')
p = 'rbx/src/shared/Config/Audio.luau'
s = open(p).read()
s = re.sub(r'local SEASON = "\w+"', f'local SEASON = "{name}"', s)
open(p, 'w').write(s)
print('season ->', name)
