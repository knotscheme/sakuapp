import re
p='tools/npc5_shape.py'; s=open(p).read()
s=s.replace("mouth=884, eyew=15))\nEAR = dict(","mouth=884, eyew=15),\n            banto=dict(CX=390, SY=234, BX=350.5, H=1.66/1024, tris=14000, rough=.86, face=(855, 1008, -72, 58, 58), eye=(21.5, 928), nose=(901, -79, 8.5), mouth=877, eyew=15))\nEAR = dict(banto=(59, 10, 922), ",1)
s=s.replace("; HAND['tanmonoya'] =","; HAND['banto'] = ((104, 14, 796), (180, 4, 655), (240, -24, 520)); HAND['tanmonoya'] =",1)
s=s.replace("LEG = dict(","LEG = dict(banto=((52, 0, 500), (58, -2, 285), (59, 14, 60), (6, -90, -58), (0, 26, -58), 70), ",1)
s=s.replace("    if n == 'tanmonoya':      # 前を膨らませて結い上げた髪","""    if n == 'banto':      # 後ろへ撫でつけた白髪まじりの髪。生え際は上がり、小さな髷を前へ折る
        shell(s, lambda: L([(0, 42, 874, 42, 30), (0, 30, 896, 56, 44), (0, 16, 925, 62, 58), (0, 6, 958, 63, 68), (0, 2, 985, 57, 66), (0, 4, 1003, 40, 48), (0, 8, 1012, 18, 24)], 5, fold=1.3, nf=23, seed=8), lambda x, y, z: np.clip(np.interp(z, [872, 900, 922, 940, 962, 984, 1000, 1014], [24, 14, 2, -14, -25, -38, -50, -70])-y-np.maximum(np.abs(x)-54, 0)*.5, -40, None))
        E((0, 62, 984), (13, 13, 14), 4, mir=False); s.path([(0, 66, 990), (0, 40, 1006), (0, 12, 1016), (0, -8, 1021)], (10, 9.5, 10, 8), 4); s.path([(11*np.cos(t), 48+3*np.sin(t), 1002+11*np.sin(t)) for t in np.linspace(0, 6.283, 14)], 2.4, 2)
        for sg in (1, -1): s.path([(sg*58, -6, 940), (sg*60, -2, 916), (sg*57, 0, 898)], (5, 4, 1.6), 4)      # もみあげ
    if n == 'tanmonoya':      # 前を膨らませて結い上げた髪""",1)
