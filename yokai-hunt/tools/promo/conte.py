"""30秒の構成（Roblox の頁の動画）の絵コンテ。S=作業の置き場 FONT=書体 python tools/promo/conte.py"""
import os, subprocess
from PIL import Image, ImageDraw, ImageFont
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); S = os.environ['S']; V = f'{R}/art/promo/sozai/play_akaoni_kyubi_72s.mp4'
# 始め, 長さ, 見せるコマ, 題, 一言
C = [(35., 1.6, 35.6, 'つかみ：九尾', '音の大きい一番の場面から'), (2.6, 2.2, 3.4, '鳥居をくぐる', '霧の竹林と装いを見せる'), (8.9, 2.5, 10.4, '赤鬼あらわる', '名札から最初の見切りまで'), (13., 2.2, 14.1, '避ける', '赤い合図を青い炎でかわす'), (16.3, 1.1, 17.1, '見切る', '金の合図で受け流す'), (18.3, 1.7, 18.8, '斬り返す', '三連から続けて見切り'), (21.4, 1.2, 22.1, 'もう一度、見切る', '閃光で拍を合わせる'), (23.9, 1.8, 24.8, '体勢を崩す', '大きく揺れる一撃'), (28.7, 2.4, 30.8, '連撃、十連', '数字が金に変わるまで'), (33.4, 1.6, 34.5, '奥義の札', '白黒に変わり、間をためる'), (36.4, 1.5, 37.45, '奥義　千年狐', 'つかみの続きをここで見せる'), (38., 2., 38.9, '無双　狐の嫁入り', '九尾と並んで斬る'), (43.9, 3., 46.4, '最後の一太刀', '鬼が光になって帰る'), (62.6, 2.5, 64.6, '祓い了', '秀の印と手に入る素材'), (50., 2.7, 51.5, '題字', '九尾の立ち姿に「禍狩」')]
if __name__ == '__main__':
    assert abs(sum(c[1] for c in C)-30) < 1e-6; F = lambda s: ImageFont.truetype(os.environ['FONT'], s); W, H, G = 560, 315, 24; im = Image.new('RGB', (3*W+4*G, 5*(H+112)+G+100), (18, 20, 22)); d = ImageDraw.Draw(im); d.text((G, 24), '30秒の構成（全部、送ってもらった実機の録画から）', font=F(42), fill=(236, 226, 204)); t = 0
    for i, (a, n, p, ti, wo) in enumerate(C):
        f = f'{S}/pv/c{i}.png'; subprocess.run(['ffmpeg', '-v', 'error', '-y', '-ss', str(p), '-i', V, '-vf', ('crop=980:551:340:239,' if i == 14 else 'crop=1680:888:130:0,')+'scale=1920:-2,pad=1920:1080:0:(oh-ih)/2', '-frames:v', '1', f], check=True); q = Image.open(f).convert('RGB')
        if i == 14: l_ = Image.open(f'{R}/tools/promo/play_logo.png').convert('RGBA'); q.paste(l_, (0, 0), l_)
        x, y = G+i % 3*(W+G), 100+i//3*(H+112); im.paste(q.resize((W, H), Image.LANCZOS), (x, y)); d.text((x, y+H+8), f'{i+1}  {ti}', font=F(32), fill=(236, 226, 204)); d.text((x+W, y+H+14), f'{t:.1f}〜{t+n:.1f}秒', font=F(24), fill=(214, 172, 92), anchor='ra'); d.text((x, y+H+52), wo, font=F(25), fill=(160, 170, 172)); t += n
    im.save(f'{S}/pv/conte.jpg', quality=90)
