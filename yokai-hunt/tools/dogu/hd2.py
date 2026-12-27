import sys,os; sys.path[:0]=[os.environ['S'],'tools']; from look import *
o=np.hstack([view('idle',0,35,14,900,1100,2.6,(0,-330,610),1700),view('idle',0,-30,8,900,1100,2.6,(0,-330,610),1700)]); cv2.imwrite(S+'/hd2.jpg',o)
