f='tools/styles.py'; s=open(f).read()
a="yonaki_1=.52, yonaki_2=.52, yonaki_3=.50"; assert s.count(a)==1; s=s.replace(a,a+", kyubi_1=.44, kyubi_2=.44, kyubi_3=.62")
i=s.index("    g = guard('yonaki'"); j=s.index("\n",s.index("chain('yonaki'"))
s=s[:j]+"""
    # 九つ火：右肩に立てた八相。狐のように軽く、三つ目で舞い、四つ目は跳んで回って落とす
    g = guard('kyubi', stance(B, g0, (-84, -74, 40), (-.16, .20, .97), 1, 10, 1.16, 1, 0, -20), 3.4, 1.6, 1.1)
    chain('kyubi', g, [(cast(False, .13, .56, KESA, 24, 1, 4, 1.18, 12, 30, (-4, 10)), .14), (cast(True, .14, .56, RAKE, 22, 1, 4, 1.16, 22, 30, (8, -4)), .14), (cast(False, .24, .86, SIDE, 16, 1, 4, 1.22, 26, 44, (2, 8), turn=(.04, .50)), .16), (cast(False, .40, 1.22, FALL, 6, 1, 12, 1.32, 30, 62, (-18, 34), kind=1, by=UP, turn=(.06, .46)), .2)], 1.15)
"""+s[j+1:]
open(f,'w').write(s)
