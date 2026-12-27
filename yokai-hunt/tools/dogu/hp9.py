p='tools/fox.py'; s=open(p).read()
def R(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:70]); s=s.replace(a,b)
R("30-98*t**1.5+34*st((t-.86)/.14)))","46-150*t**1.55+78*st((t-.80)/.20)))")
# 足先：四本の指と爪
R("(560, 8.4), (574, 11), (582, 13.5), (592, 14)), lambda x, y: g*ip(y, (440, 23)","(560, 8.4), (574, 9), (592, 9)), lambda x, y: g*ip(y, (440, 23)")
R("(560, 8.4), (574, 11.5), (590, 14)), lambda x, y: g*ip(y, (420, 24)","(560, 8.4), (574, 9), (590, 9)), lambda x, y: g*ip(y, (420, 24)")
R("        f = smin(smin(f, a, 26), b, 26)\n","""        for q, X0, x0, y0 in ((0, 21.5, 0, 0), (1, 36, 153, -5)):      # 足先：丸い甲に、四本の指
            E = lambda X_, x, py, rx, ry, rz: (np.sqrt(((X[:, None, None]/K-X_)/rx)**2+((Y[None, :, None]/K+CX-x-x0)/ry)**2+((GY-Z[None, None, :]/K-py-y0)/rz)**2)-1)*min(rx, rz)*K
            w = E(g*X0, 427, 588, 12, 15, 11)
            for i, (dx, x, r) in enumerate(((-9.2, 416, 4.6), (-3.2, 411, 5), (3.2, 411, 5), (9.2, 416, 4.6))): w = smin(w, E(g*X0+dx, x, 592.5, r, 10, 7.2), 4); X_ = g*X0+dx; claw.append(sweep([U3(x+x0+o_, p_+y0, X_) for o_, p_ in ((-7, 591), (-11, 592.5), (-14, 596), (-15, 599.5))], [4.6, 4.4, 3, .6], 7))
            if q: b = smin(b, w, 9)
            else: a = smin(a, w, 9)
        f = smin(smin(f, a, 26), b, 26)
""")
R("f = solid(s, soft(poly(TRUNK) & I, 3.4)","claw = []; f = solid(s, soft(poly(TRUNK) & I, 3.4)")
R("('Straw', D['Straw'], None)]","('Straw', D['Straw'], None), ('Claws', join(claw), None)]")
R("k = (nm == 'Teeth') | (nm == 'TeethLow'); col[k]","k = nm == 'Claws'; col[k] = A([44, 46, 50.]); k = (nm == 'Teeth') | (nm == 'TeethLow'); col[k]")
# 縄は毛房ではなく、首そのものに添わせる
R("def ring(s):\n","def ring(s):\n    import copy; s = copy.copy(s); s.f = ndi.gaussian_filter(s.f, 4.)\n")
i=s.index("def ring(s):"); s=s[:i]+s[i:].replace('    import copy; s = copy.copy(s); s.f = ndi.gaussian_filter(s.f, 4.)\n    """首の周りの縄の芯。体の表面から、縄の太さの半分だけ浮かせる"""','    """首の周りの縄の芯。体の表面から、縄の太さの半分だけ浮かせる"""\n    import copy; s = copy.copy(s); s.f = ndi.gaussian_filter(s.f, 4.)',1).replace("C[i]-c0, 13)","C[i]-c0, 10)",1)
R("sm(515, 465, py)*.55; col","sm(515, 465, py)*.80; col"); R("/.8, 0, 1)*.22*q","/.8, 0, 1)*.09*q")
R("    # 毛筋：絵の荒さを隠す","""    lg = body*(1-ha)*sm(478, 510, py)*np.clip(1.15-.75*np.abs(nor[:, 0])+sm(566, 578, py), 0, 1); rc = np.stack([ip(py, (470, a_), (530, b_), (560, c_), (585, d_), (600, e_)) for a_, b_, c_, d_, e_ in ((206, 176, 140, 108, 84), (212, 182, 144, 110, 84), (216, 188, 150, 116, 90))], 1); col = col*(1-lg[:, None])+rc*lg[:, None]      # 足の前後と足先：絵の縁を引き伸ばさず、墨色へのぼかしだけを移す
    # 毛筋：絵の荒さを隠す""")
# 炎の舌
R("        if np.einsum('ij,ij->i', V[F[:, 0]]-V.mean(0)","""        VW = {'Tail1': 1-a, f'Q{i}a': a*(1-b), f'Q{i}b': a*b*(1-c), f'Q{i}c': a*b*c}
        for u0, g, L in ((.66, 1, 92), (.72, -1, 96), (.80, 1, 70), (.86, -1, 54)):      # 先へ流れる、炎の舌
            j = int(u0*m); q = P[j]+N[j]*g*w[j]*.45; T = P[min(j+3, m)]-P[j]; T /= np.linalg.norm(T); d = np.linspace(0, 1, 6)[:, None]; v_, f_ = sweep(q+T*L*d+N[j]*g*L*(.62*d-.95*d**2+.55*d**3), [w[j]*.46, w[j]*.44, w[j]*.34, w[j]*.22, w[j]*.10, .5], 6); F = np.vstack([F, f_+len(V)]); V = np.vstack([V, v_]); d = np.repeat(np.linspace(0, 1, 6), 6); U = np.vstack([U, np.c_[np.clip(u0+.02+d*(.97-u0), 0, 1), .5+.2*np.cos(np.tile(np.arange(6), 6)*np.pi/3)]]); VW = {k_: np.r_[v2, np.full(36, v2[j*(k+1)])] for k_, v2 in VW.items()}
        n0 = m*k*2; lick = F[n0:]; F = F[:n0]
        if np.einsum('ij,ij->i', V[F[:, 0]]-V.mean(0)""")
R("F = F[:, ::-1]\n        o.append((f'Tail{i}', V, F, U, {'Tail1': 1-a, f'Q{i}a': a*(1-b), f'Q{i}b': a*b*(1-c), f'Q{i}c': a*b*c}))","F = F[:, ::-1]\n        o.append((f'Tail{i}', V, np.vstack([F, lick]), U, VW))")
open(p,'w').write(s)
