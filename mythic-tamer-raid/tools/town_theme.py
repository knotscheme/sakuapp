# 街の見た目を切りかえる：python3 -I tools/town_theme.py xmas   （元にもどす：normal）
# assets/town_<名前>.png を rbx/assets/town.png にコピーする。そのあと rbx_pack.py → rbx_upload.py Town → rbx_pack.py を2回
# - normal：ふだんの街（2026-12-04 にクリスマスへ切りかえる前のもの）
# - xmas  ：クリスマスの街（tools/export_town_xmas.js）
import shutil, sys
name = sys.argv[1]
shutil.copy(f'assets/town_{name}.png', 'rbx/assets/town.png')
print('town ->', name)
