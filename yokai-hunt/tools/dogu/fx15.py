f='tools/fox.py'; s=open(f).read()
def R(a,b,n=1):
    global s; assert s.count(a)==n,(s.count(a),a[:70]); s=s.replace(a,b)
R("ip(ug, (330, 1), (415, 1), (490, 0))","ip(ug, (376, 0), (402, 1), (420, 1), (490, 0))")
R("*sm(364, 361, px)*(np.abs(nor[:, 2]) < .9)","*sm(364, 361, px)*((np.abs(nor[:, 2]) < .9) | jaw)")
R("ce = (347.5, 350, 353, 356.5, 361, 366)","ce = (343, 346.5, 350, 354, 359.5, 366)")
open(f,'w').write(s)
