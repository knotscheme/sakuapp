f='tools/fox.py'; s=open(f).read()
def R(a,b):
    global s; assert s.count(a)==1,(s.count(a),a[:60]); s=s.replace(a,b)
R("jf = np.maximum(jf, -pit(14, 342, 355, 5)*8)","""fl_ = zl-np.minimum(dp*.42, 6.)[None, :, None]; in_ = np.maximum(np.maximum(X3-(wd-5.5)[None, :, None], (327-ys)*K*.8), fl_-zz); jf = np.maximum(jf, -in_)
    f = np.maximum(f, -(np.sqrt((X[:, None, None]/(11*K))**2+((ys-361)/9.)**2+((GY-zz/K-351.5)/3.6)**2)-1)*9)      # 喉の奥""")
R("(320.6-ys)*K","(322.4-ys)*K"); R("hw), 1.5)-1.0;","hw), 1.5)-1.6;")
R("w = lw(x)*.42;","w = ip(x, *LW)-2.4;"); R("U3(x+1.8, py+1.4, g*w*.86), U3(x+2.1, py-h*.9, g*w*.86)","U3(x+1.8, py+2.0, g*(w-.6)), U3(x+2.1, py-h*.8-.8, g*(w-.5))")
R("    D, bs = dress(s); o += [","""    tg = [(330.5, 1.2), (333, 1.5), (338, 1.2), (344, .8), (350, .6), (356, .5), (361, .3)]; V = []; w_ = (1.2, 3.0, 4.0, 4.4, 4.6, 4.6, 3.6)      # 舌
    for (x, dz), b in zip(tg, w_):
        for a in np.arange(12)*np.pi/6: c = U3(x, ip(x, *LIP)+dz, 0); V.append([b*K*np.cos(a), c[1], c[2]+(3.4*np.sin(a)-(1.6*np.exp(-(np.cos(a)/.25)**2) if np.sin(a) > 0 else 0))*min(1, b/3)])
    T_ = []
    for i in range(len(tg)-1):
        for a in range(12): p0, p1, p2, p3 = i*12+a, i*12+(a+1) % 12, (i+1)*12+(a+1) % 12, (i+1)*12+a; T_ += [(p0, p1, p2), (p0, p2, p3)]
    T_ += [(0, a+1, a) for a in range(1, 11)]; V, T_ = A(V), A(T_); n_ = np.cross(V[T_[:, 1]]-V[T_[:, 0]], V[T_[:, 2]]-V[T_[:, 0]]); T_ = T_ if ((V[T_].mean(1)-A([0, 0, V[:, 2].mean()]))*n_)[:, 2].sum() > 0 else T_[:, ::-1]; o.append(('Tongue', (V, T_), None))
    D, bs = dress(s); o += [""")
R("\nCHIN = ","\nLW = ((318, 1.5), (322, 3.5), (330, 6.5), (340, 9.5), (350, 13), (358, 17))      # 口の幅の半分\nCHIN = ")
R("lp_ = ip(px, (318, 1.5), (322, 3.5), (330, 6.5), (340, 9.5), (350, 13), (358, 17))","lp_ = ip(px, *LW)")
R("mo = (body & (nor[:, 2] < -.35) & (py > lip-3.2) & (py < lip+8) | jaw & (nor[:, 2] > .35) & (py > lip-3) & (py < lip+7))*(px < 358)*(px > 320.5)*(np.abs(x)/K < lp_-.9)*1.; mi = np.abs(x)/K < ip(px, (322, -1), (334, 5), (345, 7), (356, 7)); col = mix(col, A([[84, 66, 118.]])*(1+.05*a)[:, None]*np.where(mi, 1, .34)[:, None], mo*.92)",
"mo = (body & (nor[:, 2] < -.2) & (py > lip-9) & (py < lip+8) | body & (px > 354) & (py > lip-5) | jaw & (nor[:, 2] > .2) & (py > lip-3) & (py < lip+7) | jaw & (py > lip+.3) & (np.abs(x)/K < lp_-2.2) & (nor[:, 2] > -.3) & (px > 325))*(px < 371)*(py < 358)*(px > 322.5)*sm(.6, 1.6, lp_-np.abs(x)/K); dp_ = sm(1.5, 5, lp_-np.abs(x)/K)*(1-.86*sm(350, 361, px)); col = mix(col, A([[84, 66, 118.]])*(1+.05*a+.10*np.sin(px*2.4)*body)[:, None]*(.30+.70*dp_)[:, None], mo)")
R("k = nm == 'Claws';","k = nm == 'Tongue'; col[k] = (A([[104, 88, 158.]])*((1+.04*a)*(1-.72*sm(346, 361, px)))[:, None])[k]; k = nm == 'Claws';")
R("if part == 'Jaw': return {'Jaw': one}","if part in ('Jaw', 'Tongue'): j = st((365-(y/K+CX))/13); return {'Jaw': j, 'Head': 1-j}      # 口角と舌の根は、頭に残る")
open(f,'w').write(s)
