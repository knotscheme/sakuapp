import sys; sys.path.insert(0,'/home/user/sakuapp/yokai-hunt/tools')
import preview_mob as V, cv2, numpy as np
n='ungaikyo'; S='/tmp/claude-0/s/077346794136/scratchpad'; L=V.load(n); print([type(x).__name__+str(getattr(x,'shape','')) for x in L])
def cha(im):   # 赤い紐だけ、柿渋の茶へ
    h,s,v=[q.astype(np.float32) for q in cv2.split(cv2.cvtColor(im.astype(np.uint8),cv2.COLOR_BGR2HSV))]; a=np.where(h>90,h-180,h); f=np.clip((9-np.abs(a-3))/3,0,1)*np.clip((s-85)/30,0,1); f=cv2.GaussianBlur(f,(0,0),.7)
    return cv2.cvtColor(np.clip(cv2.merge([(a*(1-f)+15*f)%180,s*(1-.12*f),v*(1-.04*f)]),0,255).astype(np.uint8),cv2.COLOR_HSV2BGR)
if __name__=='__main__':
    def shot(): return np.hstack([np.clip(V.draw((n,'idle',0,az,620,760,0,(0.,0.))).astype(float)*1.2,0,255).astype(np.uint8) for az in (-25,160)])
    a=shot(); t=L[5]; q=cha(t if t.dtype==np.uint8 else np.clip(t,0,255)); t2=t.copy(); t2[...]=q; V.load.cache_clear() if hasattr(V.load,'cache_clear') else 0
    V.load=lambda _,L2=(*L[:5],t2,*L[6:]): L2; b=shot(); c=cha(cv2.imread('/home/user/sakuapp/yokai-hunt/art/rbx/ungaikyo_color.jpg')); cv2.imwrite(S+'/un_color.jpg',c,[1,94]); cv2.imwrite(S+'/un.jpg',np.hstack([a,b]),[1,92]); cv2.imwrite(S+'/un_t.jpg',cv2.resize(c,(900,900)))
