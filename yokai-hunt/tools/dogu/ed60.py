import os; exec(open(os.environ['S']+'/e70.py').read())
ed('tools/tale_shot.py',("if k == 'glow' else mat(k))","if k == 'glow' else mat('glowr', glow=(1, .10, .03, 2.2)) if k == 'glowr' else mat(k))"))
ed('tools/tale_scenes.py',("def dai():","""def hana():
    kit('arena'); kit('path'); kit('stage5')
def ume(x, y, z, r=.055):      # 雪の上の、赤い椿
    m = mat('tsubaki', (.42, .012, .016), rough=.55); w = mat('shibe', (.75, .48, .10))
    for i in range(7): t = i*.9; a = prim('uv_sphere', m, (x+r*.55*math.cos(t), y+r*.55*math.sin(t), z+r*.42), (r*.62, r*.62, r*.42), (.5*math.sin(t), -.5*math.cos(t), 0), segments=16, ring_count=8)
    prim('cylinder', w, (x, y, z+r*.75), (r*.2, r*.2, r*.35), vertices=12, radius=1, depth=2)
def e1():      # 霧のない街。提灯の並ぶ通りを、見上げる名無し
    hana(); lay('Stage5', (0, -158, 44), ('Zashiki', 'HallS', 'HallT', 'HallF')); hero((-1.1, -171.4, floor(-1.1, -171.4, 1)), (.10, 1), 'idle', 1.)
    lamp((0, -166, 5.6), WARM, 900, 2.0); lamp((-3.6, -172.5, 2.6), (1, .30, .16), 240, .4); lamp((3.6, -169, 2.8), (1, .34, .18), 260, .4); lamp((0, -135, 6), WARM, 2600, 3); lamp((8, -190, 22), COLD, 5000, 7, 'AREA', (0, -168, 0)); shoot((-2.7, -175.6, .75), (.9, -150, 4.1), 66, (.012, .016, .03), ex=.5)
def e2():      # 座敷。影のない席へ茶を出し、頭を垂れて待つ
    hana(); lay('Stage5', (0, -14, 9), ('HallS', 'HallT', 'HallF')); hero((1.55, -15.6, 0), (-.55, 1), 'idle', 1.)
    lamp((-2.9, -12.4, 1.3), WARM, 90, .15); lamp((1.4, -11.0, 1.5), WARM, 60, .5); lamp((3.0, -17.6, 2.6), COLD, 60, .6); shoot((-1.5, -17.8, 1.0), (.75, -12.0, 1.02), 62, (.02, .018, .02), ex=.6)
def e3():      # 大門の前。迎えを待つ志乃。背の三味線と、足元へ伸びる影
    hana(); lay('Stage5', (0, -186, 40), ('Zashiki', 'HallS', 'HallT', 'HallF')); man('shino', (.55, -192.6, floor(.55, -192.6, 1)), (-.42, -1), {'Neck': (6, 0, 0), 'Head': (8, 0, 14)})
    lamp((.6, -189.0, 3.6), (1, .42, .22), 700, .5); lamp((-3.4, -194.5, 2.0), WARM, 190, .4); lamp((5, -203, 12), COLD, 2600, 4, 'AREA', (0, -192, 1)); shoot((-.75, -196.7, 1.05), (.75, -186, 2.0), 52, (.014, .018, .032), ex=.5)
def e4():      # 雪の庭。椿の下で弾きつづける骨女と、刀を納めたまま聞く名無し
    hana(); lay('Stage5', (0, 105, 30), ('Zashiki', 'HallS', 'HallT', 'HallF')); G = floor(0, 107, 2); man('honeonna', (.7, 109.6, G), (-.30, -1), None, 'play', .3, s=2.6); hero((-2.3, 102.2, floor(-2.3, 102.2, 1)), (.45, 1), 'idle', 1.); r = random.Random(4)
    for i in range(26): x, y = -1.2+r.uniform(-3.4, 4.2), 101+r.uniform(-1, 6); ume(x, y, floor(x, y, 1))
    lamp((4, 121, 14), COLD, 16000, 4, 'AREA', (0, 107, 2)); lamp((-7, 98, 6), COLD, 1500, 3, 'AREA', (0, 107, 3)); lamp((5.5, 103, 3), WARM, 420, .6); shoot((-3.3, 98.0, G+.62), (.1, 108, G+2.55), 62, (.03, .042, .062), ex=.45)
def dai():"""),
("d4=d4)","d4=d4, e1=e1, e2=e2, e3=e3, e4=e4)"))
ed('tools/rbx_tale.py',("d4=lambda: new('d4'),","d4=lambda: new('d4'), **{k: (lambda k=k: new(k)) for k in ('e1', 'e2', 'e3', 'e4')},"),("'d3', 'd4')","'d3', 'd4', 'e1', 'e2', 'e3', 'e4')"))
