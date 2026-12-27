# 穴の検査：表から見て「裏を向いた面」が見えている画素を、部品ごとに数える。hole.py out clip:frame ...
import os,sys; S=os.environ['S']; av=sys.argv[:]; sys.path[:0]=[S,'tools']
import nv; from nv import *; from collections import Counter
names=k['names']; fp=k['fpart']; tot=Counter(); worst=[]; W=H=700; sc=.80; n=0
for a in av[2:]:
    c,i=a.split(':'); X,w,s,D,P=pose(c,float(i)); o=P['Hips']+[0,0,-20]
    for az in range(0,360,45):
        for el in (0,35,-25) if az%90==0 else (10,):
            r=np.radians(az); R=np.array([[np.cos(r),-np.sin(r),0],[np.sin(r),np.cos(r),0],[0,0,1]]); e=np.radians(el); Q=np.array([[1,0,0],[0,np.cos(e),-np.sin(e)],[0,np.sin(e),np.cos(e)]])@R; q=(X-o)@Q.T
            xy=np.c_[W/2+q[:,0]*sc,H/2-q[:,2]*sc].astype(float); y=q[:,1].astype(float); z0=np.zeros((len(X),1)); t=q[F0]; fr=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0])[:,1]<=0; _,_,fa=raster(xy,y,F0,z0,W,H); _,_,fc_=raster(xy,y,F0[fr],z0,W,H)
            b=(fa>=0)&(fc_<0); n+=(fa>=0).sum(); L=Counter(names[fp[fa[b]]].tolist()); tot+=L; h=sum(L.values()); worst.append((h,a,az,el,L.most_common(3)))
            if h>60 and len(sys.argv)>9e9: pass
print('画素',n,'裏',sum(tot.values()),tot.most_common(14)); worst.sort(key=lambda t:-t[0]); [print(*w_) for w_ in worst[:6]]
