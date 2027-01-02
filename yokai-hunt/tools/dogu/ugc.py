# 裏衣の見比べ → ugc_all / ugc_up / ugc_lo / ugc_arm.jpg
import os,sys,cv2,numpy as np; S=os.environ['S']; sys.path.insert(0,S); from sculpt import raster
base=open(S+'/sc2.py').read().split("w=sys.argv")[0].replace('shogatsu','uragoromo').replace('KK=1.2966','KK=1.355').replace('733-cz','718-cz')
base=base.replace("atl=np.hstack(T);","G_=np.hstack([cv2.imread(f'art/tex/uragoromo_{t}_glow.png',0) for t in('body','extra')]); atl=np.hstack(T);").replace("im[on]=c*(.62+.62*g)[:,None]","e_=cv2.remap(G_,at[...,3].astype(np.float32),at[...,4].astype(np.float32),cv2.INTER_LINEAR)[on]/255.; im[on]=c*np.maximum(.62+.62*g,e_*1.05)[:,None]")
exec(base); W,H=480,960
cv2.imwrite(S+'/ugc_all.jpg',np.hstack([cr(296,460,1.,W,H),new(0,460,1.,W,H),cr(692,460,1.,W,H),new(36,460,1.,W,H)]))
cv2.imwrite(S+'/ugc_all2.jpg',np.hstack([cr(1060,460,1.,W,H),new(180,460,1.,W,H),new(90,460,1.,W,H),new(-90,460,1.,W,H)]))
cv2.imwrite(S+'/ugc_up.jpg',np.vstack([np.hstack([cr(296,640,2,900,760),new(0,640,2,900,760)]),np.hstack([cr(1060,640,2,900,760),new(180,640,2,900,760)])]))
cv2.imwrite(S+'/ugc_lo.jpg',np.vstack([np.hstack([cr(296,240,2,900,760),new(0,240,2,900,760)]),np.hstack([cr(1060,240,2,900,760),new(180,240,2,900,760)])]))
