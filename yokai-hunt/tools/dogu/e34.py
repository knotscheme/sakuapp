p='tools/nanashi_shape.py'; s=open(p).read()
def r(a,b,c=1):
    global s
    assert s.count(a)==c,(a,s.count(a)); s=s.replace(a,b)
r("        # 耳の後ろから首すじへ落ちる毛\n","""        # 耳の上：こめかみから耳のふちにかぶさって、耳の後ろへ流れる毛。地肌を残さない
        for lay, nb, w in ((0, 8, 5.4), (1, 9, 3.4), (2, 8, 1.4)):
            for i in range(nb):
                t = (i+rg.uniform(.2, .8))/nb; y0 = -44+22*t; z0 = 872-8*t+rg.uniform(-2, 2); ov = 851-9*t+rg.uniform(-1.5, 1.5); en = 822-26*t+rg.uniform(-6, 6)
                Q = onskin([(y0, z0), (-24+6*t, (z0+ov)/2+2), (-10+6*t, ov), (5+7*t, ov-9), (13+7*t, (ov+en)/2-4), (17+6*t+rg.uniform(-3, 4), en)], 1.6+1.1*lay); lock(Q, w*rg.uniform(.85, 1.15), .32, None, 'head', 11, .6, True, wave=1., tip=.03, root=.2)
        # 耳の後ろから首すじへ落ちる毛
""")
open(p,'w').write(s)
p='tools/nanashi_make.py'; s=open(p).read()
r("k = np.maximum(k, sb_*(.50+.35*st*st2))","k = np.maximum(k, sb_*(.50+.35*st*st2)); k = np.maximum(k, np.clip((Z-840)/5, 0, 1)*np.clip((Y+50)/8, 0, 1)*((X < 40.5) | (Z > 846))*(X > 18))")
open(p,'w').write(s)
