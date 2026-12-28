import os,sys; S=os.environ['S']; sys.argv=['x','x.jpg']; exec(open(S+'/grm.py').read().replace("exec(s)","exec(s.split(\"if __name__=='__main__'\")[0])"))
import cv2,numpy as np
HO,AT=[cv2.imread(f'art/rbx/ui/{n}.png',-1).astype(np.float32) for n in('fx_honoo','fx_ato')]; MU=905/1.70; W2,H2,sc,el=1000,800,.72,14
def one(clip,i,az,kind):
    im=show(clip,i,az,None,sc,el,W2,H2).astype(np.float32); _,w,s,D,P=pose(clip,i); o=P['Hips']+np.array([0,0,-20]); a,e=np.radians(az),np.radians(el); im*=.55
    def pj(p): p=np.array(p,float)-[o[0],o[1],0]; q=p@[np.cos(a),np.sin(a),0]; d=p@[-np.sin(a),np.cos(a),0]; z=p[2]-o[2]; return W2/2+q*sc,H2/2-(z*np.cos(e)+d*np.sin(e))*sc
    def add(t,x,y,z): 
        z=int(z); t=cv2.resize(t,(z,z)); m=np.float32([[1,0,x-z/2],[0,1,y-z/2]]); t=cv2.warpAffine(t,m,(W2,H2)); al=t[...,3:]/255*.95; im[:]=im*(1-al*.75)+t[...,:3]*al*1.15
    c=P['Hips']*[1,1,0]; r=np.random.default_rng(3)
    if kind=='ring':
        for rr,wd in((1.30,5),(.88,3)):
            pts=np.array([pj(c+rr*MU*np.array([np.cos(t),np.sin(t),0])+[0,0,25]) for t in np.linspace(0,6.283,60)]); l=np.zeros((H2,W2),np.uint8); cv2.polylines(l,[pts.astype(np.int32)],True,255,wd,cv2.LINE_AA); l=cv2.GaussianBlur(l,(0,0),3)[...,None]/255; im[:]=im+l*np.array([48,132,255])
        for k in range(9): t=k/9*6.283+r.random()*.4; q=(.75+.45*r.random())*MU; z=(.55+.35*r.random())*MU; x,y=pj(c+[np.cos(t)*q,np.sin(t)*q,z*.40]); n=r.integers(16); add(HO[n//4*256:n//4*256+256,n%4*256:n%4*256+256],x,y,z*sc)
    else:
        for k in range(5):
            z=.27*MU; cc=c+[(-1)**k*.14*MU*.5,(.1+.52*k)*MU,2]; t=AT[:,(k%2)*512:(k%2)*512+512]; q=np.float32([pj(cc+np.array(v)*z/2) for v in((-1,-1,0),(1,-1,0),(1,1,0),(-1,1,0))]); m=cv2.getPerspectiveTransform(np.float32([[0,0],[512,0],[512,512],[0,512]]),q); t=cv2.warpPerspective(t,m,(W2,H2)); al=t[...,3:]/255*(1-k*.17); im[:]=im*(1-al)+t[...,:3]*al*1.3
            if k<3: x,y=pj(cc+[0,0,45]); n=r.integers(16); add(HO[n//4*256:n//4*256+256,n%4*256:n%4*256+256],x,y,.32*MU*sc)
    return np.clip(im,0,255).astype(np.uint8)
cv2.imwrite(S+'/ring.jpg',np.hstack([one('dodge',.45,35,'ring'),one('run',.3,55,'ato')]))
