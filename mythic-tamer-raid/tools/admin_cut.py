# 管理者の札（assets/raw/admin_badge.jpg、マゼンタ背景）を切り抜いて rbx/assets/icon/admin_badge.png に
import sys
sys.path.insert(0, 'tools')
from store_art_cut import cut, fit
im = cut('assets/raw/admin_badge.jpg')
print(im.size)
fit(im, 180, 60).save('rbx/assets/icon/admin_badge.png')
