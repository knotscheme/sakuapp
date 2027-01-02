p='tools/ch6_shape.py'; t=open(p).read()
def r(a,b,c=1):
    global t
    assert t.count(a)==c,(t.count(a),a[:70]); t=t.replace(a,b)
r("E((-2, -28, 532), (92, 26, 104), 30, mir=False)","E((-2, -4, 532), (142, 15, 146), 26, mir=False); E((-2, -26, 532), (94, 27, 106), 34, mir=False)")
r("tuple(b+[0, -66, 0]), tuple(b*.62+a*.38+[0, -34, 0]), tuple(b*.25+a*.75+[0, -13, 0]), tuple(a+[0, -2, 0])], (9, 6, 3.8, 1.2), 15)","tuple(F_*.35+b*.65+[0, -58, 0]), tuple(b*.8+a*.2+[0, -34, 0]), tuple(b*.4+a*.6+[0, -17, 0]), tuple(a+[0, -1, 0])], (9, 6.5, 4, 1.2), 17)")
r("(np.abs(s.f) < 9)*((Z < 610) | (Y > -10))","(np.abs(s.f) < 9)*np.clip(np.maximum((600-Z)/40, (Y-(-30))/50), 0, 1)")
r("    out.append(('Body', s, .27))\n    s = Field((-74, -300, 560)","    body = s; out.append(('Body', s, .27))\n    s = Field((-74, -300, 560)")
r("    rp = lambda P, r=5.5: o.append(tube(P, (r,)*3, (r,)*3, (0, .3, 1), 5, 6*len(P)))","""    def stick(P, off=2.5):      # 縄を、胴の表に沿わせる
        P = A(P, float); u = np.linspace(0, 1, len(P)); q = pchip(u, P)(np.linspace(0, 1, 6*len(P))); R = []
        for p_ in q: e = un(A([p_[0]*.75, p_[1]-30, 0])); w = p_*[0, 0, 1]+[p_[0]*.15, 20, 0]; L_ = [tuple((w+e*k-body.lo)/body.h) for k in np.arange(0, 330, 2.)]; f = ndi.map_coordinates(body.f, A(L_).T, order=1, mode='nearest'); i = np.flatnonzero(f < 0); R.append(w+e*(2.*(i[-1] if len(i) else 40)+off))
        return ndi.gaussian_filter1d(A(R), 1., axis=0, mode='nearest')
    def rp(P, r=5.5, on=True): P = stick(P) if on else P; o.append(tube(P, (r,)*3, (r,)*3, (0, .3, 1), 5, len(P) if on else 6*len(P)))""")
for a in ("(120, -30, 830)], 4.5)","(-240, 22, 782)], 3.6)","(238, 112, 762)], 3.6)","(x, y, z+40)], 2.2)","(x, y, z-84)], 3)"): r(a,a[:-1]+", False)")
r("(6, 7, 7, 7), 14); s.path([p(28","(4, 4.5, 5, 6), 16); s.path([p(28"); r("p(14, -326, 676), p(40, -320, 684), p(70, -292, 676)","p(14, -318, 674), p(40, -312, 680), p(70, -288, 674)")
open(p,'w').write(t)
