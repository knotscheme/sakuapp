import os
def ed(p,L):
    s=open(p).read()
    for a,b in L: assert s.count(a)==1,(a,s.count(a)); s=s.replace(a,b)
    open(p,'w').write(s)
ed('tools/nanashi_shape.py',[
# 根元の輪をなくす：途中から始まる毛は、下の毛の中から寝かせて出す
("[1, .4, .06, 0, 0, 0, 0, 0, 0])[:, None];","[1, .4, .06, 0, 0, 0, 0, 0, 0])[:, None]*(start < .06);"),
("rr = np.interp(t, [0, .12, .3, .8, 1], [.975, .5+.5*r1, r1, r1*.995, .985])","rr = np.interp(t, [0, .12, .3, .8, 1], [.975 if start < .06 else 1.01, .5+.5*r1, r1, r1*.995, .985])"),
("+.12*np.interp(t, [0, .05, .12, .22, .42], [0, .65, 1, .7, 0])","+.05*np.interp(t, [0, .05, .12, .22, .42], [0, .65, 1, .7, 0])"),
("        for i in range(8):\n            d = rg.uniform(-.085, .085)","        for i in (0, 1, 3, 5, 6):\n            d = rg.uniform(-.085, .085)"),
("    for i in range(16):      # 輪郭","""    # 分け目から左右へ弧を描いて、こめかみの上を通り、縄の下を後ろへ流れる毛
    def sweep(sg, s0, dr, r, end, wv):
        f0 = np.radians(48+66*s0); x0 = .035+.05*dr; f1 = np.radians(24+44*s0+16*dr); l1 = np.radians(66+5*s0); f2 = np.radians(48+96*s0+20*dr); l2 = np.radians(80-6*s0); f3 = np.radians(150+20*s0); l3 = np.radians(70-14*s0)
        g = lambda l, f: A([np.sin(l), -np.cos(l)*np.cos(f), np.cos(l)*np.sin(f)]); K = [g(x0, f0), g(.36, f0-.02), g(np.radians(44), f0*.62+f1*.38), g(l1, f1*.75+f2*.25), g(l2, f2), g((l2+l3)/2+.05, (f2+f3)/2), g(l3, f3)]
        C, _ = spline(np.stack(K), 11); C = nz(C); t = np.linspace(0, 1, 11); C = C[:]; rr = np.interp(t, [0, .10, .24, .5, .8, 1], [1.0, r+.035, r+.055, r+.02, r, .99])+wv*np.sin(t*8+s0*20)*t*(1-t)
        P = c0+C*A([sg*49., 57., 67.5])*rr[:, None]; n = max(5, int(round(11*end))); return P[:n]
    for sg in (1, -1):
        for ci in range(9):
            s0 = (ci+rg.uniform(.3, .7))/9; r = 1.045+rg.uniform(-.006, .010)
            for i in range(7):
                dr = rg.uniform(-1, 1)*.55 if i else 0.; end = rg.uniform(.55, .85) if i in (2, 4, 6) else 1.; lock(sweep(sg, min(1, max(0, s0+dr*.05)), dr, r-.018*abs(dr)+(.012 if i > 3 else 0), end, rg.uniform(-.03, .03)), (6.4, 5., 4., 3., 2., 1.3, .8)[i]*rg.uniform(.85, 1.15), .34, None, 'head', 13, .6, True, tip=.05 if end < 1 else .3, root=.12, wave=.8+.15*i)
    for i in range(18):      # うなじ：結び目の下と両脇から、襟へ落ちる毛
        for lay, w in ((0, 5.2), (1, 2.6), (2, 1.2)):
            b = np.radians(-74+148*(i+rg.uniform(.1, .9))/18); D = A([np.sin(b), np.cos(b)*.95, 0]); z0, z1 = 822-6*np.cos(b)+rg.uniform(-3, 3), 783-9*abs(np.sin(b))+rg.uniform(-6, 7); Q = np.stack([A([0, -8, z])+D*27 for z in np.linspace(z0, z1, 5)]); Q = snap(Q, 1.); Q = Q+D*(np.array([1.6, 3.4, 4.6, 5., 5.4+rg.uniform(-.5, 2.5)])+1.1*lay)[:, None]; lock(Q, w*rg.uniform(.85, 1.15), .3, A([np.cos(b), -np.sin(b), 0]), 'head', 7, .55, False, wave=1., tip=.03, root=.35)
    for i in range(12):      # 輪郭"""),
("rg.uniform(0, .4), None, rg.uniform(.45, .95)","rg.uniform(.07, .4), None, rg.uniform(.45, .95)"),
("+q_*(14+4*lay)","+q_*((13, 19, 19)[lay])"),("+q_*(13+9*lay)","+q_*((9, 14, 21)[lay])"),
# 前へ落ちる毛：内へ寄せ、先だけ外へ
("((4, 74, 25, 5), (11, 108, 28, 7), (22, 116, 25, 7), (33, 92, 20, 5))","((4, 52, 22, 4), (10, 78, 25, 6), (20, 112, 23, 7), (31, 98, 15, 6))"),
("A([sg*(X+f*1.6+6+cur)","A([sg*(X+f*1.6+6+cur+(8*rg.random() if i > 1 else 0))"),
("Z = 866+5.*np","Z = 864+4.*np"),("z = 856.5+14*(y+88)/124","z = 856+10.5*(y+88)/124"),
])
s=open('tools/nanashi_shape.py').read()
i=s.index("    for q in ([(0, "); print(s[i:i+500])
