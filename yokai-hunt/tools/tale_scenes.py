# 物語の挿絵の場面。座標は舞台の表と同じ（m、奥が +y）
WARM, COLD = (1, .60, .30), (.62, .78, 1)
def op3():      # 祠の前。膝をついた名無しへ、燈が身をかがめて灯りを差し出す
    kit('arena'); kit('path'); kit('village'); lay('Village', (0, 31, 9), ('Bamboo0', 'Bamboo1', 'Bamboo2')); hero((.80, 29.5, .02), (-1, -.12), 'fallen', 1.); man('tomori', (-.78, 29.62, 0), (1, -.22), {'Hips': (14, 0, 0), 'Spine': (18, 0, 0), 'Chest': (12, 0, 0), 'Neck': (6, 0, 0), 'Head': (8, 0, 0), 'hR': (-60, -190, 40, 0), 'hL': (10, -40, -40, 0)})
    lantern((-.17, 29.34, .74), 75, .82); prim('cylinder', mat('dark2', (.05, .03, .02)), (-.17, 29.34, .945), (.004, .004, .055), vertices=8, radius=1, depth=2); lamp((5, 36, 9), COLD, 5000, 3, 'AREA', (0, 29, 0)); lamp((-3, 25, 4), COLD, 260, 1.5); shoot((.25, 26.2, .62), (-.12, 30.0, .98), 44, (.045, .058, .07), ex=.35)
def a4():      # 茶屋。手前に大きく団子の皿、その向こうで、一つ多いのを見つめるハツ
    kit('arena'); kit('path'); kit('house'); lay2(); X = -3.4; man('hatsu', (X+.12, 2.25, .36), (-.10, -1), {'Hips': (10, 0, 0), 'Spine': (14, 0, 0), 'Chest': (12, 0, -6), 'Neck': (4, 0, -4), 'Head': (2, 0, -8), 'hR': (-10, -30, 10, 0)}); prim('cube', mat('plank'), (X, 1.55, 1.10), (1.5, .30, .03)); dango((X-.22, 1.50, 1.13), .35, 3, 1.25); dango((X+.42, 1.44, 1.13), .5, 1, 1.25)
    lamp((X-1.0, 1.2, 1.95), WARM, 75, .12); lamp((X+1.4, .4, 2.0), COLD, 40, .5); shoot((X+.16, .50, 1.62), (X+.04, 1.95, 1.36), 56, (.02, .022, .026), ex=.7)
def lay2():
    for k in ('HutPlankA', 'HutPlankB', 'HutPlaster', 'HutStone', 'HutThatch', 'HutStraw', 'HutIron', 'HutIndigo', 'HutBark', 'HutGlow', 'HutTorii', 'HutRings', 'HutEarth'): place(k, 0, 0, 0)
def b2():      # 本堂。戸口からの光に、背を向けない一人
    kit('arena'); kit('path'); kit('stage2'); lay('Stage2', (-26, -44, 26)); G = 16.21
    man('enkei', (-25.0, -44.0, G), (.96, .28), {'Chest': (-3, 0, 0), 'Head': (4, 0, 0)}); lamp((-17, -45.5, G+3.4), (.80, .90, 1), 30000, .4, 'SPOT', (-25, -44, G+.7), 40); lamp((-31, -46.5, G+2.6), WARM, 260, .3); lamp((-26.4, -46.4, G+1.2), WARM, 40, .1); shoot((-27.9, -46.3, G+.62), (-24.2, -43.5, G+1.02), 56, (.05, .06, .07))
def b4():      # 岩座。見上げる大天狗と、小さな名無し
    kit('arena'); kit('path'); kit('stage2'); lay('Stage2', (0, 6, 20), ('Sugi0', 'Sugi1', 'Sugi2', 'Fern', 'FernB', 'Shime')); G = floor(-1.5, -3.6); man('tengu', (.6, 3.4, floor(.6, 2.6)-.05), (-.22, -1), None, 'roar', .5, s=2.9); hero((-2.35, -3.1, G), (.5, 1), 'guard', .5)
    lamp((-9, 14, G+14), COLD, 26000, 5, 'AREA', (0, 3, G+4)); lamp((6, -7, G+3), WARM, 900, 1); lamp((-5, -6, G+2), COLD, 500, 1.5); shoot((-3.3, -7.4, G+.42), (.35, 2.4, G+3.7), 77, (.22, .25, .27), ex=.2)
