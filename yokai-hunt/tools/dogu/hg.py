import sys,os,json,numpy as np; sys.path[:0]=['tools']; import body_base as B; from scipy.optimize import minimize
A=np.array; V,F,uv,UV,W,H=B.rig(); G=json.load(open('art/base/grips.json')); nm=B.NAMES; I={n:i for i,n in enumerate(nm)}
fb=[n for n in nm if n in('HandL',) or (n[-1]=='L' and n[:-2] in('Thumb','Index','Middle','Ring','Pinky'))]; m=(W[:,[I[n] for n in fb]].sum(1)>.6); vs=V[m]; ws=W[m]; sk=B.Skin(vs,ws,H,G)
J=B.J; F0=B.nz(A(H.J['Middle'][0])-A(J['HandL'],float)); N0=A([-1.,0,0]); N0=B.nz(N0-F0*(N0@F0)); T0=np.cross(F0,N0); fr=np.stack([F0,N0,T0],1)
def loc(g):
    D={n:np.eye(3) for n in nm}; P={n:A(sk.rest(n),float) for n in nm}; sk.fingers(D,P,'L',g); X=sk.skin(D,P); return (X-A(J['HandL'],float))@fr      # (指先へ, 手のひらへ, 横)
dom={n:ws[:,I[n]]>.5 for n in fb}
if __name__=='__main__':
    X=loc(G['flat']); print('N0の範囲',X[dom['HandL']].min(0).round(1),X[dom['HandL']].max(0).round(1))
    for n in fb: print(n,X[dom[n]].min(0).round(1),X[dom[n]].max(0).round(1),int(dom[n].sum()))
