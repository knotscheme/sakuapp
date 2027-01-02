from ks2 import *; import kaihatsu_head as KH
im=cv2.imread('art/raw/kaihatsu_face_ref.png'); r=int(13/KH.Q); v=int(428-(777-814)/KH.Q); g=cv2.resize(im[v-r:v+r,327-r:327+r],(700,700),interpolation=cv2.INTER_CUBIC); w=lambda a:view(a,(0,-32,777),13,(700,700),False)
cv2.imwrite(S+'/look8.jpg',np.hstack([g,w(0),w(38),view(90,(0,-78,777),13,(700,700),False)]))