def c3():      # 井戸の底。光の中の小夜と、背後の暗がりに牛鬼
    kit('arena'); kit('path'); kit('stage3'); lay('Stage3', (0, 110, 40)); G = -2.6; man('ushioni', (-.6, 112.2, G), (.15, -1), None, 'roar', .45, s=1.7); man('sayo', (1.25, 103.6, G), (-.35, -1), {'Hips': (6, 0, 0), 'Spine': (10, 0, 0), 'Neck': (8, 0, 0), 'Head': (12, 6, 10)})
    lamp((.6, 103.0, 12), (.80, .92, 1), 90000, .3, 'SPOT', (1.25, 103.7, G), 17); lamp((-7, 119, 9), COLD, 6500, 2, 'AREA', (0, 111, 1)); lamp((-4, 104, .2), (.55, .75, .85), 260, .8); shoot((-.9, 99.6, G+.55), (.35, 107, G+1.75), 50, (.03, .036, .042), ex=.4)
def c4():      # 手前に二つの膳。その向こうで、うつむく六郎太
    kit('arena'); kit('path'); kit('house'); lay2(); Z = .36; X = 3.3; man('rokurota', (X-.16, .98, Z), (.16, -1), {'Hips': (10, 0, 0), 'Spine': (18, 0, 0), 'Chest': (16, 0, 0), 'Neck': (12, 0, 0), 'Head': (15, 0, 4)}); bowls((X-.42, -.10, Z), .10, True, 1.25); bowls((X+.34, .02, Z), -.14, False, 1.25)
    lamp((X-1.0, .5, Z+.9), WARM, 90, .10); lamp((X+1.2, -1.2, 2.5), COLD, 60, .6); shoot((X+.10, -1.75, Z+1.10), (X-.05, .50, Z+.72), 64, (.02, .024, .03), ex=.6)
def silk():
    kit('arena'); kit('path'); kit('stage4')
def paper(t, at, yaw, w, h, tone=1., tilt=0):      # 筆で名を書いた紙
    from PIL import Image, ImageDraw, ImageFont; f = f'{W_}/_kami_{t}.png'; r = np.random.default_rng(len(t)+ord(t[-1])); H_, L_ = 900, int(900*w/h); g = cv2.GaussianBlur(r.normal(0, 1, (H_, L_)).astype(np.float32), (0, 0), 1.2)*9+cv2.GaussianBlur(r.normal(0, 1, (H_, L_)).astype(np.float32), (0, 0), 60)*160
    im = Image.fromarray(np.uint8(np.clip(np.stack([208*tone+g, 194*tone+g, 164*tone+g], 2), 0, 255))); d = ImageDraw.Draw(im); ft = ImageFont.truetype(os.environ['BRUSH'], int(H_*.30))
    for i, c in enumerate(t): d.text((L_/2, H_*(.27+.36*i)), c, font=ft, fill=(16, 13, 12), anchor='mm')
    im.save(f); prim('cube', mat('kami'+t, f), at, (w/2, h/2, .0012), (math.radians(tilt), 0, yaw)); o = bpy.context.view_layer.objects.active; u = o.data.uv_layers.active.data
    for p in o.data.polygons:
        for l in p.loop_indices: v = o.data.vertices[o.data.loops[l].vertex_index].co; u[l].uv = (v.x*.5+.5, v.y*.5+.5)
