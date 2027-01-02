import os; S=os.environ['S']; exec(open(S+'/hd.py').read().split("# 拡大図")[0])
at=(0,-390,640); s=5.5
def w(az,el,d): return view('idle',0,az,el,760,560,s,at,d)
cv2.imwrite(S+'/jw.jpg',np.vstack([np.hstack([w(-90,0,1e7),w(-40,0,1700)]),np.hstack([w(-55,-35,1700),w(0,-12,1700)])]))
