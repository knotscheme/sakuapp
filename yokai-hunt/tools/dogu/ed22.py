import os; exec(open(os.environ['S']+'/e70.py').read())
ed('tools/motion.py',("""    C['jump'] = leap(B, i0), False, 0
""","""    C['jump'] = leap(B, i0), False, 0
    C['climb'] = climb(B, i0), True, 0; C['mantle'] = mantle(B, i0), False, 0; C['cling'] = hold(B, cling(B, i0), 2.0, 2.2, 2.), True, 0
"""),
("""def hero():
""","""WALL, REACH_ = 172., 620.      # 登る面までの間（px）と、一巡りで登る高さ（px。Climb.luau の STEP と同じ）


def reach(B, q, k, p, hint=(.55, .45, -.75)):
    \"\"\"手首を p へ届かせる\"\"\"
    sg = 1 if k == 'L' else -1; r = B.R; s = B.chest(q)+q['Rc'] @ (r.j['UpperArm'+k]-r.j['Chest']-B.sho); L = r.len['UpperArm'+k]; d = p-s; m = sum(L)*.985; n = np.linalg.norm(d)
    if n > m: p = s+d/n*m
    E, W = ik(s, p, *L, A([sg*hint[0], hint[1], hint[2]])); q['u'+k], q['a'+k] = nz(E-s), nz(W-E)


def climb(B, i0, sec=1.0):
    \"\"\"面に取り付いて登る。対角の手足を組にして、交互に掛け替える。毛でも、はしごでも、岩でも使う\"\"\"
    n = int(sec*FPS); S = []; x0 = i0['hip'][0]
    for i in range(n):
        u = i/n; q = {k: (v.copy() if hasattr(v, 'copy') else v) for k, v in i0.items()}; w = 2*np.pi*u
        def lane(o, lo):      # 掛けている間は、体が登る分だけ下がる。離したら、面から浮かせて素早く上へ
            p = (u+o) % 1; st = .60
            if p < st: return lo+REACH_*(st-p), 0.
            v = (p-st)/(1-st); e = v*v*(3-2*v); return lo+REACH_*st*e, np.sin(np.pi*v)
        q['hip'] = A([x0+13*np.sin(w), -8, 452+9*np.cos(2*w)]); r = 7*np.sin(w); q['Rh'] = eul((5, r*.7, -r)); q['Rs'] = eul((5, 0, 0)); q['Rc'] = eul((3, -r*1.1, r*1.3)); q['Rn'] = eul((-9, 0, r*.5)); q['Rk'] = eul((-21, 0, -r*.5))
        for k, sg, o in (('L', 1, .5), ('R', -1, 0.)):
            z, a = lane(o, 548); reach(B, q, k, A([sg*(104-8*a), -WALL+28+62*a, z]), (.75, .35, -.7))
            z, a = lane(o+.5, 34); q['f'+k] = A([sg*(62+8*a), -WALL+92+70*a, z]); q['F'+k] = eul((-16+30*a, 0, sg*14)); q['k'+k] = A([sg*.75, -1, .35])
        q.update(curl2=62.); S.append(q)
    return sheathed(B, S, 0.)


def cling(B, i0):
    \"\"\"振り落とされまいと、低く伏せて毛をつかむ\"\"\"
    q = {k: (v.copy() if hasattr(v, 'copy') else v) for k, v in i0.items()}; q['hip'] = A([i0['hip'][0], 60, 232]); q['Rh'] = eul((38, 0, 0)); q['Rs'] = eul((50, 0, 0)); q['Rc'] = eul((54, 0, 0)); q['Rn'] = eul((26, 0, 0)); q['Rk'] = eul((4, 0, 0))
    q['fL'] = A([70, -58, 52]); q['fR'] = A([-66, 150, 66]); q['FL'] = eul((0, 0, 14)); q['FR'] = eul((38, 0, -8)); q['kL'], q['kR'] = A([.6, -1, .3]), A([-.7, -1, -.1])
    q = sheathed(B, [q], 0.)[0]; q['curl2'] = 74.
    for k, sg in (('L', 1), ('R', -1)): reach(B, q, k, A([sg*112, -206, 44]), (.9, .5, .3))
    return q


def mantle(B, i0, sec=.8):
    \"\"\"縁へ這い上がる。根元の移り（Climb.luau）：0〜.45 で縁の高さへ、.25〜.70 で前へ。手は縁に残る\"\"\"
    ts = np.arange(int(sec*FPS)+1)/FPS; T = lambda *k: track(list(k), ts); c0 = climb(B, i0)[0]; S = []; h = i0['hip']
    hip = T((0, c0['hip']), (.22, (0, -26, 420)), (.40, (0, -44, 330)), (.56, (0, -20, 372)), (.8, h)); ln = T((0, 5), (.22, 26), (.42, 48), (.58, 26), (.8, 0)); hz = T((0, 860), (.22, 610), (.42, 210), (.52, 190), (.8, 300)); hy = T((0, -WALL+28), (.22, -WALL), (.42, -150), (.55, -110), (.8, -60)); g = T((0, 1), (.46, 1), (.66, 0), (.8, 0))
    fL = T((0, c0['fL']), (.2, (74, -20, 150)), (.38, (70, -84, 96)), (.48, (62, -70, i0['fL'][2])), (.8, i0['fL'])); fR = T((0, c0['fR']), (.25, (-66, 40, 60)), (.46, (-60, 96, 110)), (.64, (-50, 20, 84)), (.76, i0['fR']), (.8, i0['fR'])); pi = T((0, -16), (.3, 10), (.5, 0), (.8, 0)); pr = T((0, -16), (.3, 34), (.55, 30), (.76, 0), (.8, 0))
    for i in range(len(ts)):
        q = {k: (v.copy() if hasattr(v, 'copy') else v) for k, v in i0.items()}; l = ln[i, 0]; q['hip'] = hip[i]; q['fL'], q['fR'] = fL[i], fR[i]; q['FL'] = eul((pi[i, 0], 0, 0)) @ q['FL']; q['FR'] = eul((pr[i, 0], 0, 0)) @ q['FR']; q['kL'], q['kR'] = A([.45, -1, .3]), A([-.4, -1, .2])
        q['Rh'] = eul((l*.7, 0, 0)); q['Rs'] = eul((l, 0, 0)); q['Rc'] = eul((l*1.1, 0, 0)); q['Rn'] = eul((l*.5, 0, 0)); q['Rk'] = eul((l*.1-6, 0, 0)); w = g[i, 0]
        for k, sg in (('L', 1), ('R', -1)):
            a, b = nz(q['u'+k]), nz(q['a'+k]); reach(B, q, k, A([sg*106, hy[i, 0], hz[i, 0]]), (.85, .5, -.2)); q['u'+k] = nz(q['u'+k]*w+a*(1-w)); q['a'+k] = nz(q['a'+k]*w+b*(1-w))
        S.append(q)
    sheathed(B, S, 0.)
    for q, w in zip(S, g[:, 0]): q['curl2'] = 34+30*w; q['lw'] = float(np.clip(1-w*1.4, 0, 1))
    return S


def hero():
"""))
