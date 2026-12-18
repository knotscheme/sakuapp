"""街の右下（顔ハメパネルの右）の森を切りひらいて、マンションの広場にする
ストーリーの門の広場（x=1440〜1880, y=672〜1080 の絵）を右へつぎ足し、右のはしに森のふち（x=1880〜1960）を置く
ふだん・クリスマスの両方の街の絵に同じことをする（2回やっても同じ結果になる）
使い方: python3 -I tools/extend_home.py
"""
from PIL import Image
Y0, Y1 = 672, 1080
for k in ('normal', 'xmas'):
    p = f'assets/town_{k}.png'
    im = Image.open(p).convert('RGBA')
    band = im.crop((1440, Y0, 1880, Y1))  # 門の道（x<1440）は入れない
    edge = im.crop((1880, Y0, 1960, Y1))
    im.paste(band, (1880, Y0))
    im.paste(band, (2320, Y0))
    im.paste(edge, (2440, Y0))
    im.save(p)
    print(k)
