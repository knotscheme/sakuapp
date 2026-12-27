import sys; sys.path.insert(0,'.')
from motion import *
for w in ('hero','oni'):
    R=Rig(w); cm=SK[w]['H']*100
    for n,(S,lp,v) in ALL[w]().items():
        J=np.array([[R.solve(p)[1][b] for b in R.names] for p in S])*cm; ac=np.linalg.norm(np.diff(J,2,axis=0),axis=2)
        for f in ac.max(1).argsort()[::-1][:2]:
            b=ac[f].argmax()
            if ac[f,b]>(14 if w=='hero' else 25): print(w,n,'コマ',f+1,R.names[b],'急変',round(ac[f,b]),'cm')
