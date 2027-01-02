from kh5 import *
c=(0,-35,832); cv2.imwrite(S+'/look.jpg',np.vstack([np.hstack([render(t,c,52,700) for t in q]) for q in ((0,35,60),(-35,-60,90))]))
