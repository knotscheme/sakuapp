import sys,os; k=int(sys.argv[1]); exec(open(os.environ['S']+'/look.py').read().split("if __name__")[0]); L=[('idle',i,None) for i in range(0,75)]+[('bite',i,None) for i in range(85)]+[('run',i%14,1) for i in range(42)]
for n,(c,i,_) in enumerate(L):
    if n%3!=k or c!='bite': continue
    u=min(max((i/30-.92)/.52,0),1) if c=='bite' else 0; y=-1120*u*(.5+.5*(3*u-2*u*u)); im=view(c,i,{'idle':25,'bite':-42,'run':-62}[c],9,960,720,.62 if c!='bite' else .40,(0,y*.0 if c=='run' else 40,560),2600); cv2.imwrite(f"{S}/fm/{n:04d}.png",im)
