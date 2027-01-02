# 初春の獅子の見比べ → sc_all.jpg 全身 / sc_up.jpg 上半身 / sc_lo.jpg 下
import os,sys,cv2,numpy as np; S=os.environ['S']; sys.path.insert(0,S); from sculpt import raster
def draw(V,F,N,uv,atl,az,cz,sc,W,H,el=0):      # 裏向きの面は消す(ゲームと同じ)
    a,e=np.radians(az),np.radians(el); r=np.array([np.cos(a),np.sin(a),0]); f=np.array([-np.sin(a),np.cos(a),0]); q=V@r; d=V@f; z=V[:,2]-cz; y=z*np.cos(e)+d*np.sin(e); d2=d*np.cos(e)-z*np.sin(e); vd=f*np.cos(e)-np.array([0,0,1])*np.sin(e)
    gn=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); F=F[gn@vd<0].astype(np.int32); xy=np.c_[W/2+q*sc,H/2-y*sc]; _,at,fid=raster(xy.astype(float),d2.astype(float),F,np.c_[N,uv].astype(float),W,H); on=fid>=0; im=np.full((H,W,3),(135,130,128),np.float32); n=at[...,:3][on]; n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9
    c=cv2.remap(atl,at[...,3].astype(np.float32),at[...,4].astype(np.float32),cv2.INTER_LINEAR)[on].astype(float); L=r*-.45-f*.65+np.array([0,0,.62]); L/=np.linalg.norm(L); g=np.clip(n@L,0,1); im[on]=c*(.62+.62*g)[:,None]; return np.clip(im,0,255).astype(np.uint8)
k=np.load(S+'/shogatsu_parts.npz'); T=[cv2.imread(f'art/tex/shogatsu_{t}_color.jpg') for t in('body','extra')]; atl=np.hstack(T); off=np.array([0 if k['tex'][p]=='body' else 2048 for p in k['part']]); kuv=np.c_[k['uv'][:,0]*2048+off,k['uv'][:,1]*2048]
KK=1.2966
def new(az,cz,sc,W,H,el=0,cx=0): a=np.radians(az); return cv2.resize(draw(k['V']-[cx*np.cos(a),cx*np.sin(a),0],k['F'],k['N'],kuv,atl,az,cz,sc*2,W*2,H*2,el),(W,H),interpolation=cv2.INTER_AREA)
im=cv2.imread('art/raw/shogatsu_sheet.jpg')
def cr(px,cz,sc,W,H,cx=0): q=KK*sc; y=733-cz/KK; m=np.float32([[q,0,W/2-(px+cx/KK)*q],[0,q,H/2-y*q]]); return cv2.warpAffine(im,m,(W,H),flags=cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE)
w=sys.argv[1] if len(sys.argv)>1 else ''
W,H=560,960
cv2.imwrite(S+'/sc_all.jpg',np.hstack([cr(259,460,1.,W,H),new(0,460,1.,W,H),new(-60,460,1.,440,H),new(60,460,1.,440,H),cr(1087,460,1.,W,H),new(180,460,1.,W,H)]))
cv2.imwrite(S+'/sc_up.jpg',np.vstack([np.hstack([cr(259,640,2,900,760),new(0,640,2,900,760)]),np.hstack([cr(1087,640,2,900,760),new(180,640,2,900,760)])]))
cv2.imwrite(S+'/sc_lo.jpg',np.vstack([np.hstack([cr(259,210,2,900,760),new(0,210,2,900,760)]),np.hstack([cr(1087,210,2,900,760),new(180,210,2,900,760)])]))
