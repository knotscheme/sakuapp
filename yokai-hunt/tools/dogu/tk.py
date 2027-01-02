import sys; sys.path.insert(0,'tools')
from sculpt import *; import cv2
r=[]
for n in sys.argv[2:]:
    d=np.load(f'{WORK}/mob_{n}_hi.npz',allow_pickle=True)
