# 絵を貼った形を見る lt.py out az:el:cx:cy:cz:hh[:W]
import sys,os,numpy as np,cv2,bpy
from sculpt import raster,normals,ndi
WK=os.environ['WORK'];P,N,U,F,X=[],[],[],[],[];b=0;T=[]
for j,n in enumerate(('shishi','shishihead')):
    bpy.ops.wm.open_mainfile(filepath=f'{WK}/mob_{n}.blend');T.append(cv2.imread(f'art/tex/{n}_color.jpg').astype(np.float32))
    for o in bpy.data.objects:
        if o.type!='MESH':continue
        me=o.data;me.calc_loop_triangles();L=len(me.loops);co=np.empty(len(me.vertices)*3,np.float32);me.vertices.foreach_get('co',co);co=co.reshape(-1,3);li=np.empty(L,np.int32);me.loops.foreach_get('vertex_index',li);uv=np.empty(L*2,np.float32);me.uv_layers[0].data.foreach_get('uv',uv);tl=np.empty(len(me.loop_triangles)*3,np.int32);me.loop_triangles.foreach_get('loops',tl);tl=tl.reshape(-1,3)
        P.append(co[li]);N.append(normals(co.astype(float),li[tl])[li]);U.append(uv.reshape(-1,2));F.append(tl+b);X.append(np.full(L,j));b+=L
P,N,U,F,X=[np.concatenate(a) for a in(P,N,U,F,X)];P=P.astype(float);F=F.astype(np.int32);print('三角形',len(F));q=[]
for a in sys.argv[2:]:
    p=a.split(':');az,el,cx,cy,cz,hh=map(float,p[:6]);W=int(p[6]) if len(p)>6 else 760;H=760
    t,e=np.radians(az),np.radians(el);R=np.array([[1,0,0],[0,np.cos(e),-np.sin(e)],[0,np.sin(e),np.cos(e)]])@np.array([[np.cos(t),-np.sin(t),0],[np.sin(t),np.cos(t),0],[0,0,1]])
    V=(P-[cx,cy,cz])@R.T;s=H/2/hh;uv=np.stack([W/2+V[:,0]*s,H/2-V[:,2]*s],1);A_=uv[F[:,1]]-uv[F[:,0]];B_=uv[F[:,2]]-uv[F[:,0]];fr=(A_[:,0]*B_[:,1]-A_[:,1]*B_[:,0])<0
    zb,o,f=raster(uv,V[:,1],F[fr],np.c_[N,U,X].astype(float),W,H);m=f>=0;im=np.full((H,W,3),(70,68,64),float);o=o[m];n=o[:,:3];n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9;n=n@R.T
    col=np.zeros((len(o),3))
    for j in(0,1):
        k=np.round(o[:,5])==j;t_=T[j];col[k]=np.stack([ndi.map_coordinates(t_[...,i],[(1-o[k,4])*t_.shape[0]-.5,o[k,3]*t_.shape[1]-.5],order=1,mode='nearest') for i in range(3)],1)
    l=np.clip(n@(np.array([-.45,-.65,.62])),0,1);r=np.clip(n@np.array([.7,.1,.4]),0,1);im[m]=col*(.40+.85*l+.18*r)[:,None];q.append(np.clip(im,0,255).astype(np.uint8))
cv2.imwrite(sys.argv[1],np.hstack(q))
