import sys; sys.argv=['x','oni']; sys.path.insert(0,'/home/user/sakuapp/yokai-hunt/tools')
from preview_anim import *
print('tip cm',[(i,round(float(pose_mesh(q)[2][:,2].min())/870*350)) for i,q in enumerate(ALL['oni']()['slam'][0]) if i>35])
