import os
exec(open(os.environ['S']+'/e70.py').read())
ed('tools/swords.py',
("a, b = noise(256, 256, 9, 9, 4), noise(256, 256, 22, 22, 3); cr = np.clip(1-np.abs(np.sin(a*17))*2.3, 0, 1); hot = np.clip(cr*(.75+.6*b)+np.clip((b-.66)*3, 0, 1)*.6, 0, 1)",
 "a, b = noise(256, 256, 5, 4, 4), noise(256, 256, 22, 22, 3); cr = np.clip(1-np.abs(np.sin(a*13))*2.0, 0, 1); up = st(.18, .98, x/256); hot = np.clip(cr*(.25+1.1*up)+st(.62, 1.02, up+.30*(b-.5))*1.05, 0, 1)"),
("C('c22a0a')[None, None]*np.ones((256, 256, 1), np.float32), C('ffb347')","C('dd3208')[None, None]*np.ones((256, 256, 1), np.float32), C('ffc65a')"),
("-.0098, -.0002, 'ember', 16, 1.5, 4, (1, 0))","-.0098, -.0002, 'ember', 16, 1.5, 4, (1, 0), v=(1, 0))"),
("ends=(0, 0), e=.0010, prof=None)","ends=(0, 0), e=.0010, prof=None, v=(0, 1))"),
("        rr.append(o)\n    return s.sweep(rr, cell, bend=False)\ndef t_same","        rr.append(o)\n    return s.sweep(rr, cell, bend=False, v=v)\ndef t_same"),
("[[(p[0]+n[0]*h, p[1]+b, p[2]+n[1]*h) for b, h in ((-ww, 0), (0, .0011), (ww, 0), (0, -.0011))]","[[(p[0]+n[0]*(h*.5+b*.86), p[1]+b*.5-h*.86, p[2]+n[1]*(h*.5+b*.86)) for b, h in ((-ww, 0), (0, .0011), (ww, 0), (0, -.0011))]"),
)
s=open('tools/swords.py').read(); i=s.index("    A_ = unroll('wadachi_sword'"); j=s.index("    l = t_lac(256, 1024, '141416'"); s=s[:i]+'''    m = np.zeros((1024, 4096), np.float32)
    for P, w0 in (([(330, 134), (400, 131), (450, 126), (492, 99), (540, 80), (590, 92), (640, 138), (686, 164), (716, 146), (708, 104), (722, 66), (760, 77), (805, 108), (850, 126), (925, 114), (985, 118)], 5.0), ([(452, 125), (484, 112), (504, 122), (498, 140), (478, 143)], 3.0), ([(640, 138), (700, 172), (738, 150), (728, 104), (722, 68)], 3.4), ([(800, 104), (842, 108), (890, 92)], 2.4)):
        P = np.array(P, float); t = np.arange(len(P)); u = np.linspace(0, len(P)-1, 500); from scipy.interpolate import CubicSpline; q = CubicSpline(t, P)(u); n_ = len(q)
        for k in range(n_-1): cv2.line(m, tuple(int(v*64) for v in q[k]), tuple(int(v*64) for v in q[k+1]), 1., max(1, int(w0*2.0*math.sin(PI*min(1, (k+8)/(n_+10)))**.6)), cv2.LINE_AA, 4)
    m = cv2.resize(m, (1024, 256), interpolation=cv2.INTER_AREA)
'''+s[j:]; open('tools/swords.py','w').write(s)
