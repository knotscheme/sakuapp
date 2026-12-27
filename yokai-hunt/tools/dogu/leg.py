import sys,os; k=int(sys.argv[1]); exec(open(os.environ['S']+'/look.py').read().split("if __name__")[0])
L=[('run',0),('run',2),('run',4),('run',6),('run',7),('run',9),('run',11),('bite',26),('bite',31),('bite',35),('bite',43),('idle',0)]
for n,(c,i) in enumerate(L):
    if n%4==k: im=view(c,i,-75,4,760,560,.80,(0,-20,300 if c!='bite' or i not in(31,35) else 640),2600); cv2.putText(im,f'{c}{i}',(8,24),0,.7,(255,255,255),2); cv2.imwrite(f'{S}/leg{n:02d}.png',im)
