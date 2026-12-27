p='tools/nanashi_shape.py'; s=open(p).read()
def r(a,b,c=1):
    global s
    assert s.count(a)==c,(a,s.count(a)); s=s.replace(a,b)
r("TIE = A([0, 47., 798.])","TIE = A([0, 51., 797.]); TD = nz(A([0, .80, -.60])); TU = A([0, .60, .80])      # 結び目の場所と、髪が抜けていく向き")
r("Q[-1] = Q[-1]*.4+(TIE+A([np.sign(b)*4*rg.random(), 0, 0]))*.6; return Q","return gather(Q, A([np.sign(b)*np.sin(min(abs(b), 3.0)), 0, -.55-.45*(abs(b) > 2)]))")
r("    def back(b, q, r0, r1, sway=0.):","""    def gather(Q, o):
        \"\"\"毛の終わりを、結び紐の輪の中へなめらかに通す。o: 輪の中での位置の向き\"\"\"
        o = nz(o)*rg.uniform(4.5, 7.6); e = TIE+A([o[0], 0, 0])+TU*o[2]; n = len(Q); Q = Q.copy(); Q[-1] = e+TD*2; Q[-2] = Q[-2]*.35+(e-TD*9+TU*1.5)*.65; Q[-3] = Q[-3]*.8+(e-TD*20+TU*8)*.2; return Q
    def back(b, q, r0, r1, sway=0.):""")
r("0, 0, 0, 0, 0])[:, None]; return P\n","0, 0, 0, 0, 0])[:, None]; return P if end < 1 else gather(P, A([np.sin(lm), 0, .25+.75*np.cos(lm)]))\n")
i=s.index("    for dz in (-3.4, 0, 3.4)"); j=s.index("    for lay, nb, w0, w1 in ((0, 9, 7.5",i)
s=s[:i]+"""    for dz in (-3.2, 0, 3.2): t = np.linspace(0, 2*np.pi, 17); V, F, U, L = tube(TIE+TD*(dz+.7*np.sin(t+dz))[:, None]+A([1, 0, 0])*(9.4*np.cos(t))[:, None]+TU*(9.*np.sin(t))[:, None], 1.9, 6, cap=False); put('yui', V, F, U, (24, 160), mat='cord', tex='extra', w='head', share='cord', rep=L/60)
"""+s[j:]
i=s.index("lock([TIE+A([x*3, 3+y*3, 4])"); j=s.index("rg.uniform(w0, w1), .42, nz(A([-y, x, 0.])), 'hair'",i)
s=s[:i]+"""o = A([x, 0, 0])+TU*y; q_ = A([x, y*.8, 0]); lock([TIE-TD*7+o*4.5, TIE+o*6.2, TIE+TD*11+o*8.6, TIE+A([0, 21, -26])+(o+q_)*6.6, TIE+A([0, 26, -L*.62])+q_*(14+4*lay), TIE+q_*(13+9*lay)+[rg.uniform(-7, 7), 27+rg.uniform(-5, 12), -L]], """+s[j:]
r("'hair', 9, .42, wave=2.6)","'hair', 12, .42, wave=2.4)")
open(p,'w').write(s)