def d1():      # 谷。蜘蛛の巣の橋の手前に立つ、小さな名無し。向こう岸に、灯りの漏れる家
    silk(); lay('Stage4', (0, -98, 46), ('LandKura', 'LandLoom', 'LandAttic')); [place(k, 0, 0, 0) for k in ('Web4A', 'Web4B', 'Web4R', 'Web4L', 'Web4H')]; hero((-.25, -122.0, floor(-.25, -122.0, 4)), (-.02, 1), 'idle', 1.)
    lamp((-14, -60, 26), COLD, 60000, 9, 'AREA', (0, -100, 0)); lamp((9, -118, 7), COLD, 2600, 2, 'AREA', (0, -119, 1)); lamp((0, -68, 2.0), WARM, 1500, .4); shoot((-1.0, -126.4, 3.5), (.25, -100, .1), 50, (.05, .062, .072), ex=.45)
def d2():      # 機の間。床に長く伸びた反物の、柄の途切れた端に立つ
    silk(); lay('Stage4', (0, 82, 12), ('LandAttic',)); hero((1.0, 82.9, floor(1.0, 82.9, .4)), (-.12, 1), 'idle', 1.)
    lamp((1.2, 83.4, .5), WARM, 260, .15); lamp((5.2, 82.6, 2.2), WARM, 160, .15); lamp((-5, 80, 3.4), COLD, 420, .8, 'AREA', (0, 85.6, 2.4)); shoot((2.5, 80.5, .55), (-.55, 85.7, 2.05), 66, (.03, .034, .04), ex=.7)
def d3():      # 夜更けの机。重ねた二枚の紙を、見下ろすお絹
    silk(); lay('Stage4', (3, 82, 9), ('LandAttic', 'Nega', 'Hashigo')); X, Y = 2.9, 83.15; Z = floor(X-.35, Y, 1.5); print('机', Z); man('okinu', (X+.02, Y+.62, Z-.80), (-.05, -1), {'Hips': (4, 0, 0), 'Spine': (8, 0, 0), 'Chest': (8, 0, 0), 'Neck': (12, 0, 0), 'Head': (8, 0, 6)})
    paper('お糸', (X-.10, Y-.10, Z+.004), .16, .22, .33, .74); paper('お絹', (X+.05, Y-.15, Z+.010), -.12, .22, .33, .95)
    lamp((X-.60, Y+.02, Z+.42), WARM, 26, .07); lamp((X+1.6, Y+1.6, Z+1.5), COLD, 60, .5); shoot((X+.30, Y-1.02, Z+.62), (X+.0, Y+.20, Z+.24), 58, (.018, .022, .03), ex=.6)
def sode(at, yaw):      # 床に広がった、鶴の柄の袖。端は、抱える手の下で持ち上がる
    a, b = 60, 44; u, v = np.meshgrid(np.linspace(0, 1, a), np.linspace(0, 1, b)); X = (u-.5)*2.3+np.sin(v*7)*.03; Y = (v-.35)*1.5+np.sin(u*6)*.05; r_ = np.random.default_rng(3); Z = .035+.05*np.abs(np.sin(u*13+v*4))*(.4+v)+.75*np.clip((v-.55)/.45, 0, 1)**1.6*np.exp(-((u-.5)/.30)**2)
    c, q = math.cos(yaw), math.sin(yaw); V = np.stack([at[0]+X*c-Y*q, at[1]+X*q+Y*c, at[2]+Z], -1).reshape(-1, 3); F = [(j*a+i, j*a+i+1, (j+1)*a+i+1, (j+1)*a+i) for j in range(b-1) for i in range(a-1)]; o = KIT['CraneClothTan']; uv = A([l.uv[:] for l in o.uv_layers.active.data]); print('柄', uv.min(0), uv.max(0)); lo, hi = uv.min(0), uv.max(0)
    me = bpy.data.meshes.new('sode'); me.from_pydata(V.tolist(), [], F); L = me.uv_layers.new(); W2 = np.stack([lo[0]+(hi[0]-lo[0])*u, lo[1]+(hi[1]-lo[1])*v], -1).reshape(-1, 2)
    for p in me.polygons:
        for l in p.loop_indices: L.data[l].uv = W2[me.loops[l].vertex_index]
    me.materials.append(o.materials[0]); me.shade_smooth(); link(bpy.data.objects.new('sode', me))
