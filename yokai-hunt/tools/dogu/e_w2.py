import os
exec(open(os.environ['S']+'/e70.py').read())
ed('tools/swords.py',
("aa = a+f*(1.6 if j in (0, n-1) else .25)*","aa = a+f*(.075 if j in (0, n-1) else .012)*"),
("(r+(f*.022 if r > (r0+r1)/2 else -f*.022))*math.sin(aa), (r+(f*.022 if r > (r0+r1)/2 else -f*.022))*math.cos(aa), z*(1-.25*k*abs(jag))+f*.003","(r+(f*.0035 if r > (r0+r1)/2 else -f*.0035))*math.sin(aa), (r+(f*.0035 if r > (r0+r1)/2 else -f*.0035))*math.cos(aa), z+f*.0012"),
("g*.9, .34+.25*g","g*.35, .30+.16*g"),
("t_ito('5d3f5c')","t_ito('74407a')"),("t_ito('6a4a6b', .62)","t_ito('7d4a80', .62)"),("t_ito('26345f')","t_ito('263c86')"),
("s.ito('ito', 14, .0054, lift=1.3, z0=-.034","s.ito('ito', 11, .0050, lift=1.3, z0=-.034"),("s.ito('ito', 14, .0055, lift=1.3, z0=-.036","s.ito('ito', 11, .0050, lift=1.3, z0=-.036"),
("np.clip((A_[..., 0]-A_[..., 2]-26)/26, 0, 1); m[:14] = m[-14:] = 0","np.clip(cv2.GaussianBlur(A_[..., 0]-A_[..., 2], (0, 0), 1.2)/15-.55, 0, 1); m[:20] = m[-20:] = 0; m = np.clip(cv2.dilate(m, np.ones((3, 3), np.uint8))*1.25, 0, 1)"),
("if k != 'eye':","if k not in ('eye', 'washi', 'ember'):"),
("k = abs(math.sin(2*t)); q = 1.0-.115*k**5;","k = abs(math.sin(2*t)); q = 1.0+.035*k-.115*k**14;"),
("    lim = lambda a: float(np.interp(abs(a), [0, 30, 60, 90, 112, 135], [150, 146, 134, 118, 92, 40]))*u*.93\n","    Oa = np.array(O); rad = lambda p: float(np.interp(math.atan2(-p[0]/.0490, p[1]/.0452) % (2*PI), 2*PI*np.arange(m_+1)/m_, np.hypot(*np.r_[Oa, Oa[:1]].T))); lim = lambda f: max(e for e in np.linspace(.001, .06, 120) if math.hypot(*f(e)) < rad(f(e))*.955)\n"),
("e_ = float(np.interp(abs(k), [0, 44, 72, 96, 120], [150, 143, 127, 112, 90]))*u*.93; bar(","e_ = lim(lambda e: (e, k*u)); bar("),
("e_ = float(np.interp(abs(k), [0, 54, 84, 108, 130], [138, 130, 114, 92, 70]))*u*.93; bar(","e_ = lim(lambda e: (k*u, e)); bar("),
("((1.004, E-.030), (1.004, E-.012), (.97","((1.0005, E-.011), (.97"))
