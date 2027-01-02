def ed(p,*rs):
    s=open(p).read()
    for a,b in rs:
        assert s.count(a)==1,(s.count(a),a[:80]); s=s.replace(a,b)
    open(p,'w').write(s)
ed('tools/musume_shape.py',
("HT = [(171.5, 6, 812, 838), (173.5, 28, 785, 868), (177, 44, 766, 888), (184, 60, 748, 906), (194, 73, 733, 920), (206, 85, 720, 931), (220, 95, 710, 940), (240, 105, 702, 949)","HT = [(171.5, 6, 832, 846), (173.5, 20, 812, 866), (177, 33, 797, 881), (184, 50, 768, 899), (194, 68, 744, 915), (206, 82, 725, 928), (220, 93, 712, 938), (240, 103, 702, 948)"),
("EDGE = [(284, 104, 756), (300, 102, 764), (340, 98, 772)","EDGE = [(284, 82, 742), (300, 84, 748), (312, 88, 756), (325, 92, 766), (340, 95, 772)"),
("+9*ss(vv, 330, 300)",""),
("    return v, P\n","    P[:, :34, :2] = gf(P[:, :34, :2], (1.6, .8, 0)); P[:, 33, :2] = np.where((v > 305)[:, None], P[:, 33, :2], P[:, 33, :2]); return v, P\n"),
("return np.stack([x+4+h, y, z], -1)","return np.stack([x+8+h, y, z], -1)"),("w*Q*.985+3+h)","w*Q+7+h)"),
("    # 顔のわきと、前髪の裏を閉じる帯","""    R = P[::2, :34:3].copy(); C_ = A([0, 8, 0]); R[..., :2] = C_[:2]+(R[..., :2]-C_[:2])*.965; k = (v[::2] > 290)      # 髪の裏側：首すじの向こうに、後ろの髪が見える
    for sg in (1, -1): V, F, U = grid(R[k]*[sg, 1, 1]); F = outward(V, F, [0, 5, 930])[:, ::-1]; put('HairIn'+('L' if sg > 0 else 'R'), V, F, U, (0, 0), 'hair', 'Hair', 'extra', av=np.stack([np.repeat(v[::2][k][:, None], 12, 1), np.repeat(np.arange(0, 34, 3)[None], k.sum(), 0)], -1).reshape(-1, 2), side=sg, inn=True)
    # 顔のわきと、前髪の裏を閉じる帯"""),
("def head_pt(a, v):","_v = np.linspace(190, 512, 323); FS_ = np.c_[_v, np.stack([g1(PC(A(FT)[:, 0], A(FT)[:, i])(np.clip(_v, 196, 508)), 3.5) for i in range(1, 5)], 1)]\n\n\ndef head_pt(a, v):"),
("w, f, b, e = tab(v, FT); w = w*Q","w, f, b, e = [np.interp(v, _v, FS_[:, i]) for i in range(1, 5)]; w = w*Q"),
)
ed('tools/musume_make.py',
("def clean(im, region, bad): ok = er(region, 3) & ~bad; return fill(im.copy(), ok.astype(np.float32))","def clean(im, region, bad, purple=True): ok = er(region, 3) & ~bad; f = fill(im.copy(), (ok & ((im[..., 0] > im[..., 2]+18) | (not purple))).astype(np.float32)); k = cv2.GaussianBlur(er(ok, 3).astype(np.float32), (0, 0), 1.)[..., None]; return im*k+f*(1-k)"),
("np.zeros(PT.shape[:2], bool))","np.zeros(PT.shape[:2], bool), False)"),
("m_ = np.ones(ob.shape[:2], np.float32); m_[20:54] = 0; m_[8:84, 92:206] = 0; OB = fill(ob, m_); OBT = np.hstack([ob[:, :0], OB])","l_ = ob[:, 3:88]; m_ = np.ones(l_.shape[:2], np.float32); m_[21:49] = 0; l_ = np.where(m_[..., None] > 0, l_, np.roll(l_, 34, 0)); l_ = cv2.GaussianBlur(l_, (0, 0), .01) if 0 else l_; OB = np.hstack([l_, l_[:, ::-1], l_])"),
("def eri(p, n, uv, nm):\n    a = uv[:, 0]","def eri(p, n, uv, nm):\n    a = uv[:, 1]"),
("e = np.minimum(u_[:, 0], 1-u_[:, 0]); c = A([232.","e = np.minimum(u_[:, 1], 1-u_[:, 1]); c = A([232."),
("    if nm[:3] in ('Tar', 'Han', 'Kno'):","    if nm[:4] in ('Tare', 'Hane', 'Knot'):"),
("BA[:262] = 1","BA[:236] = 1"),
("v*np.interp(v, [170, 604], [1, .985]))","np.where(v < 222, 222+(222-v)*.8, v)*np.interp(v, [170, 604], [1, .985]))"),
("at(HFR, np.clip(lx+M.HX, 66, 264), v)","at(HFR, np.where(lx > 62, M.HX-lx, lx)+M.HX*0+np.where(lx > 62, 0, M.HX), v)"),
("w = (1-ss(x_, 84, 92))*(c > 32); al","w = (1-ss(x_, 90, 94))*(c > 32); al"),
("a = a*(1-w)+np.where(v > 262, al, 1)*w; low = (c > 33)*ss(v, 300, 306)*(x_ >= 84)","a = a*(1-w*(c > 33.2))+np.where(v > 236, al, 1)*w*(c > 33.2); low = (c > 33)*ss(v, 300, 306)*(x_ >= 90)"),
("    if tuck: a =","    if tuck == 'in': return np.c_[np.clip(col*.5, 6, 200), a*255]\n    if tuck: a ="),
("hair(p, av_, o['side'], o.get('tuck'))","hair(p, av_, o['side'], 'in' if o.get('inn') else o.get('tuck'))"),
("o['wh'] = (190, 640) if not o.get('tuck') else (30, 300)","o['wh'] = (190, 640) if not o.get('tuck') and not o.get('inn') else (30, 300) if o.get('tuck') else (80, 260)"),
("nm, p, n, SKIN)","nm, p, n, HSK)"),
("def skin(p, n, nm):","HSK = q_(SH, 82, 396, 96, 410)*1.06; print('肌', SKIN.round(), HSK.round())\n\n\ndef skin(p, n, nm):"),
)
