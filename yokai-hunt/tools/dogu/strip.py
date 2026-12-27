# strip.py 動き 向き 出力 y中心 縮尺 コマ…
import sys,os; sys.argv,a=sys.argv[:1],sys.argv[1:]; exec(open(os.environ['S']+'/look.py').read().split("if __name__")[0]); c,az,out,y,s=a[0],float(a[1]),a[2],float(a[3]),float(a[4]); im=[]
for i in a[5:]: q=view(c,int(i),az,8,520,400,s,(0,y,480),3500); cv2.putText(q,i,(8,24),0,.7,(255,255,255),1); im.append(q)
n=4; im+=[im[0]*0]*(-len(im)%n); cv2.imwrite(out,np.vstack([np.hstack(im[k:k+n]) for k in range(0,len(im),n)]))
