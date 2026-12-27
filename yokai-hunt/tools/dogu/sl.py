# 肩の獅子を設定画と並べる → sl.jpg
import os,sys; S=os.environ['S']; sys.argv=['x']; exec(open(S+'/sc2.py').read().split("W,H=560,960")[0].replace("w=sys.argv","w_=sys.argv"))
im2=cv2.imread('art/raw/look_shogatsu.jpg'); l=cv2.resize(im2[215:375,195:345],(656,700),interpolation=cv2.INTER_CUBIC)
cv2.imwrite(S+'/sl.jpg',np.vstack([np.hstack([cr(259,660,4.2,620,700,-150),new(0,660,4.2,620,700,0,-150),new(-40,660,4.2,620,700,0,-130),l]),np.hstack([cr(1087,660,4.2,620,700,150),new(180,660,4.2,620,700,0,-150),new(-75,660,4.2,620,700,0,0),new(-130,660,4.2,656,700,0,-60)])]))
