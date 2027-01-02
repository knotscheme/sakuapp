# 設定画の袴の輪郭を高さごとに測る（正面・横・後ろ）
import cv2,numpy as np,os; S=os.environ['S']; from scipy import ndimage as ndi
def mask(im,th=9):
    lab=cv2.cvtColor(im,cv2.COLOR_BGR2LAB).astype(float); bg=np.median(np.concatenate([lab[:,:10],lab[:,-10:]],1),1)[:,None]; return ndi.binary_opening(np.linalg.norm((lab-bg)*[.6,1.6,1.6],axis=2)>th,iterations=1)
fr=cv2.imread('art/raw/hero_front.jpg'); sb=cv2.imread('art/raw/hero_sideback.jpg'); mf=mask(fr); ms=mask(sb[:,:512]); mb=mask(sb[:,512:])
runs=lambda r:[(a,b) for a,b in zip(np.flatnonzero(np.diff(np.r_[0,r,0])==1),np.flatnonzero(np.diff(np.r_[0,r,0])==-1)) if b-a>6]
for z in range(520,195,-15):
    y=975-z; f=[(a-384,b-384) for a,b in runs(mf[y].astype(int))]; ys=int(round(737-z/1.332)); s=[(round((a-308)*1.332),round((b-308)*1.332)) for a,b in runs(ms[ys].astype(int))]; yb=int(round(727-z/1.338)); bk=[(round((a-207)*1.338),round((b-207)*1.338)) for a,b in runs(mb[yb].astype(int))]; print(z,f,'| 横',s,'| 後',bk)
ours=cv2.imread(S+'/dr.jpg')[:,:480]; a=fr[975-330-237:975-330+237,384-178:384+178]; cv2.imwrite(S+'/cmp.jpg',np.hstack([cv2.resize(a,(480,640)),ours]))
