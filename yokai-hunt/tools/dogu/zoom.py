import sys; who=sys.argv[1]; L=[a.split(':') for a in sys.argv[2:]]; sys.argv=['x',who]; sys.path.insert(0,'/home/user/sakuapp/yokai-hunt/tools')
from preview_anim import *
st=ALL[who](); im=[]
for n,i,az in L:
    q=st[n][0][int(i)]; m=draw(q,int(az),640,640,q['hip'][:2]); cv2.putText(m,f'{n} {i} {az}',(8,26),0,.8,(150,255,150),2); im.append(m[20:600,100:560])
while len(im)%4: im.append(im[0]*0)
cv2.imwrite(f'{WK}/zoom_{who}.jpg',np.vstack([np.hstack(im[k:k+4]) for k in range(0,len(im),4)]))
