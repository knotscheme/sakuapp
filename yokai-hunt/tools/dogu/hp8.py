p='tools/fox.py'; s=open(p).read()
def R(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:70]); s=s.replace(a,b)
R("13*np.sin(2*np.pi*t*.95), 17-52*t**1.35))","30*np.sin(2*np.pi*(t*.98+.04)), 30-98*t**1.5+34*st((t-.86)/.14)))")
R("TLEN = 575.","TLEN = 610.")
R("(.56, 55), (.68, 47), (.80, 33), (.90, 19), (.97, 7), (1, 1))","(.54, 53), (.66, 41), (.76, 28), (.86, 17), (.94, 8), (1, 1))")
R("f = st((u-.60)/.16)*.62; ice = A([246, 222, 158.])+(A([255, 246, 214.])-A([246, 222, 158.]))","f = st((u-.60)/.16)*.45; ice = A([232, 196, 128.])+(A([250, 232, 186.])-A([232, 196, 128.]))")
R("q+.55*(q-cv2.GaussianBlur(q, (0, 0), 3.2))","q+.15*(q-cv2.GaussianBlur(q, (0, 0), 3.2))"); R("sm(505, 455, py)*.42","sm(515, 465, py)*.55")
R("p = lift(s, p, n, 9)","p = lift(s, p, n, 15)")
open(p,'w').write(s)
import os; q=os.environ['S']+'/look.py'; t=open(q).read(); t=t.replace("col*A([1.22,1.08,.9])*fire","col*A([1.06,1.0,.94])*fire").replace("*.55+cv2","*.34+cv2").replace("W/200)*.35","W/200)*.12"); open(q,'w').write(t)
