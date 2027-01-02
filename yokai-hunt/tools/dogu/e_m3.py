exec(open('/tmp/claude-0/s/610201669388/scratchpad/e_m2.py').read().split("ed('tools/musume_shape.py'")[0])
ed('tools/musume_shape.py',
("np.argmin((np.interp(284, v, w)*np.abs(s)**(2/e)-113)**2+1e5*(ang > 1.5))","np.argmin((np.interp(284, v, w)*np.abs(s)**(2/e)-82)**2+(c-(c-np.interp(284, v, f))*np.abs(k)**(2/e)-742)**2+1e5*(ang > 1.5))"),
("P[:, :34, :2] = gf(P[:, :34, :2], (1.6, .8, 0)); P[:, 33, :2] = np.where((v > 305)[:, None], P[:, 33, :2], P[:, 33, :2]); return v, P","r = np.flatnonzero(v > 305)[0]; Q1 = gf(P[:r, :, :2], (1.5, .8, 0)); Q2 = gf(P[:, :34, :2], (1.5, .8, 0)); P[r:, :34, :2] = Q2[r:]; j = r; P[:r, :, :2] = Q1; h_ = ss(np.arange(r), r-5, r)[:, None, None]; P[:r, :34, :2] = Q1[:, :34]*(1-h_)+Q2[:r]*h_; P[:, 0, 0] = 0; return v, P"),
("(284, 82, 742), (300, 84, 748), (312, 88, 756), (325, 92, 766)","(284, 82, 742), (300, 85, 752), (312, 89, 761), (325, 92, 768)"),
("def side(u, v, h): y, z = HY(u), HZ(v); w","def side0(u, v, h): y, z = HY(u), HZ(v); w"),
("    def hang(u, v, h): p = side(","""    c0 = side0(A([852.]), A([250.]), 0)[0]; cw = side0(A([852.]), A([330.]), 0)[0]; ph = np.radians(38)
    def side(u, v, h): d = (u-852)*Q; return np.stack([c0[0]+7+d*np.sin(ph)*.8+h*np.cos(ph)-(v-250)*.06, c0[1]+d*np.cos(ph)-h*np.sin(ph), HZ(v)], -1)
    def hang(u, v, h): d = (u-852)*Q; k = ss(v, 280, 330); return np.stack([(c0[0]+5)*(1-k)+(cw[0]+6)*k+d*np.sin(ph)*.7+h*np.cos(ph), c0[1]+d*np.cos(ph)-h*np.sin(ph), HZ(v)], -1)
    def hang0(u, v, h): p = side("""),
("(-8, 209, 4.), (3, 224, 3.), (14, 240, 1.5))","(-10, 206, 4.), (-3, 215, 3.), (1, 221, 2.))"),
)
ed('tools/musume_make.py',
("bgS = (SH.min(2) > 175) & (sat(SH) < 34)","bgS = (SH.min(2) > 175) & (sat(SH) < 34); _n, _lb, _st, _ = cv2.connectedComponentsWithStats(bgS.astype(np.uint8)); bgS = np.isin(_lb, 1+np.flatnonzero(_st[1:, 4] > 900)); bgS = di(bgS, 3)"),
("BA = cv2.GaussianBlur((dark(HD, 118) & box(HD, 60, 170, 300, 312)).astype(np.float32), (0, 0), .8); BA[:236] = 1","BA = ((HD[..., 2]-HD[..., 0] < 44) | (lum(HD) < 118)) & box(HD, 60, 170, 300, 312); BA[:226] = 1; BA = cv2.GaussianBlur(BA.astype(np.float32), (0, 0), .8)"),
("bang = ss(c, 27, 32)","bang = ss(c, 30.5, 33.5)"),
("np.where(v > 236, al, 1)*w","np.where(v > 226, al, 1)*w"),
("al = at(BA, lx+M.HX, v)","al = at(BA, np.where(lx > 66, -lx, lx)+M.HX, v)"),
("'Fusa': (Sx > 40) & (L > 92) & ~((C[..., 2] > C[..., 0]+34))","'Fusa': (C[..., 0] > C[..., 1]+8) & (L > 95) | (C.min(2) > 150)"),
("'Musubi': (C[..., 0] > C[..., 1]+20)","'Musubi': (C[..., 0] > C[..., 1]-1) & (L < 225)"),
("lin_ = A([92., 52, 112])*(.55+.45*ss(v, 360, 402))[:, None]","lin_ = A([112., 62, 122])*(.42+.5*np.abs(ss(v, 362, 402)-.5)*2+.0*x)[:, None]"),
("PURP = A([138., 56, 84])","PURP = A([140., 62, 92])"),
("    w = al*255; uv","    if o['bone'] in ('Head', 'Fusa'): F = np.r_[F, F[:, ::-1]+0]\n    w = al*255; uv"),
)
s=open('tools/musume_make.py').read()
s=s.replace("ix, inv = np.unique(F, return_inverse=True)\n    if o['bone']","ix, inv = np.unique(F, return_inverse=True)\n    if o['bone']")
s=s.replace("F = np.r_[F, F[:, ::-1]+0]\n","V, U, uu, vv = [np.concatenate([q, q]) for q in (V, U, u.ravel(), v.ravel())]; F = np.r_[F, F[:, ::-1]+len(V)//2]; ix, inv = np.unique(F, return_inverse=True)\n    else: uu, vv = u.ravel(), v.ravel()\n")
s=s.replace("uv = np.stack([(u.ravel()-x0+pad)*k/C.shape[1], (v.ravel()-y0+pad)*k/C.shape[0]], 1)","uv = np.stack([(uu-x0+pad)*k/C.shape[1], (vv-y0+pad)*k/C.shape[0]], 1)")
s=s.replace("if __name__ == '__main__':\n","if __name__ == '__main__':\n    if 'dbg' in sys.argv: cv2.imwrite(WORK+'/dbg.jpg', np.hstack([cv2.resize(FF[280:500, 90:290], None, fx=3, fy=3), cv2.resize(FS[280:500, 690:890], None, fx=3, fy=3)]))\n",1)
open('tools/musume_make.py','w').write(s)