def d4():      # 屋根裏。膝をつき、鶴の袖を抱えこむ絡新婦。刀を納めたまま、見つめる名無し
    silk(); lay('Stage4', (0, 154, 22), ('LandKura', 'LandLoom')); G = floor(-2, 152, 2.2); man('jorogumo', (.2, 153.4, G), (-.30, -1), None, 'kneel', .6); sode((-.35, 151.75, G), -.35); hero((-2.75, 149.6, G), (.55, 1), 'idle', 1.)
    for o in bpy.data.objects:
        if 'ocoon' in o.name: o.visible_shadow = False      # 粗い面の影の段を消す
    lamp((5, 158, 6.5), COLD, 7000, 1.2, 'AREA', (0, 153, 1)); lamp((-2.2, 149.8, 2.8), WARM, 300, .3); shoot((-3.4, 146.6, G+1.5), (-.35, 153, G+1.25), 56, (.05, .06, .07), ex=.4)
def hana():
    kit('arena'); kit('path'); kit('stage5')
def ume(x, y, z, r=.055):      # 雪の上の、赤い椿
    m = mat('hanabira', (.42, .012, .016), rough=.55); w = mat('shibe', (.75, .48, .10))
    for i in range(7): t = i*.9; a = prim('uv_sphere', m, (x+r*.55*math.cos(t), y+r*.55*math.sin(t), z+r*.42), (r*.62, r*.62, r*.42), (.5*math.sin(t), -.5*math.cos(t), 0), segments=16, ring_count=8)
    prim('cylinder', w, (x, y, z+r*.75), (r*.2, r*.2, r*.35), vertices=12, radius=1, depth=2)
def e1():      # 霧のない街。提灯の並ぶ通りを、見上げる名無し
    hana(); lay('Stage5', (0, -158, 44), ('Zashiki', 'HallS', 'HallT', 'HallF')); hero((-1.1, -171.4, floor(-1.1, -171.4, 1)), (.10, 1), 'idle', 1.)
    lamp((0, -166, 5.6), WARM, 900, 2.0); lamp((-3.6, -172.5, 2.6), (1, .30, .16), 240, .4); lamp((3.6, -169, 2.8), (1, .34, .18), 260, .4); lamp((0, -135, 6), WARM, 2600, 3); lamp((8, -190, 22), COLD, 5000, 7, 'AREA', (0, -168, 0)); shoot((-2.7, -175.6, .75), (.9, -150, 4.1), 66, (.012, .016, .03), ex=.5)
def e2():      # 座敷。影のない席へ茶を出し、頭を垂れて待つ
    hana(); lay('Stage5', (0, -14, 9), ('HallS', 'HallT', 'HallF')); hero((-1.22, -15.0, 0), (.5, 1), 'idle', 1.)
    lamp((-2.9, -12.4, 1.3), WARM, 90, .15); lamp((1.4, -11.0, 1.5), WARM, 60, .5); lamp((3.0, -17.6, 2.6), COLD, 60, .6); shoot((-.6, -18.1, 1.0), (.55, -12.0, 1.06), 62, (.02, .018, .02), ex=.6)
def e3():      # 大門の前。迎えを待つ志乃。背の三味線と、足元へ伸びる影
    hana(); lay('Stage5', (0, -186, 40), ('Zashiki', 'HallS', 'HallT', 'HallF')); man('shino', (.55, -192.6, floor(.55, -192.6, 1)), (-.42, -1), {'Neck': (6, 0, 0), 'Head': (8, 0, 14)})
    lamp((.6, -189.0, 3.6), (1, .42, .22), 700, .5); lamp((-3.4, -194.5, 2.0), WARM, 190, .4); lamp((5, -203, 12), COLD, 2600, 4, 'AREA', (0, -192, 1)); shoot((-.55, -195.6, 1.12), (.85, -186, 2.0), 52, (.014, .018, .032), ex=.5)
