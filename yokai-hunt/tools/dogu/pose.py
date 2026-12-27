import sys,os; R='/home/user/sakuapp/yokai-hunt'; sys.path.insert(0,R+'/tools'); a=sys.argv[1:]; sys.argv=['x','enkei']
import numpy as np,cv2; src=open(R+'/tools/preview_mob.py').read().split("if __name__ == '__main__':")[0]; g=dict(__name__='pv',__file__=R+'/tools/preview_mob.py'); exec(compile(src,'pv','exec'),g)
o=[]
for q in a[1:]:
    n,c,t,az=q.split(':'); im=g['draw']((n,c,int(float(t)*30),float(az),900,1100,0,(0,0))); im=im[60:760,130:770]; cv2.putText(im:=im.copy(),q,(8,24),0,.7,(255,255,255),2); o.append(im)
while len(o)%4: o.append(o[0]*0)
cv2.imwrite(os.environ['S']+'/'+a[0],np.vstack([np.hstack(o[i:i+4]) for i in range(0,len(o),4)]))
