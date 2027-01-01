"""七章の妖怪の動きを、一体ずつ動画の部品にする。python tools/ch7_movie.py 名 → $WORK/mv7_名.mp4"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from preview_mob import *
import subprocess
from PIL import Image, ImageDraw, ImageFont
import glob
JP = dict(onpumushi='音符の虫', yopiano='夜鳴き', uwabaki='上履き', tobibako='跳び箱', dankazoe='段数え', menya='お面屋', kageboshi='影法師', yotsuashi='四つ脚', tenko='点呼', umibozu='海坊主', isonade='磯撫で', funayurei='船幽霊', bakegani='化け蟹', akaname='垢嘗め', bakedanuki='化け狸', ungaikyo='雲外鏡', nue='鵺', okami='宿の女将', mio='澪', genji='源次', otama='おたま', oboro_hito='朧', haha='陽子の母')
CL = dict(nagi='指し棒で薙ぐ', tsuki='指し棒で突く', kane='鐘を二度鳴らす', yobu='名を呼ぶ（返事を待つ）', hiku='引き寄せる', talk='話す', bow='頭を下げる', look='遠くを見る', himo='組紐に触れる', musubu='髪の紐を結び直す', ude='左の腕で薙ぐ（澪）', haku='蛇の尾で足元を払う（おたま）', naki='両の拳を落とす（最後の声）', naguri='袖で二度打つ', tobi='滑って突く', tataki='鏡で叩き伏せる', hikari='目の光', hara='腹鼓', kasa='笠で薙ぐ', shiri='尻から落ちる', bake='化ける', kama='茶釜の中（丸くなる）', idle='待つ', walk='進む', run='追う', slam='叩き落とす', sweep='薙ぐ', wave='津波を送る', uzu='渦を呼ぶ', roar='声の無い叫び', rise='現れる', hit='ひるむ', kneel='崩れる（隙）', die='還る', bite='噛みつく', swipe='針の尾で薙ぐ', leap='飛びかかる', scoop='水を撒く', swing='柄杓で打つ', snip='挟む', guard='殻に籠もる', broken='殻を割られる', lick='舌で打つ', slide='濡れた床を滑る')
if 'tenko' in __import__('sys').argv: CL.update(tataki='覆いかぶさって叩く')
if 'uwabaki' in __import__('sys').argv: CL.update(rise='ひとりでに起きる', kami='飛びついて噛む', fumi='高く跳んで踏みつける', die='ただの上履きに戻る', run='見えない足が歩く')
if 'tobibako' in __import__('sys').argv: CL.update(rise='跳び箱に脚が生える', tsubushi='跳び上がって押しつぶす', mawashi='段を回して薙ぐ', kneel='段が落ちて低くなる', die='ただの跳び箱に戻る', run='段を鳴らして駆ける')
if 'dankazoe' in __import__('sys').argv: CL.update(rise='階段が起き上がる', uchi='首ごと床へ打ちつける', kami='首を突き出して噛む', nagi='首で薙ぎ払う', kazoe='十三まで数える', kneel='数を間違えて止まる', die='ただの板に戻る', run='うねって這う')
if 'kageboshi' in __import__('sys').argv: CL.update(rise='床の影から立ち上がる', harai='足で払う', tsuki='蛇腹を伸ばして突く', senko='閃光', run='三本足で駆けてくる', die='影に沈む')
if 'yotsuashi' in __import__('sys').argv: CL.update(rise='積まれた机から組み上がる', tobi='飛びかかって噛む', tsume='前脚で薙ぐ', die='机と椅子に崩れる', run='駆けてくる')
if 'haha' in sys.argv: CL.update(to='戸を開ける', te='前掛けで手をふく', dochira='「どちらさま」', yobikake='霧の方へ手を伸ばしかける')
n = sys.argv[1]; PT = sys.argv[2:]; W_, H_ = 640, 480; ft = ImageFont.truetype(sorted(glob.glob('/usr/share/fonts/**/*CJK*', recursive=True)+glob.glob('/usr/share/fonts/**/*ipag*', recursive=True)+glob.glob(ROOT+'/**/*.ttf', recursive=True)+glob.glob(ROOT+'/**/*.otf', recursive=True))[0], 22)
ff = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'bgr24', '-s', f'{W_}x{H_}', '-r', '15', '-i', '-', '-c:v', 'libx264', '-pix_fmt', 'yuv420p', '-crf', '20', f'{WK}/mv7_{n}{"_"+PT[0] if PT else ""}.mp4'], stdin=subprocess.PIPE)
an = load(n)[7]; cs = list(map(str, an['clips'])); cs = [c for c in ('rise', *cs) if c in cs]; cs = list(dict.fromkeys(cs)); hi = [str(x) for x in an['names']].index('Hips')
for j, c in enumerate(cs):
    if PT and j % 3 != int(PT[0]): continue      # 三つに分けて並行で描く
    N = info(n, c)[0]; T = an[c+'_T'][:, hi, :2]; T = T-an['idle_T'][0, hi, :2]; rep = max(1, round(60/N)) if c in ('walk', 'run') else 1; fr = [i % N for i in range(0, N*rep, 2)]; az = -32 if j % 2 == 0 else 28; v = float(an[c+'_info'][1])
    for t, i in enumerate(fr):
        im = draw((n, c, i, az, W_, H_, (t*2/30*v) if v else 0, (float(T[i, 0])*.8, float(T[i, 1])*.8, *dict(nue=(560, 1500), dankazoe=(330, 1350), uwabaki=(250, 860), tobibako=(520, 1500)).get(n, ())))); im = np.clip(im.astype(float)*1.22, 0, 255).astype(np.uint8); p = Image.fromarray(im[..., ::-1]); ImageDraw.Draw(p).text((16, 12), f'{JP[n]}　{(dict(tobi="跳んで落ちる（源次）", roar="誰かを呼ぶ") if n == "nue" else {}).get(c, CL[c])}', font=ft, fill=(235, 232, 222)); ff.stdin.write(np.array(p)[..., ::-1].tobytes())
ff.stdin.close(); ff.wait(); print('end')
