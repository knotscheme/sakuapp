# 任意の寄り: sc3.py out az:cz:sc[:cx[:el]] …
import os,sys; a_=sys.argv; S=os.environ['S']; exec(open(S+'/sc2.py').read().split("W,H=560,960")[0].replace("w=sys.argv","w_=sys.argv"))
t=[]
for v in a_[2:]: q=[float(x) for x in v.split(':')]+[0,0]; t.append(new(q[0],q[1],q[2],620,700,q[4] if len(v.split(':'))>4 else 0,q[3] if len(v.split(':'))>3 else 0))
cv2.imwrite(a_[1],np.hstack(t))