def e4():      # 雪の庭。椿の下で弾きつづける骨女と、刀を納めたまま聞く名無し
    hana(); lay('Stage5', (0, 105, 30), ('Zashiki', 'HallS', 'HallT', 'HallF')); G = floor(0, 107, 2); man('honeonna', (1.3, 108.6, G), (-.34, -1), None, 'play', .3, s=3.9); hero((-2.3, 102.6, floor(-2.3, 102.6, 1)), (.55, 1), 'idle', 1.); r = random.Random(4)
    for i in range(26): x, y = -1.2+r.uniform(-3.4, 4.2), 101+r.uniform(-1, 6); ume(x, y, floor(x, y, 1))
    lamp((4, 121, 14), COLD, 16000, 4, 'AREA', (0, 107, 2)); lamp((-7, 98, 6), COLD, 1500, 3, 'AREA', (0, 107, 3)); lamp((5.5, 103, 3), WARM, 420, .6); shoot((-2.3, 95.6, G+.50), (.25, 108, G+3.75), 60, (.03, .042, .062), ex=.45)
def dai():      # 大きさ比べ（確かめる時だけ使う）。左から、鎌鼬・一本だたら・赤鬼・大天狗・大蝦蟇・牛鬼・土蜘蛛・絡新婦、足元に名無し
    bpy.ops.mesh.primitive_plane_add(size=300); m = bpy.data.materials.new('g'); m.use_nodes = True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.10, .10, .095, 1); m.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = 1; bpy.context.object.data.materials.append(m)
    x = -29.
    for n, k, w in (('kamaitachi', 2.1, 5), ('datara', 2.3, 6), ('tengu', 2.5, 10), ('gama', 2.3, 9), ('ushioni', 2.6, 10), ('tsuchigumo', 2.45, 10), ('jorogumo', 2.6, 10)):
        x += w/2; man(n, (x, 0, 0), (.12, -1), None, 'idle', .5, s=k); hero((x-w*.42, -3.2, 0), (.1, -1), 'idle', 1.); x += w/2
    lamp((-10, -30, 26), (.8, .9, 1.), 52000, 10, 'AREA', (0, 0, 2)); lamp((25, 22, 18), COLD, 30000, 8, 'AREA', (0, 0, 3)); shoot((0, -48, 5.5), (0, 0, 3.4), 72, (.16, .18, .20), (1920, 560))
def ura():
    kit('arena'); kit('path'); kit('village'); kit('stage6')
def gando(at, yaw, e=900, to=None):      # 龕灯。Te6 は、差し出す手ごと
    for k in ('Te6Plank', 'Te6Glow', 'Te6Tetsu6', 'Te6Shu', 'Te6Bronze', 'Te6Hada6', 'Te6Sode6'): place(k, *at, yaw)
SEAT = ((-.8, -120.08, 0, -1), (0, -120.08, 0, -1), (.8, -120.08, 0, -1), (-.8, -121.92, 0, 1), (.8, -121.92, 0, 1), (1.72, -121, -1, 0))
def tsuchi():      # 道の外の地面
    bpy.ops.mesh.primitive_plane_add(size=160, location=(0, -205, -.02)); bpy.context.object.data.materials.append(mat('tsuchi6', (.085, .078, .066)))
def mae_nuno(y0, y1):      # 灯りのすぐ前に垂れた布を外す（続いた面のかたまりごと）
    import bmesh
    for o in [o for o in bpy.data.objects if o.type == 'MESH' and 'Tare' in o.name]:
        M = o.matrix_world; b = bmesh.new(); b.from_mesh(o.data); seen, dead = set(), []
        for v in b.verts:
            if v in seen: continue
            q, g = [v], []; seen.add(v)
            while q:
                a = q.pop(); g.append(a)
                for e in a.link_edges:
                    w = e.other_vert(a)
                    if w not in seen: seen.add(w); q.append(w)
            y = sum((M @ a.co).y for a in g)/len(g)
            if y0 < y < y1: dead += g
        if dead: print('外した布', o.name, len(dead), '/', len(b.verts)); bmesh.ops.delete(b, geom=dead, context='VERTS'); o.data = o.data.copy(); b.to_mesh(o.data)
        b.free()
