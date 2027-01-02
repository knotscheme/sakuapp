import sys,os; R='/home/user/sakuapp/yokai-hunt'; sys.path.insert(0,R+'/tools'); a=sys.argv[1:]; sys.argv=['x','enkei']
import numpy as np,cv2; src=open(R+'/tools/preview_mob.py').read().split("if __name__ == '__main__':")[0]
Z=float(os.environ.get('Z','4')); assert "s = H/JA[n]; cz = JA[n]*.40+" in src; src=src.replace("s = H/JA[n]; cz = JA[n]*.40+","s = H/JA[n]*Z; cz = HZ+0*").replace("np.radians(8)","np.radians(EL)")
g=dict(__name__='pv',__file__=R+'/tools/preview_mob.py',Z=Z,HZ=500.,EL=8.); exec(compile(src,'pv','exec'),g)
o=[]
for q in a[1:]:
    n,c,t,az,*r=q.split(':'); g['EL']=float(r[0]) if r else 8.; i=int(float(t)*30); V=g['posed'](n,c,i)[0]; L=g['load'](n); W=L[4]; bn=list(g['skel'](n)[0]); k=[bn.index(b) for b in ('UpperArmL','UpperArmR')]; k=k[1:] if os.environ.get('SIDE')=='R' else k[:1] if os.environ.get('SIDE')=='L' else k; w=W[:,k].sum(1)
    p=V[w>.8].mean(0); g['HZ']=p[2]; im=g['draw']((n,c,i,float(az),640,640,0,(p[0],p[1]))); im=im.copy(); cv2.putText(im,q,(8,24),0,.7,(255,255,255),2); o.append(im)
while len(o)%4: o.append(o[0]*0)
cv2.imwrite(os.environ['S']+'/'+a[0],np.vstack([np.hstack(o[i:i+4]) for i in range(0,len(o),4)]))
