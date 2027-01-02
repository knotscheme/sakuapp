import os; exec(open(os.environ['S']+'/e70.py').read())
ed('tools/raid_flag.py',("""    paste(im.crop(im.getchannel('A').point(lambda v: 255*(v > 40)).getbbox()), x, 520, 400, 150); T_(s_""","""    im = im.crop(im.getchannel('A').point(lambda v: 255*(v > 40)).getbbox())
    if f_ == 'yaku': paste(im, x, 520, 400, 150)
    else:      # 鞘は設計図の下段から、花を除いて鞘だけを抜く
        raw = Image.open(f'{R}/art/raw/hyoka_sword.jpg').convert('RGB'); pm = Image.new('L', raw.size, 0); ImageDraw.Draw(pm).polygon([(463, 524), (490, 524), (492, 535), (900, 528), (1150, 480), (1240, 425), (1310, 425), (1310, 600), (1170, 580), (1000, 614), (492, 608), (486, 601), (463, 601)], fill=255)
        z = cut(Image.composite(raw, Image.new('RGB', raw.size, (54, 58, 61)), pm).crop((440, 400, 1330, 640))); k_ = 400/im.width; paste(im, x, 486, 400, 90); paste(z, x+58, 570, int(z.width*k_), 100)
    T_(s_"""))
