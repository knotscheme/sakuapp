# 新衣装の名無しを、動きの一こまで書き出す: hb.py clip:frac …
import os,sys; S=os.environ['S']; AV=sys.argv[1:]; sys.argv=['x','o']; exec(open(S+'/kvn.py').read().split("if __name__=='__main__'")[0])
cv2.imwrite(S+'/hb_tex.png',at2)
for a in AV:
    c,u=a.split(':'); X,w,s,D,P=pose(c,float(u)); H2,W2=at2.shape[:2]
    uv=np.r_[kuv,np.tile([gx,900.],(len(w)+len(s),1))]/[W2,H2]; uv[:,1]=1-uv[:,1]
    np.savez(f'{S}/hb_{c}_{u}.npz',V=np.r_[X,w,s]/(905/1.7),F=np.r_[F0,mv.wf+len(X),mv.sf+len(X)+len(w)],U=uv)
