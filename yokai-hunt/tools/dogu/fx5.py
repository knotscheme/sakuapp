f='tools/fox.py'; s=open(f).read()
def R(a,b):
    global s; assert s.count(a)==1,(s.count(a),a[:60]); s=s.replace(a,b)
R("UK = lambda y: (y+332)/np.where(y < -332, MZ, 1.24)+452","UB, YB = A([452, 470, 545, 604, 700.]), A([-332, -314, -249, -144, -24.]); UK = lambda y: np.where(y < -332, (y+332)/MZ+452, np.interp(y, YB, UB))")
R("(357.2+(u-452)*(MZ/K if u < 452 else .4662),","(357.2+((u-452)*MZ if u < 452 else np.interp(u, UB, YB)+332)/K,")
R("(44, 14), (170, 0))+(152-a)*.62-40","(44, -20), (110, -8), (170, 0))+(152-a)*.70-64")
R("(46., -218., 716.)","(46., -242., 716.)"); R("(-46., -218., 716.)","(-46., -242., 716.)")
open(f,'w').write(s)
