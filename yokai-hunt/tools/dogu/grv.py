# 紅蓮の形の見比べ → gr.jpg, gr2.jpg
import os,sys; S=os.environ['S']; pre=open(S+'/ugv.py').read().split("\nexec(src)")[0]; exec(pre)
src=src.replace("uragoromo_shape","guren_shape").replace("ug_shape","gr_shape").replace("kumi=(52,44,120),","").replace("m_aka=","nawa=(110,150,176),hoso=(80,112,136),yurugi=(44,40,80),tetsu_u=(40,42,46),tetsu_h=(100,104,110),kote=(74,76,82),tekkou=(80,82,88),kawa2=(40,52,80),maki=(50,56,64),sode=(80,82,88),sode_u=(74,76,82),tsuno=(40,44,90),g_men=(84,86,92),g_men2=(70,72,78),g_mimi=(84,86,92),g_mtsuno=(40,42,60),g_ha=(150,185,205),g_me=(40,130,255),g_kuchi=(12,12,18),suso_u=(30,30,44),**{f'kusa{a}{b}':(82,84,90) for a in 'FBS' for b in range(3)},m_aka=",1)
exec(src)
from collections import Counter; c=Counter()
for p in P: c[p['name']]+=len(p['F'])
print(c.most_common(16))
f=cv2.imread('art/raw/guren_front.jpg'); sb=cv2.imread('art/raw/guren_sideback.jpg')
def cr(sh,K,cx,gy,cz,sc,W,H): q=K*sc; m=np.float32([[q,0,W/2-cx*q],[0,q,H/2-(gy-cz/K)*q]]); return cv2.warpAffine(sh,m,(W,H),flags=cv2.INTER_CUBIC,borderMode=1)
if __name__=='__main__':
    a=(480,1.,620,1040); cv2.imwrite(S+'/gr.jpg',np.hstack([cr(f,1.024,384,972,*a),view(0,*a),cr(sb,1.36,735,730,*a),view(180,*a)])); cv2.imwrite(S+'/gr2.jpg',np.hstack([cr(sb,1.36,280,728,*a),view(90,*a),view(36,*a),view(-36,*a)]))
