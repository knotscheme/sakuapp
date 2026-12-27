from kh5 import *; cv2.imwrite(S+'/look4.jpg',np.vstack([np.hstack([render(a,(0,-35,830),62,620) for a in q]) for q in ((0,90),(35,-40))]))
