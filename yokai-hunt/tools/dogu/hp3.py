import re
p='tools/fox.py'; s=open(p).read()
def R(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:70]); s=s.replace(a,b)
R("np.interp((706-Z)/1.03+215, (45, 178), (45, 178))","(706-Z)/1.03+215"); R("O = ndi.distance_transform_edt(~m)/2\n    a, v","O = ndi.distance_transform_edt(~m)/2; lowz = np.maximum(705-Z, 0)[None, None]\n    a, v"); R("-99)*.8); return f.astype","-99)*.8); f = np.maximum(f, lowz); return f.astype")
s,n=re.subn(r"        for i, a in enumerate\(\(3, 9.*\n","",s); assert n==1
R("(g*d[0], d[1], d[2]), L, w, 7, .16)","(g*d[0], d[1], d[2]), L*.8, w, 7, .16)")
R("    ch = sm(300, 318, v)","    fr_ = sm(.25, .6, -nor[:, 1])*body*(1-ear); ck = np.maximum(fr_*sm(244, 254, v)*sm(292, 280, v)*sm(24, 32, np.abs(x)/1.02), fr_*sm(276, 286, v)*sm(345, 318, v)*(px > 345)*sm(400, 385, px)); col = col*(1-ck[:, None])+A([[196, 203, 206.]])*(.86+.14*sm(300, 340, v))[:, None]*ck[:, None]      # 口角の横と喉元は、絵の線が伸びるので毛の色だけにする\n    ch = sm(300, 318, v)")
open(p,'w').write(s)
