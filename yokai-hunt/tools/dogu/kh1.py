import os; from khv import *
S=os.environ['S']; d=np.load(S+'/kh_head0.npz'); P,F=d['P'],d['F']; z=P[:,2].max(); print(z)
c=(0,0,z-75); a=view(P,F,0,c,95); b=view(P,F,90,c,95)
for im in (a,b):
    for k in range(0,760,76): cv2.line(im,(0,k),(760,k),(150,120,90) if k%380 else (0,0,255),1); cv2.line(im,(k,0),(k,760),(150,120,90) if k%380 else (0,0,255),1)
cv2.imwrite(S+'/look.jpg',np.hstack([a,b]))