s=s.replace("    if n in ('zenimaru', 'sumi', 'kotaro'): foot(","""    if n == 'banto':
        L([(0, 0, 70, 108, 87), (0, 0, 100, 111, 90), (0, -3, 200, 111, 86), (0, -6, 330, 110, 84), (0, -6, 450, 106, 86), (0, -8, 540, 98, 86), (0, -8, 596, 94, 86)], 4, p=2.5, fold=3.5, nf=7, seed=3); on([(-80, 76), (-80, 300), (-80, 520)], 4, 5)
        L([(0, -10, 528, 98, 85), (0, -10, 586, 97, 85)], 3, p=2.5); [band(z, 98, 86, -10, 3.4, 1.5) for z in (534, 548, 562, 576)]      # 帯
        L([(0, -6, 588, 95, 88), (0, -5, 615, 99, 94), (0, 3, 700, 99, 85), (0, 13, 770, 92, 67), (0, 23, 820, 70, 50), (0, 32, 852, 48, 39), (0, 35, 868, 40, 34)], 5, p=2.45, fold=3, nf=7, seed=5); collar(0, 872, -74, -56, 640, -92, 9)
        shell(s, lambda: L([(0, 18, 334, 129, 99), (0, 18, 360, 132, 99), (0, 17, 440, 127, 93), (0, 15, 540, 121, 91), (0, 15, 620, 119, 90), (0, 17, 700, 120, 87), (0, 22, 755, 125, 79), (0, 30, 803, 128, 62), (0, 34, 836, 88, 52), (0, 36, 862, 58, 42), (0, 38, 882, 45, 37)], 4, p=2.55, jag=3, fold=4.5, nf=9, seed=6), lambda x, y, z: np.where(y < 8, 66-np.clip(z-780, 0, 100)*.24-np.abs(x), -30))
        on([(74, 338), (72, 480), (69, 600), (66, 720), (59, 800), (50, 846), (42, 872)], (8, 8, 8.5, 9, 9, 9, 8.5), 4, 2, mir=True)      # 羽織の襟
        s.path([(42, -30, 870), (30, 38, 884), (0, 74, 884), (-30, 38, 884), (-42, -30, 870)], 9, 5)
        # 帯に下げた鍵の束
        s.path([(42, -96, 586), (42, -103, 560), (42, -106, 530), (43, -106, 514)], (3.6, 4.4, 3.6, 3), 2); E((42, -103, 552), (7, 6, 6), 2, mir=False)
        s.path([(42+19*np.cos(t), -107, 498+17*np.sin(t)) for t in np.linspace(0, 6.283, 22)], 3.6, 1.5)
        for x0, x1, z1, k in ((34, 24, 428, -1), (42, 41, 420, 1), (50, 58, 432, 1)):
            s.path([(x0+6*np.cos(t), -109, 477+7*np.sin(t)) for t in np.linspace(0, 6.283, 12)], 2.8, 1); s.path([(x0, -109, 470), (x1, -108, z1)], 3.6, 1.5); s.path([(x1, -108, z1+4), (x1+k*11, -108, z1+4)], 4, 1.5); s.path([(x1, -108, z1+15), (x1+k*8, -108, z1+15)], 3.2, 1.5)
        feet(s, 58, 12, 16, 23, .24)
    if n in ('zenimaru', 'sumi', 'kotaro'): foot(""",1)
s=s.replace("ARM = dict(\n","ARM = dict(\n    banto=([(424, 162, 8), (462, 160, 26), (505, 162, 42), (532, 178, 58), (560, 194, 64), (600, 183, 57), (650, 167, 49), (700, 150, 42), (752, 128, 36), (802, 98, 30)], [(222, -8, 562), (238, -18, 532)], (247, -28, 506), [(30, 12), (24, 34), (12, 46), (-2, 52), (-2, 53), (4, 51), (9, 49), (13, 47), (17, 44), (19, 34)], 5, None, .1, .97),\n",1)
open(p,'w').write(s)
p='tools/npc_shape.py'; s=open(p).read(); s=s.replace("('chiyo', 'gensai', 'shino') else 12","('chiyo', 'gensai', 'shino', 'banto') else 12"); open(p,'w').write(s)
p='tools/mob_motion.py'; s=open(p).read(); s=s.replace("GAIT = dict(","GAIT = dict(banto=(1.32, 184, 15, .4), ",1).replace("f = {'tanmonoya'","f = {'banto': (30, -148, 566), 'tanmonoya'",1).replace("bow = {'tanmonoya'","bow = {'banto': 6, 'tanmonoya'",1).replace("'sayo', 'shino'):      # 深く","'sayo', 'shino', 'banto'):      # 深く"); open(p,'w').write(s)
p='tools/nhand.py'; s=open(p).read(); s=s.replace("'rokurota', 'enkei'); red","'rokurota', 'enkei', 'banto'); red").replace("shino=.94)","shino=.94, banto=.98)"); open(p,'w').write(s)
p='tools/rbx_bones.py'; s=open(p).read(); s=s.replace("'tanmonoya', 'momen'","'tanmonoya', 'banto', 'momen'"); open(p,'w').write(s)
p='tools/preview_mob.py'; s=open(p).read(); s=s.replace("JA = dict(","JA = dict(banto=1660, ",1); open(p,'w').write(s)
