import cv2,sys,numpy as np
a=cv2.imread('art/raw/shishi_sheet.jpg'); k=2.6; H=760
def crop(cx,cz,hh,sx):   # sx: 正面/側面の中心px
    s=H/2/hh*k; M=np.float32([[s,0,H/2-(sx+cx/k)*s],[0,s,H/2-(489-cz/k)*s]]); im=cv2.warpAffine(a,M,(H,H),flags=cv2.INTER_CUBIC)
    for i in range(0,H,76):
        u=(i-H/2)/(H/2)*hh; cv2.putText(im,str(int(cx+u)),(i,12),0,.4,(255,255,0),1); cv2.putText(im,str(int(cz-u)),(0,i+4),0,.4,(255,255,0),1); cv2.line(im,(i,0),(i,H),(255,255,0),1) if 0 else None
    return im
l=cv2.imread(f'{sys.argv[1]}/l2.jpg')
cv2.imwrite(f'{sys.argv[1]}/fc.jpg',np.vstack([np.hstack([crop(0,720,230,164),crop(-300,720,250,294+560/k)]),np.hstack([l[:760,:760],l[:760,1520:2280]])]))
