# マイルームの壁紙・床（assets/raw/home/walls.jpg・floors.jpg。3×2 のマスを切って 256×256 に）。表示は 128×128（client/Home.luau の TILE）
from PIL import Image
import numpy as np
IN = 3  # ふちの色むらを少し落とす
def cut(src, prefix, start=0):
    im = Image.open(src).convert('RGB')
    a = np.asarray(im).astype(int)
    mag = (a[..., 0] > 200) & (a[..., 1] < 80) & (a[..., 2] > 200)
    def runs(ix):
        r = []; s = p = ix[0]
        for v in ix[1:]:
            if v != p + 1: r.append((s, p)); s = v
            p = v
        r.append((s, p)); return r
    cols = runs(np.where((~mag).sum(0) > 100)[0]); rows = runs(np.where((~mag).sum(1) > 100)[0])
    n = 0
    for (y0, y1) in rows:
        for (x0, x1) in cols:
            n += 1
            t = im.crop((x0 + IN, y0 + IN, x1 + 1 - IN, y1 + 1 - IN)).resize((256, 256), Image.LANCZOS)
            t.convert('RGBA').save(f'rbx/assets/home/{prefix}_{start + n}.png')
    return n
# 明るさのむら（ふちが暗い・上下で色がちがう）でつなぎ目が見えるものは、行（と列）ごとの平均の色を全体の平均にそろえる
def flatten(path, cols):
    a = np.asarray(Image.open(path).convert('RGB')).astype(float)
    m = a.mean((0, 1))
    k = 9  # 細かい模様は残す（ならした平均で割る）
    def smooth(v):
        pad = np.pad(v, ((k, k), (0, 0)), mode='wrap')
        return np.stack([pad[i:i + len(v)] for i in range(2 * k + 1)]).mean(0)
    a = a * (m / smooth(a.mean(1)))[:, None, :]
    if cols:
        a = a * (m / smooth(a.mean(0)))[None, :, :]
    Image.fromarray(np.clip(a, 0, 255).astype('uint8')).convert('RGBA').save(path)
print(cut('assets/raw/home/walls.jpg', 'wall'), cut('assets/raw/home/floors.jpg', 'floor'))
flatten('rbx/assets/home/wall_1.png', True)
flatten('rbx/assets/home/wall_4.png', False)
flatten('rbx/assets/home/wall_6.png', False)
# 2枚目（おしゃれ・かわいい）：壁紙 7〜12・床 7〜12
print(cut('assets/raw/home/walls2.jpg', 'wall', 6), cut('assets/raw/home/floors2.jpg', 'floor', 6))
# ラベンダーのじゅうたん：ふちが暗くつなぎ目が見えるので、内側を切って上下左右に鏡うつしで並べる（毛並みなので向きは目立たない）
_t = Image.open('rbx/assets/home/floor_10.png').convert('RGB').crop((24, 24, 232, 232)).resize((128, 128), Image.LANCZOS)
_o = Image.new('RGB', (256, 256))
_o.paste(_t, (0, 0)); _o.paste(_t.transpose(Image.FLIP_LEFT_RIGHT), (128, 0))
_o.paste(_t.transpose(Image.FLIP_TOP_BOTTOM), (0, 128)); _o.paste(_t.transpose(Image.ROTATE_180), (128, 128))
_o.convert('RGBA').save('rbx/assets/home/floor_10.png')
# 3枚目（ゴシック）：壁紙 13〜18・床 13〜18
print(cut('assets/raw/home/walls3.jpg', 'wall', 12), cut('assets/raw/home/floors3.jpg', 'floor', 12))
