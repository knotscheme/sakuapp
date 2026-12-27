p='tools/fox.py'; s=open(p).read(); i=s.index("    def run(p):"); j=s.index("    T, H = 2.8, 1.36")
s=s[:i]+'''    def run(p):
        """狐の駆け足。後ろ足で蹴って一直線に伸び（p=.22 ごろ）、前足で受けて背を丸め、後ろ足が前足を追い越す（p=.72 ごろ）。頭の高さは変えない"""
        q = {}; c = np.cos(pi2*(p-.72)); m = np.cos(pi2*(p-.74)); up = .5+.5*np.cos(2*pi2*(p-.22))      # c: 1=縮む, -1=伸びる
        for k, o in dict(bL=0., bR=-.07, fL=-.42, fR=-.50).items():
            f = k[0] == 'f'; y, z, a = step(p+o, 640, .22, 104 if f else 92, (-14, 34, 52 if f else 40)); q[k] = ((-24 if k[1] == 'L' else 24)*(1 if f else .7), y+(40 if f else -70), z, a)
        q.update({'move': (0, 0, -62+30*up+10*c), 'Hips': (-24*c-4, 0, 3*sin(p)), 'Spine': (22*c+3, 0, 0), 'Chest': (24*c+4, 3*sin(p, .1), -3*sin(p)), 'Neck': (30-13*m, 0, 0), 'Head': (-28-9*m, 0, 0), 'Jaw': (5+3*c, 0, 0), 'EarL': (30+5*c, 0, 0), 'EarR': (30+5*c, 0, 0), 'Suzu': (-26+20*np.cos(pi2*(p-.85)), 6*sin(p, .3), 0), 'Tail1': (14*np.cos(pi2*(p-.84)), 0, 0), **fan(lambda i, j: pi2*(p+i*.05-j*.16), lambda i, j: 58+12*np.cos(pi2*(p-.88-j*.14)), 7.)}); return q
'''+s[j:]
a="run=(.44, run, 560/.28/.44)"; assert s.count(a)==1; s=s.replace(a,"run=(.40, run, 640/.22/.40)"); open(p,'w').write(s)
