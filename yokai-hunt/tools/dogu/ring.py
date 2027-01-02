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
        l=np.zeros((H2,W2),np.uint8); pts=np.array([pj(c+1.2*MU*np.array([np.cos(t),np.sin(t),0])+[0,0,20]) for t in np.linspace(0,6.283,60)]); cv2.polylines(l,[pts.astype(np.int32)],True,255,16,cv2.LINE_AA); l=cv2.GaussianBlur(l,(0,0),9)[...,None]/255*.55; im[:]=im+l*np.array([14,34,196])
        base=im.copy(); full=show(clip,i,az,None,sc,el,W2,H2).astype(np.float32); body=(np.abs(full-np.array([135,130,128])).max(2)>8)[...,None]; L=[]
        for k in range(22): t=k/22*6.283+1; q=1.07*MU; z=(.5+.22*np.sin(t*3+1)+.12*r.random())*MU; L.append((np.array([np.cos(t)*q,np.sin(t)*q,z*.34]),z,r.integers(16)))
        L.sort(key=lambda e_:-(e_[0]@[-np.sin(a),np.cos(a),0])); back=[e_ for e_ in L if e_[0]@[-np.sin(a),np.cos(a),0]>0]; fr_=[e_ for e_ in L if e_ not in back] if 0 else L[len(back):]
        for g_,w_ in ((back,1),(fr_,0)):
            for v_,z,n in g_:
                x,y=pj(c+v_); t=cv2.resize(HO[n//4*256:n//4*256+256,n%4*256:n%4*256+256],None,fx=1.25,fy=1); z=int(z*sc); t=cv2.resize(t,(int(z*1.25),z)); m=np.float32([[1,0,x-z*.625],[0,1,y-z/2]]); t=cv2.warpAffine(t,m,(W2,H2)); al=t[...,3:]/255*.95; im[:]=im*(1-al*.75)+t[...,:3]*al*1.1
            if w_: im[:]=np.where(body,base,im)
    else:
        for k in range(5):
            z=.27*MU; cc=c+[(-1)**k*.14*MU*.5,(.1+.52*k)*MU,2]; t=AT[:,(k%2)*512:(k%2)*512+512]; q=np.float32([pj(cc+np.array(v)*z/2) for v in((-1,-1,0),(1,-1,0),(1,1,0),(-1,1,0))]); m=cv2.getPerspectiveTransform(np.float32([[0,0],[512,0],[512,512],[0,512]]),q); t=cv2.warpPerspective(t,m,(W2,H2)); al=t[...,3:]/255*(1-k*.17); im[:]=im*(1-al)+t[...,:3]*al*1.3
            if k<3: x,y=pj(cc+[0,0,45]); n=r.integers(16); add(HO[n//4*256:n//4*256+256,n%4*256:n%4*256+256],x,y,.32*MU*sc)
    return np.clip(im,0,255).astype(np.uint8)
cv2.imwrite(S+'/ring.jpg',np.hstack([one('dodge',.45,35,'ring'),one('run',.3,55,'ato')]))
