import sys,os; k=int(sys.argv[1]); exec(open(os.environ['S']+'/look.py').read().split("if __name__")[0])
for i in range(12):
    if i%4==k: cv2.imwrite(f"{S}/rn/{i:02d}.png",view('run',i,-72,7,960,540,.52,(0,60,400),2600))
