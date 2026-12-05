"""1体の絵（マゼンタ背景）をゲーム用ドット絵にする。神竜祭から使う「くっきり」版。
使い方: python3 tools/pixelize_one.py 入力.jpg 出力.png 高さ(px) [キャンバス]
  縮小前にコントラスト・彩度を少し上げ → BOX縮小 → 28色（ディザなし）→ 外側に1ドットの黒い輪郭。"""
import sys
from PIL import Image, ImageEnhance
import numpy as np

def load(p):
    a = np.asarray(Image.open(p).convert("RGB")).astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    bg = (r > 150) & (b > 150) & (g < 120) & (abs(r - b) < 90)
    I = Image.fromarray(np.dstack([a.astype("uint8"), np.where(bg, 0, 255).astype("uint8")]), "RGBA")
    return I.crop(I.getbbox())

def crisp(I, H, ncol=28, con=1.1, sat=1.1):
    rgb = ImageEnhance.Color(ImageEnhance.Contrast(I.convert("RGB")).enhance(con)).enhance(sat)
    J = rgb.convert("RGBA"); J.putalpha(I.split()[3])
    w = round(J.width * H / J.height)
    sm = J.resize((w, H), Image.BOX)
    arr = np.asarray(sm).copy(); arr[..., 3] = np.where(arr[..., 3] > 150, 255, 0); sm = Image.fromarray(arr)
    q = sm.convert("RGB").quantize(ncol, method=Image.Quantize.MAXCOVERAGE, dither=Image.Dither.NONE).convert("RGB")
    out = Image.new("RGBA", (w + 2, H + 2)); out.paste(q, (1, 1), sm.split()[3])
    A = np.asarray(out.split()[3]) > 0; o = np.asarray(out).copy()
    ring = (~A) & (np.roll(A, 1, 0) | np.roll(A, -1, 0) | np.roll(A, 1, 1) | np.roll(A, -1, 1))
    o[ring] = [22, 12, 18, 255]
    return Image.fromarray(o)

if __name__ == "__main__":
    src, dst, H = sys.argv[1], sys.argv[2], int(sys.argv[3])
    sp = crisp(load(src), H)
    C = int(sys.argv[4]) if len(sys.argv) > 4 else max(sp.size) + 24
    cv = Image.new("RGBA", (C, C))
    cv.paste(sp, ((C - sp.width) // 2, C - 4 - sp.height), sp)  # 下寄せ（足元を下から4px）
    cv.save(dst)
    print(dst, cv.size, cv.getbbox())