def f1():      # 灯りの消えた里。布の垂れた通りに立つ名無し。手前の闇から差す灯りだけ（龕灯と手、灯りに白く飛ぶ手前の垂れ布は、入れない）
    ura(); lay('Stage6', (0, -200, 34)); hero((-.55, -211.4, floor(-.55, -211.4, 1)), (.12, 1), 'idle', 1.); tsuchi(); mae_nuno(-216.5, -209.5)
    for k in ('LampGlow', 'MinkaGlow', 'MachiGlow', 'ForgeGlow', 'TeaGlow', 'Hansho6Glow'): 
        if k in KIT: KIT[k].materials.clear(); KIT[k].materials.append(mat('kie', (.10, .09, .08)))
    lamp((.55, -214.6, 1.45), WARM, 2600, .08, 'SPOT', (-.3, -204, 1.3), 62); lamp((.95, -217.3, 2.1), (1, .74, .5), 34, .3); lamp((.1, -216.0, 1.1), WARM, 8, .1); lamp((-6, -190, 13), COLD, 5200, 5, 'AREA', (0, -204, 1)); shoot((.24, -217.6, 1.70), (.16, -206, .75), 60, (.016, .021, .028), ex=.7)
def f2():      # 六人の膳。手前に、墨の椀。空いた席に座った名無しの向こうに、布を巻いた顔が並ぶ
    ura(); lay('Stage6', (0, -121, 14))
    for i, (x, y, a, b) in enumerate(SEAT): man('nunobito', (x, y, .06), (a, b), None, 'sit', .15*i)
    lamp((-3.6, -107.6, .8), WARM, 60, .15); lamp((.2, -124.8, 2.3), WARM, 130, .35); lamp((3.6, -116, 2.4), COLD, 70, .6); shoot((-.22, -122.95, 1.42), (.10, -120.5, .72), 60, (.012, .013, .016), ex=.7)
def f3():      # 底の穴。土に埋もれた帳の前に膝をつく名無しと、闇に浮かぶ骨の山
    ura(); lay('Stage6', (0, 108, 40)); G = floor(1.1, 97.3, 3); hero((1.15, 97.0, G), (.35, 1), 'fallen', 1.); man('gashadokuro', (-1.2, 112.5, floor(-1.2, 108, 6)-.1), (.14, -1), None, 'idle', .3, s=3.4)
    lamp((2.6, 96.4, G+1.5), WARM, 160, .15); lamp((-1, 124, 13), COLD, 9000, 4, 'AREA', (-1, 111, 5)); lamp((-9, 104, 3), (.45, .72, .85), 700, 1); shoot((3.0, 93.4, G+1.25), (-.35, 106, G+3.3), 62, (.016, .02, .026), ex=.5)
def f4():      # 朝の里。帳面を閉じる綴と、黒く染まった手の名無し
    ura(); lay('Stage6', (0, -205, 60), ('Tare6', 'Ie6')); tsuchi(); man('tsuzuri', (-1.75, -206.3, floor(-1.75, -206.3, 1)), (.55, -1), {'Neck': (8, 0, 0), 'Head': (10, 0, 8)}); hero((.12, -207.7, floor(.12, -207.7, 1)), (-1, .75), 'idle', 1.)
    lamp((14, -226, 12), (1, .80, .60), 26000, 3, 'AREA', (0, -207, 1)); lamp((-8, -196, 9), (.75, .85, 1), 3800, 5, 'AREA', (0, -207, 1)); shoot((-.75, -211.0, 1.45), (-.70, -206, 1.42), 52, (.20, .20, .21), ex=.35)
SCENE = dict(dai=dai, op3=op3, a4=a4, b2=b2, b4=b4, c3=c3, c4=c4, d1=d1, d2=d2, d3=d3, d4=d4, e1=e1, e2=e2, e3=e3, e4=e4, f1=f1, f2=f2, f3=f3, f4=f4)
