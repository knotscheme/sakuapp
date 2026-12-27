import os,sys; sys.path.insert(0,os.environ['S']); from fcn import *
fr=cv2.imread('art/raw/hero_front.jpg'); sb=cv2.imread('art/raw/hero_sideback.jpg'); q=3.4
def cr(im,cx,cy,k,w=900,h=620): m=cv2.getRotationMatrix2D((cx,cy),0,q*k); m[:,2]+=np.array([w/2-cx,h/2-cy]); return cv2.warpAffine(im,m,(w,h),flags=cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE)
top=np.hstack([cr(fr,384,975-75,1),cr(sb,308,737-75/1.332,1.332),cr(sb,719,727-75/1.338,1.338)]); bot=np.hstack([new(z,75,q,900,620,e) for z,e in ((0,13),(-67,13),(180,13))])
cv2.imwrite(S+'/n5.jpg',np.vstack([top,bot]))
