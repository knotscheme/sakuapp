# ゲームパス・お得パックのストア用アイコン（512×512）：ダイヤのアイコン（store_icons/dia_*）と同じ紫のグラデーションに、ゲームのドット絵を大きく置く
from PIL import Image
TOP, BOT = (40, 30, 89), (59, 39, 60)
def bg():
    im = Image.new('RGB', (512, 512))
    for y in range(512):
        t = y / 511
        c = tuple(int(TOP[i] + (BOT[i] - TOP[i]) * t) for i in range(3))
        for x in range(512):
            im.putpixel((x, y), c)
    return im
def icon(src, out, scale, box=None):
    sp = Image.open(src).convert('RGBA')
    if box:
        sp = sp.crop(box)
    bb = sp.getbbox()
    sp = sp.crop(bb)
    sp = sp.resize((sp.width * scale, sp.height * scale), Image.NEAREST)
    im = bg()
    im.paste(sp, ((512 - sp.width) // 2, (512 - sp.height) // 2), sp)
    im.save(out)
icon('rbx/assets/icon/eggs.png', 'store_icons/pass_hatch.png', 5, (5 * 56, 0, 6 * 56, 64))  # 虹のたまご
icon('rbx/assets/icon/glint.png', 'store_icons/pass_luck.png', 18)
icon('rbx/assets/icon/gift.png', 'store_icons/pack_starter.png', 12)
icon('rbx/assets/icon/present.png', 'store_icons/pack_xmas26.png', 8)
