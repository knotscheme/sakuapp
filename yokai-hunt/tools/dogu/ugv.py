# 裏衣の形の見比べ → ug.jpg
import os,sys; S=os.environ['S']; src=open(S+'/sgv.py').read().split("if __name__=='__main__' and")[0].replace('shogatsu_shape','uragoromo_shape').replace('sg_shape','ug_shape')
src=src.replace("m_aka=","kinari=(196,210,218),kinari_u=(120,134,142),kinari_h=(120,134,142),kurou=(34,36,38),hai=(70,72,74),enji=(48,40,110),suso=(46,48,50),suso_h=(28,30,32),hakama=(58,60,62),shoji=(60,140,225),kumi=(52,44,120),gkami=(110,190,235),gki=(50,72,96),kage=(26,26,28),red=(48,40,110),cloth=(200,210,216),hem=(150,160,170),ura=(40,40,40),m_aka=")
exec(src)
from collections import Counter; c=Counter()
for p in P: c[p['name']]+=len(p['F'])
print(c.most_common(14))
sh=cv2.imread('art/raw/uragoromo_sheet.jpg'); K=1.355
def cr(cx,cz,sc,W,H): q=K*sc; m=np.float32([[q,0,W/2-cx*q],[0,q,H/2-(718-cz/K)*q]]); return cv2.warpAffine(sh,m,(W,H),flags=cv2.INTER_CUBIC,borderMode=1)
if __name__=='__main__':
    cv2.imwrite(S+'/ug.jpg',np.hstack([cr(296,455,1.,480,960),view(0,455,1.,480,960),cr(692,455,1.,480,960),view(36,455,1.,480,960)])); cv2.imwrite(S+'/ug2.jpg',np.hstack([cr(1060,455,1.,480,960),view(180,455,1.,480,960),view(90,455,1.,480,960),view(-90,455,1.,480,960)]))
