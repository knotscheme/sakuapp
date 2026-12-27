import re
p='tools/swords.py'; s=open(p).read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a); s=s.replace(a,b)
r("def tube(s, P, r, cell, n=8, flat=1., bend=True, rep=1.):","def tube(s, P, r, cell, n=8, flat=1., bend=True, rep=1., v=(0, 1)):")
r("        return s.sweep(rr, cell, bend=bend)\n    def plate","        return s.sweep(rr, cell, bend=bend, v=v)\n    def plate")
r(".0042, 'hair', 8)",".0042, 'hair', 8, v=(0, .4))"); r("lambda q: .0060+.0050*q, 'hair', 12)","lambda q: .0060+.0050*q, 'hair', 12, v=(0, .3))"); r(".0040, 'hair', 7)",".0040, 'hair', 7, v=(0, .4))")
r("C('a89c8c')","C('c4bcae')"); r("C('f4efe6')[None, None], st(.15","C('fffdf9')[None, None], st(.15")
r("s.blade(.0345, .0255, .0072, hi=.10, kiss=.062)","s.blade(.0345, .0255, .0072, hi=.10, kiss=.062, N=80)"); r("N=(64, 40)","N=(54, 34)")
r(".016*u*np.sin(u*10+ph*.6)",".020*u*np.sin(u*11+ph*.6)")
open(p,'w').write(s)
