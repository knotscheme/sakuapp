import numpy as np,cv2,sys
D='/tmp/claude-0/s/610201669388/scratchpad/mocap/'
f=sys.argv[1]; a,b,st=map(int,sys.argv[2:5]); d=np.load(D+f+'.npz'); P=d['P']; n=list(d['names']); I=n.index
C=[(I(x),I(y),c) for x,y,c in [('Hips','Spine',0),('Spine','Spine2',0),('Spine2','Neck',0),('Neck','Head',0)]+[(s+x,s+y,1 if s=='Left' else 2) for s in('Left','Right') for x,y in(('UpLeg','Leg'),('Leg','Foot'),('Foot','ToeBase'),('Shoulder','Arm'),('Arm','ForeArm'),('ForeArm','Hand'))]]
C+=[(I('Hips'),I(s+'UpLeg'),0) for s in('Left','Right')]
ims=[]
for t in range(a,min(b,len(P)),st):
    im=np.full((200,170,3),40,np.uint8); p=P[t]; r=p[I('LeftUpLeg')]-p[I('RightUpLeg')]; q=p-p[I('Hips')]*[1,1,0]
    # 固定カメラ：斜め
    an=np.radians(float(sys.argv[5]) if len(sys.argv)>5 else 60); u=q[:,0]*np.cos(an)+q[:,1]*np.sin(an); S=100
    for i,j,c in C: cv2.line(im,(int(85+u[i]*S),int(188-q[i,2]*S)),(int(85+u[j]*S),int(188-q[j,2]*S)),[(220,220,220),(90,160,255),(255,190,90)][c],2,cv2.LINE_AA)
    cv2.circle(im,(int(85+u[I('Head')]*S),int(188-(q[I('Head'),2]+.08)*S)),8,(220,220,220),1); cv2.putText(im,str(t),(3,14),0,.42,(120,255,120),1); ims.append(im)
W=14
while len(ims)%W: ims.append(ims[0]*0)
cv2.imwrite(f'{D}st_{f}.jpg',np.vstack([np.hstack(ims[k:k+W]) for k in range(0,len(ims),W)]))
