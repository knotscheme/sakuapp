# 斜めの顔を大きく見る：左=立体 中=形だけ（粘土） 右=設計図。角度とずれは、設計図の目・鼻・口・耳の位置から解いた値（22, 28, 42, 68, 74 度。後ろの二つは鼻から顎の輪郭で決めた）。python tools/yoko_clay.py 出力.jpg 番目…（0,4,5,6）
import sys,os; sys.path.insert(0,'tools'); import yoko_view as v, yoko_sk as Y, cv2, numpy as np
VIEW={0:(21.7,70.6),4:(27.9,64.1),5:(41.9,51.7),6:(68.,37.),7:(74.,33.6)}; SC=.87/Y.Q
def cam(i,W,Z,ox=80): yaw,c=VIEW[i]; return yaw,SC*Z,(ox-c)/SC+float(Y.HY(744))*np.sin(np.radians(yaw))
def zc(oy,mid=305.): return float(Y.HZ(270.5))-(oy-mid)/SC      # 目の高さ（設計図 305）を合わせる
def ref(R,i,W,H,Z,ox,oy): return cv2.warpAffine(R[:,i*168:i*168+168],np.float32([[Z,0,W/2-ox*Z],[0,Z,H/2-oy*Z]]),(W,H),flags=cv2.INTER_CUBIC,borderValue=(228,)*3)
if __name__=='__main__':
    s=v.Scene(os.environ['WORK']+'/yoko_parts.npz'); R=cv2.imread('art/raw/yoko_naname.jpg'); Z=6.; W,H=900,960; o=[]
    for i in map(int,sys.argv[2:]):
        yaw,k,cx=cam(i,W,Z); cz=zc(315); A1=s.shot(yaw,k,W,H,cz,cx,aa=1); im,F,ft,fp=dict(s.im),s.F,s.ft,s.fp
        for t in s.im: m=s.im[t].copy(); m[...,:3]=(176,186,200); s.im[t]=m
        keep=s.ft!='hair'; s.F,s.ft,s.fp=F[keep],ft[keep],fp[keep]; B=s.shot(yaw,k,W,H,cz,cx,aa=1,light=1.); s.im,s.F,s.ft,s.fp=im,F,ft,fp; o.append(np.hstack([A1,B,ref(R,i,W,H,Z,80,315)]))
    cv2.imwrite(sys.argv[1],np.vstack(o))
