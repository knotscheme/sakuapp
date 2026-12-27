def ed(p,L):
    s=open(p).read()
    for a,b in L: assert s.count(a)==1,(a,s.count(a)); s=s.replace(a,b)
    open(p,'w').write(s)
ed('tools/nanashi_shape.py',[
("f0 = np.radians(37+75*s0)","f0 = np.radians(37+38*s0)"),
("f1 = np.radians(25+128*s0+10*dr); l1 = np.radians(66-24*s0); f2 = np.radians(64+104*s0+12*dr); l2 = np.radians(80-32*s0); f3 = np.radians(150+32*s0)","f1 = np.radians(25+76*s0+6*dr); l1 = np.radians(66-20*s0); f2 = np.radians(64+74*s0+8*dr); l2 = np.radians(80-34*s0); f3 = np.radians(150+22*s0)"),
("for ci in range(9):\n            s0 = (ci+rg.uniform(.3, .7))/9","for ci in range(8):\n            s0 = (ci+rg.uniform(.3, .7))/8"),
("h = 1.045+rg.uniform(-.010, .012)","h = 1.032+rg.uniform(-.008, .008)"),
("40*np.abs(UU)**2.6*(1-.14*T)","37*np.abs(UU)**3.4*(1-.14*T)"),("40*np.abs(xc/39)**2.6","37*np.abs(xc/39)**3.4"),("40*min(1, abs(x)/39)**2.6","37*min(1, abs(x)/39)**3.4"),
("(44, 818), (45, 795), (50, 766)], 5.5, 6, 1.)","(43, 828), (43, 816), (45, 800)], 4.4, 5, 1.)"),
("(31, -3, 786), (33, -22, 772), on(26, 752, -4)","(31, -3, 782), (33, -22, 766), on(26, 748, -4)"),
("put('cloth', V, F, U, (340, 505), w='cloth')","V = push(V, 3., 8); P = V.reshape(P.shape); put('cloth', V, F, U, (340, 505), w='cloth')"),
])
ed('tools/nanashi_make.py',[("lk*np.clip((pos[:, 2]-757)/16, 0, 1) if","lk*0 if")])
