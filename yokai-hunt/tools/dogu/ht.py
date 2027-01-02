import sys; sys.path.insert(0,'/home/user/sakuapp/yokai-hunt/tools')
import hand as H,time; from hand import *
rows=[]
for w in('hero','oni'):
    t=time.time(); s,d,v,f=H.sculpt_hand(w); n=normals(v,f); 
    if n@np.array([0,0,1.]) is not None and ((v-v.mean(0))*n).sum(1).mean()<0: n=-n
    c=H.paint(w,s,d,v,n); wt=H.weights(d,v); print(w,len(f),v.min(0).round(),v.max(0).round(),round(time.time()-t,1))
    np.savez(f'/tmp/claude-0/s/610201669388/scratchpad/hand_{w}.npz',v=v,f=f,n=n,c=c,wt=wt); r=[]
    cy=np.array([[np.cos(a)*d['rh'],np.sin(a)*d['rh'],z] for z in np.linspace(-9,9,30)*d['rf'] for a in np.linspace(0,6.283,24,endpoint=False)]); cf=np.array([[i*24+j,i*24+(j+1)%24,(i+1)*24+j] for i in range(29) for j in range(24)]+[[i*24+(j+1)%24,(i+1)*24+(j+1)%24,(i+1)*24+j] for i in range(29) for j in range(24)]); cn=cy*[1,1,0]/d['rh']
    for (az,el),W in [((0,0),0),((90,0),0),((180,0),0),((270,0),0),((40,35),0),((40,35),1)]:
        a,e=np.radians(az),np.radians(el); fw=-np.array([np.cos(a)*np.cos(e),np.sin(a)*np.cos(e),np.sin(e)]); rt=np.cross(fw,[0,0,1.]); rt/=np.linalg.norm(rt); up=np.cross(rt,fw)
        V=np.r_[v,cy]; N=np.r_[n,cn]; Cc=np.r_[(wt[:,1:]*255 if W else c),np.tile([90,60,40.],(len(cy),1))]; S=300/(d['rf']*20); q=V+[0,d['rf']*3,0]
        uv=np.stack([170+q@rt*S,170-q@up*S],1); zb,o,fi=raster(uv,q@fw,np.r_[f,cf+len(v)].astype(np.int32),np.c_[Cc,N],340,340); nn=o[...,3:]; nn=nn/(np.linalg.norm(nn,axis=2,keepdims=True)+1e-9); l=np.clip(nn@nz(-fw+up*.8-rt*.5),0,1); im=o[...,:3]*(.4+.9*l)[...,None]; im[fi<0]=60; r.append(im)
    rows.append(np.hstack(r))
cv2.imwrite('/tmp/claude-0/s/610201669388/scratchpad/ht.jpg',np.clip(np.vstack(rows),0,255).astype(np.uint8))
