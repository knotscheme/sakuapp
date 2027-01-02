import os; S=os.environ['S']
f='tools/fox.py'; s=open(f).read()
def R(a,b,n=1):
    global s; assert s.count(a)==n,(s.count(a),a[:70]); s=s.replace(a,b)
R("LW = ((318, 1.5), (322, 3.5), (330, 6.5), (340, 9.5), (350, 13), (358, 17))","LW = ((318, 3), (322, 5.6), (330, 8.8), (340, 11.8), (350, 14.6), (358, 17.6))")
R("(390, 303), (400, 305.5), (415, 305), (430, 302.5), (445, 299), (460, 295), (480, 293)]","(390, 305), (400, 309), (415, 309.5), (430, 307), (445, 303), (460, 298), (480, 294)]")
R("for r in ROWS]), axis=0)(np.clip(vg, 115, 300))","for r in ROWS]), axis=0)(np.clip(vg, 115, 300)); w = w*(1+.30*np.clip((vg-218)/40, 0, 1)[:, None]*ip(ug, (330, 1), (415, 1), (490, 0))[None])      # 口元は、牙の並ぶ幅まで広げる")
R("(360, 12), (420, 20), (480, 40)","(360, 9), (420, 15), (480, 40)")
R("hw), 1.5)-1.6;","hw), 1.5); hl = hw; hw = np.maximum(hw-1.6, np.where(yv > 325, ip(yv, *LW)*K*.93, 0));")
R("    D, bs = dress(s); o += [('Teeth'","""    V, T_ = [], []; ce = (347.5, 350, 353, 356.5, 361, 366)      # 口角の皮：上下の唇をつなぎ、開くと丸く張る
    for g in (1, -1):
        for sd in (0, 1):
            b = len(V)
            for x in ce:
                for v in np.linspace(0, 1, 9): x_ = x+(366.5-x)*.62*np.sin(np.pi*v)**.8; V.append((g*(np.interp(x_, yv, hl)+.4-1.5*sd), (x_-CX)*K, (GY-ip(x_, *LIP))*K+1.5-3*v))
            for i in range(len(ce)-1):
                for a in range(8): p = b+i*9+a; q4 = (p, p+1, p+10, p+9) if (g > 0) ^ (sd == 1) else (p, p+9, p+10, p+1); T_ += [(q4[0], q4[1], q4[2]), (q4[0], q4[2], q4[3])]
    V, T_ = A(V), A(T_); n_ = np.cross(V[T_[0, 1]]-V[T_[0, 0]], V[T_[0, 2]]-V[T_[0, 0]]); T_ = T_ if n_[0] > 0 else T_[:, ::-1]; o.append(('Cheek', (V, T_), None))
    D, bs = dress(s); o += [('Teeth'""")
R("    k = nm == 'Tongue'; col[k]" if s.count("    k = nm == 'Tongue'; col[k]") else "k = nm == 'Tongue'; col[k]","k = nm == 'Cheek'; e_ = sm(352, 358, px)[:, None]; col[k] = (A([[46, 38, 52.]])*(1-e_)+A([[168, 178, 184.]])*e_*(1+.05*a)[:, None])[k]; k = nm == 'Tongue'; col[k]")
R("    if part in ('Jaw', 'Tongue'):","    if part == 'Cheek': j = st(np.clip(((GY-ip(y/K+CX, *LIP))*K+1.5-z)/3, 0, 1)); j = np.clip(((GY-ip(y/K+CX, *LIP))*K+1.5-z)/3, 0, 1); return {'Jaw': j, 'Head': 1-j}\n    if part in ('Jaw', 'Tongue'):")
s=s.replace("j = st(np.clip(((GY-ip(y/K+CX, *LIP))*K+1.5-z)/3, 0, 1)); ","")
open(f,'w').write(s)
